---@class node_visuals.Size
---@field x number
---@field y number

---@class node_visuals.DisplayEntity
---@field object core.ObjectRef
---@field parent_pos vector? Owning node
---@field item_name string?
---@field size node_visuals.Size?
---@field set_item fun(self: node_visuals.DisplayEntity, item_name: string, size: node_visuals.Size)

node_visuals.DISPLAY_ENTITY = "node_visuals:display"

-- Display-only entity. Not pointable, so punches and clicks reach the node.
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

    on_activate = function(self, staticdata)
        self.object:set_armor_groups({ immortal = 1 })
        local data = core.deserialize(staticdata)
        if not data then return end

        self.parent_pos = data.parent_pos
        self.object:set_rotation(data.rotation)
        if data.item_name then self:set_item(data.item_name, data.size) end
    end,

    get_staticdata = function(self)
        return core.serialize({
            parent_pos = self.parent_pos,
            item_name = self.item_name,
            size = self.size,
            rotation = self.object:get_rotation(),
        })
    end,

    set_item = function(self, item_name, size)
        self.item_name = item_name
        self.size = size
        self.object:set_properties(node_visuals.get_visual_properties(item_name, size))
    end,
})
