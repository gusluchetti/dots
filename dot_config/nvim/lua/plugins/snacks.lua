-- snacks.nvim: picker (was telescope), lazygit (was toggleterm), terminal for Claude
local function pick(name, opts)
	return function()
		Snacks.picker[name](opts)
	end
end

return {
	{
		"folke/snacks.nvim",
		priority = 900,
		lazy = false,
		---@type snacks.Config
		opts = {
			bigfile = { enabled = true },
			input = { enabled = true },
			lazygit = { enabled = true },
			terminal = { enabled = true },
			picker = {
				enabled = true,
				ui_select = true,
				sources = {
					files = { hidden = true },
					grep = { hidden = true },
					-- a big project can take a while to load: keep waiting and jump, don't open a list
					lsp_definitions = { show_delay = 60000 },
					lsp_type_definitions = { show_delay = 60000 },
				},
			},
		},
		keys = {
			{ "<leader>sh", pick("help"), desc = "[S]earch [H]elp" },
			{ "<leader>sk", pick("keymaps"), desc = "[S]earch [K]eymaps" },
			{ "<leader>sf", pick("files"), desc = "[S]earch [F]iles" },
			{ "<leader>ss", pick("pickers"), desc = "[S]earch [S]elect picker" },
			{ "<leader>sw", pick("grep_word"), desc = "[S]earch current [W]ord", mode = { "n", "x" } },
			{ "<leader>sg", pick("grep"), desc = "[S]earch by [G]rep" },
			{ "<leader>sd", pick("diagnostics"), desc = "[S]earch [D]iagnostics" },
			{ "<leader>sr", pick("resume"), desc = "[S]earch [R]esume" },
			{ "<leader>s.", pick("recent"), desc = "[S]earch recent files" },
			{ "<leader>st", pick("todo_comments"), desc = "[S]earch [T]odos" },
			{ "<leader>s/", pick("grep_buffers"), desc = "[S]earch [/] in open files" },
			{ "<leader>sn", pick("files", { cwd = vim.fn.stdpath("config") }), desc = "[S]earch [N]eovim files" },
			{ "<leader><leader>", pick("buffers"), desc = "[ ] Find existing buffers" },
			{ "<leader>/", pick("lines"), desc = "[/] Search in current buffer" },
			{
				"<leader>gg",
				function()
					Snacks.lazygit()
				end,
				desc = "Lazygit",
			},
			{ "<leader>gl", pick("git_log_file"), desc = "[G]it [L]og (file)" },
		},
	},
}
