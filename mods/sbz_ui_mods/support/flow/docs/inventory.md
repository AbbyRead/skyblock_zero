# Using a Form as an Inventory

A form can be set as the player inventory, which is the screen the player sees when they open their inventory. Flow internally generates the [formspec](glossary.md) (the text Luanti uses to describe a menu) and passes it to [`player:set_inventory_formspec()`](https://api.luanti.org/class-reference/#player-only-no-op-for-other-objects). To show inventory slots inside the form, use [`gui.List`](functional-elements.md#guilist).

!!! warning "This replaces your inventory"
    This will completely replace your inventory and isn't compatible with inventory mods like sfinv (the inventory in Minetest Game, which lets mods add tabs). To put a flow form inside an sfinv-style inventory instead, see [Rendering to a Formspec](experimental.md#rendering-to-a-formspec).

!!! tip "Consider Sway"
    Consider using [Sway](https://content.luanti.org/packages/lazerbeak12345/sway/) instead if you want to use flow as an inventory replacement while still having some way for other mods to extend the inventory.

```lua
local gui = flow.widgets

local example_inventory = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = ctx.title or "Inventory goes here!" },
        gui.Label { label = "Button clicks: " .. (ctx.clicks or 0) },
        gui.Button {
            label = "Click me",
            on_event = function(player, ctx)
                ctx.clicks = (ctx.clicks or 0) + 1
                return true -- redraw
            end,
        },
    }
end)
core.register_on_joinplayer(function(player)
    example_inventory:set_as_inventory_for(player)
end)

-- /inv_title <text> changes the title, see below.
core.register_chatcommand("inv_title", {
    params = "<text>",
    description = "Change the title of your inventory form",
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if player then
            example_inventory:set_as_inventory_for(player, { title = param })
        end
    end,
})

-- /inv_off removes the form, see below.
core.register_chatcommand("inv_off", {
    description = "Remove the custom inventory form",
    func = function(name)
        local player = core.get_player_by_name(name)
        if player then
            example_inventory:unset_as_inventory_for(player)
        end
    end,
})
```

![Screenshot](images/sbz/075_inventory_using-a-form-as-an-inventory.png)

Open your inventory and click the button: the counter goes up, and the form is redrawn with the new context.

Like with the `show_hud` function (see [HUDs](huds.md)), the `update*` functions (see [Updating Forms](updating-forms.md)) don't do anything, so to update it, call `example_inventory:set_as_inventory_for(player, new_ctx)` again with the new context. If the context is not provided, it will reuse the existing context of the same form. This is different from HUDs, which never keep a context. Passing a new context replaces the existing one, so values that were stored in the old one are gone. See [Context Lifetime by Mode](updating-forms.md#context-lifetime-by-mode).

The `/inv_title` chat command above does this. Keep your inventory open while you run it and the title changes straight away. The command passes a new context, which replaces the old one, so the click counter goes back to 0.

If the player has the inventory open when you do this, it is redrawn straight away: Luanti compares the new formspec with the one on screen and rebuilds the screen if they differ. As with any [redraw](updating-forms.md), text that the player has typed into a field but not yet sent is lost. If the new formspec is identical to the old one, nothing is sent.

Flow does the same when the player does something in the inventory that needs a redraw (an [`on_event`](common-aspects.md#events) function returning `true`, for example). Other changes to `ctx.form` (see [Names and Values](common-aspects.md#names-and-values)) that do not need a redraw are applied when the player closes the inventory, so they show up the next time it is opened.

While the form will of course be cleared when the player leaves, if you'd like to unset the inventory manually, call `example_inventory:unset_as_inventory_for(player)`, analogue to `close_hud` (see [HUDs](huds.md)).

For example, after the `/inv_off` chat command above, the inventory key shows the default inventory (or nothing, depending on your game) instead of the form.

This will set the inventory formspec string to `""` and stop flow from processing inventory formspec input.
