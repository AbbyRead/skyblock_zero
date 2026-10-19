# TODO

## Planned widgets and features

- [ ] `Navabble`
  - [ ] Accepts a table of callbacks, each returning window contents
  - [ ] requires a name
- [ ] `FakeTabbar`
  - [ ] A fake tabbar with identical API
- [ ] `Pagnator`
  - [ ] A pagnator widget for use with `Navabble`
  - [ ] Custom message text supported (with translation as well, ofc)
- [ ] Reactive Boxes
  - [ ] reacts to width of client, if availiable.
  - [ ] behave like breakpoints from the CSS library Bootstrap
- [ ] Each type of for loop as a map-like function
- [ ] `{Widget,table}[][] -> WidgetArgs[]`
- [ ] Integrate with `flow_inspector`

## Test gaps

- Test that `flow_extras.flow_container_elms` is a superset of the `formspec_ast` container list. Hardcoding the list makes the test pointless, and referencing it directly is not possible. Idea: contrast the behavior of `flow_extras.walk` with the two sets (still needs hardcoding for the demo, even with property testing). Previously the disabled test was `pending"is a superset of the formspec_ast container list"`.
- `_requires_flow_get_context` in `spec/flow_extras_spec.lua` has an assertion message ending in "TODO: see what it was replaced with". Fill in the replacement for `flow.get_context` (the message is only shown if `flow.get_context` is removed).

## Unfinished: fake `Tabheader`

Disabled specs for a fake `tabheader[]` built from buttons, removed from `spec/flow_extras_spec.lua` (where only `pending"fake"` remains). Missing: the `flow_extras.fake` table and `Tabheader` implementation, and the pending cases listed at the end (context info updated on click, `transparent`, `draw_border`, overflow arrows). Note the `w + h` case needs context access, much like `flow.ScrollContainer`, to page buttons that do not fit.

```lua
describe("fake", function ()
	it("is a table on flow_extras", function ()
		assert.are.equal("table", type(flow_extras.fake))
	end)
	describe("Tabheader", function ()
		-- A fake tabheader[] element using buttons.
		-- It's more important that it works than if it looks good so transparency
		-- and borders might not be considered or supported.
		it("is a function inside the fake table on flow_extras", function ()
			assert.are.equal("function", type(flow_extras.fake.Tabheader))
		end)
		it("has a pointer to it on flow_extras that could also point to the real api for forward compatibility", function ()
			assert(flow_extras.Tabheader == flow_extras.fake.Tabheader or flow_extras.Tabheader == flow.widgets.Tabheader)
		end)
		-- * `H`: height of the tabheader. Width is automatically determined with this syntax.
		it("h", function ()
			assert.same(flow_extras.fake.Tabheader{
				h = 2,
				captions = { "a", "b", "c" },
				current_tab = 2,
				name = "testname"
			}, gui.HBox{
				name = "testname",
				gui.Button{ label = "a", name = "testname_1", h = 2 - 0.3 },
				gui.Button{ label = "b", name = "testname_2", h = 2 },
				gui.Button{ label = "c", name = "testname_3", h = 2 - 0.3 }
			})
		end)
		-- * `W` and `H`: width and height of the tabheader
		it("w + h", function ()
			assert.same(flow_extras.fake.Tabheader{
				h = 2,
				w = 1, -- make it so small that it will only show the first.
				captions = { "HJOFSIDF", "*", "oo", "0" },
				current_tab = 3,
				name = "nameeee"
			}, gui.HBox{
				-- The buttons that can't be rendered must be sliced into their
				-- own "page" of the tabheader, navvable via a pair of left and
				-- right buttons, right aligned in the HBox. To do this would
				-- require getting context, and behaving much like the
				-- flow.ScrollContainer thing
				name = "nameeee",
				max_w = 1,
				gui.Button{ label = "HJOFSIDF", name = "nameeee_1", h = 1 - 0.3 },
				--gui.Button{ label = "*",        name = "nameeee_2", h = 1 - 0.3 },
				--gui.Button{ label = "oo",       name = "nameeee_3", h = 1 },
				--gui.Button{ label = "0",        name = "nameeee_4", h = 1 - 0.3 }
				gui.Button{ label = "<", name = "nameeee_left", h = 1, align_h = "end" },
				gui.Button{ label = ">", name = "nameeee_right", h = 1, align_h = "end" }
			})
		end)
		pending"has ctx info that is updated on button click"
		pending"transparent" -- * `transparent` (optional): show transparent
		pending"draw_border" -- * `draw_border` (optional): draw border
		pending"left and right arrows for overflow (even though I could do better)"
	end)
end)
```

## Disabled luacheck options

Commented out in `.luacheckrc`; re-enable if luacheck needs them.

```lua
--read_globals = {
--    string = {fields = {'split', 'trim'}},
--    table = {fields = {'copy', 'indexof'}}
--}

-- This error is thrown for methods that don't use the implicit "self"
-- parameter.
--ignore = {"212/self", "432/player", "43/ctx", "212/player", "212/ctx", "212/value"}
```
