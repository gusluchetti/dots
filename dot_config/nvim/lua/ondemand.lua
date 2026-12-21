--[[
  Language tools are installed the first time a file needs them, never up front.

  Opening a buffer runs `attach`: every tool listed for its filetype is installed with Mason
  if missing, then its language server is enabled. The treesitter parser for the filetype is
  fetched the same way. A fresh machine starts with none of them.

  Tools with `root` only apply inside a project that has one of those files (biome.json,
  an eslint config, ...). Tools with `bin` are used from the project's node_modules when
  present, and from PATH when installed globally, before Mason is asked.
--]]
local M = {}

local js = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
local web = vim.list_extend({ "json", "jsonc", "css", "html", "svelte", "vue", "astro" }, js)

---@class ondemand.Tool
---@field ft string[]
---@field mason string Mason package
---@field lsp? string server name, from nvim-lspconfig's lsp/ folder
---@field root? string[] only inside a project with one of these files
---@field bin? string executable to look for in node_modules/.bin and PATH first
---@field needs? string skip unless this executable exists (toolchains Mason does not ship)

---@type ondemand.Tool[]
M.tools = {
	-- JS / TS
	{ ft = js, mason = "vtsls", lsp = "vtsls" },
	{
		ft = web,
		mason = "biome",
		lsp = "biome",
		bin = "biome",
		root = { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" },
	},
	{
		ft = js,
		mason = "eslint-lsp",
		lsp = "eslint",
		root = {
			"eslint.config.js",
			"eslint.config.mjs",
			"eslint.config.cjs",
			"eslint.config.ts",
			".eslintrc",
			".eslintrc.js",
			".eslintrc.cjs",
			".eslintrc.json",
			".eslintrc.yml",
		},
	},
	{
		ft = web,
		mason = "prettier",
		bin = "prettier",
		root = {
			".prettierrc",
			".prettierrc.json",
			".prettierrc.yml",
			".prettierrc.yaml",
			".prettierrc.js",
			".prettierrc.cjs",
			".prettierrc.mjs",
			".prettierrc.toml",
			"prettier.config.js",
			"prettier.config.cjs",
			"prettier.config.mjs",
			"prettier.config.ts",
		},
	},
	{ ft = { "html" }, mason = "html-lsp", lsp = "html" },
	{ ft = { "css", "scss", "less" }, mason = "css-lsp", lsp = "cssls" },
	{ ft = { "json", "jsonc" }, mason = "json-lsp", lsp = "jsonls" },
	{ ft = { "svelte" }, mason = "svelte-language-server", lsp = "svelte" },

	-- everything else
	{ ft = { "lua" }, mason = "lua-language-server", lsp = "lua_ls" },
	{ ft = { "lua" }, mason = "stylua", bin = "stylua" },
	{ ft = { "rust" }, mason = "rust-analyzer", lsp = "rust_analyzer" },
	{ ft = { "go", "gomod", "gowork", "gotmpl" }, mason = "gopls", lsp = "gopls", needs = "go" },
	{ ft = { "c", "cpp", "objc", "objcpp" }, mason = "clangd", lsp = "clangd" },
	{ ft = { "sh", "bash", "zsh" }, mason = "bash-language-server", lsp = "bashls" },
	{ ft = { "toml" }, mason = "taplo", lsp = "taplo" },
	{ ft = { "yaml" }, mason = "yaml-language-server", lsp = "yamlls" },
	{ ft = { "tex", "plaintex", "bib" }, mason = "texlab", lsp = "texlab" },
}

local function notify(msg, level)
	vim.schedule(function()
		vim.notify(msg, level or vim.log.levels.INFO, { title = "ondemand" })
	end)
end

local waiting = {} ---@type table<string, fun()[]>

--- Install a Mason package if it is missing, then call `done`.
---@param pkg string
---@param done? fun()
function M.mason(pkg, done)
	done = done or function() end
	local registry = require("mason-registry")
	if waiting[pkg] then
		table.insert(waiting[pkg], done)
		return
	end
	if registry.is_installed(pkg) then
		return done()
	end
	waiting[pkg] = { done }
	-- the registry itself is downloaded on first use too
	registry.refresh(function()
		if not registry.has_package(pkg) then
			waiting[pkg] = nil
			return notify("no Mason package named " .. pkg, vim.log.levels.WARN)
		end
		notify("installing " .. pkg)
		registry.get_package(pkg):install({}, function(ok, err)
			local callbacks = waiting[pkg]
			waiting[pkg] = nil
			if not ok then
				return notify(pkg .. " failed: " .. tostring(err), vim.log.levels.ERROR)
			end
			notify(pkg .. " installed")
			vim.schedule(function()
				for _, callback in ipairs(callbacks) do
					callback()
				end
			end)
		end)
	end)
end

local function local_bin(buf, bin)
	local root = vim.fs.root(buf, "node_modules")
	local path = root and vim.fs.joinpath(root, "node_modules", ".bin", bin)
	return path and vim.fn.executable(path) == 1
end

local function mason_bin(bin)
	local path = vim.fn.exepath(bin)
	return path ~= "" and path:find(vim.fn.stdpath("data") .. "/mason", 1, true) == 1
end

---@param tool ondemand.Tool
---@param buf integer
local function ensure(tool, buf)
	if tool.needs and vim.fn.executable(tool.needs) == 0 then
		return
	end
	if tool.root and not vim.fs.root(buf, tool.root) then
		return
	end
	local enable = function()
		if tool.lsp then
			vim.lsp.enable(tool.lsp)
		end
	end
	-- the project's own copy, or one installed outside Mason, wins
	if tool.bin and (local_bin(buf, tool.bin) or (vim.fn.executable(tool.bin) == 1 and not mason_bin(tool.bin))) then
		return enable()
	end
	M.mason(tool.mason, enable)
end

-- treesitter -------------------------------------------------------------------------------

local available ---@type table<string, true>?

local function start_treesitter(lang)
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) and vim.treesitter.language.get_lang(vim.bo[buf].filetype) == lang then
			local ok, err = pcall(vim.treesitter.start, buf, lang)
			if ok then
				vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			elseif vim.env.ONDEMAND_DEBUG then
				notify("treesitter " .. lang .. ": " .. tostring(err), vim.log.levels.WARN)
			end
		end
	end
end

--- Parsers are built locally with the tree-sitter CLI, itself installed on first need.
---@param lang string
function M.parser(lang)
	local ok, ts = pcall(require, "nvim-treesitter")
	if not ok then
		return
	end
	if not available then
		available = {}
		for _, name in ipairs(ts.get_available()) do
			available[name] = true
		end
	end
	if not available[lang] then
		-- not one nvim-treesitter knows; use whatever parser Neovim has
		return start_treesitter(lang)
	end
	if vim.list_contains(ts.get_installed("parsers"), lang) then
		return start_treesitter(lang)
	end
	local install = function()
		ts.install(lang):await(function(err)
			vim.schedule(function()
				if err then
					return notify(lang .. " parser failed: " .. tostring(err), vim.log.levels.ERROR)
				end
				-- lazy.nvim leaves the parser folder off the runtimepath when it did not exist at startup
				vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/site")
				start_treesitter(lang)
			end)
		end)
	end
	if vim.fn.executable("tree-sitter") == 1 then
		install()
	else
		M.mason("tree-sitter-cli", install)
	end
end

-- wiring -----------------------------------------------------------------------------------

---@param buf integer
function M.attach(buf)
	local bt = vim.bo[buf].buftype
	if bt ~= "" and bt ~= "help" then
		return
	end
	local ft = vim.bo[buf].filetype
	if ft == "" then
		return
	end
	for _, tool in ipairs(M.tools) do
		if vim.list_contains(tool.ft, ft) then
			ensure(tool, buf)
		end
	end
	local lang = vim.treesitter.language.get_lang(ft)
	if lang then
		M.parser(lang)
	end
end

function M.setup()
	local group = vim.api.nvim_create_augroup("ondemand", { clear = true })
	vim.api.nvim_create_autocmd("FileType", {
		group = group,
		callback = function(ev)
			M.attach(ev.buf)
		end,
	})
	-- buffers opened before this ran (e.g. `nvim file.ts`)
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			M.attach(buf)
		end
	end
end

return M
