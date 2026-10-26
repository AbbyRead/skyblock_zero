local S = core.get_translator("drawers")

---@class drawers.Visual: core.Entity Drawer visual entity
---@field object core.ObjectRef
---@field meta core.MetaDataRef Owning drawer node meta
---@field take_items fun(self: drawers.Visual, count: integer): core.ItemStack? Remove up to `count` items
---@field take_stack fun(self: drawers.Visual): core.ItemStack? Remove one stack
---@field can_insert_stack fun(self: drawers.Visual, stack: core.ItemStack): integer Free capacity for the stack
---@field try_insert_stack fun(self: drawers.Visual, itemstack: core.ItemStack, insert_all: boolean): core.ItemStack Returns the leftover
---@field dropStack fun(self: drawers.Visual, stack: core.ItemStack)
---@field dropItemOverload fun(self: drawers.Visual)
---@field setStackMaxFactor fun(self: drawers.Visual, stack_max_factor: integer)
---@field updateInfotext fun(self: drawers.Visual)
---@field saveMetaData fun(self: drawers.Visual)
---@field update_texture fun(self: drawers.Visual)
---@field play_insert_sound fun(self: drawers.Visual)
---@field play_take_sound fun(self: drawers.Visual)
---@field parent_pos vector Owning drawer node
---@field drawerType integer 1, 2 or 4 slots
---@field visualId string|integer "" for 1x1 drawers, else the slot index
---@field itemName string
---@field count integer
---@field maxCount integer
---@field itemStackMax integer
---@field stackMaxFactor integer

local VISUAL_ENTITY = "drawers:visual"

-- Drawer fronts are recessed, so visuals sit closer than a full cube face.
local FACE_Z = 0.45
local SLOT = 0.225
local SLOTS = {
    [1] = { { x = 0, y = 0 } },
    [2] = { { x = 0, y = SLOT }, { x = 0, y = -SLOT } },
    [4] = {
        { x = SLOT, y = SLOT },
        { x = -SLOT, y = SLOT },
        { x = SLOT, y = -SLOT },
        { x = -SLOT, y = -SLOT },
    },
}

-- Drawer types 2 and 4 show smaller visuals.
---@param item_name string
---@param drawer_type integer
---@return table properties
local function visual_properties(item_name, drawer_type)
    if drawer_type > 1 then
        return node_visuals.get_visual_properties(item_name, { x = 0.3, y = 0.3 }, { x = 0.25, y = 0.25 })
    end
    return node_visuals.get_visual_properties(item_name, { x = 0.6, y = 0.6 }, { x = 0.5, y = 0.5 })
end

-- Flat box on the node front, which is the YZ plane for facedir 1 and 3.
---@param drawer_type integer
---@param param2 integer
---@return number[] box
local function collisionbox(drawer_type, param2)
    local w = drawer_type == 4 and 0.2187 or 0.4374
    local h = drawer_type == 1 and 0.4374 or 0.2187
    local facedir = node_visuals.get_facedir(param2)
    if facedir == 1 or facedir == 3 then return { 0, -h, -w, 0, h, w } end
    return { -w, -h, 0, w, h, 0 }
end

---@param pos vector Drawer node position
function drawers.spawn_visuals(pos)
    local node = core.get_node(pos)
    local drawer_type = core.registered_nodes[node.name].groups.drawer

    for i, slot in ipairs(SLOTS[drawer_type]) do
        node_visuals.spawn_visual(pos, node.param2, nil, {
            entity_name = VISUAL_ENTITY,
            offset = { x = slot.x, y = slot.y, z = FACE_Z },
            staticdata = core.serialize({
                drawer_posx = pos.x,
                drawer_posy = pos.y,
                drawer_posz = pos.z,
                drawerType = drawer_type,
                visualId = drawer_type == 1 and "" or i,
            }),
        })
    end
end

---@param pos vector Drawer node position
function drawers.remove_visuals(pos)
    node_visuals.remove_visuals(pos, VISUAL_ENTITY)
end

---@param pos vector Drawer node position
function drawers.respawn_visuals(pos)
    drawers.remove_visuals(pos)
    drawers.spawn_visuals(pos)
end

--- Returns the visual for the visualid of the drawer at pos.
---@param pos vector Drawer node position
---@param visualid string|integer "", "1", "2", ... or 1, 2, ...
---@return drawers.Visual?
function drawers.get_visual(pos, visualid)
    local drawer_visuals = drawers.drawer_visuals[core.hash_node_position(pos)]
    if not drawer_visuals then return nil end

    -- not a real index (starts with 1)
    local index = tonumber(visualid)
    if visualid == "" then index = 1 end

    return drawer_visuals[index]
end

core.register_entity(VISUAL_ENTITY, {
    initial_properties = {
        hp_max = 1,
        physical = false,
        collide_with_objects = false,
        collisionbox = { -0.4374, -0.4374, 0, 0.4374, 0.4374, 0 }, -- for param2 0, 2
        visual = "upright_sprite",
        visual_size = { x = 0.6, y = 0.6 },
        textures = { "blank.png" },
        spritediv = { x = 1, y = 1 },
        initial_sprite_basepos = { x = 0, y = 0 },
        is_visible = true,
    },

    ---@param self drawers.Visual
    get_staticdata = function(self)
        return core.serialize({
            drawer_posx = self.parent_pos.x,
            drawer_posy = self.parent_pos.y,
            drawer_posz = self.parent_pos.z,
            drawerType = self.drawerType,
            visualId = self.visualId,
            rotation = self.object:get_rotation(),
        })
    end,

    ---@param self drawers.Visual
    on_activate = function(self, staticdata)
        local data = core.deserialize(staticdata)

        -- Combine table check and coordinate checks into a single guard clause
        if type(data) ~= "table" or not (data.drawer_posx and data.drawer_posy and data.drawer_posz) then
            self.object:remove()
            return
        end

        self.parent_pos = vector.new(data.drawer_posx, data.drawer_posy, data.drawer_posz)
        self.drawerType = data.drawerType
        self.visualId = data.visualId
        if data.yaw then self.object:set_yaw(data.yaw) end
        if data.rotation then self.object:set_rotation(data.rotation) end

        local node = core.get_node_or_nil(self.parent_pos)

        -- If the chunk is unloaded (nil), just return without crashing or deleting the entity.
        -- It will re-check the next time the object activates or steps.
        if not node then return end

        -- If the chunk is loaded, but it's still "ignore" or not a drawer, the drawer was dug.
        if node.name == "ignore" or core.get_item_group(node.name, "drawer") == 0 then
            self.object:remove()
            return
        end

        -- Register for lookup by node position; only the SAO is reachable otherwise.
        local posstr = core.hash_node_position(self.parent_pos)
        drawers.drawer_visuals[posstr] = drawers.drawer_visuals[posstr] or {}
        drawers.drawer_visuals[posstr][self.visualId == "" and 1 or self.visualId] = self

        self.meta = core.get_meta(self.parent_pos)
        local vid = self.visualId
        self.count = self.meta:get_int("count" .. vid)
        self.itemName = self.meta:get_string("name" .. vid)
        self.maxCount = self.meta:get_int("max_count" .. vid)
        self.itemStackMax = self.meta:get_int("base_stack_max" .. vid)
        self.stackMaxFactor = self.meta:get_int("stack_max_factor" .. vid)

        local props = visual_properties(self.itemName, self.drawerType)
        props.collisionbox = collisionbox(self.drawerType, node.param2)
        props.infotext = self.meta:get_string("entity_infotext" .. vid) .. "\n\n\n\n\n"
        self.object:set_properties(props)
        self.object:set_armor_groups({ immortal = 1 })
    end,
    ---@param self drawers.Visual
    ---@param clicker core.PlayerRef
    on_rightclick = function(self, clicker)
        if core.is_protected(self.parent_pos, clicker:get_player_name()) then
            core.record_protection_violation(self.parent_pos, clicker:get_player_name())
            return
        end

        -- used to check if we need to play a sound in the end
        local inventoryChanged = false

        -- When the player uses the drawer with their bare hand all
        -- stacks from the inventory will be added to the drawer.
        if
            self.itemName ~= ""
            and clicker:get_wielded_item():get_name() == ""
            and not clicker:get_player_control().sneak
        then
            -- try to insert all items from inventory
            local i = 0
            local inv = clicker:get_inventory()

            while i <= inv:get_size("main") do
                -- set current stack to leftover of insertion
                local leftover = self.try_insert_stack(self, inv:get_stack("main", i), true)

                -- check if something was added
                if leftover:get_count() < inv:get_stack("main", i):get_count() then inventoryChanged = true end

                -- set new stack
                inv:set_stack("main", i, leftover)
                i = i + 1
            end
        else
            -- try to insert wielded item only
            local leftover =
                self.try_insert_stack(self, clicker:get_wielded_item(), not clicker:get_player_control().sneak)

            -- check if something was added
            if clicker:get_wielded_item():get_count() > leftover:get_count() then inventoryChanged = true end
            -- set the leftover as new wielded item for the player
            clicker:set_wielded_item(leftover)
        end

        if inventoryChanged then self:play_insert_sound() end
    end,

    ---@param self drawers.Visual
    ---@param puncher core.PlayerRef
    on_punch = function(self, puncher, time_from_last_punch, tool_capabilities, dir)
        local node = core.get_node(self.object:get_pos())

        if core.get_item_group(node.name, "drawer") == 0 then
            self.object:remove()
            return
        end
        local add_stack = not puncher:get_player_control().sneak
        if core.is_protected(self.parent_pos, puncher:get_player_name()) then
            core.record_protection_violation(self.parent_pos, puncher:get_player_name())
            return
        end
        local inv = puncher:get_inventory()
        if inv == nil then return end
        local spaceChecker = ItemStack(self.itemName)
        if add_stack then spaceChecker:set_count(spaceChecker:get_stack_max()) end
        if not inv:room_for_item("main", spaceChecker) then return end

        local stack
        if add_stack then
            stack = self:take_stack()
        else
            stack = self:take_items(1)
        end

        if stack ~= nil then
            -- add removed stack to player's inventory
            inv:add_item("main", stack)

            -- play take sound
            self:play_take_sound()
        end
    end,

    ---@param self drawers.Visual
    take_items = function(self, removeCount)
        if self.count <= 0 then return end

        if removeCount > self.count then removeCount = self.count end

        local stack = ItemStack(self.itemName)
        stack:set_count(removeCount)

        -- update the drawer count
        self.count = self.count - removeCount

        self:updateInfotext()
        self:update_texture()
        self:saveMetaData()

        -- return the stack that was removed from the drawer
        return stack
    end,

    ---@param self drawers.Visual
    take_stack = function(self)
        return self:take_items(ItemStack(self.itemName):get_stack_max())
    end,

    ---@param self drawers.Visual
    can_insert_stack = function(self, stack)
        if stack:get_name() == "" or stack:get_count() <= 0 then return 0 end

        -- don't allow items with metadata
        if #stack:get_meta():get_keys() > 0 then return 0 end

        -- don't allow unstackable stacks
        if self.itemName == "" and stack:get_stack_max() ~= 1 then
            -- cap on the drawer's would-be capacity, so oversized stacks
            -- (compressed stacks) are split across slots instead of overloading
            -- a single one
            return math.min(stack:get_count(), stack:get_stack_max() * math.max(self.stackMaxFactor, 1))
        end

        if self.itemName ~= stack:get_name() then return 0 end

        if (self.count + stack:get_count()) <= self.maxCount then return stack:get_count() end
        return self.maxCount - self.count
    end,

    ---@param self drawers.Visual
    try_insert_stack = function(self, itemstack, insert_all)
        local stackCount = itemstack:get_count()
        local stackName = itemstack:get_name()

        local insertCount = self:can_insert_stack(itemstack)

        if insertCount == 0 then return itemstack end

        -- only add one, if player holding sneak key
        if not insert_all then insertCount = 1 end

        -- in case the drawer was empty, initialize count, itemName, maxCount
        if self.itemName == "" then
            self.count = 0
            self.itemName = itemstack:get_name()
            self.maxCount = itemstack:get_stack_max() * self.stackMaxFactor
            self.itemStackMax = itemstack:get_stack_max()
        end

        -- update everything
        self.count = self.count + insertCount
        self:updateInfotext()
        self:update_texture()
        self:saveMetaData()

        -- return leftover
        itemstack:take_item(insertCount)
        if itemstack:get_count() == 0 then return ItemStack("") end
        return itemstack
    end,

    ---@param self drawers.Visual
    updateInfotext = function(self)
        local itemDescription = ""
        if core.registered_items[self.itemName] then
            itemDescription = core.registered_items[self.itemName].short_description
                or core.registered_items[self.itemName].description
                or ""
        end

        if self.count <= 0 then
            self.itemName = ""
            self.meta:set_string("name" .. self.visualId, self.itemName)
            itemDescription = S("Empty")
        end

        local infotext = drawers.gen_info_text(itemDescription, self.count, self.stackMaxFactor, self.itemStackMax)
        self.meta:set_string("entity_infotext" .. self.visualId, infotext)

        self.object:set_properties({
            infotext = infotext .. "\n\n\n\n\n",
        })
    end,

    ---@param self drawers.Visual
    update_texture = function(self)
        self.object:set_properties(visual_properties(self.itemName, self.drawerType))
    end,

    ---@param self drawers.Visual
    dropStack = function(self, itemStack)
        -- print warning if dropping higher stack counts than allowed
        if itemStack:get_count() > itemStack:get_stack_max() then
            core.log("warning", "[drawers] Dropping item stack with higher count than allowed")
        end
        -- find a position containing air
        local dropPos = core.find_node_near(self.parent_pos, 1, { "air" }, false)
        -- if no pos found then drop on the top of the drawer
        if not dropPos then
            dropPos = self.object:get_pos()
            dropPos.y = dropPos.y + 1
        end
        -- drop the item stack
        core.item_drop(itemStack, nil, dropPos)
    end,

    ---@param self drawers.Visual
    dropItemOverload = function(self)
        -- drop stacks until there are no more items than allowed
        while self.count > self.maxCount do
            -- remove the overflow
            local removeCount = self.count - self.maxCount
            -- if this is too much for a single stack, only take the
            -- stack limit
            if removeCount > self.itemStackMax then removeCount = self.itemStackMax end
            -- remove this count from the drawer
            self.count = self.count - removeCount
            -- create a new item stack having the size of the remove
            -- count
            local stack = ItemStack(self.itemName)
            stack:set_count(removeCount)
            -- drop the stack
            self:dropStack(stack)
        end
    end,

    ---@param self drawers.Visual
    setStackMaxFactor = function(self, stackMaxFactor)
        self.stackMaxFactor = stackMaxFactor
        self.maxCount = self.stackMaxFactor * self.itemStackMax

        -- will drop possible overflowing items
        self:dropItemOverload()
        self:updateInfotext()
        self:saveMetaData()
    end,

    ---@param self drawers.Visual
    play_insert_sound = function(self)
        core.sound_play("gen_slide_brippy_in", {
            pos = self.object:get_pos(),
            max_hear_distance = 6,
            gain = 2.0,
        })
    end,

    ---@param self drawers.Visual
    play_take_sound = function(self)
        core.sound_play("gen_slide_brippy_out", {
            pos = self.object:get_pos(),
            max_hear_distance = 6,
            gain = 2.0,
        })
    end,

    ---@param self drawers.Visual
    saveMetaData = function(self)
        self.meta:set_int("count" .. self.visualId, self.count)
        self.meta:set_string("name" .. self.visualId, self.itemName)
        self.meta:set_int("max_count" .. self.visualId, self.maxCount)
        self.meta:set_int("base_stack_max" .. self.visualId, self.itemStackMax)
        self.meta:set_int("stack_max_factor" .. self.visualId, self.stackMaxFactor)
    end,
})

mesecon.register_mvps_kill(VISUAL_ENTITY)

core.register_lbm({
    name = "drawers:restore_visual",
    nodenames = { "group:drawer" },
    run_at_every_load = true,
    action = function(pos, node)
        local meta = core.get_meta(pos)
        -- create drawer upgrade inventory
        meta:get_inventory():set_size("upgrades", 5)
        -- set the formspec
        meta:set_string("formspec", drawers.drawer_formspec)

        local drawerType = core.registered_nodes[node.name].groups.drawer
        if #node_visuals.find_visuals(pos, VISUAL_ENTITY) ~= drawerType then drawers.respawn_visuals(pos) end
    end,
})
