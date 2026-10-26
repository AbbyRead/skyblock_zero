--
-- copytool:copytool is an in-game tool that allows cloning pipeworks node data
--
local S = core.get_translator("metatool")

local modpath = core.get_modpath("copytool")

local recipe
do -- Copy Tool recipe scope
    local EI = "sbz_resources:emitter_imitator"
    local MD = "sbz_resources:matter_dust"
    local RE = "sbz_resources:raw_emittrium"
    recipe = {
        { EI, MD, "" },
        { MD, "", RE },
        { "", RE, "" },
    }
end

-- Register the base tool
local tool_cleared = metatool:register_tool("copytool", {
    ui_category = "tools",
    description = S("Copy Tool"),
    name = S("CopyTool"),
    texture = "copytool_cleared.png",
    recipe = recipe,
    stack_max = 1,
})

-- Register the "loaded" tool variant
-- Because it has no recipe, metatool automatically hides it from the creative inventory
local tool_assigned = metatool:register_tool("copytool_assigned", {
    description = S("Copy Tool"),
    name = S("Copy Tool"), -- name used in chat messages (not item identifier name)
    texture = "copytool_assigned.png",
    stack_max = 1,
})

assert(tool_cleared and tool_assigned, "copytool: tool registration failed")

-- Keep minetest.conf configuration overrides in sync between the two states
tool_assigned.settings = tool_cleared.settings
tool_assigned.privs = tool_cleared.privs

-- Load the node definitions into BOTH tool namespaces so they function identically
local node_files = {
    "/nodes/item_sorter.lua",
    "/nodes/teleport_tube.lua",
    "/nodes/injector.lua",
    "/nodes/autocrafter.lua",
    "/nodes/any.lua",
}

for _, file in ipairs(node_files) do
    -- dofile() twice so each tool gets a unique table reference
    tool_cleared:load_node_definition(dofile(modpath .. file))
    tool_assigned:load_node_definition(dofile(modpath .. file))
end

-- Override on_use to physically swap the item names
local function swap_state(itemstack, user, pointed_thing, original_on_use)
    -- Run the original metatool read/write logic
    local result_stack = original_on_use(itemstack, user, pointed_thing) or itemstack

    -- Change the underlying item name based on data presence
    if result_stack:get_meta():get_string("data") ~= "" then
        result_stack:set_name("metatool:copytool_assigned")
    else
        result_stack:set_name("metatool:copytool")
    end

    return result_stack
end

local function clear_tool(itemstack)
    itemstack:get_meta():set_string("data", "")
    itemstack:get_meta():set_string("description", S("Copy Tool")) -- Reset to original description
    itemstack:set_name("metatool:copytool")
    return itemstack
end

-- Apply on_place to the assigned (loaded) tool only
core.override_item("metatool:copytool_assigned", {
    on_place = function(itemstack, placer, pointed_thing)
        -- Only clear if right-clicking at nothing
        if pointed_thing.type == "nothing" then return clear_tool(itemstack) end
        return itemstack
    end,
    -- Also support on_secondary_use for it to work in other contexts
    on_secondary_use = function(itemstack, user, pointed_thing)
        return clear_tool(itemstack)
    end,
})

for _, name in ipairs({ "metatool:copytool", "metatool:copytool_assigned" }) do
    local orig_on_use = core.registered_items[name].on_use
    core.override_item(name, {
        on_use = function(itemstack, user, pointed_thing)
            return swap_state(itemstack, user, pointed_thing, orig_on_use)
        end,
    })
end
