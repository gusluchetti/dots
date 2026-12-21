return {
	{
		"ellisonleao/gruvbox.nvim",
		priority = 1000,
		lazy = false,
		opts = { transparent_mode = true },
		config = function(_, opts)
			require("gruvbox").setup(opts)
			vim.cmd.colorscheme("gruvbox")
		end,
	},

	{
		"brenoprata10/nvim-highlight-colors",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			render = "virtual",
			virtual_symbol = "■",
			enable_named_colors = true,
			enable_tailwind = true,
		},
	},

	{
		"nvim-neo-tree/neo-tree.nvim",
		version = "*",
		dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim" },
		cmd = "Neotree",
		keys = {
			{ "\\", "<cmd>Neotree reveal<cr>", desc = "NeoTree reveal" },
		},
		opts = {
			filesystem = {
				window = {
					mappings = {
						["\\"] = "close_window",
					},
				},
			},
			default_component_configs = {
				icon = {
					default = "*",
					highlight = "NeoTreeFileIcon",
				},
			},
		},
	},

	{ -- pending keybinds
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			icons = { mappings = vim.g.have_nerd_font },
			spec = {
				{ "<leader>a", group = "[A]I (Claude)", mode = { "n", "v" } },
				{ "<leader>c", group = "[C]ode" },
				{ "<leader>d", group = "[D]ebug / [D]ocument" },
				{ "<leader>g", group = "[G]it" },
				{ "<leader>h", group = "Git [H]unk / [H]arpoon", mode = { "n", "v" } },
				{ "<leader>r", group = "[R]ename" },
				{ "<leader>s", group = "[S]earch" },
				{ "<leader>w", group = "[W]orkspace" },
			},
		},
	},

	{ -- LSP progress
		"j-hui/fidget.nvim",
		event = "LspAttach",
		opts = {},
	},

	{ -- Highlight todo, notes, etc in comments
		"folke/todo-comments.nvim",
		event = { "BufReadPost", "BufNewFile" },
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = { signs = false },
	},

	{ -- statusline, textobjects, surround
		"nvim-mini/mini.nvim",
		config = function()
			-- va) / yinq / ci'
			require("mini.ai").setup({ n_lines = 500 })
			-- saiw) / sd' / sr)'
			require("mini.surround").setup()

			local statusline = require("mini.statusline")
			statusline.setup({ use_icons = vim.g.have_nerd_font })
			---@diagnostic disable-next-line: duplicate-set-field
			statusline.section_location = function()
				return "%2l:%-2v"
			end
		end,
	},
}
