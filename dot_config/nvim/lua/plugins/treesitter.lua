-- Parsers are installed per filetype on first open (lua/ondemand.lua), not listed here.
return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
	},
}
