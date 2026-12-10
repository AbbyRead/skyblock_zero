local registry = ...

local M = {}

local MAX_HEIGHT = 40
local DEFAULT_SPACING = 2
local MAX_SPACING = 8
local BATCH_MAX = 200
local TIME_BUDGET_US = 15000
local EMERGE_TIMEOUT = 30
local CHAT_ERROR_LIMIT = 15
local CHAT_MSG_LIMIT = 200

local VALID_DRAWTYPES = {}
for _, dt in ipairs({
    "normal", "liquid", "glasslike", "glasslike_framed", "glasslike_framed_optional", "allfaces",
    "allfaces_optional", "torchlike", "signlike", "plantlike", "firelike", "fencelike", "raillike", "nodebox",
    "mesh", "plantlike_rooted",
}) do
    VALID_DRAWTYPES[dt] = true
end

---Split "[filter] [spacing]"; a trailing number is the spacing.
---@param param string
---@return string? filter
---@return number|string spacing_or_error
function M.parse_param(param)
    local tokens = {}
    for tok in param:gmatch("%S+") do
        tokens[#tokens + 1] = tok
    end
    local spacing
    if tonumber(tokens[#tokens]) then spacing = tonumber(table.remove(tokens)) end
    if #tokens > 1 then return nil, "Usage: /node_grid [filter] [spacing]" end
    spacing = spacing or DEFAULT_SPACING
    if spacing ~= math.floor(spacing) or spacing < 1 or spacing > MAX_SPACING then
        return nil, "Spacing must be an integer from 1 to " .. MAX_SPACING
    end
    return tokens[1] or "", spacing
end

---Return whether a node can be placed in the grid.
---@param name string
---@param def table
---@return boolean
function M.placeable(name, def)
    if name == "" or name == "air" or name == "ignore" then return false end
    if def.liquidtype == "flowing" then return false end
    return VALID_DRAWTYPES[def.drawtype or "normal"] == true
end

---Pick chain length and chains-per-row so the grid footprint is smallest.
---Chains start on a square lattice and each step is (+1,+1,+1).
---@param count integer
---@param spacing integer
---@return {len: integer, width: integer, chains: integer, extent: integer}
function M.layout(count, spacing)
    local best
    for len = 1, math.min(MAX_HEIGHT, math.max(count, 1)) do
        local chains = math.ceil(count / len)
        local width = math.ceil(math.sqrt(chains))
        local extent = (width - 1) * spacing + len
        if not best or extent < best.extent or (extent == best.extent and len > best.len) then
            best = { len = len, width = width, chains = chains, extent = extent }
        end
    end
    return best or { len = 1, width = 1, chains = 0, extent = 1 }
end

---Return the offset from the grid origin of the i-th node (1-based).
---@param layout table
---@param spacing integer
---@param i integer
---@return integer dx
---@return integer dy
---@return integer dz
function M.offset(layout, spacing, i)
    local idx = i - 1
    local chain = math.floor(idx / layout.len)
    local step = idx % layout.len
    local cx = chain % layout.width
    local cz = math.floor(chain / layout.width)
    return cx * spacing + step, step, cz * spacing + step
end

if not core then return M end

assert(registry, "node_grid.lua needs the dump_registry module")

local S = core.get_translator("sbz_devtools")

local POS_FILE = "/node_grid_positions.txt"
local LOG_FILE = "/node_grid_errors.log"

---@type vector[]
local placed = {}
local run -- active placement run, nil when idle
local clearing = false

local function say(name, msg)
    core.chat_send_player(name, "[node_grid] " .. msg)
end

---@param err any
---@return string
local function short(err)
    return (tostring(err):match("^[^\n]*"):sub(1, CHAT_MSG_LIMIT))
end

local function save_positions()
    local lines = {}
    for i, p in ipairs(placed) do
        lines[i] = p.x .. " " .. p.y .. " " .. p.z
    end
    core.safe_file_write(core.get_worldpath() .. POS_FILE, table.concat(lines, "\n") .. "\n")
end

local function load_positions()
    local f = io.open(core.get_worldpath() .. POS_FILE, "r")
    if not f then return end
    for line in f:lines() do
        local x, y, z = line:match("^(-?%d+) (-?%d+) (-?%d+)$")
        if x then placed[#placed + 1] = vector.new(tonumber(x), tonumber(y), tonumber(z)) end
    end
    f:close()
end

---@param list {name: string, err: string}[]
---@param header string
---@return string
local function format_errors(list, header)
    local out = { header }
    for _, e in ipairs(list) do
        out[#out + 1] = e.name .. ": " .. e.err
    end
    return table.concat(out, "\n")
end

---@param name string
---@param list {name: string, err: string}[]
---@param what string
local function report_errors(name, list, what)
    if #list == 0 then return end
    say(name, #list .. " " .. what .. " error(s):")
    for i = 1, math.min(#list, CHAT_ERROR_LIMIT) do
        say(name, "  " .. list[i].name .. ": " .. short(list[i].err))
    end
    if #list > CHAT_ERROR_LIMIT then
        say(name, "  ... and " .. (#list - CHAT_ERROR_LIMIT) .. " more, see " .. LOG_FILE)
    end
end

local function finish(r)
    run = nil
    save_positions()

    local header = ("node_grid %s filter=%q spacing=%d placed=%d/%d occupied=%d on_construct_errors=%d"):format(
        os.date("%Y-%m-%d %H:%M:%S"),
        r.filter,
        r.spacing,
        #placed,
        r.total,
        r.occupied,
        #r.errors
    )
    core.safe_file_write(core.get_worldpath() .. LOG_FILE, format_errors(r.errors, header) .. "\n")

    say(
        r.player,
        ("Done: placed %d of %d nodes (occupied/unloaded spots skipped: %d, on_construct errors: %d)."):format(
            #placed,
            r.total,
            r.occupied,
            #r.errors
        )
    )
    report_errors(r.player, r.errors, "on_construct")
    say(r.player, "Log: <world>" .. LOG_FILE .. ". Remove everything with /node_grid_clear.")
end

---Place the i-th node of a run.
local function place_one(r, i)
    local name = r.names[i]
    local dx, dy, dz = M.offset(r.layout, r.spacing, i)
    local pos = vector.new(r.origin.x + dx, r.origin.y + dy, r.origin.z + dz)

    if core.get_node(pos).name ~= "air" then
        r.occupied = r.occupied + 1
        return
    end

    -- swap_node skips on_construct; set_node would run it unprotected (a Lua error is fatal).
    core.swap_node(pos, { name = name })
    placed[#placed + 1] = pos

    local construct = core.registered_nodes[name].on_construct
    if construct then
        local ok, err = pcall(construct, vector.copy(pos))
        if not ok then r.errors[#r.errors + 1] = { name = name, err = tostring(err) } end
    end
end

local function place_step(r)
    if r ~= run then return end

    local t0 = core.get_us_time()
    local n = 0
    while r.next <= r.total do
        place_one(r, r.next)
        r.next = r.next + 1
        n = n + 1
        if n >= BATCH_MAX or core.get_us_time() - t0 > TIME_BUDGET_US then break end
    end

    local pct = math.floor(100 * (r.next - 1) / r.total)
    if r.next <= r.total and pct >= r.report_at then
        say(r.player, ("Placing... %d%% (%d/%d)"):format(pct, r.next - 1, r.total))
        r.report_at = pct - pct % 25 + 25
        save_positions()
    end

    if r.next > r.total then
        finish(r)
    else
        core.after(0, place_step, r)
    end
end

local function start_placing(r)
    if r ~= run or r.started then return end
    r.started = true
    say(r.player, "Area ready, placing " .. r.total .. " nodes...")
    place_step(r)
end

core.register_chatcommand("node_grid", {
    description = S(
        "Place every player-accessible node near you in diagonal chains. Filter is a modname or name "
            .. "substring; a trailing number sets the spacing between chains (1-8, default 2). "
            .. "Undo with /node_grid_clear. Debugging only."
    ),
    params = "[filter] [spacing]",
    privs = { server = true },
    func = function(name, param)
        local filter, spacing = M.parse_param(param)
        if not filter then return false, spacing end
        ---@cast spacing integer

        local player = core.get_player_by_name(name)
        if not player then return false, "This command needs an online player." end
        if run or clearing then return false, "A node_grid job is still running." end
        if #placed == 0 then load_positions() end
        if #placed > 0 then return false, "A grid exists already, run /node_grid_clear first." end

        local names, unplaceable = {}, 0
        for _, node_name in ipairs(registry.accessible_nodes()) do
            if filter == "" or node_name:find(filter, 1, true) then
                if M.placeable(node_name, core.registered_nodes[node_name]) then
                    names[#names + 1] = node_name
                else
                    unplaceable = unplaceable + 1
                end
            end
        end
        if #names == 0 then return false, "No placeable nodes match the filter." end

        local layout = M.layout(#names, spacing)
        local ppos = vector.round(player:get_pos())
        local half = math.floor(layout.extent / 2)
        local origin = vector.new(ppos.x - half, ppos.y + 2, ppos.z - half)
        local maxp = vector.new(origin.x + layout.extent, origin.y + layout.len, origin.z + layout.extent)

        local r = {
            player = name,
            filter = filter,
            spacing = spacing,
            names = names,
            total = #names,
            layout = layout,
            origin = origin,
            next = 1,
            report_at = 25,
            occupied = 0,
            errors = {},
            started = false,
        }
        run = r

        core.emerge_area(origin, maxp, function(_, action, remaining)
            if action == core.EMERGE_ERRORED or action == core.EMERGE_CANCELLED then r.emerge_failed = true end
            if remaining == 0 then start_placing(r) end
        end)
        core.after(EMERGE_TIMEOUT, function()
            if run == r and not r.started then
                say(name, "Emerge timed out, placing anyway.")
                start_placing(r)
            end
        end)

        local msg = "[node_grid] %d nodes (%d unplaceable skipped), %d chains of up to %d, "
            .. "%dx%dx%d area from %s. Loading area..."
        return true,
            msg:format(
                #names,
                unplaceable,
                layout.chains,
                layout.len,
                layout.extent,
                layout.len,
                layout.extent,
                vector.to_string(origin)
            )
    end,
})

local function clear_step(player, state)
    local t0 = core.get_us_time()
    local n = 0
    while state.next <= #state.list do
        local pos = state.list[state.next]
        state.next = state.next + 1

        local node = core.get_node(pos)
        if node.name == "ignore" then
            state.unloaded = state.unloaded + 1
        elseif node.name ~= "air" then
            local destruct = core.registered_nodes[node.name] and core.registered_nodes[node.name].on_destruct
            if destruct then
                local ok, err = pcall(destruct, vector.copy(pos))
                if not ok then state.errors[#state.errors + 1] = { name = node.name, err = tostring(err) } end
            end
            -- swap_node leaves meta and timers behind.
            core.get_meta(pos):from_table({})
            core.get_node_timer(pos):stop()
            core.swap_node(pos, { name = "air" })
            state.removed = state.removed + 1
        end

        n = n + 1
        if n >= BATCH_MAX or core.get_us_time() - t0 > TIME_BUDGET_US then break end
    end

    if state.next <= #state.list then
        core.after(0, clear_step, player, state)
        return
    end

    clearing = false
    os.remove(core.get_worldpath() .. POS_FILE)
    say(
        player,
        ("Cleared %d nodes (unloaded spots skipped: %d, on_destruct errors: %d)."):format(
            state.removed,
            state.unloaded,
            #state.errors
        )
    )
    report_errors(player, state.errors, "on_destruct")
end

core.register_chatcommand("node_grid_clear", {
    description = S("Remove the nodes placed by /node_grid (cancels a running placement). Debugging only."),
    privs = { server = true },
    func = function(name)
        if clearing then return false, "Already clearing." end
        run = nil
        if #placed == 0 then load_positions() end
        if #placed == 0 then return false, "Nothing to clear." end

        local state = { list = placed, next = 1, removed = 0, unloaded = 0, errors = {} }
        placed = {}
        clearing = true
        clear_step(name, state)
        return true, "[node_grid] Clearing " .. #state.list .. " positions..."
    end,
})

return M
