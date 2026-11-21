local S = core.get_translator("sbz_ui")

sbz_ui.register_theme("space", {
    name = S("Space"),
    description = S("[Default Theme] The default sbz experience"),
    is_default = true, -- Informational: matches sbz_ui.default_theme
    settings = {
        HUE = {
            type = "int",
            default = 0,
            min = -180,
            max = 180,
            description = S("Hue Offset (in Degrees)"),
            role = "hue", -- Rotates this theme's colors/images by the value
            widget = "slider",
        },
        FONT = {
            type = "bool",
            default = true,
            description = S("Force mono font"),
            when_true = ";font=mono",
            when_false = "",
            role = "mono_font", -- Forces the font from when_true on every text element
        },
    },
    button = {
        shared = "bgimg_middle=10;padding=-7,-7@@FONT",
        states = {
            normal = ";bgimg=theme_space_button.png^[hsl:@@HUE",
            hovered = ";bgimg=theme_space_button_hovering.png^[hsl:@@HUE",
            focused = ";bgimg=theme_space_button_focusing.png^[hsl:@@HUE",
            pressed = ";bgimg=theme_space_button_pressing.png^[hsl:@@HUE",
        },
    },
    background = { image = "theme_space_background.png^[hsl:@@HUE:0:5", middle = 16 },
    background_color = "#00000050",
    list_colors = { "#11111169", "#5A5A5A", "#242430", "#030d19", "#ede5ff" },
    colors = {
        background = "#181621",
        text = "#ede5ff",
        button_text = "#fcf8ff",
        field_text = "#000000",
        field_bg = "#151324",
        button_background = "#242234",
        box = "#181721",
        highlight_bg = "#382E4A",
        highlight_fg = "#d6c8ff",
        title = "#BC4A9B",
        mono = "#5DAF8D",
    },
    box_border = { color = "#403353", width = -2 },
    slot_icon_color = "#c8bfe7",
    hypertext_tags = { global = "text", big = "title", bigger = "title", mono = "mono" },
})

sbz_ui.register_theme("utilitarian", {
    name = S("Utilitarian"),
    description = S("Plain and functional: dark panels, simple slots and the engine's own buttons"),
    settings = {
        FONT = {
            type = "bool",
            default = false,
            description = S("Force mono font"),
            when_true = ";font=mono",
            when_false = "",
            role = "mono_font", -- Forces the font from when_true on every text element
        },
    },
    background = { image = "theme_utilitarian_bg.png", middle = 4 },
    background_color = "#080808BB",
    list_colors = { "#00000069", "#5A5A5A", "#141318", "#30434C", "#FFFFFF" },
    colors = {
        background = "#141318",
        text = "#FFFFFF",
        button_text = "#F0F0F0",
        field_text = "#FFFFFF",
        field_bg = "#1A191F",
        button_background = "#2A2A30",
        box = "#00000069",
        highlight_bg = "#30434C",
        highlight_fg = "#E0E0E0",
        title = "#E8E8E8",
        mono = "#AFE6AF",
    },
    box_border = { color = "#5A5A5A", width = -1 },
    slot_icon_color = "#CCCCCC",
    hypertext_tags = { global = "text", big = "title", bigger = "title", mono = "mono" },
})

sbz_ui.register_theme("tilde", {
    name = S("Tilde"),
    description = S(
        "Theme inspired by tilde.team. This theme will most likely change a lot in the future. Some things may look ugly."
    ),
    settings = {
        FONT = {
            type = "bool",
            default = true,
            description = S("Force mono font"),
            when_true = ";font=mono",
            when_false = "",
            role = "mono_font", -- Forces the font from when_true on every text element
        },
    },
    button = {
        shared = "bgimg_middle=10;padding=-7,-7@@FONT",
        states = {
            normal = ";bgimg=theme_tilde_button.png",
            hovered = ";bgimg=theme_tilde_button_hovering.png",
            focused = ";bgimg=theme_tilde_button_focusing.png^[hsl:0:0:-40",
            pressed = ";bgimg=theme_tilde_button_pressing.png",
        },
        image_states = {
            normal = ";bgimg=theme_tilde_ibutton.png",
            hovered = ";bgimg=theme_tilde_ibutton_hovering.png",
            focused = ";bgimg=theme_tilde_ibutton_focusing.png^[hsl:0:0:-40",
            pressed = ";bgimg=theme_tilde_ibutton_pressing.png",
        },
    },
    background = { image = "[fill:1x1:#103010", middle = 16 },
    background_color = "#00800050",
    list_colors = { "#102020", "#5A5A5A", "#448822", "#103000", "#70c050" },
    colors = {
        text = "#dfffcf",
        button_text = "#e0ffe0",
        box = "#106030",
        background = "#204010",
        field_text = "#d0f0c0",
        field_bg = "#102010",
        button_background = "#208020",
        highlight_bg = "#102020",
        highlight_fg = "#406010",
        title = "#85e885",
        mono = "#fcb03c",
    },
    box_border = { color = "#14A02E", width = -2 },
    slot_icon_color = "#66cc66",
    hypertext_tags = { global = "text", big = "title", bigger = "title", mono = "mono" },
})

sbz_ui.register_theme("gruvbox", {
    name = S("Gruvbox"),
    description = S("Gruvbox colorscheme ported to sbz."),
    settings = {
        FONT = {
            type = "bool",
            default = true,
            description = S("Force mono font"),
            when_true = ";font=mono",
            when_false = "",
            role = "mono_font", -- Forces the font from when_true on every text element
        },
    },
    button = {
        shared = "padding=2,2;border=false;bgimg=blank.png^[invert:rgba^[multiply:",
        states = {
            normal = "#3c3836",
            hovered = "#504945",
            focused = "#504945",
            pressed = "#3c3836",
        },
    },
    background = { image = "theme_gruvbox_background.png", middle = 4 },
    background_color = "#00000050",
    list_colors = { "#1d2021", "#3c3836", "#504945", "#282420", "#ebdbb2" },
    colors = {
        background = "#282828",
        text = "#ebdbb2",
        button_text = "#e0f0c0",
        field_text = "#f9f5d7",
        field_bg = "#32302f",
        button_background = "#3c3836",
        box = "#00000040",
        highlight_bg = "#504945",
        highlight_fg = "#fabd2f",
        title = "#a4864b",
        mono = "#b8bb26",
    },
    box_border = { color = "#7c6f64", width = -2 },
    slot_icon_color = "#ebdbb2",
    hypertext_tags = { global = "text", big = "title", bigger = "title", mono = "mono" },
})
