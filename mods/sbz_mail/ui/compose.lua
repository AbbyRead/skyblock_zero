-- translation
local S = mail.S

local FORMNAME = "mail:compose"

function mail.show_cmd_compose(name, to, subject, body, cc, bcc, id)
	local formspec = [[
			size[8,9]
			button[0,0;1,1;tocontacts;]] .. S("To") .. [[:]
			field[1.1,0.3;3.2,1;to;;%s]
			button[4,0;1,1;cccontacts;]] .. S("CC") .. [[:]
			field[5.1,0.3;3.1,1;cc;;%s]
			button[4,0.75;1,1;bcccontacts;]] .. S("BCC") .. [[:]
			field[5.1,1.05;3.1,1;bcc;;%s]
			field[0.25,2;8,1;subject;]] .. S("Subject") .. [[:;%s]
			textarea[0.25,2.5;8,6;body;;%s]
			button[0.1,8.5;2.5,1;cancel;]] .. S("Cancel") .. [[]
			button[2.7,8.5;2.5,1;draft;]] .. S("Save draft") .. [[]
			button[5.3,8.5;2.5,1;send;]] .. S("Send") .. [[]
		]] .. mail.theme

	formspec = string.format(
		formspec,
		core.formspec_escape(to) or "",
		core.formspec_escape(cc) or "",
		core.formspec_escape(bcc) or "",
		core.formspec_escape(subject) or "",
		core.formspec_escape(body) or ""
	)

	mail.selected_idxs.message[name] = id or mail.new_uuid()

	core.show_formspec(name, FORMNAME, formspec)
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORMNAME then
		return
	end

	local name = player:get_player_name()
	if fields.send then
		local id = mail.selected_idxs.message[name] or mail.new_uuid()
		if (fields.to == "" and fields.cc == "" and fields.bcc == "") or fields.body == "" then
			-- if mail is invalid then store it as a draft
			mail.save_draft({
				id = id,
				from = name,
				to = fields.to,
				cc = fields.cc,
				bcc = fields.bcc,
				subject = fields.subject,
				body = fields.body,
			})
			mail.show_cmd_mail_menu(name)
			return
		end
		local success, err = mail.send({
			id = id,
			from = name,
			to = fields.to,
			cc = fields.cc,
			bcc = fields.bcc,
			subject = fields.subject,
			body = fields.body,
		})
		if not success then
			core.chat_send_player(name, err)
			return
		end

		-- add new contacts if some receivers aren't registered
		local contacts = mail.get_contacts(name)
		local recipients = mail.parse_player_list(fields.to)
		for _, recipient in ipairs(recipients) do
			-- skip maillists (starting with @)
			local known = recipient:sub(1, 1) == "@"
			for _, contact in ipairs(contacts) do
				if contact.name == recipient then
					known = true
					break
				end
			end
			if not known then
				mail.update_contact(name, { name = recipient, note = "" })
			end
		end

		core.after(0.5, function()
			mail.selected_idxs.drafts[name] = nil
			mail.show_cmd_mail_menu(name)
		end)
	elseif fields.tocontacts or fields.cccontacts or fields.bcccontacts then
		mail.message_drafts[name] = {
			to = fields.to,
			cc = fields.cc,
			bcc = fields.bcc,
			subject = fields.subject,
			body = fields.body,
			id = mail.selected_idxs.message[name],
		}
		mail.show_cmd_select_contact(name, fields.to, fields.cc, fields.bcc)
	elseif fields.cancel then
		mail.message_drafts[name] = nil

		mail.show_cmd_mail_menu(name)
	elseif fields.draft then
		local id = mail.new_uuid()
		if mail.selected_idxs.message[name] then
			id = mail.selected_idxs.message[name]
		end
		mail.save_draft({
			id = id,
			from = name,
			to = fields.to,
			cc = fields.cc,
			bcc = fields.bcc,
			subject = fields.subject,
			body = fields.body,
		})

		mail.show_cmd_mail_menu(name)
	end

	return true
end)
