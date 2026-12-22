-- Language servers, completion and formatting. Servers are installed on first use: see
-- lua/ondemand.lua for which filetype pulls in what.

-- Project config always applies. A repo that does not follow its own formatter can opt out of
-- format on save and prettier diagnostics: git config nvim.relaxed true
local function relaxed(root)
	if not root then
		return false
	end
	local out = vim.system({ "git", "-C", root, "config", "--type=bool", "nvim.relaxed" }, { text = true }):wait()
	return vim.trim(out.stdout or "") == "true"
end

return {
	{ -- server definitions only (lsp/*.lua); nothing is set up through it
		"neovim/nvim-lspconfig",
		lazy = false,
		dependencies = {
			{ "mason-org/mason.nvim", opts = {} },
			"saghen/blink.cmp",
		},
		config = function()
			vim.lsp.config("*", {
				capabilities = require("blink.cmp").get_lsp_capabilities(),
			})

			vim.lsp.config("lua_ls", {
				settings = {
					Lua = { completion = { callSnippet = "Replace" } },
				},
			})

			vim.lsp.config("rust_analyzer", {
				settings = {
					["rust-analyzer"] = {
						cargo = {
							buildScripts = { enable = true },
							features = "all",
						},
						procMacro = { enable = true },
						check = { command = "check", allTargets = false },
						cachePriming = { enable = true, numThreads = 8 },
						files = { watcherExclude = { "**/target/**", "**/.git/**" } },
					},
				},
			})

			vim.lsp.config("vtsls", {
				settings = {
					vtsls = { autoUseWorkspaceTsdk = true },
					typescript = {
						-- one full server: the quick syntax-only one answers `gd` with the import line
						-- while a project is still loading
						tsserver = { useSyntaxServer = "never" },
						updateImportsOnFileMove = { enabled = "always" },
						inlayHints = {
							parameterNames = { enabled = "literals" },
							variableTypes = { enabled = false },
							functionLikeReturnTypes = { enabled = true },
						},
					},
				},
			})

			vim.lsp.config("eslint", {
				on_init = function(client)
					if relaxed(client.root_dir) then
						client.settings = vim.tbl_deep_extend("force", client.settings, {
							rulesCustomizations = { { rule = "prettier/prettier", severity = "off" } },
						})
					end
				end,
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
				callback = function(event)
					local map = function(keys, func, desc)
						vim.keymap.set("n", keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
					end
					local picker = function(name)
						return function()
							Snacks.picker[name]()
						end
					end

					map("gd", picker("lsp_definitions"), "[G]oto [D]efinition")
					map("gr", picker("lsp_references"), "[G]oto [R]eferences")
					map("gI", picker("lsp_implementations"), "[G]oto [I]mplementation")
					map("<leader>D", picker("lsp_type_definitions"), "Type [D]efinition")
					map("<leader>ds", picker("lsp_symbols"), "[D]ocument [S]ymbols")
					map("<leader>ws", picker("lsp_workspace_symbols"), "[W]orkspace [S]ymbols")
					map("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
					map("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
					map("K", vim.lsp.buf.hover, "Hover Documentation")
					map("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
					map("<leader>K", function()
						vim.cmd("Man " .. vim.fn.expand("<cword>"))
					end, "Man page for word under cursor")

					-- highlight references of the word under the cursor
					local client = vim.lsp.get_client_by_id(event.data.client_id)
					if client and client:supports_method("textDocument/documentHighlight", event.buf) then
						local group = vim.api.nvim_create_augroup("lsp-highlight", { clear = false })
						vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
							buffer = event.buf,
							group = group,
							callback = vim.lsp.buf.document_highlight,
						})
						vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
							buffer = event.buf,
							group = group,
							callback = vim.lsp.buf.clear_references,
						})
						vim.api.nvim_create_autocmd("LspDetach", {
							group = vim.api.nvim_create_augroup("lsp-detach", { clear = true }),
							callback = function(event2)
								vim.lsp.buf.clear_references()
								vim.api.nvim_clear_autocmds({ group = "lsp-highlight", buffer = event2.buf })
							end,
						})
					end

					if client and client:supports_method("textDocument/inlayHint", event.buf) then
						map("<leader>th", function()
							vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }))
						end, "[T]oggle Inlay [H]ints")
					end
				end,
			})

			require("ondemand").setup()
		end,
	},

	{ -- Neovim's own Lua API for lua_ls, only in Lua files
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				{ path = "snacks.nvim", words = { "Snacks" } },
			},
		},
	},

	{
		"saghen/blink.cmp",
		dependencies = { "rafamadriz/friendly-snippets" },
		version = "1.*",
		---@module 'blink.cmp'
		---@type blink.cmp.Config
		opts = {
			keymap = {
				preset = "default",
				-- free for harpoon (C-e, C-k) and page navigation (C-f, C-b)
				["<C-e>"] = {},
				["<C-k>"] = {},
				["<C-f>"] = {},
				["<C-b>"] = {},
			},
			appearance = { nerd_font_variant = "mono" },
			completion = { documentation = { auto_show = false } },
			signature = { enabled = true },
			sources = {
				default = { "lazydev", "lsp", "path", "snippets", "buffer" },
				providers = {
					lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
				},
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},

	{ -- Autoformat
		"stevearc/conform.nvim",
		event = "BufWritePre",
		cmd = "ConformInfo",
		keys = {
			{
				"<leader>f",
				function()
					require("conform").format({ async = true, lsp_format = "fallback" })
				end,
				mode = "",
				desc = "[F]ormat buffer",
			},
		},
		opts = {
			notify_on_error = false,
			format_on_save = function(bufnr)
				local disable_filetypes = { c = true, cpp = true }
				if disable_filetypes[vim.bo[bufnr].filetype] or relaxed(vim.fs.root(bufnr, ".git")) then
					return nil
				end
				return { timeout_ms = 500, lsp_format = "fallback" }
			end,
			-- biome or prettier, whichever the project is set up for; otherwise the server formats
			formatters = {
				biome = { require_cwd = true },
				prettier = { require_cwd = true },
			},
			formatters_by_ft = (function()
				local web = { "biome", "prettier", stop_after_first = true }
				return {
					lua = { "stylua" },
					rust = { "rustfmt" },
					javascript = web,
					typescript = web,
					javascriptreact = web,
					typescriptreact = web,
					json = web,
					jsonc = web,
					css = web,
					html = { "prettier" },
					svelte = { "prettier" },
					markdown = { "prettier" },
					yaml = { "prettier" },
				}
			end)(),
		},
	},
}
