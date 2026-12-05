-- Mail as an sbz_ui inventory page. Mirrors the regular mail window: Inbox / Outbox /
-- Drafts / Trash tabs, a message table with sort + filter + multi-select, the button
-- column, the message view and the compose view.
-- Loaded from gui.lua only when sbz_ui and flow are present.

local S = mail.S
local gui = flow.widgets
local metrics = sbz_ui.metrics

local GAP = metrics.btn_gap
local BTN_W, BTN_H = 2.6, 0.55
local BTN_GAP = 0.05
local ROW_H = 0.7

local BOXES = { "inbox", "outbox", "drafts", "trash" }

--------------------------------------------------------------------------------
-- Per-player session state
--------------------------------------------------------------------------------

local state_of = sbz_ui.player_store.register("mail.view", function(player_name)
    return {
        mode = "box", -- a key of VIEWS
        box = 1, -- index into BOXES
        sel = { inbox = {}, outbox = {}, drafts = {}, trash = {} }, -- selected message ids
        rows = {}, -- message ids in table order, set on every build
        multi = false,
        sortfield = tonumber(mail.get_setting(player_name, "defaultsortfield")) or 3,
        sortdir = tostring(mail.get_setting(player_name, "defaultsortdirection") or "1"),
        filter = "",
        message = nil, -- id shown in the read view
        compose_id = nil,
        status = nil,
        dcl = false, -- the table event being processed is a double click
        last_click = nil, -- { id, time }
    }
end)

local DOUBLE_CLICK_US = 600000

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function trash_enabled(name)
    return mail.get_setting(name, "trash_move_enable") and true or false
end

local function box_name(state)
    return BOXES[state.box]
end

local function fmt_time(name, t)
    if type(t) ~= "number" then return "" end
    local offset = tonumber(mail.get_setting(name, "timezone_offset")) or 0
    return os.date(mail.get_setting(name, "date_format") or "%Y-%m-%d %H:%M", t + 3600 * offset)
end

local function short(text, max)
    text = tostring(text or "")
    if sbz_ui.text_length(text) <= max then return text end
    return sbz_ui.text_prefix(text, max - 3) .. "..."
end

local function copy_list(list)
    local out = {}
    for i, v in ipairs(list) do
        out[i] = v
    end
    return out
end

local function unread_count(name)
    local n = 0
    for _, msg in ipairs(mail.get_storage_entry(name).inbox) do
        if not msg.read then n = n + 1 end
    end
    return n
end

local function interleave(body)
    return "> " .. (body or ""):gsub("\n", "\n> ")
end

local function list_messages(name, state)
    local box = box_name(state)
    local entry = mail.get_storage_entry(name)
    local field
    if box == "inbox" then
        field = ({ "from", "subject", "time" })[state.sortfield]
    elseif box == "outbox" then
        field = ({ "to", "subject", "time" })[state.sortfield]
    end
    return mail.sort_messages(entry[box], field, state.sortdir == "2", state.filter)
end

---Drop selected ids that no longer exist in the visible list
local function prune_selection(state, messages)
    local present = {}
    for _, msg in ipairs(messages) do
        present[msg.id] = true
    end
    local sel = state.sel[box_name(state)]
    for i = #sel, 1, -1 do
        if not present[sel[i]] then table.remove(sel, i) end
    end
    if not state.multi and #sel > 1 then
        state.sel[box_name(state)] = { sel[#sel] }
    end
end

local function selection(state)
    return state.sel[box_name(state)]
end

local function last_selected(state)
    local sel = selection(state)
    return sel[#sel]
end

--------------------------------------------------------------------------------
-- Navigation
--------------------------------------------------------------------------------

local function to_box(state, status)
    state.mode = "box"
    state.status = status
end

local function open_compose(ctx, state, m)
    m = m or {}
    state.mode = "compose"
    state.status = nil
    state.compose_id = m.id or mail.new_uuid()
    ctx.form.mail_to = m.to or ""
    ctx.form.mail_cc = m.cc or ""
    ctx.form.mail_bcc = m.bcc or ""
    ctx.form.mail_subject = m.subject or ""
    ctx.form.mail_body = m.body or ""
end

local function open_read(name, state, id)
    local msg = mail.get_message(name, id)
    if not msg then return end
    state.mode = "read"
    state.message = id
    state.status = nil
    if not msg.read and mail.get_setting(name, "auto_marking_read") then
        mail.mark_read(name, id)
    end
end

--------------------------------------------------------------------------------
-- Actions (same behaviour as the regular mail window)
--------------------------------------------------------------------------------

local function replyall_args(name, message)
    local recipients = message.to or ""
    if message.from ~= nil then recipients = message.from .. ", " .. recipients end
    recipients = mail.parse_player_list(recipients)
    for k, v in pairs(recipients) do
        if v == name then
            table.remove(recipients, k)
            break
        end
    end
    recipients = mail.concat_player_list(recipients)

    local cc = mail.parse_player_list(message.cc or "")
    for k, v in pairs(cc) do
        if v == name then
            table.remove(cc, k)
            break
        end
    end
    cc = mail.concat_player_list(cc)

    return { to = recipients, cc = cc, subject = "Re: " .. (message.subject or ""), body = interleave(message.body) }
end

local function with_message(handler)
    return function(p, ctx)
        local name = p:get_player_name()
        local state = state_of(p)
        local id = state.mode == "read" and state.message or last_selected(state)
        local msg = id and mail.get_message(name, id)
        if msg then handler(p, ctx, state, name, msg) end
        return true
    end
end

local actions = {}

actions.new = function(p, ctx)
    open_compose(ctx, state_of(p))
    return true
end

actions.read = function(p)
    local state = state_of(p)
    local id = last_selected(state)
    if id then open_read(p:get_player_name(), state, id) end
    return true
end

actions.edit = function(p, ctx)
    local state = state_of(p)
    local id = last_selected(state)
    local draft = id and mail.get_message(p:get_player_name(), id)
    if draft then open_compose(ctx, state, draft) end
    return true
end

actions.reply = with_message(function(_, ctx, state, _, msg)
    open_compose(ctx, state, { to = msg.from, subject = "Re: " .. (msg.subject or ""), body = interleave(msg.body) })
end)

actions.replyall = with_message(function(_, ctx, state, name, msg)
    open_compose(ctx, state, replyall_args(name, msg))
end)

actions.forward = with_message(function(_, ctx, state, _, msg)
    open_compose(ctx, state, { to = "", subject = "Fw: " .. (msg.subject or ""), body = interleave(msg.body) })
end)

local function mark_action(fn)
    return function(p)
        local state = state_of(p)
        local ids = copy_list(selection(state))
        if state.mode == "read" and state.message then ids = { state.message } end
        if #ids > 0 then fn(p:get_player_name(), ids) end
        return true
    end
end

actions.markread = mark_action(mail.mark_read)
actions.markunread = mark_action(mail.mark_unread)
actions.markspam = mark_action(function(...)
    return mail.mark_spam(...)
end)
actions.unmarkspam = mark_action(function(...)
    return mail.unmark_spam(...)
end)

actions.delete = function(p)
    local name = p:get_player_name()
    local state = state_of(p)
    local box = box_name(state)

    if state.mode == "read" then
        local id = state.message
        if id then
            if trash_enabled(name) and box ~= "trash" then
                mail.trash_mail(name, id)
            else
                mail.delete_mail(name, id, true)
            end
        end
        to_box(state)
        return true
    end

    local ids = copy_list(selection(state))
    if #ids > 0 then
        if box == "trash" then
            mail.delete_mail(name, ids, true)
        elseif trash_enabled(name) then
            mail.trash_mail(name, ids)
        else
            mail.delete_mail(name, ids)
        end
    end
    state.sel[box] = {}
    return true
end

actions.restore = function(p)
    local name = p:get_player_name()
    local state = state_of(p)
    for _, id in ipairs(copy_list(selection(state))) do
        mail.restore_mail(name, id)
    end
    state.sel.trash = {}
    return true
end

actions.empty = function(p)
    mail.empty_trash(p:get_player_name())
    state_of(p).sel.trash = {}
    return true
end

actions.togglemute = with_message(function(_, _, _, name, msg)
    local mutes = table.copy(mail.get_setting(name, "mute_list"))
    local index = table.indexof(mutes, msg.from)
    if index == -1 then
        table.insert(mutes, msg.from)
    else
        table.remove(mutes, index)
    end
    mail.set_setting(name, "mute_list", mutes)
end)

actions.back = function(p)
    to_box(state_of(p))
    return true
end

local function to_mode(state, mode)
    state.mode = mode
    state.status = nil
end

actions.contacts = function(p)
    local state = state_of(p)
    state.contact = nil
    to_mode(state, "contacts")
    return true
end
actions.maillists = function(p)
    local state = state_of(p)
    state.list = nil
    to_mode(state, "maillists")
    return true
end
actions.options = function(p, ctx)
    for key, def in pairs(mail.settings) do
        local value = mail.get_setting(p:get_player_name(), key)
        if def.type == "list" then
            value = mail.concat_player_list(value)
        elseif def.type == "string" or def.type == "number" then
            value = tostring(value)
        end
        ctx.form["mailset_" .. key] = value
    end
    to_mode(state_of(p), "options")
    return true
end
actions.receivers = with_message(function(_, _, state, _, msg)
    state.receivers_from = state.mode
    state.message = msg.id
    to_mode(state, "receivers")
end)

actions.selectall = function(p)
    local state = state_of(p)
    local name = p:get_player_name()
    local box = box_name(state)
    local messages = list_messages(name, state)
    local selected_number = #state.sel[box]
    state.sel[box] = {}
    state.multi = true
    if selected_number < #messages then
        for _, msg in ipairs(messages) do
            table.insert(state.sel[box], msg.id)
        end
    end
    return true
end

--------------------------------------------------------------------------------
-- Widgets
--------------------------------------------------------------------------------

local function button(label, handler, tooltip)
    return gui.Button {
        label = label,
        tooltip = tooltip,
        w = BTN_W,
        h = BTN_H,
        on_event = sbz_ui.clicking(handler),
    }
end

---Right-hand button column. `layout` is a list of action names, "-" for a flexible gap.
local LABELS = {
    new = function() return S("New") end,
    read = function() return S("Read") end,
    edit = function() return S("Edit") end,
    reply = function() return S("Reply") end,
    replyall = function() return S("Reply all") end,
    forward = function() return S("Forward") end,
    delete = function() return S("Delete") end,
    restore = function() return S("Restore") end,
    empty = function() return S("Empty trash") end,
    markread = function() return S("Mark Read") end,
    markunread = function() return S("Mark Unread") end,
    markspam = function() return S("Mark Spam") end,
    unmarkspam = function() return S("Unmark Spam") end,
    togglemute = function() return S("(Un)mute sender") end,
    receivers = function() return S("Receivers") end,
    contacts = function() return S("Contacts") end,
    maillists = function() return S("Mail lists") end,
    options = function() return S("Options") end,
    back = function() return S("Back") end,
}
local TOOLTIPS = {
    reply = function() return S("Reply only to the sender") end,
    replyall = function() return S("Reply to all involved people") end,
    forward = function() return S("Transfer message to other people") end,
}

local function button_column(layout)
    local column = { spacing = BTN_GAP, align_v = "top" }
    for _, key in ipairs(layout) do
        if key == "-" then
            column[#column + 1] = gui.Spacer {}
        else
            local tip = TOOLTIPS[key]
            column[#column + 1] = button(LABELS[key](), actions[key], tip and tip() or nil)
        end
    end
    return gui.VBox(column)
end

local COLUMN_LAYOUTS = {
    inbox = {
        "new", "read", "reply", "replyall", "forward", "delete",
        "markread", "markunread", "markspam", "unmarkspam",
        "-", "contacts", "maillists", "options",
    },
    outbox = {
        "new", "read", "reply", "replyall", "forward", "delete",
        "-", "contacts", "maillists", "options",
    },
    drafts = { "new", "edit", "delete", "-", "contacts", "maillists", "options" },
    trash = { "new", "read", "restore", "delete", "empty", "-", "contacts", "maillists", "options" },
}

local function status_line(state)
    if not state.status then return gui.Nil {} end
    return gui.Label { label = state.status, align_h = "left" }
end

local function tab_row(player, state)
    local name = player:get_player_name()
    local titles = {
        S("Inbox") .. (unread_count(name) > 0 and (" (" .. unread_count(name) .. ")") or ""),
        S("Outbox"),
        S("Drafts"),
        S("Trash"),
    }
    local row = { spacing = GAP }
    for i = 1, trash_enabled(name) and 4 or 3 do
        local label = (i == state.box) and ("[ " .. titles[i] .. " ]") or titles[i]
        row[#row + 1] = gui.Button {
            label = label,
            h = ROW_H,
            expand = true,
            on_event = sbz_ui.clicking(function(p)
                local st = state_of(p)
                st.box = i
                st.status = nil
                return true
            end),
        }
    end
    return gui.HBox(row)
end

--------------------------------------------------------------------------------
-- Box view (inbox / outbox / drafts / trash)
--------------------------------------------------------------------------------

local function row_color(name, state, box, msg, is_selected, opts)
    local mix = {}
    if is_selected then mix[#mix + 1] = "selected" end
    if box == "inbox" then
        if not msg.read and opts.unread then mix[#mix + 1] = "important" end
        if opts.cc and not mail.player_in_list(name, msg.to) then mix[#mix + 1] = "additional" end
        if msg.spam then mix[#mix + 1] = "warning" end
        if table.indexof(opts.mutes, msg.from) >= 1 then mix[#mix + 1] = "muted" end
    end
    if #mix == 0 then return "" end
    return mail.get_color(mix)
end

local function build_table(player, ctx, state, messages)
    local name = player:get_player_name()
    local box = box_name(state)
    local tname = "mail_tbl_" .. box

    if #messages == 0 then
        ctx.form[tname] = nil
        state.rows = {}
        return gui.Label { label = S("No mail"), align_h = "center", align_v = "center", expand = true }
    end

    local opts = {
        unread = mail.get_setting(name, "unreadcolorenable"),
        cc = mail.get_setting(name, "cccolorenable"),
        mutes = mail.get_setting(name, "mute_list") or {},
    }
    local selected = {}
    for _, id in ipairs(selection(state)) do
        selected[id] = true
    end
    local last = last_selected(state)

    local cells, last_idx = {}, nil
    state.rows = {}
    for i, msg in ipairs(messages) do
        state.rows[i] = msg.id
        if msg.id == last then last_idx = i end

        local who
        if box == "inbox" then
            who = msg.from
        elseif box == "trash" and msg.from ~= name then
            who = msg.from
        else
            who = msg.to
        end
        local subject = (msg.subject and msg.subject ~= "") and short(msg.subject, 30) or S("(No subject)")

        -- In single mode the table's own highlight shows the selection, so the
        -- swatch is only needed (and only redrawn) in multi mode
        cells[#cells + 1] = row_color(name, state, box, msg, state.multi and selected[msg.id], opts)
        cells[#cells + 1] = short(who or "", 16)
        cells[#cells + 1] = subject
        cells[#cells + 1] = fmt_time(name, msg.time)
    end
    -- 0 = no highlighted row. nil would make flow default to row 1, and the
    -- client sends no event when that already-highlighted row is clicked.
    ctx.form[tname] = last_idx or 0

    local colors = sbz_ui.get_theme_colors(player)
    local table_opts = { border = "false" }
    if colors.box then table_opts.background = colors.box end
    if colors.text then table_opts.color = colors.text end
    if colors.highlight_bg then table_opts.highlight = colors.highlight_bg end
    if colors.highlight_fg then table_opts.highlight_text = colors.highlight_fg end

    return gui.VBox {
        expand = true,
        spacing = 0,
        gui.TableColumns {
            tablecolumns = {
                { type = "color", opts = {} },
                { type = "text", opts = { width = "8" } },
                { type = "text", opts = { width = "14" } },
                { type = "text", opts = { width = "9" } },
            },
        },
        gui.TableOptions { opts = table_opts },
        gui.Table {
            name = tname,
            w = 6.4,
            h = 4,
            expand = true,
            cells = cells,
            selected_idx = last_idx,
            on_event = function(p, c)
                local st = state_of(p)
                local idx = tonumber(c.form["mail_tbl_" .. box_name(st)])
                local id = idx and st.rows[idx]
                if not id then return true end
                local sel = st.sel[box_name(st)]
                local now = core.get_us_time()
                local last_click = st.last_click
                -- The redraw after the first click can make the client miss the
                -- double click, so two quick clicks on one row count as well
                local double = st.dcl
                    or (last_click ~= nil and last_click.id == id and now - last_click.time < DOUBLE_CLICK_US)
                st.dcl = false
                st.last_click = { id = id, time = now }
                if double and not st.multi then
                    local player_name = p:get_player_name()
                    st.last_click = nil
                    st.sel[box_name(st)] = { id }
                    if box_name(st) == "drafts" then
                        local draft = mail.get_message(player_name, id)
                        if draft then open_compose(c, st, draft) end
                    else
                        open_read(player_name, st, id)
                    end
                    return true
                end
                if st.multi then
                    local found
                    for i, existing in ipairs(sel) do
                        if existing == id then
                            found = i
                            break
                        end
                    end
                    if found then table.remove(sel, found) else table.insert(sel, id) end
                else
                    st.sel[box_name(st)] = { id }
                end
                -- Redrawing rebuilds the table, which makes the client forget the
                -- first click of a double click. Only multi mode needs it (row swatches).
                return st.multi
            end,
        },
    }
end

local function search(p, c)
    local st = state_of(p)
    st.filter = c.form.mail_filter or ""
    return true
end

local function controls(player, state)
    local box = box_name(state)
    local row = { spacing = GAP, align_v = "center" }

    if box == "inbox" or box == "outbox" then
        local first = box == "inbox" and S("From") or S("To")
        row[#row + 1] = gui.Dropdown {
            name = "mail_sortfield",
            w = 1.9,
            h = ROW_H,
            items = { first, S("Subject"), S("Date") },
            selected_idx = state.sortfield,
            index_event = true,
            on_event = function(p, c)
                local st = state_of(p)
                st.sortfield = tonumber(c.form.mail_sortfield) or st.sortfield
                return true
            end,
        }
        row[#row + 1] = gui.Dropdown {
            name = "mail_sortdir",
            w = 1.9,
            h = ROW_H,
            items = { S("Ascending"), S("Descending") },
            selected_idx = tonumber(state.sortdir) or 1,
            index_event = true,
            on_event = function(p, c)
                local st = state_of(p)
                st.sortdir = tostring(tonumber(c.form.mail_sortdir) or 1)
                return true
            end,
        }
    end

    row[#row + 1] = sbz_ui.themed_field(player, {
        name = "mail_filter",
        default = state.filter,
        w = 1.5,
        h = ROW_H,
        expand = true,
        on_key_enter = search,
    })
    row[#row + 1] = gui.ImageButton {
        w = ROW_H,
        h = ROW_H,
        texture_name = "ui_search_icon.png",
        tooltip = S("Filter"),
        on_event = sbz_ui.clicking(search),
    }
    return gui.HBox(row)
end

local function selection_row(player, state, shown)
    local box = box_name(state)
    if box == "drafts" or box == "trash" then return gui.Nil {} end
    return gui.VBox {
        spacing = GAP,
        gui.Checkbox {
            name = "mail_multi",
            label = S("Allow multiple selection"),
            selected = state.multi,
            align_h = "left",
            on_event = function(p, c)
                local st = state_of(p)
                st.multi = c.form.mail_multi == true
                if not st.multi then
                    local sel = st.sel[box_name(st)]
                    st.sel[box_name(st)] = { sel[#sel] }
                    if sel[#sel] == nil then st.sel[box_name(st)] = {} end
                end
                return true
            end,
        },
        gui.HBox {
            spacing = GAP,
            align_v = "center",
            gui.Label {
                label = S("@1 of @2 selected", tostring(#selection(state)), tostring(shown)),
                expand = true,
                align_h = "left",
            },
            button(S("(Un)select all"), actions.selectall),
        },
    }
end

local function build_box(player, ctx, state)
    local name = player:get_player_name()
    if state.box == 4 and not trash_enabled(name) then state.box = 1 end

    local messages = list_messages(name, state)
    prune_selection(state, messages)

    local left = gui.VBox {
        spacing = GAP,
        expand = true,
        build_table(player, ctx, state, messages),
        controls(player, state),
        selection_row(player, state, #messages),
    }

    return gui.VBox {
        spacing = GAP,
        tab_row(player, state),
        status_line(state),
        gui.HBox {
            spacing = metrics.btn_gap * 2,
            expand = true,
            left,
            button_column(COLUMN_LAYOUTS[box_name(state)]),
        },
    }
end

--------------------------------------------------------------------------------
-- Message view
--------------------------------------------------------------------------------

local function build_read(player, ctx, state)
    local name = player:get_player_name()
    local msg = state.message and mail.get_message(name, state.message)
    if not msg then
        to_box(state)
        return build_box(player, ctx, state)
    end

    local header = sbz_ui.panel(
        player,
        gui.VBox {
            spacing = 0,
            gui.Label { label = S("From") .. ": " .. (msg.from or ""), align_h = "left" },
            gui.Label { label = S("To") .. ": " .. short(msg.to or "", 70), align_h = "left" },
            gui.Label { label = S("CC") .. ": " .. short(msg.cc or "", 50), align_h = "left" },
            gui.Label { label = S("Date") .. ": " .. fmt_time(name, msg.time), align_h = "left" },
        }
    )

    return gui.HBox {
        spacing = metrics.btn_gap * 2,
        gui.VBox {
            spacing = GAP,
            expand = true,
            header,
            msg.spam and gui.Label { label = S("Marked as spam"), align_h = "left" } or gui.Nil {},
            gui.Label { label = S("Subject") .. ": " .. (msg.subject or ""), align_h = "left" },
            gui.Textarea {
                w = 6.4,
                h = 4,
                expand = true,
                default = msg.body or "",
            },
        },
        button_column({
            "reply", "replyall", "forward",
            "markspam", "unmarkspam", "togglemute", "receivers",
            "-", "delete", "back",
        }),
    }
end

--------------------------------------------------------------------------------
-- Compose view
--------------------------------------------------------------------------------

local function field_row(player, ctx, label, field)
    return gui.HBox {
        spacing = GAP,
        align_v = "center",
        gui.Label { label = label, min_w = 1.2, align_h = "left" },
        sbz_ui.themed_field(player, {
            name = field,
            default = ctx.form[field] or "",
            h = ROW_H,
            expand = true,
        }),
    }
end

local function read_compose(ctx)
    return {
        to = ctx.form.mail_to or "",
        cc = ctx.form.mail_cc or "",
        bcc = ctx.form.mail_bcc or "",
        subject = ctx.form.mail_subject or "",
        body = ctx.form.mail_body or "",
    }
end

local function save_draft(p, ctx, state)
    local f = read_compose(ctx)
    mail.save_draft({
        id = state.compose_id,
        from = p:get_player_name(),
        to = f.to,
        cc = f.cc,
        bcc = f.bcc,
        subject = f.subject,
        body = f.body,
    })
end

local function send(p, ctx)
    local name = p:get_player_name()
    local state = state_of(p)
    local f = read_compose(ctx)

    -- An incomplete mail is stored as a draft, like the regular window does
    if (f.to == "" and f.cc == "" and f.bcc == "") or f.body == "" then
        save_draft(p, ctx, state)
        to_box(state, S("Saved as draft."))
        return true
    end

    local success, err = mail.send({
        id = state.compose_id,
        from = name,
        to = f.to,
        cc = f.cc,
        bcc = f.bcc,
        subject = f.subject,
        body = f.body,
    })
    if not success then
        sbz_ui.show_error(p, tostring(err or S("Could not send the message.")))
        return true
    end

    -- Remember recipients that are not contacts yet
    local contacts = mail.get_contacts(name)
    for _, recipient in ipairs(mail.parse_player_list(f.to)) do
        local known = recipient:sub(1, 1) == "@"
        for _, contact in ipairs(contacts) do
            if contact.name == recipient then known = true end
        end
        if not known then mail.update_contact(name, { name = recipient, note = "" }) end
    end

    state.sel.drafts = {}
    to_box(state, S("Message sent."))
    return true
end

local function build_compose(player, ctx, state)
    return gui.VBox {
        spacing = GAP,
        field_row(player, ctx, S("To") .. ":", "mail_to"),
        field_row(player, ctx, S("CC") .. ":", "mail_cc"),
        field_row(player, ctx, S("BCC") .. ":", "mail_bcc"),
        field_row(player, ctx, S("Subject") .. ":", "mail_subject"),
        gui.Textarea {
            name = "mail_body",
            w = 6,
            h = 4,
            expand = true,
            default = ctx.form.mail_body or "",
        },
        gui.HBox {
            spacing = GAP,
            button(S("Cancel"), function(p)
                to_box(state_of(p))
                return true
            end),
            button(S("Save draft"), function(p, c)
                local st = state_of(p)
                save_draft(p, c, st)
                to_box(st, S("Draft saved."))
                return true
            end),
            gui.Spacer {},
            button(S("Send"), send),
        },
    }
end

-- flow reduces a table event to its row number, so note double clicks before it
-- runs (later registrations run first). Returns nothing so flow still gets the event.
core.register_on_player_receive_fields(function(player, _, fields)
    for _, box in ipairs(BOXES) do
        local value = fields["mail_tbl_" .. box]
        if value then
            state_of(player).dcl = core.explode_table_event(value).type == "DCL"
        end
    end
end)

--------------------------------------------------------------------------------
-- Contacts, mail lists, options and receivers
--------------------------------------------------------------------------------

local function title_label(text)
    return gui.Label { label = text, align_h = "left" }
end

---Table of { name, note } rows. `state[key]` holds the selected row's name.
local function name_table(ctx, state, key, entries, prefix)
    if #entries == 0 then
        ctx.form["mail_tbl_" .. key] = nil
        return gui.Label { label = S("None yet"), align_h = "center", align_v = "center", expand = true }
    end
    local cells, names, selected = {}, {}, nil
    for i, entry in ipairs(entries) do
        names[i] = entry.name
        if entry.name == state[key] then selected = i end
        cells[#cells + 1] = prefix .. short(entry.name, 20)
        cells[#cells + 1] = short((entry.note or entry.desc or ""):gsub("\n", " "), 30)
    end
    -- The table always highlights a row, so make that row the real selection.
    -- Otherwise Edit/Delete see nothing selected, and clicking the highlighted
    -- row sends no event to fix it.
    if not selected then
        selected = 1
        state[key] = names[1]
    end
    ctx.form["mail_tbl_" .. key] = selected
    return gui.VBox {
        expand = true,
        spacing = 0,
        gui.TableColumns {
            tablecolumns = {
                { type = "text", opts = { width = "10" } },
                { type = "text", opts = { width = "14" } },
            },
        },
        gui.Table {
            name = "mail_tbl_" .. key,
            w = 6.4,
            h = 4,
            expand = true,
            cells = cells,
            selected_idx = selected,
            on_event = function(p, c)
                local name = names[tonumber(c.form["mail_tbl_" .. key])]
                if name then state_of(p)[key] = name end
                -- no redraw: nothing on screen depends on the selection
                return false
            end,
        },
    }
end

local function list_view(ctx, state, title, key, entries, prefix, on_new, on_edit, on_delete)
    return gui.VBox {
        spacing = GAP,
        title_label(title),
        status_line(state),
        gui.HBox {
            spacing = metrics.btn_gap * 2,
            expand = true,
            name_table(ctx, state, key, entries, prefix),
            gui.VBox {
                spacing = BTN_GAP,
                button(S("New"), on_new),
                button(S("Edit"), on_edit),
                button(S("Delete"), on_delete),
                gui.Spacer {},
                button(S("Back"), actions.back),
            },
        },
    }
end

local function open_contact(ctx, state, contact)
    state.editing = contact and contact.name or nil
    ctx.form.mail_cname = contact and contact.name or ""
    ctx.form.mail_cnote = contact and contact.note or ""
    to_mode(state, "edit_contact")
end

local function build_contacts(player, ctx, state)
    local name = player:get_player_name()
    return list_view(ctx, state, S("Contacts"), "contact", mail.get_contacts(name), "",
        function(p, c)
            open_contact(c, state_of(p))
            return true
        end,
        function(p, c)
            local st = state_of(p)
            local contact = st.contact and mail.get_contact(p:get_player_name(), st.contact)
            if contact then open_contact(c, st, contact) end
            return true
        end,
        function(p)
            local st = state_of(p)
            if st.contact then mail.delete_contact(p:get_player_name(), st.contact) end
            st.contact = nil
            return true
        end)
end

local function open_list(ctx, state, list)
    state.editing = list and list.name or nil
    ctx.form.mail_lname = list and list.name or ""
    ctx.form.mail_ldesc = list and list.desc or ""
    ctx.form.mail_lplayers = list and mail.concat_player_list(list.players) or ""
    to_mode(state, "edit_list")
end

local function build_maillists(player, ctx, state)
    local name = player:get_player_name()
    return list_view(ctx, state, S("Mail lists"), "list", mail.get_maillists(name), "@",
        function(p, c)
            open_list(c, state_of(p))
            return true
        end,
        function(p, c)
            local st = state_of(p)
            local list = st.list and mail.get_maillist_by_name(p:get_player_name(), st.list)
            if list then open_list(c, st, list) end
            return true
        end,
        function(p)
            local st = state_of(p)
            if st.list then mail.delete_maillist(p:get_player_name(), st.list) end
            st.list = nil
            return true
        end)
end

local function editor_buttons(back_mode, save)
    return gui.HBox {
        spacing = GAP,
        button(S("Back"), function(p)
            to_mode(state_of(p), back_mode)
            return true
        end),
        gui.Spacer {},
        button(S("Save"), save),
    }
end

local function build_edit_contact(player, ctx, state)
    return gui.VBox {
        spacing = GAP,
        status_line(state),
        field_row(player, ctx, S("Player name") .. ":", "mail_cname"),
        title_label(S("Note")),
        gui.Textarea { name = "mail_cnote", w = 6, h = 3, expand = true, default = ctx.form.mail_cnote or "" },
        editor_buttons("contacts", function(p, c)
            local name = p:get_player_name()
            local st = state_of(p)
            local new = c.form.mail_cname or ""
            if new == "" then
                st.status = S("The contact name cannot be empty.")
            elseif new ~= st.editing and mail.get_contact(name, new) then
                st.status = S("That name is already in your contacts")
            else
                if st.editing and st.editing ~= new then mail.delete_contact(name, st.editing) end
                mail.update_contact(name, { name = new, note = c.form.mail_cnote or "" })
                st.contact = new
                to_mode(st, "contacts")
            end
            return true
        end),
    }
end

local function build_edit_list(player, ctx, state)
    return gui.VBox {
        spacing = GAP,
        status_line(state),
        field_row(player, ctx, S("Maillist name") .. ":", "mail_lname"),
        field_row(player, ctx, S("Desc") .. ":", "mail_ldesc"),
        title_label(S("Players")),
        gui.Textarea { name = "mail_lplayers", w = 6, h = 3, expand = true, default = ctx.form.mail_lplayers or "" },
        editor_buttons("maillists", function(p, c)
            local name = p:get_player_name()
            local st = state_of(p)
            local new = c.form.mail_lname or ""
            if new == "" then
                st.status = S("The mailing list name cannot be empty.")
            elseif new ~= st.editing and mail.get_maillist_by_name(name, new) then
                st.status = S("That name is already in your mailing lists.")
            else
                mail.update_maillist(name, {
                    owner = name,
                    name = new,
                    desc = c.form.mail_ldesc or "",
                    players = mail.parse_player_list((c.form.mail_lplayers or ""):gsub("\n", " ")),
                }, st.editing)
                st.list = new
                to_mode(st, "maillists")
            end
            return true
        end),
    }
end

local function save_options(p, c)
    local name = p:get_player_name()
    local st = state_of(p)
    for key, def in pairs(mail.settings) do
        local value = c.form["mailset_" .. key]
        if def.type == "bool" then
            value = value == true
        elseif def.type == "index" or def.type == "number" then
            value = tonumber(value)
        elseif def.type == "list" then
            value = mail.parse_player_list(value)
        end
        if key == "date_format" and (value == "" or not pcall(os.date, value, 0)) then value = nil end
        if value ~= nil then mail.set_setting(name, key, value) end
    end
    st.sortfield = mail.get_setting(name, "defaultsortfield")
    st.sortdir = tostring(mail.get_setting(name, "defaultsortdirection"))
    mail.hud_update(name, mail.get_storage_entry(name).inbox)
    to_box(st, S("Settings saved."))
    return true
end

local function build_options(player, ctx)
    local rows = { name = "mail_options_scroll", w = 6, h = 4, expand = true, spacing = GAP }
    for _, group in ipairs(mail.settings_groups) do
        rows[#rows + 1] = title_label("-- " .. group.label .. " --")
        local keys = {}
        for key, def in pairs(mail.settings) do
            if def.group == group.name then keys[#keys + 1] = key end
        end
        table.sort(keys, function(a, b) return mail.settings[a].index < mail.settings[b].index end)
        for _, key in ipairs(keys) do
            local def = mail.settings[key]
            local field = "mailset_" .. key
            if def.type == "bool" then
                rows[#rows + 1] = gui.Checkbox {
                    name = field,
                    label = def.label,
                    selected = ctx.form[field] == true,
                    align_h = "left",
                }
            else
                rows[#rows + 1] = title_label(def.label)
                if def.type == "index" then
                    rows[#rows + 1] = gui.Dropdown {
                        name = field,
                        h = ROW_H,
                        items = def.dataset,
                        selected_idx = tonumber(ctx.form[field]) or def.default,
                        index_event = true,
                    }
                else
                    rows[#rows + 1] = sbz_ui.themed_field(player, {
                        name = field,
                        default = ctx.form[field] or "",
                        h = ROW_H,
                    })
                end
            end
        end
    end
    return gui.VBox {
        spacing = GAP,
        gui.HBox {
            spacing = GAP,
            gui.Label { label = S("Settings"), expand = true, align_h = "left" },
            button(S("About"), function(p)
                to_mode(state_of(p), "about")
                return true
            end),
        },
        gui.ScrollableVBox(rows),
        editor_buttons("box", save_options),
    }
end

local function build_receivers(player, ctx, state)
    local msg = state.message and mail.get_message(player:get_player_name(), state.message)
    if not msg then
        to_box(state)
        return build_box(player, ctx, state)
    end
    local lines = { S("From") .. ": " .. (msg.from or "") }
    local function add(label, list)
        lines[#lines + 1] = ""
        lines[#lines + 1] = label .. ":"
        for _, who in ipairs(mail.parse_player_list(list)) do
            lines[#lines + 1] = who
        end
    end
    add(S("To"), msg.to)
    add(S("CC"), msg.cc)
    return gui.VBox {
        spacing = GAP,
        title_label(S("Receivers")),
        gui.Textarea { w = 6, h = 4, expand = true, default = table.concat(lines, "\n") },
        button(S("Back"), function(p)
            local st = state_of(p)
            to_mode(st, st.receivers_from or "box")
            return true
        end),
    }
end

local function build_about()
    local lines = {
        "Mail",
        S("Provided by skyblock_zero"),
        S("Version: @1", "2.0"),
        "",
        S("Licenses") .. ": " .. S("Expat (code), WTFPL (textures)"),
        "",
        S("Communication using this system is NOT guaranteed to be private!") .. " "
            .. S("Admins are able to view the messages of any player."),
        "",
        "GitHub: https://codeberg.org/skyblock_zero/skyblock_zero/src/branch/master/mods/sbz_mail",
        "ContentDB: https://content.luanti.org/packages/zanderdev/skyblock_zero/",
        "",
        S("Contributors") .. ":",
    }
    for _, person in ipairs(mail.about_contributors) do
        local roles = {}
        for _, group in ipairs(mail.about_groups) do
            if table.indexof(person.groups, group[1]) >= 1 then roles[#roles + 1] = group[2] end
        end
        lines[#lines + 1] = person.name .. " - " .. table.concat(roles, ", ")
    end
    return gui.VBox {
        spacing = GAP,
        title_label(S("About")),
        gui.Textarea { w = 6, h = 4, expand = true, default = table.concat(lines, "\n") },
        -- the option fields are still in ctx.form, so unsaved edits are kept
        button(S("Back"), function(p)
            to_mode(state_of(p), "options")
            return true
        end),
    }
end

local VIEWS = {
    about = build_about,
    box = build_box,
    read = build_read,
    compose = build_compose,
    contacts = build_contacts,
    edit_contact = build_edit_contact,
    maillists = build_maillists,
    edit_list = build_edit_list,
    options = build_options,
    receivers = build_receivers,
}

--------------------------------------------------------------------------------
-- Page and tab button
--------------------------------------------------------------------------------

sbz_ui.register_page("mail", {
    build = function(player, ctx)
        local state = state_of(player)
        local body = (VIEWS[state.mode] or build_box)(player, ctx, state)
        return body, { draw_inventory = false }
    end,
    on_enter = function(player)
        local state = state_of(player)
        state.mode = "box"
        state.status = nil
    end,
})

-- No on_event: a click opens the page of the same name.
sbz_ui.register_button("mail", {
    texture_name = "mail_button.png",
    tooltip = function(player)
        local unread = unread_count(player:get_player_name())
        return unread > 0 and S("Mail (@1 unread)", unread) or S("Mail")
    end,
})

-- Open the mail page. /mail does not use this: it opens the windows in ui/
function mail.show_sbz_page(player)
    local ctx = sbz_ui.get_context(player)
    state_of(player).mode = "box"
    sbz_ui.change_page(player, ctx, "mail")
    sbz_ui.form:show(player, ctx)
end
