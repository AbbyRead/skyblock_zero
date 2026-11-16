-- Turns doc code blocks into runnable examples.

local gui = flow.widgets
local M = {}

local FALLBACK_TEXTURE = "air.png"

-- Set by the viewer: function(player) that redraws the pager's form.
M.refresh = nil

-- Starting ctx for examples that need one the docs do not show.
local START_CTX = {
    { file = "huds.md", match = "ctx.score", ctx = { score = 42 } },
}

local function noop() end

local function fallback_item()
    local names = {}
    for name, def in pairs(core.registered_nodes) do
        if name ~= "air" and name ~= "ignore" and name ~= "unknown" and (def.description or "") ~= "" then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names[1] or "unknown"
end

local function find_mesh()
    local names = {}
    for name, def in pairs(core.registered_nodes) do
        if def.drawtype == "mesh" and def.mesh then names[#names + 1] = name end
    end
    table.sort(names)
    local def = names[1] and core.registered_nodes[names[1]]
    return def and def.mesh
end

-- Skyblock Zero textures the docs use
local KNOWN_TEXTURES = {
    ["emittrium_block_bouncy.png"] = true,
    ["neutron_emitter_on.png"] = true,
    ["the_core.png"] = true,
    ["dust.png"] = true,
    ["pencil.png"] = true,
    ["phlogiston_blob.png"] = true,
    ["uranium_ore.png"] = true,
}

-- Keep textures the game can resolve, replace doc placeholders.
local function fix_texture(name)
    if name == FALLBACK_TEXTURE or KNOWN_TEXTURES[name] then return name end
    local mod = name:match("^([%w]+)_")
    if mod and core.get_modpath(mod) then return name end
    return FALLBACK_TEXTURE
end

-- Source tweaks so sizes and positions make sense in the pager. An entry
-- applies to a doc file when the code contains `match`. Each edit replaces the
-- first plain-text occurrence of its first value with its second.
-- The docs are written so that their examples look right as they are, so this
-- is empty. Add entries here only for examples that cannot be fixed in the docs.
local ADJUST = {
    -- {
    --     file = "layout-elements.md", match = "gui.Spacer {},",
    --     edits = {{"gui.HBox {\n", "gui.HBox {\n    min_w = 12,\n"}},
    -- },
}

-- Return the adjusted code and whether anything changed.
local function adjust_code(example)
    local code, changed = example.code, false
    for _, adj in ipairs(ADJUST) do
        if adj.file == example.file and code:find(adj.match, 1, true) then
            for _, edit in ipairs(adj.edits) do
                local from, to = code:find(edit[1], 1, true)
                if from then
                    code = code:sub(1, from - 1) .. edit[2] .. code:sub(to + 1)
                    changed = true
                else
                    core.log(
                        "warning",
                        ("[flow_docs_examples] %s:%d: adjustment" .. " no longer matches"):format(
                            example.file,
                            example.line
                        )
                    )
                end
            end
        end
    end
    return code, changed
end

local function adapt_source(code)
    -- The docs fetch a player that only exists in the playground (or in
    -- singleplayer). Use the viewing player instead.
    code = code:gsub('core%.get_player_by_name%("([%w_]+)"%)', function(name)
        if name == "current_player" or name == "playground" or name == "singleplayer" then return "player" end
    end)
    code = code:gsub("([\"'])([%w_%-]+%.png)%1", function(q, name)
        return q .. fix_texture(name) .. q
    end)
    code = code:gsub('(item_name%s*=%s*)"([^"]+)"', function(pre, name)
        if core.registered_items[name] then return end
        return pre .. '"' .. fallback_item() .. '"'
    end)
    code = code:gsub('"model%.obj"', function()
        local mesh = find_mesh()
        return mesh and ('"' .. mesh .. '"') or nil
    end)
    return code
end

-- Return "form" (defines a flow form), "expr" (an element expression), or
-- "snippet" (code with no UI of its own).
local function classify(code)
    if code:find("flow.make_gui", 1, true) then return "form" end
    for line in code:gmatch("[^\n]+") do
        if not (line:match("^%s*%-%-") or line:match("^%s*$") or line:match("^local gui%s*=")) then
            return line:match("^gui%.%u") and "expr" or "snippet"
        end
    end
    return "snippet"
end

local function add_return(code)
    local lines = {}
    for line in (code .. "\n"):gmatch("(.-)\n") do
        lines[#lines + 1] = line
    end
    for i, line in ipairs(lines) do
        if not (line:match("^%s*%-%-") or line:match("^%s*$") or line:match("^local gui%s*=")) then
            lines[i] = "return " .. line
            break
        end
    end
    return (table.concat(lines, "\n"):gsub(",%s*$", ""))
end

-- Core functions that must not run for real inside an example.
local IGNORED = { after = true, show_formspec = true, close_formspec = true }

-- Wraps the viewing player. Forwards to the real player but records formspec
-- prepends so the viewer can apply and undo them.
local function stand_in(player, captured)
    local own = {}
    function own.set_formspec_prepend(_, text)
        captured.prepend = text
    end
    return setmetatable({}, {
        __index = function(_, key)
            if own[key] then return own[key] end
            local value = player[key]
            if type(value) == "function" then
                return function(_, ...)
                    return value(player, ...)
                end
            end
            return value
        end,
    })
end

-- Sandbox that records forms and ignores registrations and show calls.
local function make_env(captured, player)
    local function make_gui(build)
        local real = flow.make_gui(build)
        captured.build = build
        local proxy = { _build = build }
        local function remember(_, _, ctx)
            captured.ctx = ctx
        end
        -- Redraw the pager's own form, as the real update functions would.
        local function refresh()
            if M.refresh and player then M.refresh(player) end
        end
        proxy.show, proxy.set_as_inventory_for = remember, remember
        proxy.show_hud = remember
        proxy.update = function()
            refresh()
        end
        proxy.update_where = function(_, func)
            if func(player, captured.current_ctx or {}) then refresh() end
        end
        proxy.close, proxy.close_hud, proxy.unset_as_inventory_for = noop, noop, noop
        function proxy.embed(_, fields)
            return real:embed(fields)
        end
        -- Skip real rendering to keep flow's per-player state untouched.
        function proxy.render_to_formspec_string()
            return "", function()
                return false
            end, { w = 1, h = 1, formspec_version = 7 }
        end
        return proxy
    end

    local flow_proxy = setmetatable({ make_gui = make_gui }, { __index = flow })
    local core_proxy = setmetatable({}, {
        __index = function(_, key)
            if IGNORED[key] or key:find("^register_") then return noop end
            return core[key]
        end,
    })
    return setmetatable({
        flow = flow_proxy,
        core = core_proxy,
        minetest = core_proxy,
        gui = gui,
        player = player and stand_in(player, captured),
    }, { __index = _G })
end

function M.prepare(block)
    return {
        kind = classify(block.code),
        code = block.code,
        file = block.file,
        line = block.line,
        title = block.path,
        id = block.id,
    }
end

local function describe(value, names)
    local t = type(value)
    if t == "string" then
        return ("%q"):format(value)
    elseif t == "function" then
        return "function() ... end"
    elseif names[value] then
        return names[value]
    elseif t == "table" or t == "userdata" then
        return "<" .. t .. ">"
    end
    return tostring(value)
end

-- Sandbox where unknown globals (my_gui, hud, ...) record method calls.
local function make_snippet_env(player, ctx, calls)
    local names = { [player] = "player", [ctx] = "ctx" }
    local env = make_env({}, player)
    env.player, env.ctx = player, ctx

    local function recorder(name)
        local obj = {}
        names[obj] = name
        return setmetatable(obj, {
            __index = function(_, method)
                return function(_, ...)
                    local args = {}
                    for i = 1, select("#", ...) do
                        args[i] = describe((select(i, ...)), names)
                    end
                    calls[#calls + 1] = ("%s:%s(%s)"):format(name, method, table.concat(args, ", "))
                end
            end,
        })
    end

    return setmetatable(env, {
        __index = function(_, key)
            local value = rawget(_G, key)
            if value == nil then
                value = recorder(key)
                rawset(env, key, value)
            end
            return value
        end,
    })
end

-- Show a code-only snippet with the calls it makes when run.
local function snippet_builder(example, src, name)
    local chunk = assert(loadstring(src, name))
    return function(player, ctx)
        local calls = {}
        setfenv(chunk, make_snippet_env(player, ctx, calls))
        local ok, err = pcall(chunk)
        if not ok then calls[#calls + 1] = "Error: " .. tostring(err) end
        return gui.VBox({
            gui.Label({ label = "This snippet has no UI. Its code:" }),
            gui.Label({ label = example.code }),
            gui.Label({ label = "Calls recorded when it runs:" }),
            gui.Label({ label = #calls > 0 and table.concat(calls, "\n") or "(none)" }),
        })
    end
end

-- Return build(player, ctx) -> root element, the starting ctx (or nil), and
-- a table of extras: adjusted (code was tweaked) and prepend (formspec prepend
-- the example sets for the player).
function M.instantiate(example, player)
    local code, adjusted = adjust_code(example)
    local src = adapt_source(code)
    local name = ("=%s:%d"):format(example.file, example.line)
    local captured = {}
    local env = make_env(captured, player)
    local extras = { adjusted = adjusted }

    local start
    for _, fix in ipairs(START_CTX) do
        if fix.file == example.file and example.code:find(fix.match, 1, true) then start = fix.ctx end
    end

    if example.kind == "form" then
        local chunk = assert(loadstring(src, name))
        setfenv(chunk, env)
        chunk()
        local build = assert(captured.build, "the example never calls flow.make_gui")
        extras.prepend = captured.prepend

        -- Keep the ctx of the latest draw for update_where() callbacks.
        local user_build = build
        build = function(player_obj, ctx)
            captured.current_ctx = ctx
            return user_build(player_obj, ctx)
        end

        -- Show what the outer formspec adds around the form.
        if example.code:find("render_to_formspec_string", 1, true) then
            local inner = build
            build = function(player_obj, ctx)
                return gui.VBox({
                    gui.Label({ label = "This label belongs to the outer formspec" }),
                    inner(player_obj, ctx),
                })
            end
        end
        return build, captured.ctx or start, extras
    end

    if example.kind == "snippet" then return snippet_builder(example, src, name), start, extras end

    local chunk = assert(loadstring(add_return(src), name))
    setfenv(chunk, env)

    -- "..." in the docs stands for more list entries.
    local fill = { "Second value", "Value 3", "..." }
    if src:find("textures%s*=%s*{[^}]*%.%.%.") then fill = {} end

    -- Like the playground template, the code can use player and ctx.
    return function(player_obj, ctx)
        env.player, env.ctx = player_obj, ctx
        local res = { chunk(unpack(fill)) }
        if #res == 1 then return res[1] end
        return gui.VBox(res)
    end,
        start,
        extras
end

return M
