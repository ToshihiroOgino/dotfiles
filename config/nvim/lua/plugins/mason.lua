vim.pack.add({
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim",
}, { confirm = false })

require("mason").setup()

require("mason-tool-installer").setup({
	ensure_installed = {
		-- go
		"gopls",
		-- c, cpp
		"clangd",
		-- lua
		"lua-language-server",
		"stylua",
		-- shell
		"bash-language-server",
		"shfmt",
		"shellcheck",
		-- toml
		"taplo",
		-- json, js, ts
		"typescript-language-server",
		"json-lsp",
		"biome",
		-- yaml
		"yaml-language-server",
		-- markdown, yaml
		"prettier",
		-- typst
		"tinymist",
		-- spell
		"typos-lsp",
	},
	start_delay = 3000,
})
