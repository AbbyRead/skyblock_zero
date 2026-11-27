local S = core.get_translator("sbz_meteorites")
local decay = sbz_meteorites.config.decay

---Build `rolls` independent 1-in-2 drop chances.
---@param item string Item string, including count.
---@param rolls integer
local function rarity_drops(item, rolls)
    local items = {}
    for i = 1, rolls do
        items[i] = { rarity = 2, items = { item } }
    end
    return items
end

---@param digger ObjectRef?
local function maybe_drop_rune(digger)
    if not digger or math.random(1, 100000) ~= 1 then return end

    local inv = assert(digger:get_inventory())
    local drop = ItemStack("sbz_runes:meteoric_rune")

    if inv:room_for_item("main", drop) then
        inv:add_item("main", drop)
    else
        core.add_item(digger:get_pos(), drop)
    end

    core.chat_send_all(
        "⌠ " .. S("Crazy Rare Drop: @1 just dropped a Meteoric Rune!", digger:get_player_name()) .. " ⌡"
    )
end

core.register_node("sbz_meteorites:meteoric_matter", {
    description = S("Meteoric Matter"),
    tiles = { "matter_blob.png^meteoric_overlay.png" },
    paramtype = "light",
    light_source = 10,
    groups = { matter = 1, cracky = 3 },
    drop = {
        max_items = 9 * 4,
        items = rarity_drops("sbz_resources:matter_dust 8", 8),
    },
    sounds = sbz_audio.matter(),
    after_dig_node = function(_, _, _, digger) maybe_drop_rune(digger) end,
})

core.register_node("sbz_meteorites:meteoric_antimatter", {
    description = S("Meteoric Antimatter"),
    tiles = { "antimatter_blob.png^(meteoric_overlay.png^[invert:rgb)" },
    paramtype = "light",
    light_source = 12,
    groups = { antimatter = 1, cracky = 3 },
    drop = {
        max_items = 9 * 4,
        items = rarity_drops("sbz_resources:antimatter_dust 8", 8),
    },
    sounds = sbz_audio.antimatter(),
})

core.register_node("sbz_meteorites:meteoric_emittrium", {
    description = S("Meteoric Emittrium"),
    tiles = { "emitter.png^meteoric_overlay.png" },
    paramtype = "light",
    light_source = 10,
    groups = { matter = 1, cracky = 3 },
    drop = {
        max_items = 9 * 4,
        items = rarity_drops("sbz_resources:raw_emittrium 8", 8),
    },
    sounds = sbz_audio.matter(),
})

local metal_drops = {}
for _, item_string in ipairs(sbz_api.crusher_drops) do
    local item = ItemStack(item_string)
    item:set_count(16)
    metal_drops[#metal_drops + 1] = { rarity = 2, items = { item:to_string() } }
end

core.register_node("sbz_meteorites:meteoric_metal", {
    description = S("Meteoric Metal"),
    tiles = { "metal.png^meteoric_overlay.png" },
    paramtype = "light",
    light_source = 10,
    groups = { matter = 1, cracky = 3 },
    drop = {
        max_items = 8 * 4,
        items = metal_drops,
    },
    sounds = sbz_audio.matter(),
})

core.register_node("sbz_meteorites:neutronium", {
    ui_category = { "nodes", "weird" },
    description = S("Neutronium"),
    tiles = { "neutronium.png" },
    paramtype = "light",
    light_source = 4,
    groups = { gravity = 300, matter = 1, charged = 1, attraction = 256 },
    sounds = sbz_audio.matter(),
})

core.register_node("sbz_meteorites:antineutronium", {
    ui_category = { "nodes", "weird" },
    description = S("Antineutronium"),
    tiles = { "neutronium.png^[invert:rgb" },
    paramtype = "light",
    light_source = 8,
    groups = { antigravity = 300, antimatter = 1, charged = 1, attraction = -256 },
    sounds = sbz_audio.antimatter(),
})

do -- Neutronium/Antineutronium swap recipes
    local CC = "sbz_resources:compressed_core_dust"
    local Ne = "sbz_meteorites:neutronium"
    local AN = "sbz_meteorites:antineutronium"

    core.register_craft({
        output = Ne,
        recipe = {
            { CC, CC, CC },
            { CC, AN, CC },
            { CC, CC, CC },
        },
    })

    core.register_craft({
        output = AN,
        recipe = {
            { CC, CC, CC },
            { CC, Ne, CC },
            { CC, CC, CC },
        },
    })
end

-- Remove meteorite nodes after a while so they do not pile up.
core.register_abm({
    nodenames = {
        "sbz_meteorites:meteoric_matter",
        "sbz_meteorites:meteoric_antimatter",
        "sbz_meteorites:meteoric_emittrium",
        "sbz_meteorites:meteoric_metal",
    },
    interval = decay.interval,
    chance = decay.chance,
    action = function(pos)
        local meta = core.get_meta(pos)
        local placed_at = meta:get_int("placed_at")

        if placed_at == 0 then
            meta:set_int("placed_at", os.time())
        elseif os.time() - placed_at >= decay.lifetime then
            core.remove_node(pos)
        end
    end,
})
