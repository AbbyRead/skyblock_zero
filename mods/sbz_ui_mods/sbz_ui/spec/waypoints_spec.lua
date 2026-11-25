-- Waypoints: five HUD waypoints per player (docs/FEATURES.md).

describe("waypoints", function()
    local env, player, waypoints

    local function hud_count()
        local n = 0
        for _ in pairs(player.huds) do
            n = n + 1
        end
        return n
    end

    local function hud_names()
        local names = {}
        for _, def in pairs(player.huds) do
            names[#names + 1] = def.name
        end
        table.sort(names)
        return names
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        waypoints = sbz_ui.waypoints
    end)

    it("saves a slot and adds HUD elements only while it is active", function()
        waypoints.update_slot(player, 2, function(w)
            w.name = "Base"
            w.world_pos = { x = 1, y = 2, z = 3 }
            w.active = true
        end)

        assert.equal("Base", waypoints.get_data(player).data[2].name)
        assert.equal(2, hud_count()) -- text and icon

        waypoints.update_slot(player, 2, function(w)
            w.active = false
        end)

        assert.equal("Base", waypoints.get_data(player).data[2].name) -- still saved
        assert.equal(0, hud_count())
    end)

    it("shows coordinates in the HUD name when display_pos is on", function()
        waypoints.update_slot(player, 1, function(w)
            w.name = "Base"
            w.world_pos = { x = 1, y = 2, z = 3 }
            w.active = true
        end)
        assert.is_true(table.indexof(hud_names(), "Base") > 0)

        waypoints.set_display_pos(player, true)

        assert.equal(2, hud_count()) -- replaced, not duplicated
        assert.is_true(table.indexof(hud_names(), "( 1,  2,  3), Base") > 0)
    end)

    pending("TODO: unnamed waypoints show 'Waypoint <slot>'")
    pending("TODO: color index picks from hud_colors, defaulting to white")
    pending("TODO: setup_player recreates HUD elements on join, and runs before every other join callback")
    pending("TODO: HUD ids are forgotten on leave (player_store)")
    pending("TODO: waypoints page offers exactly SLOT_COUNT slots and edits through update_slot")
end)
