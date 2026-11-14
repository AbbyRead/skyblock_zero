# TODO

- `check_minetest_version`: figure out how to allow various "projects" (e.g. Minetest, Multicraft) properly. Depending on multiple projects may be wanted, which complicates this. The `other` parameter is reserved for it and is currently unused.
- `get_settings.lua`: only the setting types `int`, `string`, `bool`, `float`, `enum`, `path`, `filepath`, `key`, `flags` and `v3f` are implemented. Other types raise an error.
