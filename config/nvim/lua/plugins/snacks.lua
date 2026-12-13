vim.pack.add({ "https://github.com/folke/snacks.nvim" }, { confirm = false })

local exclude = require("config.exclude")

local function source()
	return { hidden = true, ignored = false, exclude = exclude }
end

-- Run pdflatex via lualatex (bin/pdflatex shim) and load luatexja for Japanese in math.
vim.env.PATH = vim.fn.stdpath("config") .. "/bin:" .. vim.env.PATH

-- lazygit writes its theme into the cache dir, which nvim does not create by itself
vim.fn.mkdir(vim.fn.stdpath("cache"), "p")

require("snacks").setup({
	image = {
		enabled = true,
		doc = {
			max_width = 40,
			max_height = 20,
		},
		math = {
			enabled = true,
			latex = {
				packages = { "amsmath", "amssymb", "amsfonts", "amscd", "mathtools", "luatexja" },
			},
		},
		convert = {
			magick = {
				-- Default has "-trim", which crops PDF pages down to the text area.
				pdf = { "-density", 192, "{src}[{page}]", "-background", "white", "-alpha", "remove" },
			},
		},
	},
	picker = {
		sources = {
			explorer = source(),
			files = source(),
			grep = source(),
		},
	},
})

vim.api.nvim_create_user_command("ReloadSnacksPreview", function()
	Snacks.image.doc.hover_close()
	Snacks.image.placement.clean()
	Snacks.image.image.clear()
	vim.fn.delete(Snacks.image.config.cache, "rf")

	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.bo[buf].filetype == "image" then
			Snacks.image.buf.attach(buf)
		elseif vim.b[buf].snacks_image_attached then
			local group = "snacks.image.inline." .. buf
			if vim.fn.exists("#" .. group) == 1 then
				vim.api.nvim_exec_autocmds("BufWinEnter", { group = group, buffer = buf })
			end
		end
	end
end, {})
