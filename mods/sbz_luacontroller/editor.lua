local base_formspec = [[
formspec_version[10]
size[20,14.2]
padding[0.01,0.01]
tabheader[0,0;tab;Code,Terminal,Documentation;%s;false;true]
style_type[*;font=mono]
style[start;bgcolor=#00ff00]
style[stop;bgcolor=#ff0000]
style_type[textarea;textcolor=]
]]

-- TODO: There may be cases where the user wants the term tab and the code tab at once

local base_code_tab = [[
container[.4,.4]
style_type[textarea;border=false,textcolor=white]
%s
textarea[0,0;19.2,12.6;code;;%s]
button[0,12.6;2,.8;save;Save]
button[2,12.6;2,.8;%s;%s]
container_end[]
]]

local base_term_tab = [[
container[.4,.4]

style_type[*;noclip=true]
box[0,0;19.2,12.4;#111111FF]
textarea[0,0;19.2,12.4;;;%s]

set_focus[term_input;true]
field_enter_after_edit[term_input;true]
field_close_on_enter[term_input;false]
field[0,12.4;15.2,1;term_input;_;]

button[15.2,12.4;2,1;send;Send]
button[17.2,12.4;2,1;clear;Clear]

container_end[]
]]

local base_docs_tab = [[
tablecolumns[tree;text]
table[0,0;5,14;doc_list;%s;%s]
hypertext[5.2,0.2;14.8,13.6;doc_htext;%s]
]]

local doc_rows_to_text = {}

do
    local doc_rows = {}

    local sections = {
        "tutorial",
        "reference",
        "devices",
    }
    local titles = {
        tutorial = "Tutorial",
        reference = "Reference",
        devices = "Devices",
    }
    for _, section in ipairs(sections) do
        local all_documents_of_section = sbz_luacs.docs[section]
        doc_rows[#doc_rows + 1] = "0," .. titles[section]

        for _, document in ipairs(all_documents_of_section) do
            doc_rows[#doc_rows + 1] = "1," .. document.title
            doc_rows_to_text[#doc_rows] = document.contents
        end
    end
    base_docs_tab = base_docs_tab:format(string.sub(table.concat(doc_rows, ","), 1, -2), "%s", "%s") -- :P
end

local tabs = {
    code = "1",
    terminal = "2",
    docs = "3",
}

function sbz_luacs.ui(pos, meta, fields, sender)
    local ui_set = false
    if sender then
        sbz_api.ui.set_player(sender)
        ui_set = true
    else
        local owner = meta:get_string("owner")
        local owner_player = core.get_player_by_name(owner)

        if owner_player then
            sbz_api.ui.set_player(owner_player)
            ui_set = true
        end
    end
    fields = fields or { tab = meta:get_string("current_tab") }

    if fields.tab == "0" or not fields.tab then fields.tab = meta:get_string("current_tab") end
    if fields.tab == "0" or fields.tab == "" then fields.tab = "1" end -- current_tab can be '0'

    for k, v in pairs(fields) do
        if string.sub(k, 1, #"doc_htext" + 1) == "doc_htext" then
            local code = v:sub(#"action:apply_to_luac" + 1, -1)

            fields.code = core.decode_base64(code)
            fields.tab = tabs.code
        end
    end

    meta:set_string("current_tab", fields.tab)

    if not fields.code then fields.code = meta:get_string("code") end
    meta:set_string("code", fields.code) -- save code

    local fs = { base_formspec:format(fields.tab) }

    if fields.clear then meta:set_string("terminal", "") end

    if fields.start and not sbz_luacs.is_on(meta) then sbz_luacs.set_state(pos, meta, true) end
    if fields.stop and sbz_luacs.is_on(meta) then sbz_luacs.set_state(pos, meta, false) end

    if fields.term_input and fields.term_input ~= "" then
        sbz_luacs.send_event_to_sandbox(pos, { type = "terminal", msg = fields.term_input })
    end

    if fields.tab == tabs.code then
        local code_box

        local padding = 0.1
        if ui_set then
            code_box = sbz_api.ui.box(0 - padding, 0 - padding, 19.2 + padding, 12.6 + padding)
        else
            code_box = "box[0,0;19.2,12.6;#000000ff]"
        end
        fs[#fs + 1] = base_code_tab:format(
            code_box,
            core.formspec_escape(fields.code),
            sbz_luacs.is_on(meta) and "stop" or "start",
            sbz_luacs.is_on(meta) and "Stop" or "Start"
        )
    elseif fields.tab == tabs.terminal then
        fs[#fs + 1] = base_term_tab:format(core.formspec_escape(meta:get_string("terminal")))
    elseif fields.tab == tabs.docs then
        local doc_list_event = core.explode_table_event(fields.doc_list)
        local row = doc_list_event.row
        if not row or row == 0 then row = meta:get_int("doc_row") end
        meta:set_int("doc_row", row)
        fs[#fs + 1] =
            base_docs_tab:format(row, sbz_luacs.get_hypertext_prepend_for_docs(sender) .. (doc_rows_to_text[row] or ""))
    end

    meta:set_string("formspec", table.concat(fs))
    sbz_api.ui.del_player()
end

function sbz_luacs.on_receive_fields(pos, _, fields, sender)
    local sender_name = sender:get_player_name()
    if core.is_protected(pos, sender_name) then
        core.record_protection_violation(pos, sender_name)
        return
    end

    local meta = core.get_meta(pos)
    sbz_luacs.ui(pos, meta, fields, sender)
end

sbz_luacs.loglevels = {
    verbose = 1,
    info = 2,
    default = 3,
    warning = 4, -- "You did something wrong but i am not going to error" - use rarely, prefer error-ing when you can
    error = 5,
}

sbz_luacs.loglevel_prefixes = {
    [sbz_luacs.loglevels.verbose] = "[verbose] ",
    [sbz_luacs.loglevels.info] = "[info] ",
    [sbz_luacs.loglevels.default] = "",
    [sbz_luacs.loglevels.error] = "[error] ",
    [sbz_luacs.loglevels.warning] = "[warning] ",
}

function sbz_luacs.luac_print(pos, loglevel, msg)
    local meta = core.get_meta(pos)
    local term = meta:get_string("terminal")
    assert(sbz_luacs.loglevel_prefixes[loglevel], "Invalid loglevel, Report this as a bug")
    msg = sbz_luacs.loglevel_prefixes[loglevel] .. msg .. "\n"
    term = term .. msg
    term = string.sub(term, math.max(0, #term - sbz_luacs.term_max_char_limit), #term)
    meta:set_string("terminal", term)

    -- NOTE: is that annoying
    local active_tab = meta:get_string("current_tab")
    if active_tab == tabs.terminal then sbz_luacs.ui(pos, meta) end
end

function sbz_luacs.luac_error(pos, err)
    err = tostring(err)
    local lines = string.split(err, "\n")
    for _, line in ipairs(lines) do
        sbz_luacs.luac_print(pos, sbz_luacs.loglevels.error, line)
    end
end
