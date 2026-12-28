local active = vim.env.IS_REMOTE and "monokai-pro-ristretto" or "gruvbox" -- "catppuccin" | "gruvbox" | "github_dark_default" | "monokai-pro-ristretto"

vim.pack.add({
  { src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
  "https://github.com/ellisonleao/gruvbox.nvim",
  "https://github.com/projekt0n/github-nvim-theme",
  "https://github.com/loctvl842/monokai-pro.nvim",
}, { confirm = false })

require("catppuccin").setup({ flavour = "macchiato" }) -- latte | frappe | macchiato | mocha
require("gruvbox").setup({ contrast = "hard" })

vim.cmd.colorscheme(active)
