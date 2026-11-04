# Using a Form as a HUD

A form can be shown as a HUD (text and pictures drawn over the game screen) instead of a menu. A HUD cannot be clicked or typed into, so it is only useful for showing information such as a score, a timer, or a status display.

!!! warning "Requires hud_fs"
    Flow uses the [hud_fs](https://content.luanti.org/packages/luk3yx/hud_fs/) mod to do this. It is an optional dependency, so it must be installed separately. hud_fs only draws some of the formspec elements, and ignores the others, see its page for the list.

## Showing and Closing a HUD

```lua
local gui = flow.widgets
local player = core.get_player_by_name("current_player")

local my_gui = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- Put the HUD in the top-right corner.
        window_position = { x = 1, y = 0 },
        window_anchor = { x = 1, y = 0 },

        gui.Label { label = ctx.text },
    }
end)

-- Draw the form as a HUD, or redraw it if it is already shown.
my_gui:show_hud(player, { text = "I am a HUD!" })

-- Remove the HUD again after 5 seconds.
core.after(5, function()
    my_gui:close_hud(player)
end)
```

![Screenshot](images/sbz/076_huds_showing-and-closing-a-hud.png)

- `show_hud(player, ctx)` draws the form as a HUD, or redraws it if it is already shown. Without hud_fs it stops with an error. `ctx` is optional.
- `close_hud(player)` removes the HUD.

Flow does not keep a context for HUDs. If you leave out `ctx` (see [Getting Started](getting-started.md#the-build-function)), `show_hud` uses a new empty table every time it is called, so keep your own table and pass it each time if the form needs to remember anything. This is different from [inventory forms](inventory.md), which reuse their context. The table in [Context Lifetime by Mode](updating-forms.md#context-lifetime-by-mode) compares all the ways of showing a form.

## Updating a HUD

`my_gui:update(player)` and `my_gui:update_where(func)` (see [Updating Forms](updating-forms.md)) only affect forms shown with `my_gui:show(player)`, so they do nothing to a HUD. Call `show_hud` again to update it.

## Example

```lua
local gui = flow.widgets

local hud = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- Put the HUD in the top-right corner.
        window_position = { x = 1, y = 0 },
        window_anchor = { x = 1, y = 0 },

        gui.Label { label = "Score: " .. ctx.score },
    }
end)

local contexts = {}

local function set_score(player, score)
    local name = player:get_player_name()
    contexts[name] = contexts[name] or {}
    local ctx = contexts[name]
    ctx.score = score

    if not ctx.hidden then
        -- Pass the same context every time.
        hud:show_hud(player, ctx)
    end
end

core.register_on_joinplayer(function(player)
    set_score(player, 0)
end)

core.register_on_leaveplayer(function(player)
    contexts[player:get_player_name()] = nil
end)

-- Add a point every second so the HUD visibly changes.
local timer = 0
core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 1 then return end
    timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        local ctx = contexts[player:get_player_name()]
        if ctx then
            set_score(player, ctx.score + 1)
        end
    end
end)

-- /hud off removes the HUD, /hud on brings it back.
core.register_chatcommand("hud", {
    params = "<on|off>",
    description = "Show or hide the score HUD",
    func = function(name, param)
        local player = core.get_player_by_name(name)
        local ctx = contexts[name]
        if not player or not ctx then return end

        if param == "off" then
            ctx.hidden = true
            hud:close_hud(player)
        else
            ctx.hidden = nil
            hud:show_hud(player, ctx)
        end
    end,
})
```

![Screenshot](images/sbz/077_huds_example.png)

The score in the top-right corner goes up by one every second. Run `/hud off` to remove it with `close_hud` and `/hud on` to show it again with `show_hud`.

## Things to Know

- **No input.** [`on_event`](common-aspects.md#events) and [`on_key_enter`](experimental.md#handling-enter-keypresses-in-fields) functions are never called, as the player cannot use a HUD.
- **Position and size.** Use `window_position`, `window_anchor`, and `window_padding` on the root element to place the HUD, see [Experimental Features](experimental.md#window-position).
- **Scrolling.** Flow does not know the player's formspec version when it draws a HUD, so it treats the player as an old client. [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox) becomes a [`gui.PaginatedVBox`](layout-elements.md#guipaginatedvbox), whose page buttons do nothing in a HUD. Avoid both of them.
