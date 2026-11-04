# hud_fs Performance

If this mod becomes a performance bottleneck you can try the following things:

- Move any formspec elements that are added or removed frequently to the end of the formspec. This will allow them to be removed without touching other elements internally.
  - This mod is currently inefficient at updating HUDs when elements are added or removed when they aren't at the end of the formspec.
- Use a formspec_ast tree instead of a formspec in `show_hud`. `formspec_ast` is relatively slow at parsing formspecs at the time of writing.
- Don't call `show_hud` when you already know that nothing has changed. Doing so will waste time parsing the formspec, converting it to HUD elements, then figuring out what has changed.
