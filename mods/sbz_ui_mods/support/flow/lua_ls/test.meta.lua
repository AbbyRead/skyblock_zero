---@meta test

-- Subset of busted/luassert used by test.lua.

---@class luassert
---@field same fun(expected: any, actual: any, message?: string)
---@field equals fun(expected: any, actual: any, message?: string)
---@field equal fun(expected: any, actual: any, message?: string)
---@field is_nil fun(value: any, message?: string)
---@field has_error fun(fn: function, expected?: any)
---@field spy fun(...): any

---@type luassert
assert = nil

---@param name string
---@param fn fun()
function describe(name, fn) end

---@param name string
---@param fn fun()
function it(name, fn) end
