local teal = require("teal")
local util = require("spec.util")

describe("teal.runtime_target", function()
    it("reports the set of warnings", function()
        local target = teal.runtime_target()
        assert.matches("5.%d", target)
    end)
end)
