-- Parsers are installed per filetype on first open (lua/ondemand.lua), not listed here.
return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
	},

	{ -- pins the enclosing class/function at the top of the window
		"nvim-treesitter/nvim-treesitter-context",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			max_lines = 3,
			multiline_threshold = 1,
			trim_scope = "inner", -- when nested too deep, keep the function, drop the ifs
		},
		config = function(_, opts)
			require("treesitter-context").setup(opts)
			-- the theme is transparent, so floats have no background of their own
			vim.api.nvim_set_hl(0, "TreesitterContext", { link = "CursorLine" })
			vim.api.nvim_set_hl(0, "TreesitterContextLineNumber", { link = "CursorLine" })
		end,
	},
}
