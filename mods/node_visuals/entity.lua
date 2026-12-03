---@class node_visuals.Size
---@field x number
---@field y number

---Display entity data kept across unloads.
---@class node_visuals.StaticData
---@field parent_pos? vector
---@field item_name? string
---@field size? node_visuals.Size
---@field rotation vector

node_visuals.DISPLAY_ENTITY = "node_visuals:display"

-- Display-only entity. Not pointable, so punches and clicks reach the node.
---@class node_visuals.Display: Entity
---@field parent_pos? vector Position of the owning node.
---@field item_name? string
---@field size? node_visuals.Size
---@field set_item fun(self: node_visuals.Display, item_name: string, size: node_visuals.Size)

core.register_entity(node_visuals.DISPLAY_ENTITY, {
    initial_properties = {
        hp_max = 1,
        physical = false,
        collide_with_objects = false,
        collisionbox = { -0.4, -0.4, 0, 0.4, 0.4, 0 },
        visual = "upright_sprite",
        visual_size = { x = 0.5, y = 0.5 },
        textures = { "blank.png" },
        is_visible = true,
        pointable = false,
    },

    ---@param self node_visuals.Display
    on_activate = function(self, staticdata)
        self.object:set_armor_groups({ immortal = 1 })
        local data = core.deserialize(staticdata) --[[@as node_visuals.StaticData?]]
        if not data or not data.parent_pos or not data.rotation then return end

        self.parent_pos = data.parent_pos
        if type(data.rotation) == "table" and data.rotation.x and data.rotation.y and data.rotation.z then self.object:set_rotation(data.rotation) end
        if data.item_name then self:set_item(data.item_name, data.size or { x = 0.5, y = 0.5 }) end
    end,

    ---@param self node_visuals.Display
    get_staticdata = function(self)
        return core.serialize({
            parent_pos = self.parent_pos,
            item_name = self.item_name,
            size = self.size,
            rotation = self.object:get_rotation(),
        })
    end,

    ---@param self node_visuals.Display
    set_item = function(self, item_name, size)
        self.item_name = item_name
        self.size = size
        self.object:set_properties(node_visuals.get_visual_properties(item_name, size))
    end,
})
