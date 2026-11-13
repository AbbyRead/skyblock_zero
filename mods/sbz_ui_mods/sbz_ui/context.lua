---@type table<string, PlayerUIState>
local contexts = {}

---Single place that defines a fresh context's fields.
---@param player_name string
---@return PlayerUIState
local function new_context(player_name)
    return {
        player_name = player_name,
        page = sbz_ui.default,
        index = 1,
        items = {},
        filter = "",
        category = "most",
        category_scroll = 0,
        alternate_index = 1,
        craft_direction = "recipe",
        form = {},
    }
end

---Created lazily with defaults on first call; never nil. Only call for connected players
---@param player PlayerRef
---@return PlayerUIState
function sbz_ui.get_context(player)
    local player_name = player:get_player_name()
    local ctx = contexts[player_name]
    if not ctx then
        ctx = new_context(player_name)
        contexts[player_name] = ctx
    end
    return ctx
end

---Redraws the player's inventory form
---@param player PlayerRef
function sbz_ui.refresh(player)
    sbz_ui.form:set_as_inventory_for(player, sbz_ui.get_context(player))
end

local NOTICE_SECONDS = 4

---Show an error banner at the top of the inventory form and play the error
---sound. Does not redraw: return `true` from the calling on_event handler, or
---call `sbz_ui.refresh` when outside one. The banner clears itself after a few seconds.
---@param player PlayerRef
---@param text string Already translated (use `S`)
function sbz_ui.show_error(player, text)
    local ctx = sbz_ui.get_context(player)
    local player_name = ctx.player_name
    ctx.notice = text
    ctx.notice_id = (ctx.notice_id or 0) + 1
    local id = ctx.notice_id
    sbz_ui.play_error(player_name)

    core.after(NOTICE_SECONDS, function()
        local current = core.get_player_by_name(player_name)
        if not current then return end
        local current_ctx = sbz_ui.get_context(current)
        -- A newer notice has its own timer
        if current_ctx.notice_id == id and current_ctx.notice then
            current_ctx.notice = nil
            sbz_ui.refresh(current)
        end
    end)
end

---The one page transition path: clears the notice, runs `on_leave` / `on_enter` when the page differs (an unknown page falls back to `sbz_ui.default`). Does not redraw: use inside `on_event` handlers that return true
---@param player PlayerRef
---@param ctx PlayerUIState
---@param page string
function sbz_ui.change_page(player, ctx, page)
    assert(type(page) == "string", "sbz_ui.change_page: page must be a string")
    if not sbz_ui.pages[page] then
        core.log("warning", "[sbz_ui] Cannot open unknown page '" .. page .. "', using '" .. sbz_ui.default .. "'")
        page = sbz_ui.default
    end
    ctx.notice = nil

    local from = ctx.page
    if from == page then return end
    local old_def, new_def = sbz_ui.pages[from], sbz_ui.pages[page]
    -- on_leave still sees the old page in ctx
    if old_def and old_def.on_leave then old_def.on_leave(player, ctx, page) end
    ctx.page = page
    if new_def and new_def.on_enter then new_def.on_enter(player, ctx, from) end
end

---`change_page` plus a redraw, for use outside `on_event` handlers
---@param player PlayerRef
---@param page string
function sbz_ui.set_page(player, page)
    sbz_ui.change_page(player, sbz_ui.get_context(player), page)
    sbz_ui.refresh(player)
end

-- Runs after all mods are loaded so every item is registered for the filter.
core.register_on_mods_loaded(function()
    core.register_on_joinplayer(function(player)
        sbz_ui.apply_filter(player, "")
        sbz_ui.refresh(player)
    end)
end)

core.register_on_leaveplayer(function(player)
    contexts[player:get_player_name()] = nil
end)
