# Changelog

## Unreleased

Coverage moved to Luanti commit `8bb14e85` (`5.19.0-dev`). `@see` URLs now point
at that commit instead of `5.14.0`.

### Added
- `core.get_loaded_blocks`, `core.get_loadable_blocks`, `core.get_active_blocks`.
- `core.get_mod_data_path`, `core.path_exists`, `core.is_colored_paramtype`.
- `ObjectRef:play_animation`, `update_animation`, `stop_animation`,
  `get_animations`, plus `ObjectAnimationDef` and `ObjectRef.animation_track` (5.17.0).
- `PlayerLightDef.static` with `light_curve` and `ao_gamma` (5.18.0).
- `ObjectProperties.step_up_mode` (5.16.0).
- `HTTPRequestResultDef.error` (5.19.0).
- `EntityRef:set_rotation` optional `interpolate` parameter.
- `core.get_modnames` optional `load_order` parameter.
- `corelib.mapgen.get_mapgen_params` as a field, so no deprecated reference remains.

### Fixed
- `core.strip_escape` renamed to `core.strip_escapes`.
- `core.add_particlespawner` deprecated overload no longer reports `missing-return`.
- `NodeDef.on_destruct` takes a required `pos`; the engine always passes it.

### Not covered
- `vector2.*` and `vector2.metatable`.
- Formspec `hypertip[]` (version 11) and the `editable` style (version 12).
