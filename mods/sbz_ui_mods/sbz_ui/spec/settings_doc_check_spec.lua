-- tools/settings_doc_check.py: compares the sbz_ui_* settings the code reads with docs/SETTINGS.md.
-- Runs the real script against throwaway mod trees.

describe("settings_doc_check tool", function()
    local tool = sbz_env.root .. "/tools/settings_doc_check.py"
    local dir

    local function sh(cmd)
        assert(os.execute(cmd))
    end

    ---Write `text` to `rel` inside the fake mod, creating parent directories.
    local function write(rel, text)
        local path = dir .. "/" .. rel
        sh(("mkdir -p '%s'"):format(path:match("^(.*)/[^/]*$")))
        local f = assert(io.open(path, "w"))
        f:write(text)
        f:close()
    end

    ---Doc rows for `keys`, with the usual extra columns.
    local function doc(keys)
        local lines = { "# Settings", "", "| Setting | Default | Meaning |", "|---|---|---|" }
        for _, key in ipairs(keys) do
            lines[#lines + 1] = ("| `%s` | `true` | text |"):format(key)
        end
        return table.concat(lines, "\n") .. "\n"
    end

    ---@return string output, integer status
    local function run()
        local p = assert(io.popen(("python3 '%s' '%s' 2>&1; echo status=$?"):format(tool, dir)))
        local out = p:read("*a")
        p:close()
        local status = tonumber(out:match("status=(%d+)%s*$"))
        return (out:gsub("status=%d+%s*$", "")), status
    end

    local function lines(out)
        local t = {}
        for line in out:gmatch("[^\n]+") do
            t[#t + 1] = line
        end
        return t
    end

    before_each(function()
        local base = os.tmpname()
        os.remove(base)
        dir = base .. "_mod"
        sh(("mkdir -p '%s/src' '%s/docs'"):format(dir, dir))
        write("docs/SETTINGS.md", doc {})
    end)

    after_each(function()
        sh(("rm -rf '%s'"):format(dir))
    end)

    describe("agreement", function()
        it("exits 0 and prints the counts when code and docs list the same keys", function()
            write("src/a.lua", 'local x = core.settings:get_bool("sbz_ui_one", true)\n')
            write("src/b.lua", 'local y = core.settings:get("sbz_ui_two")\n')
            write("docs/SETTINGS.md", doc { "sbz_ui_one", "sbz_ui_two" })

            local out, status = run()

            assert.equal(0, status)
            assert.same({ "2 keys read, 2 documented" }, lines(out))
        end)

        it("handles a mod without any settings", function()
            local out, status = run()

            assert.equal(0, status)
            assert.same({ "0 keys read, 0 documented" }, lines(out))
        end)

        it("does not compare defaults or any other column", function()
            write("src/a.lua", 'core.settings:get_bool("sbz_ui_one", false)\n')
            write("docs/SETTINGS.md", "| `sbz_ui_one` | `true` | something else entirely |\n")

            local _, status = run()

            assert.equal(0, status)
        end)
    end)

    describe("mismatches", function()
        it("reports a key that is read but not documented, with its file", function()
            write("src/misc/a.lua", 'core.settings:get_bool("sbz_ui_new", true)\n')

            local out, status = run()

            assert.equal(1, status)
            assert.same({
                "read, not documented: sbz_ui_new (misc/a.lua)",
                "1 keys read, 0 documented",
            }, lines(out))
        end)

        it("reports a key that is documented but never read", function()
            write("docs/SETTINGS.md", doc { "sbz_ui_stale" })

            local out, status = run()

            assert.equal(1, status)
            assert.same({
                "documented, never read: sbz_ui_stale",
                "0 keys read, 1 documented",
            }, lines(out))
        end)

        it("lists undocumented keys first, each group sorted by key", function()
            write("src/a.lua", 'core.settings:get("sbz_ui_zeta")\ncore.settings:get("sbz_ui_alpha")\n')
            write("docs/SETTINGS.md", doc { "sbz_ui_yankee", "sbz_ui_bravo" })

            local out = run()

            assert.same({
                "read, not documented: sbz_ui_alpha (a.lua)",
                "read, not documented: sbz_ui_zeta (a.lua)",
                "documented, never read: sbz_ui_bravo",
                "documented, never read: sbz_ui_yankee",
                "2 keys read, 2 documented",
            }, lines(out))
        end)

        it("names every file that reads the key, sorted, once each", function()
            write("src/z.lua", 'core.settings:get("sbz_ui_k")\ncore.settings:get("sbz_ui_k")\n')
            write("src/sub/deep/a.lua", 'core.settings:get("sbz_ui_k")\n')
            write("src/b.lua", 'core.settings:get("sbz_ui_k")\n')

            local out = run()

            assert.same({
                "read, not documented: sbz_ui_k (b.lua, sub/deep/a.lua, z.lua)",
                "1 keys read, 0 documented",
            }, lines(out))
        end)

        it("reports both kinds at once with exit status 1", function()
            write("src/a.lua", 'core.settings:get("sbz_ui_new")\n')
            write("docs/SETTINGS.md", doc { "sbz_ui_old" })

            local out, status = run()

            assert.equal(1, status)
            assert.equal(3, #lines(out))
        end)
    end)

    describe("what counts as a read", function()
        local function read_keys(source)
            write("src/a.lua", source)
            local out = run()
            local keys = {}
            for key in out:gmatch("read, not documented: (%S+)") do
                keys[#keys + 1] = key
            end
            return keys
        end

        it("accepts every typed getter and whitespace after the parenthesis", function()
            assert.same({ "sbz_ui_a", "sbz_ui_b", "sbz_ui_c", "sbz_ui_d" }, read_keys(
                'core.settings:get("sbz_ui_a")\n'
                    .. 'core.settings:get_bool("sbz_ui_b", true)\n'
                    .. 'core.settings:get_pos( "sbz_ui_c")\n'
                    .. 'core.settings:getbool(\n    "sbz_ui_d")\n'
            ))
        end)

        it("ignores keys that do not start with sbz_ui_", function()
            assert.same({}, read_keys('core.settings:get("other_key")\ncore.settings:get_bool("sbz_uix")\n'))
        end)

        it("ignores calls on something other than core.settings", function()
            assert.same({}, read_keys('minetest.settings:get("sbz_ui_a")\nsettings:get("sbz_ui_b")\n'))
        end)

        it("ignores a key held in a variable or built from pieces", function()
            assert.same({}, read_keys('local k = "sbz_ui_a"\ncore.settings:get(k)\ncore.settings:get("sbz_ui_" .. n)\n'))
        end)

        it("ignores a string that only starts like a key", function()
            assert.same({}, read_keys('core.settings:get("sbz_ui_a.b")\ncore.settings:get("sbz_ui_a b")\n'))
        end)

        it("ignores commented-out reads", function()
            assert.same({ "sbz_ui_live" }, read_keys(
                '-- core.settings:get("sbz_ui_dead")\ncore.settings:get("sbz_ui_live") -- core.settings:get("sbz_ui_gone")\n'
            ))
        end)

        it("only scans .lua files under src", function()
            write("src/notes.txt", 'core.settings:get("sbz_ui_txt")\n')
            write("init.lua", 'core.settings:get("sbz_ui_root")\n')
            write("spec/x_spec.lua", 'core.settings:get("sbz_ui_spec")\n')

            local out, status = run()

            assert.equal(0, status)
            assert.same({ "0 keys read, 0 documented" }, lines(out))
        end)
    end)

    describe("what counts as documented", function()
        local function documented(text)
            write("docs/SETTINGS.md", text)
            local out = run()
            local keys = {}
            for key in out:gmatch("documented, never read: (%S+)") do
                keys[#keys + 1] = key
            end
            return keys
        end

        it("takes the first backticked key of each table row", function()
            assert.same({ "sbz_ui_a", "sbz_ui_b" }, documented("| `sbz_ui_a` | x |\n|   `sbz_ui_b` | y |\n"))
        end)

        it("ignores rows without a leading table pipe or backticks", function()
            assert.same({}, documented("`sbz_ui_a` in prose\n| sbz_ui_b | plain |\nsee | `sbz_ui_c` |\n"))
        end)

        it("ignores a backticked text that only starts like a key", function()
            assert.same({}, documented("| `sbz_ui_a.b` | x |\n| `sbz_ui_c d` | y |\n"))
        end)

        it("ignores keys of other prefixes and keys that appear in later columns", function()
            assert.same({}, documented("| `other_setting` | x |\n| Name | `sbz_ui_late` |\n"))
        end)
    end)
end)
