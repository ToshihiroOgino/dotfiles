local M = {}

local function markdown_heading(node, buf)
	local level
	for child in node:iter_children() do
		level = level or child:type():match("^atx_h(%d)_marker$") or child:type():match("^setext_h(%d)_underline$")
	end
	local content = node:field("heading_content")[1]
	local name = content and vim.trim(vim.treesitter.get_node_text(content, buf)):gsub("%s+#+$", "") or ""
	return tonumber(level), name
end

local function typst_heading(node, buf)
	local text = vim.treesitter.get_node_text(node, buf)
	for child in node:iter_children() do
		if child:type() == "label" or child:type() == "comment" then
			local _, _, heading_start = node:start()
			local _, _, child_start = child:start()
			text = text:sub(1, child_start - heading_start)
			break
		end
	end
	local marker, name = text:match("^(=+)(.*)$")
	return #marker, name
end

local languages = {
	markdown = { query = "[(atx_heading) (setext_heading)] @heading", parse = markdown_heading },
	typst = { query = "(heading) @heading", parse = typst_heading },
}

local function headings(buf, lang, parser)
	local query = vim.treesitter.query.parse(lang, languages[lang].query)
	local root = { text = "root", level = 0 }
	local ancestors = { root }
	local last_child = {}
	local items = {}

	for _, node in query:iter_captures(parser:parse()[1]:root(), buf) do
		local level, name = languages[lang].parse(node, buf)
		name = vim.trim((name:gsub("%s*\n%s*", " ")))
		while ancestors[#ancestors].level >= level do
			table.remove(ancestors)
		end
		local parent = ancestors[#ancestors]
		if last_child[parent] then
			last_child[parent].last = false
		end
		local row, col = node:start()
		local item = {
			text = name,
			name = name,
			level = level,
			buf = buf,
			pos = { row + 1, col },
			tree = true,
			parent = parent,
			last = true,
		}
		last_child[parent] = item
		ancestors[#ancestors + 1] = item
		items[#items + 1] = item
	end

	return items
end

function M.supports(filetype)
	return languages[filetype] ~= nil
end

function M.open()
	local buf = vim.api.nvim_get_current_buf()
	local lang = vim.bo[buf].filetype
	local parser = vim.treesitter.get_parser(buf, lang, { error = false })
	if not parser then
		vim.notify("No treesitter parser for " .. lang, vim.log.levels.WARN)
		return
	end
	Snacks.picker.pick({
		title = "Table of Contents",
		finder = function()
			return headings(buf, lang, parser)
		end,
		format = function(item, picker)
			local line = Snacks.picker.format.tree(item, picker)
			line[#line + 1] = { item.name, "@markup.heading." .. item.level .. "." .. lang }
			return line
		end,
	})
end

return M
