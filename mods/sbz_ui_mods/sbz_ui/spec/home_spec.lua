-- Home: set a home position and teleport back to it (docs/FEATURES.md).

describe("home", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice", { pos = { x = 0, y = 0, z = 0 } })
    end)

    it("saves the rounded position to the home file and teleports back to it", function()
        sbz_ui.set_home(player, { x = 1.2, y = 2.6, z = -3.4 })

        assert.same({ x = 1, y = 3, z = -3 }, sbz_ui.home_pos.alice)
        local file = assert(io.open(sbz_ui.home_filename, "r"))
        assert.equal("1 3 -3 alice\n", file:read("*a"))
        file:close()

        assert.is_true(sbz_ui.go_home(player))
        assert.same({ x = 1, y = 3, z = -3 }, player:get_pos())
    end)

    it("does nothing without a saved home", function()
        assert.is_false(sbz_ui.go_home(player))
        assert.same({ x = 0, y = 0, z = 0 }, player:get_pos())
    end)

    pending("TODO: homes of several players are all written and reloaded on the next load")
    pending("TODO: home buttons need the `home` privilege and are hidden in lite mode")
    pending("TODO: set-home button chats the saved position")
end)
