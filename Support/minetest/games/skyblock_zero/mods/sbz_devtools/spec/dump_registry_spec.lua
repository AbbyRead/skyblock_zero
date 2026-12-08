-- Pure-function tests for dump_registry.lua; run `busted mods/sbz_devtools/spec` from the repo root.

local dir = debug.getinfo(1, "S").source:match("^@(.*)/spec/[^/]*$") or "mods/sbz_devtools"
local M = dofile(dir .. "/dump_registry.lua")

describe("dump_registry", function()
    it("strips color and translation escapes", function()
        local s = "\27(T@sbz)Hello\27E \27(c@#ff0000)red\27(c@#ffffff)"
        assert.equal("Hello red", M.strip_escapes(s))
        assert.equal("", M.strip_escapes(nil))
    end)

    describe("encode", function()
        it("sorts object keys and keeps array order", function()
            assert.equal('{"a":1,"b":[3,1,2]}', M.encode({ b = { 3, 1, 2 }, a = 1 }, 0))
        end)

        it("writes empty tables as {} or []", function()
            assert.equal('{"a":{},"b":[]}', M.encode({ a = {}, b = M.array() }, 0))
        end)

        it("escapes strings", function()
            assert.equal('"a\\"b\\n\\u0001\\\\"', M.encode('a"b\n\1\\'))
        end)

        it("encodes numbers and drops non-finite values", function()
            assert.equal("[1,0.5,-3,null]", M.encode({ 1, 0.5, -3, 0 / 0 }, 0))
        end)

        it("expands only the requested depth", function()
            local out = M.encode({ x = { y = { z = 1 } } }, 2)
            assert.equal('{\n  "x": {\n    "y": {"z":1}\n  }\n}', out)
        end)
    end)

    describe("is_accessible", function()
        local none = {}

        it("requires a description", function()
            assert.is_false(M.is_accessible("a:b", {}, none))
            assert.is_false(M.is_accessible("a:b", { description = "\27(T@x)\27E  " }, none))
            assert.is_true(M.is_accessible("a:b", { description = "Thing" }, none))
        end)

        it("hides not_in_creative_inventory unless unlocked", function()
            local def = { description = "Thing", groups = { not_in_creative_inventory = 1 } }
            assert.is_false(M.is_accessible("a:b", def, none))
            assert.is_true(M.is_accessible("a:b", def, { ["a:b"] = true }))
            def.groups.not_in_creative_inventory = 0
            assert.is_true(M.is_accessible("a:b", def, none))
        end)
    end)

    it("validates labels", function()
        assert.is_true(M.valid_label("47"))
        assert.is_true(M.valid_label("tag-47_rc.1"))
        assert.is_false(M.valid_label(""))
        assert.is_false(M.valid_label("../x"))
        assert.is_false(M.valid_label(nil))
    end)

    it("derives the modname", function()
        assert.equal("m", M.modname_of("x:y", { mod_origin = "m" }))
        assert.equal("x", M.modname_of(":x:y", {}))
        assert.equal("builtin", M.modname_of("air", {}))
    end)

    it("sorts entries by name, then modname, stably", function()
        local list = { { name = "b", modname = "m" }, { name = "a", modname = "z" }, { name = "a", modname = "k" } }
        M.sort_entries(list)
        assert.equal("k", list[1].modname)
        assert.equal("z", list[2].modname)
        assert.equal("b", list[3].name)
        assert.is_nil(list[1]._i)
    end)
end)
