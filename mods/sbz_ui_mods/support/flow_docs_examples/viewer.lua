-- The example pager form.

local gui = flow.widgets
local docs = dofile(core.get_modpath("flow_docs_examples") .. "/docs.lua")
local loader = dofile(core.get_modpath("flow_docs_examples") .. "/loader.lua")
local demos = dofile(core.get_modpath("flow_docs_examples") .. "/demos.lua")

local M = {}

-- Options that only work on the root element, so they move to the wrapper.
local HOISTED = {
    "window_position",
    "window_anchor",
    "window_padding",
    "no_prepend",
    "bgcolor",
    "fbgcolor",
    "bg_fullscreen",
    "bgimg",
    "bgimg_middle",
    "on_quit",
}

local BTN_SIZE = 1
local BTN_GAP = 0.3
local CHAR_WIDTH = 0.21

local examples = {}
local last_index = {}
local saved_prepend = {}
local viewer

function M.reload()
    local flow_path = core.get_modpath("flow")
    local docs_dir = core.settings:get("flow_docs_examples.docs_dir") or (flow_path .. "/docs")
    examples = {}
    for _, block in ipairs(docs.load(flow_path, docs_dir)) do
        examples[#examples + 1] = loader.prepare(block)
    end
    core.log("action", ("[flow_docs_examples] %d examples loaded from %s"):format(#examples, docs_dir))
end

function M.count()
    return #examples
end

local function wrap_text(text, width, max_lines)
    local lines = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        while #line > width do
            lines[#lines + 1] = line:sub(1, width)
            line = line:sub(width + 1)
        end
        lines[#lines + 1] = line
    end
    while #lines > max_lines do
        lines[#lines] = nil
    end
    return table.concat(lines, "\n")
end

local function error_panel(message)
    return gui.VBox({
        min_w = 8,
        gui.Label({ label = "This example could not be shown:" }),
        gui.Label({ label = wrap_text(tostring(message), 60, 8) }),
    })
end

-- Apply a formspec prepend set by an example, or restore the player's own.
local function apply_prepend(player, text)
    local name = player:get_player_name()
    if text then
        if saved_prepend[name] == nil then saved_prepend[name] = player:get_formspec_prepend() end
        player:set_formspec_prepend(text)
    elseif saved_prepend[name] ~= nil then
        player:set_formspec_prepend(saved_prepend[name])
        saved_prepend[name] = nil
    end
end

core.register_on_leaveplayer(function(player)
    saved_prepend[player:get_player_name()] = nil
end)

local function visit(player, ctx, index)
    index = (index - 1) % #examples + 1

    -- Reset example state but keep the table identity flow relies on.
    for key in pairs(ctx) do
        if key ~= "form" then ctx[key] = nil end
    end
    for key in pairs(ctx.form or {}) do
        ctx.form[key] = nil
    end

    local state = { index = index, show_source = false }
    ctx.fde = state
    last_index[player:get_player_name()] = index

    apply_prepend(player, nil)
    local ok, build, start, extras = pcall(loader.instantiate, examples[index], player)
    if not ok then
        state.error = build
        return
    end
    state.build = build
    state.adjusted = extras.adjusted
    apply_prepend(player, extras.prepend)
    for key, value in pairs(start or {}) do
        ctx[key] = value
    end

    -- Catch layout and formspec errors now rather than in flow's event code.
    local rendered, err = pcall(viewer.render_to_formspec_string, viewer, player, ctx, true)
    if not rendered then state.error = err end
end

local function step(delta)
    return function(player, ctx)
        visit(player, ctx, ctx.fde.index + delta)
        return true
    end
end

local function arrow(name, label, x, on_event)
    return gui.Container({
        w = 0,
        h = 0,
        align_v = "center",
        gui.Button({
            name = name,
            label = label,
            on_event = on_event,
            x = x,
            y = -BTN_SIZE / 2,
            w = BTN_SIZE,
            h = BTN_SIZE,
            style = { noclip = true },
        }),
    })
end

local function toggle_source()
    return function(player, ctx)
        ctx.fde.show_source = not ctx.fde.show_source
        return true
    end
end

local function caption(text, show_source, on_toggle)
    local longest, count = 0, 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        longest = math.max(longest, #line)
        count = count + 1
    end
    return gui.Container({
        w = 0,
        h = 0,
        align_v = "end",
        gui.Box({
            x = -2,
            y = 1,
            w = 17,
            h = 1,
            color = "#000000B0",
            style = { noclip = true },
        }),
        gui.Label({
            x = -1,
            y = 1.2,
            w = 15,
            h = 2,
            label = text,
            style = { noclip = true },
        }),
        gui.Button({
            x = -3,
            y = -1,
            w = 1.2,
            h = 1,
            label = show_source and "Demo" or "Code",
            on_event = on_toggle,
            style = { noclip = true },
        }),
    })
end

-- Wrap the example so it keeps its exact size, with controls outside it.
local function frame(root, text, nav_enabled, show_source, on_toggle)
    local outer = gui.HBox({ padding = 0, spacing = 0 })
    for _, key in ipairs(HOISTED) do
        outer[key] = root[key]
        root[key] = nil
    end
    outer.window_padding = outer.window_padding or { x = 0.1, y = 0.1 }

    -- Undo any prepend the example set, then run the example's own handler.
    local example_quit = outer.on_quit
    outer.on_quit = function(player, ctx)
        apply_prepend(player, nil)
        if example_quit then return example_quit(player, ctx) end
    end
    root.padding = root.padding or 0.3

    outer[1] = arrow("fde_prev", "<", -(BTN_SIZE + BTN_GAP), step(-1))
    outer[2] = caption(text, show_source, on_toggle)
    outer[3] = root
    outer[4] = arrow("fde_next", ">", BTN_GAP, step(1))
    return outer
end

viewer = flow.make_gui(function(player, ctx)
    local state = ctx.fde
    local example = examples[state.index]

    local root
    if state.show_source then
        root = gui.VBox({
            gui.Label({ label = "Original Source: " .. example.file .. ":" .. example.line }),
            gui.Textarea({
                w = 15,
                h = 8,
                name = "fde_source_code",
                label = "",
                default = example.code,
            }),
        })
        local text = ("%d/%d  %s\n%s:%d  [source view]"):format(
            state.index,
            #examples,
            example.id,
            example.file,
            example.line
        )
        return frame(root, text, true, state.show_source, toggle_source())
    end

    if state.error then
        root = error_panel(state.error)
    else
        local ok, result = pcall(state.build, player, ctx)
        if not ok then
            root = error_panel(result)
        elseif type(result) ~= "table" then
            root = error_panel("The build function returned no element.")
        else
            root = result
        end
    end

    local is_demo
    root, is_demo = demos.wrap(root)

    local notes = {}
    if is_demo then
        notes[#notes + 1] = "+demo element"
    elseif example.kind == "snippet" then
        notes[#notes + 1] = "code only"
    end
    if state.adjusted then notes[#notes + 1] = "size adjusted" end
    local note = #notes > 0 and ("  [" .. table.concat(notes, ", ") .. ")") or ""
    local text = ("%d/%d  %s\n%s:%d%s"):format(state.index, #examples, example.id, example.file, example.line, note)
    return frame(root, text, true, state.show_source, toggle_source())
end)

-- Let update() and update_where() in examples redraw this form.
loader.refresh = function(player)
    viewer:update(player)
end

-- Write "number id file:line" for every example to the world folder.
function M.write_index()
    if #examples == 0 then M.reload() end
    local lines = {}
    for i, example in ipairs(examples) do
        lines[i] = ("%3d  %s  (%s:%d)"):format(i, example.id, example.file, example.line)
    end
    local path = core.get_worldpath() .. "/flow_docs_examples.txt"
    core.safe_file_write(path, table.concat(lines, "\n") .. "\n")
    return path
end

-- Open the viewer. `where` may be nil, a number, an id, "reload", or search text.
function M.open(player, where)
    if where == "reload" or #examples == 0 then M.reload() end
    if #examples == 0 then return false, "No examples found. Check the docs folder." end

    ---@type integer?
    local index = last_index[player:get_player_name()] or 1
    where = where and where:trim() or ""
    if tonumber(where) then
        index = tonumber(where)
    elseif where ~= "" and where ~= "reload" then
        local needle = where:lower()
        index = nil
        for i, example in ipairs(examples) do
            if example.id == needle then
                index = i
                break
            end
        end
        for i, example in ipairs(examples) do
            if index then break end
            local hay = (example.id .. " " .. example.title):lower()
            if hay:find(needle, 1, true) then index = i end
        end
        if not index then return false, 'No example matches "' .. where .. '".' end
    end

    local ctx = {}
    visit(player, ctx, math.floor(index or 1))
    viewer:show(player, ctx)
    return true
end

-- Exposed for tests.
M._viewer = function()
    return viewer
end
M._examples = function()
    return examples
end

return M
