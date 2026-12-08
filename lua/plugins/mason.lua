return {
	{
		"mason-org/mason.nvim",
		opts = {
			registries = {
				"github:mason-org/mason-registry",
				"github:Crashdummyy/mason-registry",
			},
		},
	},

	-- Installs the formatters used by conform.lua. rustfmt is deliberately
	-- absent: Mason's build is stale (see conform.lua), so use rustup.
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "mason-org/mason.nvim" },
		opts = {
			ensure_installed = { "stylua", "black", "biome", "clang-format", "bibtex-tidy", "prettier" },
		},
	},
}
