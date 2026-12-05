-- Chat-command interface for the mail mod.
-- Every feature of the formspec GUI is reachable through "/mail <subcommand>".
-- "/mail gui" still opens the original formspec interface.

local f = string.format
local color = core.colorize

local PER_PAGE = 10
local BOXES = { "inbox", "outbox", "drafts", "trash" }
local SORTFIELDS = {
	inbox = { "from", "subject", "time" },
	outbox = { "to", "subject", "time" },
	drafts = { "to", "subject", "time" },
	trash = { "from", "subject", "time" },
}

----------------------------------------------------------------------
-- per-player ephemeral context
----------------------------------------------------------------------
-- ctx[name] = {
--   box     = last used mailbox (like the GUI's selected tab),
--   lists   = { [box] = { ids... } }  numbering of the last listing,
--   compose = in-progress message { id,to,cc,bcc,subject,body },
-- }
local ctx = {}

local function get_ctx(name)
	if not ctx[name] then
		ctx[name] = { box = "inbox", lists = {} }
	end
	return ctx[name]
end

core.register_on_leaveplayer(function(player)
	ctx[player:get_player_name()] = nil
end)

----------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------
local function trim(s)
	return (s or ""):match("^%s*(.-)%s*$")
end

-- turn the literal two characters "\n" into real newlines
local function unescape_newlines(s)
	return (s:gsub("\\n", "\n"))
end

local function fmt_date(name, t)
	if type(t) ~= "number" then
		return "?"
	end
	local ok, res = pcall(
		os.date,
		mail.get_setting(name, "date_format"),
		t + 3600 * mail.get_setting(name, "timezone_offset")
	)
	return ok and res or tostring(t)
end

local function resolve_box(s)
	s = s:lower()
	for _, box in ipairs(BOXES) do
		if box:sub(1, #s) == s then
			return box
		end
	end
end

local function find_msg(name, box, id)
	for _, m in ipairs(mail.get_storage_entry(name)[box]) do
		if m.id == id then
			return m
		end
	end
end

local function sort_key(msg, field)
	if field == "time" then
		return msg.time or 0
	end
	return tostring(msg[field] or ""):lower()
end

-- build the filtered and sorted list of message ids of a mailbox
-- opts: filter (string), sort (field name), desc (bool), unread (bool)
local function build_list(name, box, opts)
	opts = opts or {}
	local msgs = mail.get_storage_entry(name)[box]
	local filter = opts.filter and opts.filter ~= "" and opts.filter:lower() or nil

	local results = {}
	for _, m in ipairs(msgs) do
		local keep = true
		if filter then
			keep = false
			for _, field in ipairs({ "from", "to", "subject" }) do
				local v = m[field]
				if v and v:lower():find(filter, 1, true) then
					keep = true
					break
				end
			end
		end
		if keep and opts.unread and m.read then
			keep = false
		end
		if keep then
			results[#results + 1] = m
		end
	end

	local field = opts.sort
	local desc = opts.desc
	if not field then
		field = SORTFIELDS[box][mail.get_setting(name, "defaultsortfield")] or "time"
	end
	if desc == nil then
		desc = mail.get_setting(name, "defaultsortdirection") == 2
	end
	table.sort(results, function(a, b)
		local ka, kb = sort_key(a, field), sort_key(b, field)
		if ka == kb then
			return tostring(a.id) < tostring(b.id)
		end
		if desc then
			return ka > kb
		end
		return ka < kb
	end)

	local ids = {}
	for i, m in ipairs(results) do
		ids[i] = m.id
	end
	return ids
end

local function get_list(name, box)
	local c = get_ctx(name)
	if not c.lists[box] then
		c.lists[box] = build_list(name, box)
	end
	return c.lists[box]
end

local function invalidate(name)
	get_ctx(name).lists = {}
end

-- Parse a message selector such as "3", "2-4", "1,3,5-7", "all", "last",
-- optionally prefixed with a mailbox: "o2", "outbox:1-3", "t:all".
-- Returns box, ids  or  nil, nil, errormessage
local function parse_selector(name, tok, single)
	if not tok or tok == "" then
		return nil, nil, "Specify a message number (e.g. 3, 2-4, 1,3,5, all, last)."
	end
	local c = get_ctx(name)
	local box
	local prefix, rest = tok:match("^(%a+):(.*)$")
	if not prefix then
		prefix, rest = tok:match("^(%a+)(%d.*)$")
	end
	if prefix then
		box = resolve_box(prefix)
		if not box then
			return nil, nil, f("Unknown mailbox %q (use inbox, outbox, drafts or trash).", prefix)
		end
	else
		box = c.box
		rest = tok
	end

	local list = get_list(name, box)
	local ids, seen = {}, {}
	local function add(id)
		if not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end

	rest = rest:lower()
	if rest == "all" then
		for _, id in ipairs(list) do
			add(id)
		end
	elseif rest == "last" then
		if list[#list] then
			add(list[#list])
		end
	else
		for part in rest:gmatch("[^,]+") do
			local a, b = part:match("^(%d+)-(%d+)$")
			if not a then
				a = part:match("^(%d+)$")
				b = a
			end
			if not a then
				return nil, nil, f("%q is not a valid message selector.", part)
			end
			a, b = tonumber(a), tonumber(b)
			if a > b then
				a, b = b, a
			end
			for i = a, b do
				if not list[i] then
					return nil, nil, f("There is no message #%d in your %s.", i, box)
				end
				add(list[i])
			end
		end
	end

	if #ids == 0 then
		return nil, nil, f("No messages selected in your %s.", box)
	end
	if single then
		ids = { ids[1] }
	end
	c.box = box
	return box, ids
end

local function summarize(msg, box)
	local who = (box == "inbox" or box == "trash") and msg.from or msg.to
	return f("%s: %s", who or "?", msg.subject or "")
end

----------------------------------------------------------------------
-- listing and reading
----------------------------------------------------------------------
local function cmd_list(name, box, param)
	local opts = { }
	local filter_words = {}
	local page = 1
	for word in param:gmatch("%S+") do
		local k, v = word:match("^(%a+)=(.+)$")
		if k == "page" and tonumber(v) then
			page = math.max(1, math.floor(tonumber(v)))
		elseif k == "sort" then
			v = v:lower()
			if v == "date" or v == "time" then
				opts.sort = "time"
			elseif v == "subject" then
				opts.sort = "subject"
			elseif v == "from" or v == "to" then
				opts.sort = SORTFIELDS[box][1]
			else
				return false, "sort= must be from, to, subject or date."
			end
		elseif k == "dir" then
			v = v:lower()
			if v == "asc" then
				opts.desc = false
			elseif v == "desc" then
				opts.desc = true
			else
				return false, "dir= must be asc or desc."
			end
		elseif word:lower() == "unread" then
			opts.unread = true
		else
			filter_words[#filter_words + 1] = word
		end
	end
	opts.filter = table.concat(filter_words, " ")

	local c = get_ctx(name)
	local ids = build_list(name, box, opts)
	c.lists[box] = ids
	c.box = box

	local total_unread = 0
	if box == "inbox" then
		for _, m in ipairs(mail.get_storage_entry(name).inbox) do
			if not m.read then
				total_unread = total_unread + 1
			end
		end
	end

	local pages = math.max(1, math.ceil(#ids / PER_PAGE))
	if page > pages then
		page = pages
	end

	local title = box:sub(1, 1):upper() .. box:sub(2)
	local head = f("%s: %d message%s", title, #ids, #ids == 1 and "" or "s")
	if box == "inbox" then
		head = head .. f(", %d unread total", total_unread)
	end
	if opts.filter ~= "" then
		head = head .. f(", filter %q", opts.filter)
	end
	head = head .. f(" - page %d/%d", page, pages)

	local lines = { color("#FFFF00", head) }
	if #ids == 0 then
		lines[#lines + 1] = "(empty)"
	end
	for i = (page - 1) * PER_PAGE + 1, math.min(#ids, page * PER_PAGE) do
		local m = find_msg(name, box, ids[i])
		if m then
			local flags = ""
			if box == "inbox" and not m.read then
				flags = flags .. color("#55FF55", "*")
			end
			if m.spam then
				flags = flags .. color("#FF5555", "[spam]")
			end
			if box == "inbox" and not mail.player_in_list(name, m.to) and mail.player_in_list(name, m.cc) then
				flags = flags .. "(cc)"
			end
			lines[#lines + 1] = f(
				"#%d%s %s | %s | %s",
				i,
				flags ~= "" and (" " .. flags) or "",
				fmt_date(name, m.time),
				(box == "inbox" or box == "trash") and (m.from or "?") or (m.to or "?"),
				m.subject or ""
			)
		end
	end
	local prefix = "/mail " .. box
	if pages > 1 then
		lines[#lines + 1] = f("Next page: %s page=%d", prefix, math.min(pages, page + 1))
	end
	lines[#lines + 1] = "Read one with /mail read <number>."
	return true, table.concat(lines, "\n")
end

local function cmd_read(name, param)
	local box, ids, err = parse_selector(name, trim(param):match("^(%S*)"), true)
	if not box then
		return false, err
	end
	local m = find_msg(name, box, ids[1])
	if not m then
		return false, "Message not found."
	end
	local lines = {
		color("#FFFF00", f("--- %s message ---", box)),
		"From: " .. (m.from or "?"),
		"To: " .. (m.to or ""),
	}
	if m.cc and m.cc ~= "" then
		lines[#lines + 1] = "CC: " .. m.cc
	end
	if m.bcc and m.bcc ~= "" and m.from == name then
		lines[#lines + 1] = "BCC: " .. m.bcc
	end
	local ago = ""
	if type(m.time) == "number" then
		ago = os.time() - m.time >= 1 and (" (" .. mail.time_ago(m.time) .. ")") or " (just now)"
	end
	lines[#lines + 1] = "Date: " .. fmt_date(name, m.time) .. ago
	lines[#lines + 1] = "Subject: " .. (m.subject or "")
	lines[#lines + 1] = ""
	lines[#lines + 1] = m.body or ""
	lines[#lines + 1] = color("#FFFF00", "---")
	lines[#lines + 1] = "Reply: /mail reply | /mail replyall | /mail forward | /mail delete"

	get_ctx(name).current = { box = box, id = ids[1] }
	if box == "inbox" and not m.read and mail.get_setting(name, "auto_marking_read") then
		mail.mark_read(name, m.id)
	end
	return true, table.concat(lines, "\n")
end

-- resolve a selector, or fall back to the message that was read last
local function looks_like_selector(tok)
	tok = tok:lower()
	local rest = tok:match("^%a+:(.*)$") or tok:match("^%a+(%d.*)$") or tok
	return rest == "all" or rest == "last" or rest:match("^[%d,%-]+$") ~= nil
end

local function selector_or_current(name, param)
	local tok = trim(param):match("^(%S+)")
	if tok and not looks_like_selector(tok) then
		-- not a selector: the whole parameter is extra text for the current message
		local cur = get_ctx(name).current
		if cur and find_msg(name, cur.box, cur.id) then
			return cur.box, cur.id, trim(param)
		end
		return nil, "Specify a message number (e.g. /mail reply 3), or read a message first."
	end
	if tok then
		local box, ids, err = parse_selector(name, tok, true)
		if not box then
			return nil, err
		end
		return box, ids[1], trim(param:match("^%s*%S+%s*(.*)$"))
	end
	local cur = get_ctx(name).current
	if cur and find_msg(name, cur.box, cur.id) then
		return cur.box, cur.id, ""
	end
	return nil, "Specify a message number (e.g. /mail reply 3), or read a message first."
end

local function cmd_receivers(name, param)
	local box, id, err = selector_or_current(name, param)
	if not box then
		return false, err
	end
	local m = find_msg(name, box, id)
	local function line(label, list)
		local players = mail.parse_player_list(list or "")
		return f("%s (%d): %s", label, #players, #players > 0 and table.concat(players, ", ") or "-")
	end
	local lines = { "From: " .. (m.from or "?"), line("To", m.to), line("CC", m.cc) }
	if m.from == name then
		lines[#lines + 1] = line("BCC", m.bcc)
	end
	return true, table.concat(lines, "\n")
end

----------------------------------------------------------------------
-- composing
----------------------------------------------------------------------
local function compose_text(cp, title)
	local lines = {
		color("#FFFF00", title or "Message in progress"),
		"To: " .. cp.to,
		"CC: " .. cp.cc,
		"BCC: " .. cp.bcc,
		"Subject: " .. cp.subject,
		"Body:",
		cp.body == "" and "(empty)" or cp.body,
		color("#FFFF00", "---"),
		"/mail to|cc|bcc <players>  /mail subject <text>  /mail body <text>  /mail add <text>",
		"/mail send  /mail save  /mail cancel",
	}
	return table.concat(lines, "\n")
end

local function start_compose(name, init, title)
	local c = get_ctx(name)
	c.compose = { id = mail.new_uuid(), to = "", cc = "", bcc = "", subject = "", body = "" }
	for k, v in pairs(init or {}) do
		c.compose[k] = v
	end
	return true, compose_text(c.compose, title or "New message")
end

local function normalize_players(s)
	return mail.concat_player_list(mail.parse_player_list(s or ""))
end

local function cmd_set_field(name, field, param)
	local c = get_ctx(name)
	if not c.compose then
		start_compose(name)
	end
	local cp = c.compose
	param = trim(param)

	if field == "to" or field == "cc" or field == "bcc" then
		if param:sub(1, 1) == "+" then
			cp[field] = normalize_players(cp[field] .. "," .. param:sub(2))
		else
			cp[field] = normalize_players(param)
		end
	elseif field == "subject" then
		cp.subject = param
	elseif field == "body" then
		cp.body = unescape_newlines(param)
	elseif field == "add" then
		if param == "" then
			return false, "Usage: /mail add <text>  (appends a new line to the body; use \\n for more lines)"
		end
		param = unescape_newlines(param)
		cp.body = cp.body == "" and param or (cp.body .. "\n" .. param)
	end
	return true, compose_text(cp)
end

local function remember_contacts(name, to)
	for _, recipient in ipairs(mail.parse_player_list(to)) do
		if recipient:sub(1, 1) ~= "@" and not mail.get_contact(name, recipient) then
			mail.update_contact(name, { name = recipient, note = "" })
		end
	end
end

local function send_message(name, m)
	m.from = name
	m.to, m.cc, m.bcc = m.to or "", m.cc or "", m.bcc or ""
	if m.to == "" and m.cc == "" and m.bcc == "" then
		return false, "You did not specify any recipient. Use /mail to <players>."
	end
	if (m.body or "") == "" then
		return false, "The message body is empty. Use /mail body <text>."
	end
	if (m.subject or "") == "" then
		m.subject = "(No subject)"
	end
	local to_for_contacts = m.to
	local ok, err = mail.send(m)
	if not ok then
		return false, err or "The mail could not be sent."
	end
	remember_contacts(name, to_for_contacts)
	local c = get_ctx(name)
	c.compose = nil
	invalidate(name)
	return true, color("#55FF55", "Mail sent") .. " to " .. m.to .. (m.cc ~= "" and (", CC: " .. m.cc) or "")
end

local function cmd_send(name, param)
	param = trim(param)
	local c = get_ctx(name)
	if param == "" then
		if not c.compose then
			return false,
				"No message in progress. Use /mail send <players> <subject> | <body>, or start with /mail compose."
		end
		return send_message(name, table.copy(c.compose))
	end
	-- one-shot: /mail send <players> <subject> | <body>
	local to, rest = param:match("^(%S+)%s*(.*)$")
	local subject, body = rest:match("^(.-)%s*|%s*(.*)$")
	if not subject then
		return false, "Usage: /mail send <player[,player...]> <subject> | <body>   (use \\n for line breaks)"
	end
	return send_message(name, {
		id = mail.new_uuid(),
		to = normalize_players(to),
		subject = subject,
		body = unescape_newlines(body),
	})
end

local function cmd_save(name)
	local c = get_ctx(name)
	if not c.compose then
		return false, "No message in progress."
	end
	local cp = c.compose
	local ok, err = mail.save_draft({
		id = cp.id,
		from = name,
		to = cp.to,
		cc = cp.cc,
		bcc = cp.bcc,
		subject = cp.subject ~= "" and cp.subject or "(No subject)",
		body = cp.body,
	})
	if not ok then
		return false, err
	end
	c.compose = nil
	invalidate(name)
	return true, "Draft saved. See /mail drafts."
end

local function cmd_cancel(name)
	local c = get_ctx(name)
	if not c.compose then
		return false, "No message in progress."
	end
	c.compose = nil
	return true, "Message discarded."
end

local function quote(body)
	return "> " .. (body or ""):gsub("\n", "\n> ")
end

local function cmd_reply(name, param, mode)
	local box, id, extra = selector_or_current(name, param)
	if not box then
		return false, id
	end
	local m = find_msg(name, box, id)
	local subject = m.subject or ""
	if mode == "forward" then
		local body = quote(m.body)
		if extra ~= "" then
			body = unescape_newlines(extra) .. "\n" .. body
		end
		return start_compose(name, { subject = "Fw: " .. subject, body = body }, "Forwarding message")
	end

	local to, cc
	if mode == "reply" then
		-- replying to your own sent mail goes to its recipients
		to = m.from == name and (m.to or "") or (m.from or "")
		cc = ""
	else -- replyall
		local list = mail.parse_player_list((m.from and (m.from .. ", ") or "") .. (m.to or ""))
		for i = #list, 1, -1 do
			if list[i] == name then
				table.remove(list, i)
			end
		end
		to = mail.concat_player_list(list)
		local ccl = mail.parse_player_list(m.cc)
		for i = #ccl, 1, -1 do
			if ccl[i] == name then
				table.remove(ccl, i)
			end
		end
		cc = mail.concat_player_list(ccl)
	end
	local body = quote(m.body)
	if extra ~= "" then
		body = unescape_newlines(extra) .. "\n" .. body
	end
	return start_compose(name, { to = to, cc = cc, subject = "Re: " .. subject, body = body }, "Replying")
end

local function cmd_edit(name, param)
	local box, ids, err = parse_selector(name, trim(param):match("^(%S*)") or "", true)
	if not box then
		return false, err
	end
	if box ~= "drafts" then
		return false, "Only drafts can be edited. Use /mail edit d<number>, e.g. /mail edit d1."
	end
	local m = find_msg(name, box, ids[1])
	return start_compose(name, {
		id = m.id,
		to = m.to or "",
		cc = m.cc or "",
		bcc = m.bcc or "",
		subject = m.subject or "",
		body = m.body or "",
	}, "Editing draft")
end

----------------------------------------------------------------------
-- acting on messages
----------------------------------------------------------------------
local function cmd_delete(name, param)
	local box, ids, err = parse_selector(name, trim(param):match("^(%S*)") or "")
	if not box then
		return false, err
	end
	local summary
	if #ids == 1 then
		local m = find_msg(name, box, ids[1])
		summary = m and summarize(m, box)
	end
	if box == "trash" or not mail.get_setting(name, "trash_move_enable") then
		mail.delete_mail(name, ids, box == "trash")
	else
		mail.trash_mail(name, ids)
	end
	invalidate(name)
	local verb = (box == "trash" or not mail.get_setting(name, "trash_move_enable")) and "Deleted" or "Moved to trash"
	return true, f("%s from %s: %d message%s%s. Numbers have been renumbered.", verb, box, #ids, #ids == 1 and "" or "s",
		summary and (" (" .. summary .. ")") or "")
end

local function cmd_restore(name, param)
	local tok = trim(param):match("^(%S*)") or ""
	if not tok:find("^t") and not tok:find("^%d") and tok ~= "all" and tok ~= "last" then
		return false, "Usage: /mail restore <number|range|all>  (numbers refer to the trash)"
	end
	-- numbers without prefix refer to the trash here
	if tok:find("^%d") or tok == "all" or tok == "last" then
		tok = "t:" .. tok
	end
	local box, ids, err = parse_selector(name, tok)
	if not box then
		return false, err
	end
	if box ~= "trash" then
		return false, "Only messages in the trash can be restored."
	end
	for _, id in ipairs(ids) do
		mail.restore_mail(name, id)
	end
	invalidate(name)
	return true, f("Restored %d message%s.", #ids, #ids == 1 and "" or "s")
end

local function cmd_empty(name)
	local n = #mail.get_storage_entry(name).trash
	mail.empty_trash(name)
	invalidate(name)
	return true, f("Trash emptied (%d message%s permanently deleted).", n, n == 1 and "" or "s")
end

local function cmd_mark(name, param, action)
	local box, ids, err = parse_selector(name, trim(param):match("^(%S*)") or "")
	if not box then
		return false, err
	end
	if box ~= "inbox" then
		return false, "Only inbox messages can be marked."
	end
	mail[action](name, ids)
	return true, f("%d message%s updated.", #ids, #ids == 1 and "" or "s")
end

----------------------------------------------------------------------
-- muting
----------------------------------------------------------------------
local function cmd_mutes(name, param, mode)
	local current = table.copy(mail.get_setting(name, "mute_list"))
	if mode == "list" then
		return true,
			"Muted players (" .. #current .. "): " .. (#current > 0 and table.concat(current, ", ") or "none")
	end
	local targets = mail.parse_player_list(param)
	if #targets == 0 then
		-- fall back to the sender of the message that was read last
		local cur = get_ctx(name).current
		local m = cur and find_msg(name, cur.box, cur.id)
		if m and m.from then
			targets = { m.from }
		else
			return false, f("Usage: /mail %s <player>", mode)
		end
	end
	for _, t in ipairs(targets) do
		local idx = table.indexof(current, t)
		if mode == "mute" and idx == -1 then
			table.insert(current, t)
		elseif mode == "unmute" and idx ~= -1 then
			table.remove(current, idx)
		end
	end
	mail.set_setting(name, "mute_list", current)
	local now = mail.get_setting(name, "mute_list")
	return true, "Muted players: " .. (#now > 0 and table.concat(now, ", ") or "none")
end

----------------------------------------------------------------------
-- contacts
----------------------------------------------------------------------
local function sorted_contacts(name)
	local list = table.copy(mail.get_contacts(name))
	table.sort(list, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	return list
end

local function cmd_contacts(name)
	local list = sorted_contacts(name)
	if #list == 0 then
		return true, "No contacts. Add one with /mail contact add <player> [note]"
	end
	local lines = { color("#FFFF00", f("Contacts (%d):", #list)) }
	for _, c in ipairs(list) do
		local note = (c.note or ""):gsub("\n", " ")
		lines[#lines + 1] = c.name .. (note ~= "" and (" - " .. note) or "")
	end
	return true, table.concat(lines, "\n")
end

local function cmd_contact(name, param)
	local action, rest = param:match("^%s*(%S*)%s*(.*)$")
	action = action:lower()
	if action == "" or action == "list" then
		return cmd_contacts(name)
	end
	local cname, note = rest:match("^(%S+)%s*(.*)$")
	if not cname then
		return false, "Usage: /mail contact <add|edit|rename|del|show> <player> [...]"
	end

	if action == "add" then
		if mail.get_contact(name, cname) then
			return false, cname .. " is already in your contacts (use /mail contact edit)."
		end
		mail.update_contact(name, { name = cname, note = unescape_newlines(note) })
		return true, "Contact added: " .. cname
	elseif action == "edit" or action == "note" then
		local contact = mail.get_contact(name, cname)
		if not contact then
			return false, cname .. " is not in your contacts."
		end
		contact.note = unescape_newlines(note)
		mail.update_contact(name, contact)
		return true, "Contact updated: " .. cname
	elseif action == "rename" then
		local contact = mail.get_contact(name, cname)
		local new = note:match("^(%S+)")
		if not contact then
			return false, cname .. " is not in your contacts."
		end
		if not new then
			return false, "Usage: /mail contact rename <old> <new>"
		end
		if mail.get_contact(name, new) then
			return false, new .. " is already in your contacts."
		end
		mail.delete_contact(name, cname)
		mail.update_contact(name, { name = new, note = contact.note or "" })
		return true, f("Renamed %s to %s.", cname, new)
	elseif action == "del" or action == "delete" or action == "remove" then
		if not mail.get_contact(name, cname) then
			return false, cname .. " is not in your contacts."
		end
		mail.delete_contact(name, cname)
		return true, "Contact deleted: " .. cname
	elseif action == "show" then
		local contact = mail.get_contact(name, cname)
		if not contact then
			return false, cname .. " is not in your contacts."
		end
		return true, f("%s\n%s", contact.name, contact.note ~= "" and contact.note or "(no note)")
	end
	return false, "Unknown contact action. Use add, edit, rename, del or show."
end

----------------------------------------------------------------------
-- mailing lists
----------------------------------------------------------------------
local function cmd_lists(name)
	local lists = mail.get_maillists(name)
	if #lists == 0 then
		return true, "No mailing lists. Create one with /mail list create <name> [description]"
	end
	local lines = { color("#FFFF00", f("Mailing lists (%d):", #lists)) }
	for _, l in ipairs(lists) do
		local desc = (l.desc or "") ~= "" and l.desc or "(No description)"
		lines[#lines + 1] = f("@%s (%d players) - %s", l.name, #(l.players or {}), desc)
	end
	lines[#lines + 1] = "Use a list as a recipient with /mail to @<name>"
	return true, table.concat(lines, "\n")
end

local function cmd_list_manage(name, param)
	local action, rest = param:match("^%s*(%S*)%s*(.*)$")
	action = action:lower()
	if action == "" then
		return cmd_lists(name)
	end
	local lname, extra = rest:match("^@?(%S+)%s*(.*)$")
	if not lname then
		return false, "Usage: /mail list <show|create|add|remove|desc|rename|del> <name> [...]"
	end
	local list = mail.get_maillist_by_name(name, lname)

	if action == "create" or action == "new" then
		if list then
			return false, "A list named " .. lname .. " already exists."
		end
		mail.update_maillist(name, { owner = name, name = lname, desc = extra, players = {} }, "")
		return true, f("List @%s created. Add players with /mail list add %s <players>", lname, lname)
	end

	if not list then
		return false, "You have no mailing list named " .. lname .. "."
	end

	local function save(newname)
		mail.update_maillist(name, {
			owner = name,
			name = newname or list.name,
			desc = list.desc or "",
			players = list.players,
		}, list.name)
	end

	if action == "show" then
		local players = list.players or {}
		return true,
			f(
				"@%s - %s\nPlayers (%d): %s",
				list.name,
				(list.desc or "") ~= "" and list.desc or "(No description)",
				#players,
				#players > 0 and table.concat(players, ", ") or "none"
			)
	elseif action == "add" then
		local added = {}
		for _, p in ipairs(mail.parse_player_list(extra)) do
			if p:sub(1, 1) ~= "@" and not core.player_exists(p) then
				return false, "Unknown player: " .. p
			end
			if not mail.player_in_list(p, list.players) then
				table.insert(list.players, p)
				added[#added + 1] = p
			end
		end
		if #added == 0 then
			return false, "Nothing to add. Usage: /mail list add <list> <player,player...>"
		end
		save()
		return true, f("Added to @%s: %s", list.name, table.concat(added, ", "))
	elseif action == "remove" or action == "rm" then
		local removed = {}
		for _, p in ipairs(mail.parse_player_list(extra)) do
			local idx = table.indexof(list.players, p)
			if idx ~= -1 then
				table.remove(list.players, idx)
				removed[#removed + 1] = p
			end
		end
		if #removed == 0 then
			return false, "None of those players are in the list."
		end
		save()
		return true, f("Removed from @%s: %s", list.name, table.concat(removed, ", "))
	elseif action == "desc" then
		list.desc = extra
		save()
		return true, "Description updated."
	elseif action == "rename" then
		local new = extra:match("^@?(%S+)")
		if not new then
			return false, "Usage: /mail list rename <old> <new>"
		end
		if mail.get_maillist_by_name(name, new) then
			return false, "A list named " .. new .. " already exists."
		end
		save(new)
		return true, f("Renamed @%s to @%s.", lname, new)
	elseif action == "del" or action == "delete" then
		mail.delete_maillist(name, lname)
		return true, "List deleted: @" .. lname
	end
	return false, "Unknown list action. Use show, create, add, remove, desc, rename or del."
end

----------------------------------------------------------------------
-- settings
----------------------------------------------------------------------
local INDEX_ALIASES = {
	from = 1, to = 1, subject = 2, date = 3, time = 3,
	asc = 1, ascending = 1, desc = 2, descending = 2,
}

local function display_setting(name, key)
	local def = mail.settings[key]
	local v = mail.get_setting(name, key)
	if def.type == "bool" then
		return v and "on" or "off"
	elseif def.type == "list" then
		return #v > 0 and table.concat(v, ", ") or "(none)"
	elseif def.type == "index" then
		return f("%s (%s)", tostring(v), def.dataset[v] or "?")
	end
	return tostring(v)
end

local function cmd_settings(name)
	local keys = {}
	for key in pairs(mail.settings) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b)
		local da, db = mail.settings[a], mail.settings[b]
		if da.group ~= db.group then
			return da.group < db.group
		end
		return (da.index or 0) < (db.index or 0)
	end)
	local lines = { color("#FFFF00", "Mail settings (change with /mail set <name> <value>):") }
	for _, key in ipairs(keys) do
		local def = mail.settings[key]
		lines[#lines + 1] = f("%s = %s   [%s]", key, display_setting(name, key), def.label)
	end
	lines[#lines + 1] = "Bool: on/off. defaultsortfield: from/subject/date. defaultsortdirection: asc/desc."
	lines[#lines + 1] = "Manage the mute list with /mail mute, /mail unmute and /mail mutes."
	return true, table.concat(lines, "\n")
end

local function cmd_set(name, param)
	local key, value = param:match("^%s*(%S+)%s*(.-)%s*$")
	if not key then
		return cmd_settings(name)
	end
	local def = mail.settings[key]
	if not def then
		return false, "Unknown setting. See /mail settings."
	end
	local parsed
	if def.type == "bool" then
		local v = value:lower()
		if v == "on" or v == "true" or v == "yes" or v == "1" or v == "enable" then
			parsed = true
		elseif v == "off" or v == "false" or v == "no" or v == "0" or v == "disable" then
			parsed = false
		else
			return false, key .. " takes on or off."
		end
	elseif def.type == "index" then
		parsed = tonumber(value) or INDEX_ALIASES[value:lower()]
		if not parsed or not def.dataset[parsed] then
			return false, f("%s takes a number 1-%d (or from/subject/date, asc/desc).", key, #def.dataset)
		end
	elseif def.type == "number" then
		parsed = tonumber(value)
		if not parsed then
			return false, key .. " takes a number."
		end
	elseif def.type == "string" then
		if value == "" then
			return false, key .. " needs a value."
		end
		parsed = def.dataset and def.dataset[tonumber(value)] or value
		if key == "date_format" and not pcall(os.date, parsed, 0) then
			return false, "Invalid date format."
		end
	else
		return false, "Use /mail mute and /mail unmute to change the mute list."
	end
	mail.set_setting(name, key, parsed)
	return true, f("%s = %s", key, display_setting(name, key))
end

----------------------------------------------------------------------
-- overview and help
----------------------------------------------------------------------
local HELP = {
	main = [[
Mail commands (/mail help <topic> for details; topics: read, compose, manage, contacts, lists, settings)
  /mail inbox | outbox | drafts | trash [page=N] [sort=..] [dir=..] [unread] [text]
  /mail read <n>            /mail reply|replyall|forward [n]
  /mail send <to> <subject> | <body>      one-shot send
  /mail compose [to]        start a message, then /mail send
  /mail delete|restore <n>  /mail empty (empties trash)
  /mail contacts | list(s) | settings | gui
Selectors: 3, 2-4, 1,3,5, all, last; prefix i/o/d/t picks a box: o2, t:all.]],
	read = [[
/mail inbox|outbox|drafts|trash [page=N] [sort=from|to|subject|date] [dir=asc|desc] [unread] [filter text]
  Lists a mailbox. Numbers shown (#3) are what you pass to other commands.
/mail read <n>        Show a message (marks it read unless you turned that off).
/mail receivers [n]   Show the To / CC (and your BCC) lists of a message.
/mail read, reply, ... without a number use the message you read last.]],
	compose = [[
/mail compose [players]   Start a new message.
/mail to|cc|bcc <players>   Set recipients ("+Bob" appends). Use @listname for mailing lists.
/mail subject <text>   /mail body <text>   /mail add <text> (append a line)
  Use \n inside text for a line break.
/mail show    Preview the message in progress.
/mail send    Send it.      /mail save   Save as draft.     /mail cancel   Discard.
/mail send <player[,player]> <subject> | <body>   Write and send in one go.
/mail reply|replyall|forward [n] [text]   Prefill a message from an existing one.
/mail edit d<n>   Continue editing a draft.]],
	manage = [[
/mail delete <n>          Move to trash (or delete, if trash is disabled; always permanent in trash).
/mail restore <n>         Restore trash messages.     /mail empty   Empty the trash.
/mail markread|markunread|spam|unspam <n>   Inbox flags.
/mail mute|unmute <player>   /mail mutes   Manage muted senders.]],
	contacts = [[
/mail contacts
/mail contact add <player> [note]      /mail contact edit <player> <note>
/mail contact rename <old> <new>       /mail contact del <player>     /mail contact show <player>]],
	lists = [[
/mail lists
/mail list create <name> [description]   /mail list show <name>
/mail list add|remove <name> <players>   /mail list desc <name> <text>
/mail list rename <old> <new>            /mail list del <name>
Send to a list with /mail to @name.]],
	settings = [[
/mail settings               Show all settings.
/mail set <name> <value>     Change a setting.
/mail resetsettings          Restore defaults.]],
}

local function cmd_help(topic)
	topic = trim(topic):lower()
	return true, HELP[topic] or HELP.main
end

local function cmd_overview(name)
	local entry = mail.get_storage_entry(name)
	local unread = 0
	for _, m in ipairs(entry.inbox) do
		if not m.read then
			unread = unread + 1
		end
	end
	local head = f(
		"Mail: %d unread, %d in inbox, %d sent, %d drafts, %d in trash.",
		unread, #entry.inbox, #entry.outbox, #entry.drafts, #entry.trash
	)
	return true, color("#FFFF00", head) .. "\n" .. HELP.main
end

----------------------------------------------------------------------
-- dispatcher
----------------------------------------------------------------------
local handlers = {}

for _, box in ipairs(BOXES) do
	handlers[box] = function(name, param)
		return cmd_list(name, box, param)
	end
end
handlers.i, handlers.o = handlers.inbox, handlers.outbox
handlers.sent = handlers.outbox

handlers.read = cmd_read
handlers.open = cmd_read
handlers.receivers = cmd_receivers
handlers.compose = function(name, param)
	return start_compose(name, { to = normalize_players(param) })
end
handlers["new"] = handlers.compose
handlers.to = function(n, p) return cmd_set_field(n, "to", p) end
handlers.cc = function(n, p) return cmd_set_field(n, "cc", p) end
handlers.bcc = function(n, p) return cmd_set_field(n, "bcc", p) end
handlers.subject = function(n, p) return cmd_set_field(n, "subject", p) end
handlers.body = function(n, p) return cmd_set_field(n, "body", p) end
handlers.add = function(n, p) return cmd_set_field(n, "add", p) end
handlers.show = function(name)
	local c = get_ctx(name)
	if not c.compose then
		return false, "No message in progress. Start one with /mail compose."
	end
	return true, compose_text(c.compose)
end
handlers.preview = handlers.show
handlers.send = cmd_send
handlers.save = cmd_save
handlers.draft = cmd_save
handlers.cancel = cmd_cancel
handlers.discard = cmd_cancel
handlers.reply = function(n, p) return cmd_reply(n, p, "reply") end
handlers.replyall = function(n, p) return cmd_reply(n, p, "replyall") end
handlers.forward = function(n, p) return cmd_reply(n, p, "forward") end
handlers.fwd = handlers.forward
handlers.edit = cmd_edit

handlers.delete = cmd_delete
handlers.del = cmd_delete
handlers.restore = cmd_restore
handlers.empty = cmd_empty
handlers.markread = function(n, p) return cmd_mark(n, p, "mark_read") end
handlers.markunread = function(n, p) return cmd_mark(n, p, "mark_unread") end
handlers.spam = function(n, p) return cmd_mark(n, p, "mark_spam") end
handlers.unspam = function(n, p) return cmd_mark(n, p, "unmark_spam") end
handlers.mute = function(n, p) return cmd_mutes(n, p, "mute") end
handlers.unmute = function(n, p) return cmd_mutes(n, p, "unmute") end
handlers.mutes = function(n, p) return cmd_mutes(n, p, "list") end

handlers.contacts = function(name) return cmd_contacts(name) end
handlers.contact = cmd_contact
handlers.lists = function(name) return cmd_lists(name) end
handlers.list = cmd_list_manage
handlers.maillist = cmd_list_manage
handlers.settings = function(name) return cmd_settings(name) end
handlers.set = cmd_set
handlers.resetsettings = function(name)
	mail.reset_settings(name)
	return true, "All mail settings were reset to their defaults."
end

handlers.gui = function(name)
	mail.show_cmd_mail_menu(name)
	return true
end
handlers.menu = handlers.gui
handlers.help = function(_, param) return cmd_help(param) end
handlers.summary = function(name) return cmd_overview(name) end

core.register_chatcommand("mail", {
	params = "[subcommand] [args]  (see /mail help)",
	description = "Read and send mail. Everything the mail GUI does is available as subcommands; /mail help lists them, /mail gui opens the window.",
	func = function(name, param)
		local sub, rest = param:match("^%s*(%S*)%s*(.-)%s*$")
		sub = sub:lower()
		if sub == "" then
			-- online players get the original GUI; otherwise fall back to chat output
			if core.get_player_by_name(name) then
				mail.show_cmd_mail_menu(name)
				return true
			end
			return cmd_overview(name)
		end
		local handler = handlers[sub]
		if handler then
			return handler(name, rest)
		end
		-- legacy behaviour: "/mail <player> ..." starts a message to that player
		local first, subject = param:match("^%s*(%S+)%s*(.-)%s*$")
		if first and core.player_exists(first) then
			return start_compose(name, { to = first, subject = subject })
		end
		return false, f("Unknown mail command %q. Try /mail help.", sub)
	end,
})


