--[[
  Debugger. JS/TS goes through vscode-js-debug (Mason: js-debug-adapter), installed the first
  time a session starts. A project's .vscode/launch.json is picked up as well; its "node" and
  "chrome" types are mapped to js-debug's "pwa-" ones.
--]]
local js = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

local function local_bin(name)
	local root = vim.fs.root(0, "node_modules")
	local path = root and vim.fs.joinpath(root, "node_modules", ".bin", name)
	return path and vim.fn.executable(path) == 1 and path or nil
end

-- the script itself, not .bin/<name>: pnpm and Windows put shell wrappers there
local function local_script(path)
	local root = vim.fs.root(0, "node_modules")
	return root and vim.fs.joinpath(root, "node_modules", path) or path
end

local function setup_js(dap)
	local server = function(callback)
		require("ondemand").mason("js-debug-adapter", function()
			callback({
				type = "server",
				host = "localhost",
				port = "${port}",
				executable = { command = vim.fn.exepath("js-debug-adapter"), args = { "${port}" } },
			})
		end)
	end
	for _, type in ipairs({ "pwa-node", "pwa-chrome" }) do
		dap.adapters[type] = function(callback, config)
			server(callback)
		end
	end
	for vscode, pwa in pairs({ node = "pwa-node", chrome = "pwa-chrome" }) do
		dap.adapters[vscode] = function(callback, config)
			config.type = pwa
			dap.adapters[pwa](callback, config)
		end
	end

	local common = {
		cwd = "${workspaceFolder}",
		sourceMaps = true,
		skipFiles = { "<node_internals>/**", "**/node_modules/**" },
		resolveSourceMapLocations = { "${workspaceFolder}/**", "!**/node_modules/**" },
	}
	local with = function(config)
		return vim.tbl_extend("force", common, config)
	end

	local configs = {
		with({
			name = "Launch file",
			type = "pwa-node",
			request = "launch",
			program = "${file}",
		}),
		with({
			name = "Launch file (tsx)",
			type = "pwa-node",
			request = "launch",
			program = "${file}",
			runtimeExecutable = function()
				return local_bin("tsx") or "tsx"
			end,
		}),
		with({
			name = "Debug test file (vitest)",
			type = "pwa-node",
			request = "launch",
			program = function()
				return local_script("vitest/vitest.mjs")
			end,
			args = { "run", "${file}", "--no-file-parallelism" },
			autoAttachChildProcesses = true,
			console = "integratedTerminal",
		}),
		with({
			name = "Debug test file (jest)",
			type = "pwa-node",
			request = "launch",
			program = function()
				return local_script("jest/bin/jest.js")
			end,
			args = { "--runInBand", "${file}" },
			console = "integratedTerminal",
		}),
		with({
			name = "Attach to process",
			type = "pwa-node",
			request = "attach",
			processId = function()
				return require("dap.utils").pick_process({ filter = "node" })
			end,
		}),
		with({
			name = "Attach to :9229 (node --inspect)",
			type = "pwa-node",
			request = "attach",
			port = 9229,
		}),
		with({
			name = "Chrome",
			type = "pwa-chrome",
			request = "launch",
			url = function()
				return vim.fn.input("URL: ", "http://localhost:3000")
			end,
			webRoot = "${workspaceFolder}",
		}),
	}
	for _, ft in ipairs(js) do
		dap.configurations[ft] = configs
	end
end

local function dap_call(method, ...)
	local args = { ... }
	return function()
		require("dap")[method](unpack(args))
	end
end

return {
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			{
				"igorlfs/nvim-dap-view",
				version = "1.*",
				opts = {
					auto_toggle = true,
					virtual_text = { enabled = true },
				},
			},
		},
		keys = {
			{ "<F5>", dap_call("continue"), desc = "Debug: start / continue" },
			{ "<F10>", dap_call("step_over"), desc = "Debug: step over" },
			{ "<F11>", dap_call("step_into"), desc = "Debug: step into" },
			{ "<F12>", dap_call("step_out"), desc = "Debug: step out" },
			{ "<leader>dc", dap_call("continue"), desc = "[D]ebug: start / [C]ontinue" },
			{ "<leader>db", dap_call("toggle_breakpoint"), desc = "[D]ebug: [B]reakpoint" },
			{
				"<leader>dB",
				function()
					require("dap").set_breakpoint(vim.fn.input("Condition: "))
				end,
				desc = "[D]ebug: conditional [B]reakpoint",
			},
			{ "<leader>dl", dap_call("run_last"), desc = "[D]ebug: run [L]ast" },
			{ "<leader>dt", dap_call("terminate"), desc = "[D]ebug: [T]erminate" },
			{ "<leader>dv", "<cmd>DapViewToggle<cr>", desc = "[D]ebug: toggle [V]iew" },
			{ "<leader>dw", "<cmd>DapViewWatch<cr>", desc = "[D]ebug: [W]atch expression", mode = { "n", "v" } },
		},
		config = function()
			local dap = require("dap")
			vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
			vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
			vim.fn.sign_define("DapStopped", { text = "→", texthl = "DiagnosticOk", linehl = "Visual" })
			setup_js(dap)
		end,
	},
}
