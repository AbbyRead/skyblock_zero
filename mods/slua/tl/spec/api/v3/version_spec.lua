local teal = require("teal")
local util = require("spec.util")

describe("teal.version", function()
    it("reports a version string", function()
        local v = teal.version()
        assert.is_string(v)
    end)
end)
