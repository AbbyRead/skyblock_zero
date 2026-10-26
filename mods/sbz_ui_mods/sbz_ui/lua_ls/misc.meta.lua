---@meta misc

---@class PrivilegeDef
---@field description string Privilege description.
---@field give_to_singleplayer boolean Whether to grant the privilege to singleplayer.
---@field give_to_admin? boolean Whether to grant the privilege to the server admin. Defaults to `give_to_singleplayer`.
---@field on_grant? fun(name: string, granter_name: string?): boolean? Called when the privilege is granted to `name` by `granter_name`. `granter_name` is `nil` when granted by a mod. Return `true` to prevent `register_on_priv_grant` from being called.
---@field on_revoke? fun(name: string, revoker_name: string?): boolean? Called when the privilege is revoked from `name` by `revoker_name`. `revoker_name` is `nil` when revoked by a mod. Return `true` to prevent `register_on_priv_revoke` from being called.

---@class sbz_ui
---@field can_clear_inventory fun(player: core.PlayerRef): boolean
---@field clear_inventory fun(player: core.PlayerRef) Empties the main inventory
