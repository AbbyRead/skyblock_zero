-- i love lua patterns

local function text_in_tag(text, tag)
    return string.format("<%s>%s</%s>", tag, text, tag)
end

local function remove_tags(text)
    return text:gsub("<.->", "") -- this may have false positives and im not sure what to do about that
end

local tags = {
    h1 = "bigger",
    h2 = "big",
    h3 = "notbig",
    mono = "mono",
    codeblock = "codeblock",
    bold = "b",
    italics = "i",

    keyword_color = "keyword_color",
    boolean_color = "boolean_color",
    other_token_color = "other_token_color",
    digit_color = "digit_color",

    string_color = "string_color",
    function_color = "function_color",
    comment_color = "comment_color",
}

local function other_token(text)
    return text_in_tag(text, tags.other_token_color)
end

local function minus_token(text)
    return text:sub(1, 1) .. text_in_tag(text:sub(2, 2), tags.other_token_color) .. text:sub(3, 3)
end

local function digit_hex(text)
    return text_in_tag(text, tags.digit_color)
end

local function digit_decimal(text)
    return text:sub(1, 1) .. text_in_tag(remove_tags(text):sub(2), tags.digit_color)
end

local function string_color(text)
    return text_in_tag(remove_tags(text), tags.string_color)
end

local function function_color(text)
    return text_in_tag(text_in_tag(string.sub(text, 1, -2), tags.bold), tags.function_color) .. string.sub(text, -1, -1)
end

local function comment(text)
    return text_in_tag(remove_tags(text), tags.comment_color)
end

-- (not actually "real" syntax highlighting but yknow it works)
local function syntax_highlight(code)
    return code
        -- keywords
        :gsub("[%w_]+", {
            ["true"] = "<boolean_color>true</boolean_color>",
            ["false"] = "<boolean_color>false</boolean_color>",
            ["and"] = "<keyword_color>and</keyword_color>",
            ["break"] = "<keyword_color>break</keyword_color>",
            ["do"] = "<keyword_color>do</keyword_color>",
            ["else"] = "<keyword_color>else</keyword_color>",
            ["elseif"] = "<keyword_color>elseif</keyword_color>",
            ["end"] = "<keyword_color>end</keyword_color>",
            ["for"] = "<keyword_color>for</keyword_color>",
            ["function"] = "<keyword_color>function</keyword_color>",
            ["if"] = "<keyword_color>if</keyword_color>",
            ["in"] = "<keyword_color>in</keyword_color>",
            ["local"] = "<keyword_color>local</keyword_color>",
            ["nil"] = "<keyword_color>nil</keyword_color>",
            ["not"] = "<keyword_color>not</keyword_color>",
            ["or"] = "<keyword_color>or</keyword_color>",
            ["repeat"] = "<keyword_color>repeat</keyword_color>",
            ["return"] = "<keyword_color>return</keyword_color>",
            ["then"] = "<keyword_color>then</keyword_color>",
            ["until"] = "<keyword_color>until</keyword_color>",
            ["while"] = "<keyword_color>while</keyword_color>",
        })
        :gsub("[%w_]+%(", function_color)
        -- other tokens
        :gsub("%+", other_token)
        :gsub("[^%-]%-[^%-]", minus_token) -- this is there to avoid detecting comments.. i know awkward
        :gsub("%*", other_token)
        :gsub("%%", other_token)
        :gsub("%^", other_token)
        :gsub("#", other_token)
        :gsub("==", other_token)
        :gsub("~=", other_token)
        :gsub("%s<=", other_token)
        :gsub("%s>=", other_token)
        :gsub("=", other_token)
        :gsub("%(", other_token)
        :gsub("%)", other_token)
        :gsub("{", other_token)
        :gsub("}", other_token)
        :gsub("%[", other_token)
        :gsub("%]", other_token)
        :gsub(";", other_token)
        :gsub(":", other_token)
        :gsub(",", other_token)
        :gsub("%.", other_token)
        :gsub("%.%.", other_token)
        :gsub("%.%.%.", other_token)
        -- digit
        :gsub("0x[%d%x]*", digit_hex)
        :gsub("[^%a]%d[%d%.]*", digit_decimal)
        -- comment
        :gsub("%-%-.-%\n", comment) -- dont use ' or " in comments if its not balanced, sorry
        -- string
        :gsub('%".-%"', string_color)
        :gsub("%'.-%'", string_color)
    -- nope uhh sorry
    -- :gsub("/", other_token)
    -- :gsub("<", other_token)
    -- :gsub(">", other_token)
end

local variables = {
    lag_per_second_max = sbz_luacs.max_ms_per_second,
    max_luacomm_message_length = sbz_luacs.max_luacomm_message_length / 1024,
    lag_until_stop = sbz_luacs.time_limit,
    max_memsize_kb = sbz_luacs.max_memsize / 1024,
}

local function parse(markdown)
    return ("\n" .. core.hypertext_escape(markdown))
        :gsub(
            "%[URL%:.-%]",
            function(text) -- links, nonstandard because "<>" would parse hypertext tags and that would be yucky
                text = string.sub(text, 6, -2)
                return ("<action name=url url=%s>%s</action>"):format(text, text)
            end
        )
        :gsub("%[$(.-)%]", function(text)
            assert(variables[text], text)
            return variables[text]
        end)
        :gsub("```lua(.-)```", function(text)
            local code = text:sub(2) -- gets rid of newline
            text = text:gsub("\n", "\n%\1") -- cursed :3 (to not be evil, i will explain: this is because hypertext likes to ignore indenting)

            return text_in_tag(syntax_highlight(text), tags.codeblock)
                .. ("<action name=apply_to_luac%s><mono>[Apply to luacontroller]</mono></action>\n"):format(
                    core.encode_base64(code:gsub("\\[\\<>]", {
                        ["\\<"] = "<",
                        ["\\>"] = ">",
                        ["\\\\"] = "\\",
                    })) -- reverse hypertext_escape
                )
        end)
        :gsub("```(.-)```", function(text)
            text = text:gsub("\n", "\n%\1")
            return text_in_tag(text, tags.codeblock)
        end)
        :gsub("`[^`]-`", function(text)
            return text_in_tag(string.sub(text, 2, -2), tags.mono)
        end)
        :gsub("%\n###%s*([^%\n]*)", function(text)
            return "\n" .. text_in_tag(text, tags.h3)
        end)
        :gsub("%\n##%s*([^%\n]*)", function(text)
            return "\n" .. text_in_tag(text, tags.h2)
        end)
        :gsub("%\n#%s*([^%\n]*)", function(text)
            return "\n" .. text_in_tag(text, tags.h1)
        end)
        :gsub("%*%*(.-)%*%*", function(text)
            return text_in_tag(text, tags.bold)
        end)
        :gsub("%*([^%\n]-)%*", function(text)
            return text_in_tag(text, tags.italics)
        end)
        :sub(2) -- remove newline
end

local function get_hypertext_prepend(user)
    if user then sbz_api.ui.set_player(user) end
    local pal = (sbz_api.ui.get_theme() or {}).palette or sbz_api.default_palette
    local hypertext_prepend = ""
    if user then
        hypertext_prepend = sbz_api.get_hypertext_prepend(user, sbz_api.ui.get_theme(), sbz_api.ui.get_theme_config())
    end
    sbz_api.ui.del_player()

    return hypertext_prepend
        .. table.concat({
            string.format("<tag name=bigger color=%s size=24>", pal.bright_purple),
            string.format("<tag name=big color=%s size=18>", pal.bright_green),
            string.format("<tag name=notbig color=%s font=bold>", pal.bright_green),

            string.format("<tag name=mono color=%s font=mono>", pal.neutral_green),
            string.format("<tag name=codeblock color=%s font=mono>", pal.light0),

            string.format("<tag name=keyword_color color=%s>", pal.bright_red),
            string.format("<tag name=boolean_color color=%s>", pal.bright_purple),
            string.format("<tag name=other_token_color color=%s>", pal.bright_orange),
            string.format("<tag name=digit_color color=%s>", pal.bright_purple),
            string.format("<tag name=string_color color=%s>", pal.bright_green),
            string.format("<tag name=function_color color=%s>", pal.bright_green),
            string.format("<tag name=comment_color color=%s>", pal.dark4),
        })
end

sbz_luacs.parse_docs = parse
sbz_luacs.get_hypertext_prepend_for_docs = get_hypertext_prepend
