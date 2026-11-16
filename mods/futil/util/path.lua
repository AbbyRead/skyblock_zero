function futil.path_concat(...)
    return table.concat({ ... }, "/")
end

function futil.path_split(path)
    return string.split(path, "/", true)
end
