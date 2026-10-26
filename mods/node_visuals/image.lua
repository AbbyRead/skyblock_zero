-- Drawtypes with no meaningful cube faces: use a single flat tile.
local flat_sprite_drawtypes = {
    torchlike = true,
    signlike = true,
    plantlike = true,
    plantlike_rooted = true,
    firelike = true,
    raillike = true,
}

-- Cubic drawtypes that show the same texture on every face.
local all_same_face_drawtypes = {
    allfaces = true,
    allfaces_optional = true,
    glasslike = true,
    liquid = true,
    flowingliquid = true,
}

---@param tile string|table|nil
---@param fallback string?
---@return string?
local function resolve_tile(tile, fallback)
    if not tile then return fallback end
    if type(tile) == "string" then return tile end
    if type(tile) == "table" then
        local img = tile.name or tile.image or fallback
        if img and tile.color then
            local colorstr = core.colorspec_to_colorstring(tile.color)
            if colorstr then return img .. "^[multiply:" .. colorstr end
        end
        return img
    end
    return fallback
end

---@param tile string|table|nil
---@param fallback string
---@return string
local function tile_to_image(tile, fallback)
    return resolve_tile(tile, fallback) or fallback
end

---@param face string
---@return string
local function cube(face)
    return core.inventorycube(face, face, face)
end

--- Returns the 2D inventory preview texture for an item/node name.
---@param item_name string?
---@return string texture
function node_visuals.get_inventory_image(item_name)
    local fallback = "blank.png"
    if not item_name or item_name == "" then return fallback end
    local def = core.registered_items[item_name]
    if not def then return fallback end

    -- Item images may be animated definitions (`{name = ..., animation = ...}`).
    local inventory_image = resolve_tile(def.inventory_image)
    if inventory_image and #inventory_image > 0 then return inventory_image end
    local wield_image = resolve_tile(def.wield_image)
    if wield_image and #wield_image > 0 then return wield_image end

    local tiles = def.tiles
    if not tiles or #tiles == 0 then
        return fallback
    end

    local drawtype = def.drawtype

    if flat_sprite_drawtypes[drawtype] then
        return tile_to_image(tiles[1], fallback)
    end

    if all_same_face_drawtypes[drawtype] then
        return cube(tile_to_image(tiles[1], fallback))
    end

    -- Composite the overlay (tiles[2]) over the base (tiles[1]).
    if drawtype == "connected" then
        local base = tile_to_image(tiles[1], fallback)
        local overlay = resolve_tile(tiles[2])
        return cube(overlay and (base .. "^" .. overlay) or base)
    end

    -- tiles[2] is the inner fill, tiles[1] the frame drawn on top.
    if drawtype == "glasslike_framed" or drawtype == "glasslike_framed_optional" then
        local frame = tile_to_image(tiles[1], fallback)
        local fill = resolve_tile(tiles[2])
        return cube(fill and (fill .. "^" .. frame) or frame)
    end

    -- Full cubes and nodeboxes: isometric preview from top/left/right tiles.
    local top = tile_to_image(tiles[1], fallback)
    local right = tile_to_image(tiles[3], tile_to_image(tiles[2], top))
    local left = tile_to_image(tiles[6], right)
    return core.inventorycube(top, left, right)
end

--- Returns true if an item needs a 3D node visual instead of a 2D sprite.
---@param item_name string
---@return boolean
function node_visuals.is_3d_node(item_name)
    local def = core.registered_items[item_name]
    if not def then return false end

    local inventory_image = resolve_tile(def.inventory_image)
    local wield_image = resolve_tile(def.wield_image)
    local has_2d = (inventory_image and #inventory_image > 0) or (wield_image and #wield_image > 0)

    if def.drawtype == "nodebox" or def.drawtype == "mesh" then
        return not has_2d
    end

    -- Animated tiles: let the engine animate the node.
    if def.tiles then
        for _, tile in ipairs(def.tiles) do
            if type(tile) == "table" and tile.animation then
                return not has_2d
            end
        end
    end

    return false
end

--- Returns entity properties that display an item or node.
---@param item_name string
---@param size node_visuals.Size Sprite size
---@param node_size? node_visuals.Size Size of 3D node visuals (default: size)
---@return table properties For core.PlayerRef:set_properties
function node_visuals.get_visual_properties(item_name, size, node_size)
    if node_visuals.is_3d_node(item_name) then
        node_size = node_size or size
        return {
            visual = "node",
            node = { name = item_name },
            visual_size = { x = node_size.x, y = node_size.y, z = 0.0001 },
        }
    end
    return {
        visual = "upright_sprite",
        textures = { node_visuals.get_inventory_image(item_name) },
        visual_size = size,
    }
end
