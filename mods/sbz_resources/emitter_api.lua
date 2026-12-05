--[[
    Emitter API

    Shared by every "mine me with a drill" node: Emitter, Movable Emitter, The Core,
    The Abyssal Core, Movable Muonium Emitter and Colorium Emitter.

    An emitter node is defined by two things:
      * a normal node definition (tiles, groups, ...), and
      * a *behavior* table describing what punching / right-clicking it does.

    Usage:
        sbz_api.emitter.register_node("mod:node", {
            description = S("Thing"),
            tiles = { "thing.png" },
            groups = { ... },
        }, {
            tool_required = true,
            hit = { sound = "mix_rubber_hit_noisy_gassy", gain = 0.3 },
            denied_message = S("Only tools or machines can mine this."),
            roll = function(ctx)
                ctx.give("sbz_resources:core_dust")
            end,
        })

    Behavior fields:
      tool_required      boolean. true: the wielded item needs the `core_drop_multi` group, otherwise
                         the puncher is denied (emitters). false: bare hands are fine and count as one
                         roll, but non-players are ignored (cores).
      hit                { sound, gain?, max_hear_distance?, pitch_min?, pitch_max? } played (debounced
                         and pitch-varied) when the hit is accepted.
      on_hit             fun(pos, puncher, multi) replaces `hit` for sounds that need custom handling.
      denied_sound       sound spec played when denied (default: honk).
      denied_hear_distance  default 4.
      denied_message     string shown to non-fake players when denied.
      roll               fun(ctx) called once per `core_drop_multi` level. Call ctx.give(item, count?).
      rare_drops         { { item, chance, announce? } } rolled once per level, `chance` is the "1 in N"
                         odds. announce(player_name, count) is called after delivery.
      defer_delivery     boolean. Add drops to the inventory on the next server step (engine workaround
                         that the cores needed).
      after              fun(ctx) called after rolling (achievements and the like).

    ctx fields: pos, puncher, multi, is_fake, give(item, count?).
]]

sbz_api.emitter = {}
local emitter = sbz_api.emitter

---@class sbz_api.EmitterHit
---@field sound string
---@field gain? number
---@field max_hear_distance? number
---@field pitch_min? number
---@field pitch_max? number

---@class sbz_api.EmitterCtx
---@field pos vector
---@field puncher ObjectRef
---@field multi integer
---@field is_fake boolean
---@field give fun(item: string, count?: integer)

---@class sbz_api.EmitterRareDrop
---@field item string
---@field chance integer
---@field announce? fun(player_name: string, count: integer)

---@class sbz_api.EmitterBehavior
---@field tool_required boolean
---@field hit? sbz_api.EmitterHit
---@field on_hit? fun(pos: vector, puncher: ObjectRef, multi: integer)
---@field denied_sound? table
---@field denied_hear_distance? number
---@field denied_message? string
---@field roll fun(ctx: sbz_api.EmitterCtx)
---@field rare_drops? sbz_api.EmitterRareDrop[]
---@field defer_delivery? boolean
---@field after? fun(ctx: sbz_api.EmitterCtx)

local DEFAULT_DENIED_SOUND = { name = "foley_annoying_honk", gain = 0.8, pitch = 0.9 }

local last_hit_time = {}

---Play a pitch-varied hit sound, at most once per 0.12s per player and position.
---@param pos vector
---@param player ObjectRef?
---@param hit sbz_api.EmitterHit
function emitter.play_varied_hit(pos, player, hit)
    local key = (player and player:is_player() and player:get_player_name() or "world") .. ":" .. core.pos_to_string(pos)
    local now = core.get_us_time() / 1e6
    if last_hit_time[key] and (now - last_hit_time[key]) < 0.12 then return end
    last_hit_time[key] = now

    sbz_audio.sound_play_natural(hit.sound, { pos = pos, max_hear_distance = hit.max_hear_distance or 4 }, {
        gain = hit.gain or 0.5,
        gain_min = 75,
        gain_max = 125,
        pitch_min = hit.pitch_min or 85,
        pitch_max = hit.pitch_max or 115,
        fade = 0.0,
    })
end

---Particles in a 1x1x1 box around a node.
---@param pos vector
---@param opts table Any particlespawner field, plus `texture`. Missing fields get emitter defaults.
function emitter.spawn_particles(pos, opts)
    local def = {
        amount = 5,
        time = 1,
        minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
        maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
        minvel = { x = -1, y = -1, z = -1 },
        maxvel = { x = 1, y = 1, z = 1 },
        minacc = { x = 0, y = 0, z = 0 },
        maxacc = { x = 0, y = 0, z = 0 },
        minexptime = 3,
        maxexptime = 5,
        minsize = 0.5,
        maxsize = 1.0,
        collisiondetection = false,
        vertical = false,
        glow = 10,
    }
    for k, v in pairs(opts) do
        def[k] = v
    end
    core.add_particlespawner(def)
end

---Ambient particles for a node, once per second.
---@param label string
---@param nodename string
---@param opts table Passed to emitter.spawn_particles.
function emitter.register_particle_abm(label, nodename, opts)
    core.register_abm({
        label = label,
        nodenames = { nodename },
        interval = 1,
        chance = 1,
        action = function(pos)
            emitter.spawn_particles(pos, opts)
        end,
    })
end

---Footstep/dug/place sounds shared by the gassy emitters. Returns a fresh table.
---@return table
function emitter.gassy_sounds()
    return {
        footstep = { name = "mix_gassy_quack_hit", gain = 0.2, pitch = 0.5, fade = 0.0 },
        dug = { name = "gen_fried_noise_explode", gain = 1.0, pitch = 1.0, fade = 0.0 },
        place = { name = "mix_gassy_quack_hit", gain = 1.0, pitch = 1.0, fade = 0.0 },
    }
end

---Craft that doubles a node by surrounding it with phlogiston.
---@param node_name string
---@param amount? integer Default 2.
function emitter.register_duplication_recipe(node_name, amount)
    local Ph = "sbz_resources:phlogiston"
    core.register_craft({
        output = node_name .. " " .. tostring(amount or 2),
        recipe = {
            { Ph, Ph, Ph },
            { Ph, node_name, Ph },
            { Ph, Ph, Ph },
        },
    })
end

---@param ctx sbz_api.EmitterCtx
---@param drops table<string, integer>
---@param rare table<integer, integer> index into behavior.rare_drops -> count
---@param behavior sbz_api.EmitterBehavior
local function deliver(ctx, drops, rare, behavior)
    local inv = ctx.puncher:get_inventory()
    if not inv then return end
    local pos = ctx.pos

    local function add(item, count)
        local leftover = inv:add_item("main", ItemStack(item .. " " .. count))
        if not leftover:is_empty() then core.add_item(pos, leftover) end
    end

    for item, count in pairs(drops) do
        add(item, count)
    end
    for i, count in pairs(rare) do
        local rare_def = behavior.rare_drops[i]
        add(rare_def.item, count)
        if rare_def.announce then rare_def.announce(ctx.puncher:get_player_name(), count) end
    end
end

---Build an on_punch / on_rightclick handler from a behavior table.
---@param behavior sbz_api.EmitterBehavior
---@return fun(pos: vector, node: table, puncher: ObjectRef)
function emitter.make_handler(behavior)
    return function(pos, _, puncher)
        if not puncher then return end

        local multi = core.get_item_group(puncher:get_wielded_item():get_name(), "core_drop_multi")

        if behavior.tool_required then
            if multi <= 0 then
                core.sound_play(
                    behavior.denied_sound or DEFAULT_DENIED_SOUND,
                    { pos = pos, max_hear_distance = behavior.denied_hear_distance or 4 }
                )
                if puncher.is_fake_player then return end
                if behavior.denied_message then
                    sbz_api.displayDialogLine(puncher:get_player_name(), behavior.denied_message)
                end
                return
            end
        else
            if not puncher:is_player() then return end
            if multi == 0 then multi = 1 end
        end

        if behavior.on_hit then
            behavior.on_hit(pos, puncher, multi)
        elseif behavior.hit then
            emitter.play_varied_hit(pos, puncher, behavior.hit)
        end

        local drops = {}
        local rare = {}
        local ctx = {
            pos = pos,
            puncher = puncher,
            multi = multi,
            is_fake = puncher.is_fake_player == true,
            give = function(item, count)
                drops[item] = (drops[item] or 0) + (count or 1)
            end,
        }

        for _ = 1, multi do
            behavior.roll(ctx)
            for i, rare_def in ipairs(behavior.rare_drops or {}) do
                if math.random(1, rare_def.chance) == 1 then rare[i] = (rare[i] or 0) + 1 end
            end
        end

        if behavior.after then behavior.after(ctx) end

        if behavior.defer_delivery then
            -- engine bug makes things weird... if you remove this, troubles may arise
            core.after(0, function()
                deliver(ctx, drops, rare, behavior)
            end)
        else
            deliver(ctx, drops, rare, behavior)
        end
    end
end

---Fill in the node fields every emitter shares and hook up the handler.
---Use this directly when the def needs wrapping (e.g. unifieddyes.def), otherwise use register_node.
---@param def table
---@param behavior sbz_api.EmitterBehavior
---@return table
function emitter.node_def(def, behavior)
    local handler = emitter.make_handler(behavior)
    def.sunlight_propagates = true
    def.paramtype = "light"
    def.light_source = def.light_source or 14
    def.walkable = true
    def.on_punch = handler
    def.on_rightclick = handler
    return def
end

---@param name string
---@param def table
---@param behavior sbz_api.EmitterBehavior
function emitter.register_node(name, def, behavior)
    core.register_node(name, emitter.node_def(def, behavior))
end
