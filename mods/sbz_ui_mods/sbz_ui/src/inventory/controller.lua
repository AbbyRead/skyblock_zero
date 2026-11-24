-- Application layer for the inventory: decides when the item filter is recomputed and asks the
-- presentation layer to redraw. It reacts to setting changes and joins, and owns the workflows
-- that mix state changes with a redraw (error notice, page change). It builds no widgets and
-- receives the redraw function from the composition root.

local NOTICE_SECONDS = 4

local controller = {}

---Set by `wire`; redraws a player's inventory form.
---@type fun(player: PlayerRef)
local redraw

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
            redraw(current)
        end
    end)
end

---`change_page` plus a redraw, for use outside `on_event` handlers
---@param player PlayerRef
---@param page string
function sbz_ui.set_page(player, page)
    sbz_ui.change_page(player, sbz_ui.get_context(player), page)
    redraw(player)
end

---@param redraw_fn fun(player: PlayerRef)
function controller.wire(redraw_fn)
    redraw = redraw_fn

    -- A setting change can affect which items are listed (hidden groups, uncraftable items)
    -- and the layout (lite mode), so refilter with the current search text and redraw.
    sbz_ui.register_on_setting_changed(function(player)
        sbz_ui.apply_filter(player, sbz_ui.get_context(player).form.searchbox or "")
        redraw(player)
    end)

    -- Runs after all mods are loaded so every item is registered for the filter.
    core.register_on_mods_loaded(function()
        core.register_on_joinplayer(function(player)
            sbz_ui.apply_filter(player, "")
            redraw(player)
        end)
    end)
end

return controller
