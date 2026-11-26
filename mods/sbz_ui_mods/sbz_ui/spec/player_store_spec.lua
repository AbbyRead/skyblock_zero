-- Per-player session state, cleared once on leave (shared/player_store.lua).

describe("player store", function()
    local env, player, store

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        store = sbz_ui.player_store
    end)

    describe("register", function()
        it("creates the value on first access and returns the same one after", function()
            local created = 0
            local value_of = store.register("zz.counter", function(name)
                created = created + 1
                return { owner = name }
            end)

            local first = value_of(player)

            assert.equal("alice", first.owner)
            assert.equal(first, value_of(player))
            assert.equal(1, created)
        end)

        it("takes a player name as well as a player", function()
            local value_of = store.register("zz.names", function()
                return {}
            end)

            assert.equal(value_of(player), value_of("alice"))
        end)

        it("keeps players apart", function()
            local value_of = store.register("zz.apart", function()
                return {}
            end)
            local bob = env.add_player("bob")

            assert.is_not.equal(value_of(player), value_of(bob))
        end)

        it("refuses a namespace twice", function()
            store.register("zz.twice", function()
                return {}
            end)

            assert.has_error(function()
                store.register("zz.twice", function()
                    return {}
                end)
            end)
        end)

        it("checks its arguments", function()
            assert.has_error(function()
                store.register(12, function() end)
            end)
            assert.has_error(function()
                store.register("zz.nofn", "not a function")
            end)
        end)
    end)

    describe("peek", function()
        it("is nil until a value was created, and never creates one", function()
            local value_of = store.register("zz.peek", function()
                return { n = 1 }
            end)

            assert.is_nil(store.peek("zz.peek", "alice"))
            local value = value_of(player)
            assert.equal(value, store.peek("zz.peek", "alice"))
        end)
    end)

    describe("clear", function()
        it("runs the leave hook with the value, then drops it", function()
            local hooked
            local value_of = store.register("zz.hook", function()
                return { n = 1 }
            end, function(name, value)
                hooked = { name = name, value = value, still_stored = store.peek("zz.hook", name) }
            end)
            local value = value_of(player)

            store.clear("alice")

            assert.equal("alice", hooked.name)
            assert.equal(value, hooked.value)
            assert.equal(value, hooked.still_stored)
            assert.is_nil(store.peek("zz.hook", "alice"))
        end)

        it("creates a fresh value after clearing", function()
            local value_of = store.register("zz.fresh", function()
                return {}
            end)
            local old = value_of(player)

            store.clear("alice")

            assert.is_not.equal(old, value_of(player))
        end)

        it("only touches the named player and skips namespaces without a value", function()
            local ran = false
            local value_of = store.register("zz.only", function()
                return {}
            end, function()
                ran = true
            end)
            local bob = env.add_player("bob")
            local bobs = value_of(bob)

            store.clear("alice")

            assert.is_false(ran)
            assert.equal(bobs, store.peek("zz.only", "bob"))
        end)
    end)

    describe("on leave", function()
        it("drops the state of the built-in features once", function()
            local ctx = sbz_ui.get_context(player)
            sbz_ui.waypoints.update_slot(player, 1, function(w)
                w.active = true
            end)
            assert.is_not_nil(store.peek("waypoints.hud_ids", "alice"))

            env.leave(player)

            assert.is_nil(store.peek("waypoints.hud_ids", "alice"))
            assert.is_nil(store.peek("inventory.context", "alice"))
            local again = env.add_player("alice")
            assert.is_not.equal(ctx, sbz_ui.get_context(again))
        end)
    end)
end)
