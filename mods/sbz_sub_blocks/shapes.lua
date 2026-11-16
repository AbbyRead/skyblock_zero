-- Nodeboxes and labels to describe shapes, along with legacy names.

local S = sbz_sub_blocks.S

local SHAPE_HUMAN_NAMES = {
    slab = S("Slab"),
    stair = S("Stair"),
    chevron = S("Chevron Shape"),
    corner = S("Stair Corner"),
    notched = S("Notched Block"),
    hinge = S('"Hinge" Shape'),
    checkered = S("Checkered Shape"),
    sconce = S('"Sconce" Shape'),
    step = S("Step"),
    boot = S('"Boot" Shape'),
    cubby = S('"Cubby" Shape'),
    clump = S("Clump"),
    hateful_bow = S('"Hateful Bow" Shape'),
    hedgehog = S('"Hedgehog" Shape'),
    triple_diagonal = S("Triple-Diagonal Clumps"),
    triple_notched = S("Triple-Notched Block"),
    triagonal = S("Triagonal Clumps"),
    triagonally_notched = S("Triagonally-Notched Block"),
    lefty = S('"Lefty" Shape'),
    righty = S('"Righty" Shape'),
    rabbit = S('"Rabbit" Shape'),
}

local OLD_SHAPE_NAMES = {
    corner = "stair_outer",
    notched = "stair_inner",
    chevron = "half_stair",
}

-- per-axis vertices
local CHAR_MAP = {
    ["+"] = 0.5,
    ["-"] = -0.5,
    ["0"] = 0.0,
}

-- Takes a string of symbols and returns a table of coordinate boxes
local function decode(str)
    local boxes = {}
    local current_box = {}

    -- Extract only the +, -, and 0 characters, ignoring commas and pipes
    for char in str:gmatch("[%+%-%0]") do
        table.insert(current_box, CHAR_MAP[char])

        -- Once we have 6 coordinates, save the box and start a new one
        if #current_box == 6 then
            table.insert(boxes, current_box)
            current_box = {}
        end
    end

    return boxes
end

-- Simplified nodebox notation
local NODE_BOXES = {
    slab = decode("---,+0+"),
    --   ______
    --  /\     \
    --  \ \_____\
    --   \/_____/

    stair = decode("---,+0+|-00,+++"),
    --    ______
    --   /\_____\
    --  / /____/
    --  \ \_____\
    --   \/_____/

    chevron = decode("---,000|--0,+0+"),
    --   ______
    --  /\__   \
    --  \/__/\__\
    --      \/__/

    corner = decode("---,+0+|-00,0++"),
    --       ___
    --   ___/\__\
    --  /\  \/__/
    --  \ \_____\
    --   \/_____/

    notched = decode("---,+0+|-00,+++|-0-,0+0"),
    --    ______
    --   /\___  \
    --  / /__/\__\
    --  \ \__\/  /
    --   \/_____/

    hinge = decode("0-0,+++|---,0+0"),
    --   _______
    --  /\______\
    --  \/______/
    --  /\______\
    --  \/______/

    checkered = decode("00-,++0|-00,0++|0-0,+0+|---,000"),
    -- hard to draw

    sconce = decode("-0-,0++|00-,++0|0-0,+0+"),
    --   ______
    --  /\___  \
    --  \/__/\__\
    --  /\__\/__/
    --  \/__/

    step = decode("---,+00"),
    --   _______
    --  /\______\
    --  \/______/

    boot = decode("000,+++|---,000|0-0,+0+"),
    --       ___
    --      /\__\
    --   ___\/__/
    --  /\______\
    --  \/______/

    cubby = decode("00-,+++|--0,+0+|---,000"),
    --    ______
    --   /\_____\
    --  /\/____/
    --  \/\_____\
    --   \/_____/

    clump = decode("0--,+00"),
    --   ___
    --  /\__\
    --  \/__/

    hateful_bow = decode("0-0,+0+|---,000"),
    --   ___
    --  /\__\___
    --  \/__/\__\
    --      \/__/

    hedgehog = decode("000,+++|--0,+0+|0--,+00"),
    --   ___
    --  /\  \___
    --  \ \_____\
    --  / /  ___/
    --  \/__/

    triple_diagonal = decode("000,+++|--0,00+|0--,+00"),
    --  ___
    -- /\__\___
    -- \/__/\__\
    -- /\__\/__/
    -- \/__/

    triple_notched = decode("-00,0++|-0-,++0|0-0,+0+|---,000"),
    -- hard to draw

    triagonal = decode("-00,0++|0--,+00"),
    --       ___
    --      /\__\
    --   ___\/__/
    --  /\__\
    --  \/__/

    triagonally_notched = decode("000,+++|-0-,++0|--0,+0+|---,000"),
    -- hard to draw

    lefty = decode("---,0+0|--0,+0+"),
    --      ___
    --     /\__\
    --   _/_/__/
    --  /\_____\
    --  \/_____/

    righty = decode("0-0,+++|---,00+"),
    --       ___
    --   ___/\__\
    --  /\  \/  /
    --  \ \__\_/
    --   \/__/

    rabbit = decode("000,+++|-0-,0+0|---,+0+"),
    --       ___
    --   ___/\__\
    --  /\/\__\_/
    --  \ \/__/__\
    --   \/______/
}

-- Built from NODE_BOXES (not hand-listed) so the two can't drift out of sync.
-- Sorted for deterministic output; order otherwise doesn't matter.
local SHAPE_LIST = {}
for shape in pairs(NODE_BOXES) do
    SHAPE_LIST[#SHAPE_LIST + 1] = shape
end
table.sort(SHAPE_LIST)

return {
    NODE_BOXES = NODE_BOXES,
    SHAPE_LIST = SHAPE_LIST,
    SHAPE_HUMAN_NAMES = SHAPE_HUMAN_NAMES,
    OLD_SHAPE_NAMES = OLD_SHAPE_NAMES,
}
