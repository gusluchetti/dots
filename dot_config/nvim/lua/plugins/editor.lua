-- Commenting (gc / gcc) is built into Neovim, so no plugin for it.
return {
	"tpope/vim-sleuth", -- detect tabstop and shiftwidth

	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {},
	},

	{
		"windwp/nvim-ts-autotag",
		ft = { "html", "javascriptreact", "typescriptreact", "svelte", "vue", "astro", "xml", "markdown" },
		opts = {},
	},

	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			signs = {
				add = { text = "+" },
				change = { text = "~" },
				delete = { text = "_" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
			},
			on_attach = function(buf)
				local gs = require("gitsigns")
				local map = function(mode, keys, func, desc)
					vim.keymap.set(mode, keys, func, { buffer = buf, desc = desc })
				end
				map("n", "]h", function()
					gs.nav_hunk("next")
				end, "Next hunk")
				map("n", "[h", function()
					gs.nav_hunk("prev")
				end, "Previous hunk")
				map("n", "<leader>hs", gs.stage_hunk, "[H]unk [S]tage")
				map("n", "<leader>hr", gs.reset_hunk, "[H]unk [R]eset")
				map("v", "<leader>hs", function()
					gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
				end, "[H]unk [S]tage")
				map("v", "<leader>hr", function()
					gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
				end, "[H]unk [R]eset")
				map("n", "<leader>hp", gs.preview_hunk_inline, "[H]unk [P]review")
				map("n", "<leader>hb", function()
					gs.blame_line({ full = true })
				end, "[H]unk [B]lame line")
			end,
		},
	},

	{
		"ThePrimeagen/harpoon",
		branch = "harpoon2",
		dependencies = { "nvim-lua/plenary.nvim" },
		keys = {
			{
				"<leader>ha",
				function()
					require("harpoon"):list():add()
				end,
				desc = "[H]arpoon [A]dd",
			},
			{
				"<C-e>",
				function()
					local harpoon = require("harpoon")
					harpoon.ui:toggle_quick_menu(harpoon:list())
				end,
				desc = "Harpoon menu",
			},
			{
				"<C-h>",
				function()
					require("harpoon"):list():select(1)
				end,
				desc = "Harpoon 1",
			},
			{
				"<C-j>",
				function()
					require("harpoon"):list():select(2)
				end,
				desc = "Harpoon 2",
			},
			{
				"<C-k>",
				function()
					require("harpoon"):list():select(3)
				end,
				desc = "Harpoon 3",
			},
			{
				"<C-l>",
				function()
					require("harpoon"):list():select(4)
				end,
				desc = "Harpoon 4",
			},
		},
		config = function()
			require("harpoon"):setup()
		end,
	},

	{
		"kawre/leetcode.nvim",
		cmd = "Leet",
		lazy = "leetcode.nvim" ~= vim.fn.argv(0, -1),
		dependencies = { "folke/snacks.nvim", "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim" },
		opts = { picker = { provider = "snacks-picker" } },
		config = function(_, opts)
			require("ondemand").parser("html") -- question descriptions
			require("leetcode").setup(opts)
		end,
	},
}
