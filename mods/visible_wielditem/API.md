# Visible Wielditem API

All within the `visible_wielditem` global variable.

## `get_attachment(modelname, itemname)`

Returns a table with fields `bonename`, `position` (unit: metric/nodes), `rotation` (unit: degrees) and `scale` (number, unit: metric/nodes) based on model attachments and item tweaks.

## `set_visible(player, visible)`

Controls whether the wield item should be visible for an online player.

## `get_visible(player)`

Corresponding getter for convenience.

## `model_attachments`

Table. Keys are model media (file) names, values are tables with field `bonename`, `position`, `rotation` and `scale`. The special field `default` is used for default attachment settings based on `character.b3d` if no model attachments are specified for a player model or if the specified attachment settings are incomplete.

## `item_tweaks`

Table of tweaks applied based on the item. Subtable entries have strings as keys and tweak tables with fields `position`, `rotation` and `scale` as values. `position`s are added up, `rotation`s are properly composed, `scale` is multiplied.

### `types`

Applies tweaks based on item type. Possible keys are `unknown`, `node`, `tool` and `craftitem`.

### `groups`

Tweaks for a key are applied if the item has an item group with that name.

### `names`

Tweaks for a single item, by full item name.
