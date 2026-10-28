local S = core.get_translator("sbz_power")

--- The manual crafter doesn't support replacing stacks in recipes

local notify = core.chat_send_player

local function validate_craft(pos)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    local configured_craft = inv:get_list("configure_craft")
    local out = core.get_craft_result({
        items = table.copy(configured_craft),
        width = 3,
        method = "normal",
    })
    inv:set_stack("configure_craft_output", 1, out.item)
end

local function configure_from_craft_output(pos, user)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    local new_craft_output = inv:get_stack("configure_craft_output", 1)
    local recipes = core.get_all_craft_recipes(new_craft_output:get_name())
    if recipes == nil then
        notify(user:get_player_name(), S("That item doesn't have any recipes."))
        return false
    end

    local chosen_recipe
    for _, recipe in ipairs(recipes) do
        if recipe.method == "normal" then
            chosen_recipe = recipe
            break
        end
    end

    if not chosen_recipe then
        notify(user:get_player_name(), S("Couldn't find a crafting recipe for that item."))
        return false
    end

    inv:set_list("configure_craft", table.copy(chosen_recipe.items))
    inv:set_stack("configure_craft_output", 1, chosen_recipe.output) -- If there is something that gets you 2 circuits for example, this would make the crafter work

    -- notify(
    --     user:get_player_name(),
    --     'Successfully set recipe. Warning: Recipes that replace items in the crafting ui will simply waste that item instead. Use regular autocrafters for that.'
    -- )

    return true
end

-- sneak+punch -- craft maximum
-- aux1+punch -- craft 10
-- punch - craft 1
-- Do not use to implement some sort of autocrafter this may perform badly at scale
---@param user core.PlayerRef
local function craft(user, meta)
    local control = user:get_player_control()
    local craft_amount = 1
    if control.aux1 then
        craft_amount = math.huge
    elseif control.sneak then
        craft_amount = 10
    end

    local crafter_inv = meta:get_inventory()
    local crafter_craft = crafter_inv:get_list("configure_craft")
    local required_items = {}
    for i = 1, #crafter_craft do
        local name = crafter_craft[i]:get_name()
        if not crafter_craft[i]:is_empty() then required_items[name] = (required_items[name] or 0) + 1 end
    end

    local user_inv = user:get_inventory()
    local user_list = user_inv:get_list("main")

    local items = {}
    for name, _ in pairs(required_items) do -- patch a funny loophole, where the for loop below that one below, and that one, won't run cuz items would be empty
        items[name] = 0
    end

    for i = 1, #user_list do
        local name = user_list[i]:get_name()
        if required_items[name] then items[name] = items[name] + user_list[i]:get_count() end
    end

    local craft_result = (crafter_inv:get_list("configure_craft_output"))[1]
    if craft_result:get_count() == 0 then return notify(user:get_player_name(), S("Manual crafter isn't configured!")) end
    local craft_result_max = craft_result:get_stack_max()

    -- how much can we craft?
    --   => How much resources can we remove?
    --   => How much can we fit? (In inventory before the crafting, slightly inconvenient for players i know)

    local can_craft = craft_amount
    for name, amount in pairs(items) do
        can_craft = math.min(can_craft, amount / required_items[name])
    end

    -- Since there isn't a great way to judge free space in a player's inventory
    -- i have to resort to this
    local max_space = 0
    for i = 1, #user_list do
        local stack = user_list[i]
        if stack:get_name() == craft_result:get_name() then
            local fspace = stack:get_free_space()
            max_space = max_space + fspace
        elseif stack:is_empty() then
            max_space = max_space + craft_result_max
        end
    end

    local items_crafted = can_craft * craft_result:get_count() -- the amount of items that gets crafted
    can_craft = math.floor(math.min(max_space, items_crafted) / craft_result:get_count())

    if can_craft > 0 then
        -- remove items
        for name, amount in pairs(required_items) do
            local remove_amount = tonumber(amount * can_craft)
            local max_stack = ItemStack(name):get_stack_max()

            local stacks = remove_amount / max_stack
            local remaining = (stacks - math.floor(stacks)) * max_stack
            stacks = math.floor(stacks)

            if stacks > 0 then
                for _ = 1, stacks do
                    user_inv:remove_item("main", name .. " " .. max_stack)
                end
            end
            if remaining > 0 then user_inv:remove_item("main", name .. " " .. remaining) end
        end

        items_crafted = can_craft * craft_result:get_count()
        local split_into = math.floor(items_crafted / craft_result_max)
        if split_into > 0 then
            for _ = 1, split_into do
                user_inv:add_item("main", craft_result:get_name() .. " " .. craft_result_max)
            end
        end

        local remaining = items_crafted - (split_into * craft_result_max)
        user_inv:add_item("main", craft_result:get_name() .. " " .. remaining)

        notify(
            user:get_player_name(),
            ("Crafted %s %s!"):format(craft_result:get_count() * can_craft, craft_result:get_name())
        )
    else
        notify(
            user:get_player_name(),
            (S("Couldn't craft %s! (Not enough material or out of inventory space.)")):format(craft_result:get_name())
        )
    end
end

-- Copied from `drawers/visuals.lua`
local halfpi = math.pi / 2
local facedir_to_objrot = {
	vector.new(0, 0, 0) * halfpi,
	vector.new(0, 3, 0) * halfpi,
	vector.new(0, 2, 0) * halfpi,
	vector.new(0, 1, 0) * halfpi,
	vector.new(3, 1, 1) * halfpi,
	vector.new(2, 1, 1) * halfpi,
	vector.new(1, 1, 1) * halfpi,
	vector.new(0, 1, 1) * halfpi,
	vector.new(1, 3, 1) * halfpi,
	vector.new(0, 3, 1) * halfpi,
	vector.new(3, 3, 1) * halfpi,
	vector.new(2, 3, 1) * halfpi,
	vector.new(0, 0, 1) * halfpi,
	vector.new(3, 0, 1) * halfpi,
	vector.new(2, 0, 1) * halfpi,
	vector.new(1, 0, 1) * halfpi,
	vector.new(2, 2, 1) * halfpi,
	vector.new(1, 2, 1) * halfpi,
	vector.new(0, 2, 1) * halfpi,
	vector.new(3, 2, 1) * halfpi,
	vector.new(0, 0, 2) * halfpi,
	vector.new(0, 1, 2) * halfpi,
	vector.new(0, 2, 2) * halfpi,
	vector.new(0, 3, 2) * halfpi,
	vector.new(0, 0, 0) * halfpi,
	vector.new(0, 3, 0) * halfpi,
	vector.new(0, 2, 0) * halfpi,
	vector.new(0, 1, 0) * halfpi,
	vector.new(3, 1, 1) * halfpi,
	vector.new(2, 1, 1) * halfpi,
	vector.new(1, 1, 1) * halfpi,
	vector.new(0, 1, 1) * halfpi,
	vector.new(1, 3, 1) * halfpi,
	vector.new(0, 3, 1) * halfpi,
	vector.new(3, 3, 1) * halfpi,
	vector.new(3, 3, 1) * halfpi,
	vector.new(0, 0, 0) * halfpi,
	vector.new(0, 3, 0) * halfpi,
	vector.new(0, 2, 0) * halfpi,
	vector.new(0, 1, 0) * halfpi,
	vector.new(3, 1, 1) * halfpi,
	vector.new(2, 1, 1) * halfpi,
	vector.new(1, 1, 1) * halfpi,
	vector.new(0, 1, 1) * halfpi,
	vector.new(1, 3, 1) * halfpi,
	vector.new(0, 3, 1) * halfpi,
	vector.new(3, 3, 1) * halfpi,
	vector.new(2, 3, 1) * halfpi,
	vector.new(0, 0, 1) * halfpi,
	vector.new(3, 0, 1) * halfpi,
	vector.new(2, 0, 1) * halfpi,
	vector.new(1, 0, 1) * halfpi,
	vector.new(2, 2, 1) * halfpi,
	vector.new(1, 2, 1) * halfpi,
	vector.new(0, 2, 1) * halfpi,
	vector.new(3, 2, 1) * halfpi,
	vector.new(0, 0, 2) * halfpi,
	vector.new(0, 1, 2) * halfpi,
	vector.new(0, 2, 2) * halfpi,
	vector.new(0, 3, 2) * halfpi,
}

-- Copied from `drawers/visuals.lua`
local flat_sprite_drawtypes = {
    torchlike = true,
    signlike = true,
    plantlike = true,
    plantlike_rooted = true,
    firelike = true,
    raillike = true,
}

-- Copied from `drawers/visuals.lua`
local all_same_face_drawtypes = {
    allfaces = true,
    allfaces_optional = true,
    glasslike = true,
    liquid = true,
    flowingliquid = true,
}

-- Same as `drawers/visuals.lua`.
local function facedir(param2)
    return param2 % 32 -- Ignore colour bits
end

--- @param tile? string|table
--- @param fallback_image? string
--- @return string
-- Modified from `drawers/utilities.lua`
local function tile_to_image(tile, fallback_image)
    if not tile then
        assert(fallback_image, "No tile or fallback image.")
        return fallback_image
    end

    local tile_type = type(tile)

    if tile_type == "string" then
        return tile
    end

    assert(tile_type == "table", "Tile definition is not a string or table.")

    local image = tile.name or tile.image
    assert(image, "Tile definition has no image file specified.")

    if tile.color then
        local colorstr = core.colorspec_to_colorstring(tile.color)
        if colorstr then
            return image .. "^[multiply:" .. colorstr
        end
    end

    return image
end

--- @param name string
--- @return string
-- Modified from `drawers/utilities.lua`. Original name: `drawers.get_inv_image`
local function get_visual_texture(name)
    local texture = "blank.png"
    local def = core.registered_items[name]

    if not def then
        return texture
    end

    if def.inventory_image and #def.inventory_image > 0 then
        return def.inventory_image
    end

    if def.wield_image and #def.wield_image > 0 then
        return def.wield_image
    end

    if not def.tiles then
        return texture
    end

    if def.drawtype and flat_sprite_drawtypes[def.drawtype] then
        return tile_to_image(def.tiles[1]) or texture
    end

    if def.drawtype and all_same_face_drawtypes[def.drawtype] then
        local face = tile_to_image(def.tiles[1]) or texture
        return core.inventorycube(face, face, face)
    end

    if def.drawtype == "connected" then
        local base = tile_to_image(def.tiles[1], texture)
        local overlay = def.tiles[2] and tile_to_image(def.tiles[2]) or nil
        local face = overlay and (base .. "^" .. overlay) or base
        return core.inventorycube(face, face, face)
    end

    if def.drawtype == "glasslike_framed" or def.drawtype == "glasslike_framed_optional" then
        local fill = def.tiles[2] and tile_to_image(def.tiles[2]) or nil
        local frame = tile_to_image(def.tiles[1], texture)
        local face = fill and (fill .. "^" .. frame) or frame
        return core.inventorycube(face, face, face)
    end

    local tiles = table.copy(def.tiles)
    local top = tile_to_image(tiles[1])
    local right = tile_to_image(tiles[3], tiles[2] or top)
    local left = tile_to_image(tiles[6], right)
    return core.inventorycube(top, left, right)
end

-- Modified from `drawers/visuals.lua`
local function spawn_visuals(pos)
    local node = core.get_node(pos)

    sbz_power.last_crafter_pos = pos

    local node_rotation = node.param2 % 32
    local fdir = -core.facedir_to_dir(node_rotation)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    local output_item = inv:get_list("configure_craft_output")[1]:get_name()

    sbz_power.last_texture = get_visual_texture(output_item)

    local pos2 = vector.add(pos, vector.multiply(fdir, 0.51))
    local obj = core.add_entity(pos2, "sbz_power:manual_crafter_visual")

    if not obj then
        return
    end

    obj:set_rotation(facedir_to_objrot[node_rotation + 1])
    sbz_power.last_texture = nil
end

-- Modified from `drawers/visuals.lua`
local function remove_visuals(pos)
    local objs = core.get_objects_inside_radius(pos, 1)
    if not objs then
        return
    end

    for _, obj in pairs(objs) do
        if obj and obj:get_luaentity() and obj:get_luaentity().name == "sbz_power:manual_crafter_visual" then
            obj:remove()
        end
    end
end

-- Modified from `drawers/visuals.lua`
core.register_entity("sbz_power:manual_crafter_visual", {
    initial_properties = {
        hp_map = 1,
        physical = false,
        collide_with_objects = false,
        collisionbox = { -0.4374, -0.4374, 0, 0.4374, 0.4374, 0 },
        visual = "upright_sprite",
        visual_size = { x = 0.6, y = 0.6 },
        textures = { "blank.png" },
        spritediv = { x = 1, y = 1 },
        initial_sprite_basepos = { x = 0, y = 0 },
        is_visible = true,
        pointable = false,
    },

    get_staticdata = function(self)
        return core.serialize({
            crafter_posx = self.crafter_pos.x,
            crafter_posy = self.crafter_pos.y,
            crafter_posz = self.crafter_pos.z,
            texture = self.texture,
            rotation = self.object:get_rotation(),
        })
    end,

    on_activate = function(self, staticdata, _)
        local data = core.deserialize(staticdata)

        if data then
            self.crafter_pos = {
                x = data.crafter_posx,
                y = data.crafter_posy,
                z = data.crafter_posz,
            }
            self.texture = data.texture

            if data.rotation then
                self.object:set_rotation(data.rotation)
            end
        else
            self.crafter_pos = sbz_power.last_crafter_pos
            self.texture = sbz_power.last_texture or "blank.png"
        end

        local node = core.get_node(self.crafter_pos)
        if not node then
            self.object:remoe()
        end

        self.meta = core.get_meta(self.crafter_pos)
        local inv = self.meta:get_inventory()
        local crafter_output = inv:get_list("configure_craft_output")[1]

        local visual_size = { x = 0.6, y = 0.6}

        self.item_name = crafter_output:get_name()

        local colbox

        if facedir(node.param2) == 1 or facedir(node.param2) == 3 then
            colbox = { 0, -0.4374, -0.4374, 0, 0.4374, 0.4374 }
        else
            colbox = { -0.4374, -0.4374, 0, 0, 0.4374, 0.4374, 0 }
        end

        self.object:set_properties({
            collisionbox = colbox,
            visual = "upright_sprite",
            textures = { self.texture },
            visual_size = visual_size
        })

        self.object:set_armor_groups({ immortal = 1 })
    end,
})

core.register_node("sbz_power:manual_crafter", {
    description = S("Manual Crafter"),
    info_extra = S("May be faster than navigating the inventory. See questbook for controls."),
    tiles = { "manual_crafter.png" },
    paramtype2 = "facedir",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("configure_craft", 3 * 3)
        inv:set_size("configure_craft_output", 1)
        meta:set_int("configured", 0)
        meta:set_string(
            "formspec",
            [[
                formspec_version[8]
                size[10.25,9.6]
                list[context;configure_craft;0.25,0.25;3,3]
                list[context;configure_craft_output;5.25,1.525;1,1]
                list[current_player;main;0.25,4.6;8,4]
                button[8,0.25;2,1;configure;Configure]
            ]]
        )

        spawn_visuals(pos)
    end,
    groups = { matter = 2 },
    on_punch = function(pos, _, puncher, _, _)
        craft(puncher, core.get_meta(pos))
    end,

    allow_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
        if from_list ~= to_list then return 0 end
        return count
    end,

    on_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
        validate_craft(pos)

        -- Clear any existing visual entities and spawn a new one.
        remove_visuals(pos)
        spawn_visuals(pos)
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "configure_craft" or listname == "configure_craft_output" then
            local from_inv = core.get_meta(pos):get_inventory()
            stack:set_count(1)
            from_inv:set_stack(listname, index, stack)
            if listname == "configure_craft_output" then
                configure_from_craft_output(pos, player)
            else
                validate_craft(pos)
            end
        end

        -- Clear any existing visual entities and spawn a new one.
        remove_visuals(pos)
        spawn_visuals(pos)

        return 0
    end,

    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        if listname == "configure_craft" or listname == "configure_craft_output" then
            local from_inv = core.get_meta(pos):get_inventory()
            from_inv:set_stack(listname, index, "")
            if listname == "configure_craft_output" then
                from_inv:set_list("configure_craft", {
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                })
            else
                validate_craft(pos)
            end
        end

        -- Clear any existing visual entities and spawn a new one.
        remove_visuals(pos)
        spawn_visuals(pos)

        return 0
    end,

    on_destruct = function(pos)
        remove_visuals(pos)
    end
})

do -- Manual Crafter recipe scope
    local Manual_Crafter = "sbz_power:manual_crafter"
    local RE = "sbz_resources:raw_emittrium"
    local MB = "sbz_resources:matter_blob"
    local SC = "sbz_resources:simple_circuit"
    core.register_craft({
        type = "shaped",
        output = Manual_Crafter,
        recipe = {
            { RE, MB, RE },
            { MB, SC, MB },
            { RE, MB, RE },
        },
    })
end
