# SBZ Base API (`sbz_api`)

## `sbz_api.register_recycle_recipe`

Registers one or more recycling recipes for an item as a means of getting back some or all of its components that were (or at least could have been or hypothetically were) used to make it. Calls to the function can use the item's definition-specified recycling properties or specify custom outputs and recipe types.

### Syntax

```lua
sbz_api.register_recycle_recipe(item, recipes)
```

### Parameters

| Parameter | Type | Description |
|---|---|---|
| `item` | `string` or `table` | An input item name or list of item names to register. |
| `recipes` | `table` (optional) | A recycle recipe definition or a list of additional recycle recipe definitions. |

#### Recipe Definition

A recipe definition supports the following fields:

| Field | Type | Description |
|---|---|---|
| `recycle_into` | `string` | The item and amount produced by recycling, e.g. `"mod:dust 4"`. |
| `recycle_type` | `string` or `table` (optional) | The recycling recipe type. Can be a single type or a list of types. Defaults to `"normal"` when omitted. |

#### Currently Supported Recipe Types

- `"normal"` - Standard shapeless recycling recipe.
- `"regular"` - Alias for `"normal"`.
- `"crushing"` - Crushing recipe.
- `"grinding"` - Grinding recipe. (alias for crushing because crushing confuses me with compressing being a thing)

### Behavior

- If only an item name is provided, the item's default `recycle_into` and `recycle_type` properties are used.
- If a list of item names is provided, each item is registered using its default recycling properties.
- A single recipe definition can be provided to register an additional recipe.
- A list of recipe definitions can be provided to register multiple additional recipes.
- If `recycle_type` is a list, the same output is registered for each specified recipe type.
- If `recycle_type` is omitted, `"normal"` is used.

### Examples

#### Register using default properties

Uses the item's default `recycle_into` and `recycle_type`.

```lua
sbz_api.register_recycle_recipe("mod:item")
```

#### Register multiple items using default properties

```lua
sbz_api.register_recycle_recipe({
    "food:cracker",
    "food:soggy_cracker",
})
```

#### Register an additional recipe

Registers an additional recipe with a custom output and type.

```lua
sbz_api.register_recycle_recipe("food:cracker", {
    recycle_into = "food:crumbs 4",
    recycle_type = "crushing",
})
```

#### Register multiple additional recipes

Each definition registers a separate recipe with its own output and type.

```lua
sbz_api.register_recycle_recipe("food:cracker", {
    {
        recycle_into = "food:crumbs 8",
        recycle_type = "crushing",
    },
    {
        recycle_into = "food:crumbs 6",
        recycle_type = "normal",
    },
})
```

#### Register multiple recipe types with the same output

A list of recipe types registers the same output for each specified type.

```lua
sbz_api.register_recycle_recipe("food:cracker", {
    recycle_into = "food:crumbs 8",
    recycle_type = { "crushing", "normal" },
})
```

#### Use the default recipe type

Omitting `recycle_type` defaults to `"normal"` (standard shapeless recipe).

```lua
sbz_api.register_recycle_recipe("food:cracker", {
    recycle_into = "food:crumbs 6",
})
```

#### Use the `"regular"` alias

`"regular"` is accepted as an alias for `"normal"` (mostly because it's easy to forget names for things when they're arbitrary af).

```lua
sbz_api.register_recycle_recipe("food:cracker", {
    recycle_into = "food:crumbs 6",
    recycle_type = "regular",
})
```