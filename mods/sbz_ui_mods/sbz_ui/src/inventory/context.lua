-- Per-player inventory UI state and the page transition. Presentation state only: this module
-- knows neither the form that renders it nor the item filter that fills `items`.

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
---@type fun(player: PlayerRef): PlayerUIState
sbz_ui.get_context = sbz_ui.player_store.register("inventory.context", new_context)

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
