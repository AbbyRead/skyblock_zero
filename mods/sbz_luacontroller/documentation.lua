local doc_path = core.get_modpath("sbz_luacontroller") .. "/documentation/"
local function get_files(path)
    local list = core.get_dir_list(path, false)
    table.sort(list)

    return list
end

local files = {
    tutorial = get_files(doc_path .. "tutorial"),
    reference = get_files(doc_path .. "reference"),
    devices = get_files(doc_path .. "devices"),
}

local docs = {}

for dir, file_array in pairs(files) do
    docs[dir] = {}
    for i, filename in ipairs(file_array) do
        local file = assert(io.open(doc_path .. dir .. "/" .. filename))
        local contents = file:read("*a")
        file:close()
        local parsed = sbz_luacs.parse_docs(contents)
        docs[dir][i] = { contents = core.formspec_escape(parsed), title = string.sub(contents:split("\n")[1], 3) }
    end
end

sbz_luacs.docs = docs
