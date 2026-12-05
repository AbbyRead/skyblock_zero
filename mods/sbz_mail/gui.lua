if core.get_modpath("unified_inventory") then
	unified_inventory.register_button("mail", {
		type = "image",
		image = "mail_button.png",
		tooltip = "Mail",
		action = function(player)
			mail.show_cmd_mail_menu(player:get_player_name())
		end,
	})
end

if core.get_modpath("sfinv_buttons") then
	sfinv_buttons.register_button("mail", {
		title = "Mail",
		image = "mail_button.png",
		action = function(player)
			mail.show_cmd_mail_menu(player:get_player_name())
		end,
	})
end

-- sbz_ui: an inventory page inside its own window, not the separate mail formspec.
if sbz_ui and sbz_ui.register_page and sbz_ui.register_button and rawget(_G, "flow") then
	-- kept just in case :3
	--[[sbz_ui.register_button("mail", {
		type = "image",
		texture_name = "mail_button.png",
		tooltip = "Mail",
		on_event = function(player)
			mail.show_cmd_mail_menu(player:get_player_name())
		end,
	})]]
	dofile(core.get_modpath("sbz_mail") .. "/sbz_page.lua")
end
