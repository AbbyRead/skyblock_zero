-- Extracts Lua code blocks from flow's markdown docs.

local M = {}

local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    return text
end

-- Return doc file names in mkdocs nav order, then any others alphabetically.
local function list_docs(flow_path, docs_dir)
    local present = {}
    for _, name in ipairs(core.get_dir_list(docs_dir, false)) do
        if name:match("%.md$") then
            present[name] = true
        end
    end

    local ordered = {}
    local function add(name)
        if present[name] then
            present[name] = nil
            ordered[#ordered + 1] = name
        end
    end

    local nav = read_file(flow_path .. "/mkdocs.yml") or ""
    for name in nav:gmatch("([%w_%-]+%.md)") do
        add(name)
    end

    local rest = {}
    for name in pairs(present) do
        rest[#rest + 1] = name
    end
    table.sort(rest)
    for _, name in ipairs(rest) do
        add(name)
    end
    return ordered
end

local function heading_parts(headings)
    local parts = {}
    for level = 2, 6 do
        if headings[level] then
            parts[#parts + 1] = headings[level]
        end
    end
    if #parts == 0 then
        parts[1] = headings[1] or ""
    end
    return parts
end

local function slugify(text)
    return (text:lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", ""))
end

local function extract_blocks(text, file)
    local blocks, headings = {}, {}
    local block, indent
    local lineno = 0

    for line in (text .. "\n"):gmatch("(.-)\r?\n") do
        lineno = lineno + 1
        if block then
            if line:match("^%s*```%s*$") then
                if block.lang == "lua" then
                    block.code = table.concat(block.lines, "\n")
                    block.lines = nil
                    blocks[#blocks + 1] = block
                end
                block = nil
            else
                if line:sub(1, #indent) == indent then
                    line = line:sub(#indent + 1)
                end
                block.lines[#block.lines + 1] = line
            end
        else
            local fence_indent, lang = line:match("^(%s*)```%s*([%w_%-]*)")
            local hashes, title = line:match("^(#+)%s+(.-)%s*$")
            if fence_indent then
                indent = fence_indent
                local parts = heading_parts(headings)
                block = {
                    file = file, line = lineno + 1, lang = lang, lines = {},
                    path = table.concat(parts, " > "), parts = parts,
                }
            elseif hashes and #hashes <= 6 then
                headings[#hashes] = title:gsub("`", "")
                for level = #hashes + 1, 6 do
                    headings[level] = nil
                end
            end
        end
    end
    return blocks
end

-- Build a stable label from the file and headings, numbering repeats.
local function assign_ids(blocks)
    local seen = {}
    for _, block in ipairs(blocks) do
        local segments = {slugify(block.file:gsub("%.md$", ""))}
        for _, part in ipairs(block.parts) do
            segments[#segments + 1] = slugify(part)
        end
        local id = table.concat(segments, "/")
        seen[id] = (seen[id] or 0) + 1
        block.id = seen[id] > 1 and (id .. "-" .. seen[id]) or id
    end
end

-- Return every Lua code block of every doc, in reading order.
function M.load(flow_path, docs_dir)
    local blocks = {}
    for _, file in ipairs(list_docs(flow_path, docs_dir)) do
        local text = read_file(docs_dir .. "/" .. file)
        if text then
            for _, block in ipairs(extract_blocks(text, file)) do
                blocks[#blocks + 1] = block
            end
        end
    end
    assign_ids(blocks)
    return blocks
end

return M
