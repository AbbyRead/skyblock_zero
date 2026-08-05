-- Mostly just tables and logic needed for inner-textures
-- to be cut and composed properly onto their respective shapes.

local TILE_DEFAULTS = { backface_culling = true }

-- Normalize one tile entry (bare texture-name string,
-- or a partial tiledef table) into a complete tiledef
local function normalize_tile(image, align_world)
    local tile = type(image) == "string" and { name = image } or table.copy(image)
    for field, default_value in pairs(TILE_DEFAULTS) do
        if tile[field] == nil then tile[field] = default_value end
    end
    if align_world and tile.align_style == nil then tile.align_style = "world" end
    return tile
end

local function set_textures(images, align_world)
    local tiles = {}
    for i, image in ipairs(images) do
        tiles[i] = normalize_tile(image, align_world)
    end
    return tiles
end

local ROTATABLE_PARAMTYPE2 = {
    facedir = true,
    colorfacedir = true,
    ["4dir"] = true,
    color4dir = true,
    wallmounted = true,
    colorwallmounted = true,
}

local COLOR_PARAMTYPE2 = {
    color = true,
    colorfacedir = true,
    color4dir = true,
    colorwallmounted = true,
    colordegrotate = true,
}

-- true/false if a tile gives an explicit align_style, else nil.
local function tiles_worldaligned(tiles)
    if not tiles then return nil end
    for _, t in ipairs(tiles) do
        if type(t) == "table" and t.align_style then
            return t.align_style == "world"
        end
    end
    return nil
end

local function default_align(def)
    local explicit = tiles_worldaligned(def.tiles)
    if explicit ~= nil then return explicit end
    if def.inner_tiles then return false end
    return not ROTATABLE_PARAMTYPE2[def.paramtype2]
end

-- Quadrant numbering (reading order), each an 8x8 corner of a 16x16 texture:
--   1 2
--   3 4
-- Values below are each quadrant's top-left pixel offset.
local QUADRANT_OFFSET = {
    [1] = { 0, 0 }, -- top-left
    [2] = { 8, 0 }, -- top-right
    [3] = { 0, 8 }, -- bottom-left
    [4] = { 8, 8 }, -- bottom-right
}

-- Overlays one quadrant of `inner` onto the matching quadrant of a 16x16
-- outer texture. A same-size [combine can't crop without also shifting the
-- image, so this crops to 8x8 first, then re-places that crop at the
-- correct spot on a transparent 16x16 canvas (nested/escaped [combine).
local function inner_quadrant_overlay(inner, q)
    local off = assert(QUADRANT_OFFSET[q], "invalid quadrant " .. tostring(q))
    local qx, qy = off[1], off[2]
    return string.format("([combine:16x16:%d,%d=[combine\\:8x8\\:%d,%d=%s)", qx, qy, -qx, -qy, inner)
end

-- Luanti lets a node's `tiles` list be shorter than 6 entries and just
-- reuses the last texture given for whatever faces are left unspecified.
-- That filling-in happens on the engine side and isn't reflected back into
-- core.registered_nodes[name].tiles, so we redo it here before indexing
-- individual faces below - otherwise unspecified faces are nil.
local function expand_tiles(tiles)
    local n = tiles and #tiles or 0
    if n == 0 or n >= 6 then return tiles end
    local last = tiles[n]
    local out = {}
    for i = 1, 6 do out[i] = tiles[i] or last end
    return out
end

-- Composites the given quadrants (e.g. {1, 3}) of `inner` onto `outer` for
-- one face; nil/empty leaves it untouched. `outer` may be a string or a
-- tiledef table (set_textures output) - either way returns a plain string.
local function composite_face(outer, inner, quadrants)
    local outer_name = type(outer) == "table" and outer.name or outer
    if not (quadrants and inner) then return outer_name end
    local tex = outer_name
    for _, q in ipairs(quadrants) do
        tex = tex .. "^" .. inner_quadrant_overlay(inner, q)
    end
    return tex
end

-- Per shape, per face (Luanti tile order: +Y -Y +X -X +Z -Z), which
-- quadrant(s) get the inner texture composited in. Unlisted = untouched.
local SHAPE_INNER_QUADRANTS = {
    cubby = { [1] = { 1, 3 }, [2] = { 2 }, [3] = { 3 }, [4] = { 1, 2 }, [6] = { 4 } },
    chevron = { [1] = { 1, 2, 3 }, [3] = { 3 }, [6] = { 4 } },
    sconce = { [1] = { 2 }, [2] = { 1, 2, 3 }, [3] = { 2 }, [4] = { 3 }, [5] = { 1 }, [6] = { 4 } },
    hinge = { [3] = { 1, 3 }, [4] = { 1, 3 }, [5] = { 2, 4 }, [6] = { 2, 4 } },
    slab = { [1] = { 1, 2, 3, 4 } },
    triagonal = { [1] = { 4 }, [2] = { 3 }, [3] = { 2 }, [4] = { 4 }, [5] = { 3 }, [6] = { 1 } },
    triagonally_notched = { [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [4] = { 1 }, [5] = { 2 }, [6] = { 4 } },
    checkered = { [1] = { 2, 3 }, [2] = { 2, 3 }, [3] = { 2, 3 }, [4] = { 2, 3 }, [5] = { 1, 4 }, [6] = { 1, 4 }, },
    corner = { [1] = { 2, 3, 4 }, [3] = { 2 }, [6] = { 1 } },
    boot = { [1] = { 3 }, [3] = { 3 }, [4] = { 1, 3 }, [5] = { 4 }, [6] = { 2, 4 } },
    lefty = { [1] = { 1, 2 }, [3] = { 1, 3 }, [5] = { 2 }, [6] = { 4 } },
    righty = { [1] = { 1, 3 }, [3] = { 3 }, [4] = { 1 }, [6] = { 2, 4 } },
    rabbit = { [1] = { 1, 4 }, [3] = { 1 }, [4] = { 1 }, [5] = { 2 }, [6] = { 2 } },
    stair = { [1] = { 3, 4 }, [6] = { 1, 2 } },
    hateful_bow = { [1] = { 2, 3 }, [3] = { 3 }, [4] = { 3 }, [5] = { 4 }, [6] = { 4 } },
    step = { [1] = { 3, 4 }, [5] = { 3, 4 } },
    triple_notched = { [1] = { 2 }, [2] = { 2, 3 }, [3] = { 2, 3 }, [4] = { 3 }, [5] = { 1, 4 }, [6] = { 4 } },
    notched = { [1] = { 4 }, [3] = { 1 }, [6] = { 2 } },
    hedgehog = { [1] = { 1, 4 }, [4] = { 1, 4 }, [6] = { 2, 3 } },
    triple_diagonal = { [1] = { 1, 4 }, [2] = { 4 }, [3] = { 4 }, [4] = { 1, 4 }, [5] = { 3 }, [6] = { 2, 3 } },
    clump = { [1] = { 4 }, [4] = { 4 }, [5] = { 3 } },
}

-- Per-shape tiling

-- Bespoke per-shape tile layouts for nodes without `inner_tiles`, using the
-- legacy hand-tiled textures in reg_def.tex (stair_front/side/cross).
-- `out` is the tiles array to fill in; `orig` is a snapshot of the tiles
-- before this shape's overrides (its [1] is the plain "bottom" texture).
local LEGACY_TEXTURE_OVERRIDES = {
    slab = function(out, orig, tex)
        if not tex.stair_front then return end
        out[2] = orig[1]
        for i = 3, 6 do
            out[i] = tex.stair_front
        end
    end,
    notched = function(out, orig, tex)
        if not tex.stair_side then return end
        out[1] = tex.stair_side .. "^[transformR180"
        out[2] = orig[1]
        out[3] = tex.stair_side
        out[4] = orig[1]
        out[5] = orig[1]
        out[6] = tex.stair_side .. "^[transformFX"
    end,
    corner = function(out, orig, tex)
        if not (tex.stair_cross and tex.stair_side) then return end
        out[1] = tex.stair_side
        out[2] = orig[1]
        out[3] = tex.stair_cross
        out[4] = tex.stair_side .. "^[transformFX"
        out[5] = tex.stair_side
        out[6] = tex.stair_cross
    end,
}

local function apply_default_legacy_tiles(out, orig, tex)
    out[1] = tex.stair_front -- top
    out[2] = orig[1] -- bottom
    out[3] = tex.stair_side -- sides
    out[4] = tex.stair_side .. "^[transformFX"
    out[5] = orig[1]
    out[6] = tex.stair_front
end

-- Fills in `def_copy.tiles` for the given shape: either by compositing
-- shape-specific inner-texture quadrants over the outer texture (primary
-- path, when the node defines inner_tiles), or by falling back to the
-- legacy hand-tiled textures in reg_def.tex.
local function apply_shape_tiles(def_copy, reg_def, shape, tex, inner_tiles)
    local orig_tiles = table.copy(def_copy.tiles)
    local quadrants = SHAPE_INNER_QUADRANTS[shape]

    if inner_tiles and quadrants then
        for face = 1, 6 do
            local face_quadrants = quadrants[face]
            if face_quadrants then
                def_copy.tiles[face] = composite_face(orig_tiles[face], inner_tiles[face], face_quadrants)
            end
        end
        def_copy.tiles = set_textures(def_copy.tiles, reg_def.align)
    elseif tex then
        -- Note: if a LEGACY_TEXTURE_OVERRIDES entry exists for this shape it
        -- always takes precedence, even if it declines to fill in tiles due
        -- to missing textures (matching legacy behavior).
        local override = LEGACY_TEXTURE_OVERRIDES[shape]
        if override then
            override(def_copy.tiles, orig_tiles, tex)
        elseif tex.stair_front and tex.stair_side then
            apply_default_legacy_tiles(def_copy.tiles, orig_tiles, tex)
        end
        def_copy.tiles = set_textures(def_copy.tiles, reg_def.align)
    end
end

return {
    set_textures = set_textures,
    COLOR_PARAMTYPE2 = COLOR_PARAMTYPE2,
    default_align = default_align,
    expand_tiles = expand_tiles,
    composite_face = composite_face,
    SHAPE_INNER_QUADRANTS = SHAPE_INNER_QUADRANTS,
    apply_shape_tiles = apply_shape_tiles,
}
