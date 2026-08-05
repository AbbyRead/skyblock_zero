-- Shapes that would combine to make a full block.
-- This is for reference by the CNC and in recipes.
--stylua: ignore
local COMBO_INFO = {
    stair           = { count = 1, byproduct = "step", byproduct_count = 1 },
    chevron         = { count = 2, byproduct = "step", byproduct_count = 1 },
    corner          = { count = 1, byproduct = "chevron", byproduct_count = 1 },
    notched         = { count = 1, byproduct = "clump", byproduct_count = 1 },
    boot            = { count = 1, byproduct = "cubby", byproduct_count = 1 },
    triple_diagonal = { count = 1, byproduct = "triple_notched", byproduct_count = 1 },
    triagonal       = { count = 1, byproduct = "triagonally_notched", byproduct_count = 1 },
    rabbit          = { count = 1, byproduct = "hateful_bow", byproduct_count = 1 },
}

-- The fraction of a whole block that each sub-block shape takes up.
local RECIPE_FRACTION = {
    slab = { 1, 2 },
    hinge = { 1, 2 },
    checkered = { 1, 2 },
    sconce = { 1, 2 },
    hedgehog = { 1, 2 },
    lefty = { 1, 2 },
    righty = { 1, 2 },
    step = { 1, 4 },
    hateful_bow = { 1, 4 },
    triagonal = { 1, 4 },
    clump = { 1, 8 },
    chevron = { 3, 8 },
    boot = { 3, 8 },
    triple_diagonal = { 3, 8 },
    stair = { 3, 4 },
    triagonally_notched = { 3, 4 },
    rabbit = { 3, 4 },
    corner = { 5, 8 },
    cubby = { 5, 8 },
    triple_notched = { 5, 8 },
    notched = { 7, 8 },
}

-- Register recipes that combine two complementary shapes back into a full block
local function register_combo_recipe(node_name, shape_suffix, sub_block_name, registered_combos)
    local combo = COMBO_INFO[shape_suffix]
    if not combo then return end

    local complement_name = node_name .. "_" .. combo.byproduct
    local both_exist = core.registered_items[sub_block_name] and core.registered_items[complement_name]
    if not both_exist then return end

    -- Order-independent deduplication key, since either shape in the pair
    -- may already be processed (and thus reach this point) first.
    local key
    if sub_block_name < complement_name then
        key = sub_block_name .. "|" .. complement_name
    else
        key = complement_name .. "|" .. sub_block_name
    end
    if registered_combos[key] then return end
    registered_combos[key] = true

    -- Distribute amounts across recipe spaces
    local recipe = {}
    for _ = 1, combo.count do
        recipe[#recipe + 1] = sub_block_name
    end
    for _ = 1, combo.byproduct_count do
        recipe[#recipe + 1] = complement_name
    end

    core.register_craft({
        type = "shapeless",
        output = node_name .. " 1",
        recipe = recipe,
    })
end

-- Parse a node's `recycle_into` itemstring (e.g. "sbz_resources:matter_dust 8")
-- into an item name and amount. Returns nil if the node has no recycle_into,
-- or if its recycle_type requires special handling (e.g. grinding),
-- since all we're doing here is adding shapeless craft recipes.
local function get_recycle_into_craftitem(node_def)
    local recycle_type = node_def.recycle_type
    --stylua: ignore
    local normal_recycling =
       recycle_type == nil
    or recycle_type == "normal"
    or recycle_type == "regular"
    if not normal_recycling then return nil end

    local craftitem = node_def.recycle_into
    if craftitem == nil or craftitem == "" then return nil end

    local craftitem_stack = ItemStack(craftitem)
    local craftitem_name = craftitem_stack:get_name()
    local craftitem_amount = craftitem_stack:get_count()
    return craftitem_name, craftitem_amount
end

-- Register a recipe that recovers a proportional share of the full node's
-- original crafting components from a single sub-block shape, e.g. one
-- stair (3/4 of a block) yields 3/4 of the block's recycle_into amount.
-- No-op if the craftitem amount doesn't evenly divide by the denominator.
local function register_recycle_into_craftitem(sub_block_name, craftitem_name, craftitem_amount, numerator, denominator)
    if craftitem_amount < denominator or craftitem_amount % denominator ~= 0 then return end

    local output_amount = numerator * (craftitem_amount / denominator)
    core.register_craft({
        output = craftitem_name .. " " .. tostring(output_amount),
        recipe = { { sub_block_name } },
    })
end

-- Register recipes that recombine `denominator` copies of the
-- sub-block shape (splayed out individually in the grid) back into
-- `numerator` whole blocks. `multiplier` allows bulk processing.
-- For denominator 2 (e.g., slabs): registers 2-, 4-, 6-, and 8-input recipes.
-- For denominator 4 (e.g., steps): registers 4- and 8-input recipes.
-- For denominator 8 (e.g., clumps): registers 8-input recipes.
local function register_fractional_recombines(node_name, sub_block_name, numerator, denominator)
    local max_multiplier = math.floor(8 / denominator)

    for multiplier = 1, max_multiplier do
        local recipe = {}
        for i = 1, denominator * multiplier do
            recipe[i] = sub_block_name
        end
        core.register_craft({
            type = "shapeless",
            output = node_name .. " " .. tostring(numerator * multiplier),
            recipe = recipe,
        })
    end
end

-- Register back-crafting recipes for a given shape being used as input.
-- The caller should create one fresh {} per full node and pass it into
-- every register_backcraft call for that node's shapes to build it out.
local function register_backcraft(node_name, shape_suffix, sub_block_name, registered_combos)
    register_combo_recipe(node_name, shape_suffix, sub_block_name, registered_combos)

    local info = RECIPE_FRACTION[shape_suffix]
    if not info then return end
    local numerator, denominator = info[1], info[2]

    local node_def = ItemStack(node_name):get_definition() or {}
    local craftitem_name, craftitem_amount = get_recycle_into_craftitem(node_def)
    if craftitem_name then
        register_recycle_into_craftitem(sub_block_name, craftitem_name, craftitem_amount, numerator, denominator)
    end

    register_fractional_recombines(node_name, sub_block_name, numerator, denominator)
end

-- Register back-crafting recipes for every shape of a given full node.
-- Owns the registered_combos dedup table internally so callers don't need
-- to know it exists.
local function register_backcrafts_for_node(node_name, shape_list)
    local registered_combos = {}
    for _, shape in ipairs(shape_list) do
        register_backcraft(node_name, shape, node_name .. "_" .. shape, registered_combos)
    end
end

return {
    register_backcraft = register_backcraft,
    register_backcrafts_for_node = register_backcrafts_for_node,
    RECIPE_FRACTION = RECIPE_FRACTION,
}
