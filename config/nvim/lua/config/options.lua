vim.g.mapleader = " "

local function is_ssh()
	if vim.env.TMUX and vim.fn.executable("tmux") == 1 then
		local result = vim.system({ "tmux", "show-environment", "SSH_CONNECTION" }, { text = true }):wait(1000)
		if result.code == 0 then
			return vim.startswith(result.stdout, "SSH_CONNECTION=")
		end
	end
	return vim.env.SSH_CONNECTION ~= nil
end

if is_ssh() then
	vim.env.IS_REMOTE = "1"
end

-- vim と共通の設定は config/vim/vimrc に置く
local vimrc = vim.fn.fnamemodify(vim.fn.resolve(vim.fn.stdpath("config")), ":h") .. "/vim/vimrc"
if vim.fn.filereadable(vimrc) == 1 then
	vim.cmd.source(vim.fn.fnameescape(vimrc))
end

vim.o.fileformat = "unix"
vim.o.undofile = true

function _G.visual_count()
	local mode = vim.fn.mode()
	if vim.g.actual_curwin ~= tostring(vim.api.nvim_get_current_win()) or not mode:match("^[vV\22]") then
		return ""
	end
	local region = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
	return ("%d lines, %d chars  "):format(#region, vim.fn.strchars(table.concat(region)))
end

function _G.relative_path()
	local name = vim.api.nvim_buf_get_name(0)
	if name == "" or vim.bo.buftype ~= "" then
		return "%f"
	end
	return (vim.fn.fnamemodify(name, ":~:."):gsub("%%", "%%%%"))
end

vim.o.showcmd = false
vim.o.statusline = vim.o.statusline:gsub("%%f", function()
	return "%{%v:lua.relative_path()%}"
end, 1)
vim.o.statusline = vim.o.statusline:gsub("%%=", function()
	return "%=%{v:lua.visual_count()}"
end, 1)

vim.opt.diffopt:remove("inline:char")
vim.opt.diffopt:append("inline:word")

-- Run :terminal and shell commands in pwsh on Windows.
if vim.fn.has("win32") == 1 then
	vim.o.shell = "pwsh"
	vim.o.shellcmdflag =
		"-NoLogo -NonInteractive -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();$PSStyle.OutputRendering='plaintext';Remove-Alias -Force -ErrorAction SilentlyContinue tee;"
	vim.o.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
	vim.o.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
	vim.o.shellquote = ""
	vim.o.shellxquote = ""
end

-- Tree-sitter でフォールドする。foldcolumn をクリックで開閉できる
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldcolumn = "1"
vim.o.foldlevelstart = 99

-- Share the clipboard with the outside through OSC 52 (works over Ghostty and tmux).
-- Paste reads from the register instead of querying the terminal, which would prompt.
vim.o.clipboard = "unnamedplus"
vim.g.clipboard = {
	name = "OSC 52",
	copy = {
		["+"] = require("vim.ui.clipboard.osc52").copy("+"),
		["*"] = require("vim.ui.clipboard.osc52").copy("*"),
	},
	paste = {
		["+"] = function()
			return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
		end,
		["*"] = function()
			return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
		end,
	},
}
