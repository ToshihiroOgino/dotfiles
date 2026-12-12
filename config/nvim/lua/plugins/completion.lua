vim.g.completion_enabled = true

local function toggle()
	vim.g.completion_enabled = not vim.g.completion_enabled
	vim.notify("completion: " .. (vim.g.completion_enabled and "on" or "off"))
end

local function setup_native()
	vim.o.autocomplete = true
	vim.o.autocompletedelay = 5
	vim.o.complete = "o,.,w,b"
	vim.o.completeopt = "menu,menuone,popup,fuzzy,noselect"

	vim.keymap.set("i", "<Tab>", function()
		return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>"
	end, { expr = true, desc = "Next completion or Tab" })
	vim.keymap.set("i", "<S-Tab>", function()
		return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
	end, { expr = true, desc = "Previous completion or S-Tab" })
	vim.keymap.set("i", "<CR>", function()
		if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1 then
			return "<C-y>"
		end
		return "<CR>"
	end, { expr = true, desc = "Accept selected completion or Enter" })
	vim.keymap.set("i", "<M-Space>", function()
		vim.lsp.completion.get()
	end, { desc = "Trigger completion" })
	vim.keymap.set("i", "<M-i>", function()
		toggle()
		vim.o.autocomplete = vim.g.completion_enabled
	end, { desc = "Toggle completion" })
end

local function path_base(context)
	local before = context.line:sub(1, context.cursor[2])
	if before:match("%.%.?/[^%s\"']*$") then
		return vim.fn.expand(("#%d:p:h"):format(context.bufnr))
	end
	local file = vim.api.nvim_buf_get_name(context.bufnr)
	local cwd = vim.fn.getcwd()
	return vim.fs.relpath(cwd, file) and vim.fs.root(cwd, ".git") or vim.fs.root(context.bufnr, ".git") or cwd
end

local function setup_blink()
	require("blink.cmp").setup({
		enabled = function()
			return vim.g.completion_enabled
		end,
		keymap = {
			preset = "default",
			["<C-space>"] = {},
			["<M-Space>"] = { "show", "fallback" },
			["<CR>"] = { "accept", "fallback" },
			["<Tab>"] = { "select_next", "fallback" },
			["<S-Tab>"] = { "select_prev", "fallback" },
			["<M-i>"] = {
				function(cmp)
					toggle()
					cmp.hide()
					return true
				end,
			},
		},
		completion = {
			list = { selection = { preselect = false, auto_insert = false } },
			documentation = { auto_show = true },
		},
		sources = {
			providers = {
				path = { opts = { ignore_root_slash = true, get_cwd = path_base } },
			},
		},
	})
	vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
end

local ok, err = pcall(vim.pack.add, {
	{ src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
}, { confirm = false })
if ok then
	ok, err = pcall(setup_blink)
end

if not ok then
	vim.notify("blink.cmp is not available, using the native completion:\n" .. tostring(err), vim.log.levels.WARN)
	setup_native()
end
