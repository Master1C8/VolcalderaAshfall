init 31 python:
    from collections import ChainMap

    vnr_shipped_font_group = config.font_name_map["base_font"]

    def vnr_build_font_group(overrides):
        group = FontGroup()
        group.map = ChainMap(overrides, vnr_shipped_font_group.map)
        group.char_map = vnr_shipped_font_group.char_map
        return group

    class VnrLocalizedFonts(FontGroup):
        def segment(self, text):
            group = vnr_font_groups.get(_preferences.language, vnr_shipped_font_group)
            return group.segment(text)

    vnr_font_groups = {}
    for locale, entries in vnr_font_routes.items():
        selected_fonts = {}
        for path, ranges in entries:
            for start, end in ranges:
                selected_fonts.update(dict.fromkeys(range(start, end + 1), path))
        vnr_font_groups[locale] = vnr_build_font_group(selected_fonts)
        config.font_name_map["vnr_endonym_" + locale] = vnr_font_groups[locale]
    config.font_name_map["base_font"] = VnrLocalizedFonts()

    def vnr_endonym_font(code):
        if code in vnr_font_groups:
            return "vnr_endonym_" + code
        return "base_font"

    # The native HarfBuzz path handles direction and joining. Bidi is also
    # needed for Arabic, Persian and Hebrew endonyms when navigating in LTR.
    config.rtl = True

    for name, code in vnr_picker_entries:
        if not any(entry["value"] == code for entry in languages):
            languages.append({"image": None, "name": name, "value": code})
    maxRows = ceil(len(languages) / 4)
    maxItems = len(languages) if len(languages) <= 4 else 4 * maxRows

    vnr_shipped_menu_caption = format_menu_text

    def vnr_font_has_glyph(codepoint, ranges):
        return any(start <= codepoint <= end for start, end in ranges)

    def format_menu_text(label, color="#ffffff", angle=0.0, size=68,
                         xoffset=0, yoffset=10, max_width=180):
        locale = _preferences.language
        caption = renpy.translate_string(str(label))
        if not caption or locale not in vnr_font_routes or locale == "ru":
            return vnr_shipped_menu_caption(label, color, angle, size, xoffset, yoffset, max_width)
        needs_fallback = locale in ("ar", "fa", "he", "hi", "ko", "th", "zh", "zh_TW", "ja")
        if not needs_fallback:
            needs_fallback = any(
                not char.isspace() and not vnr_font_has_glyph(ord(char), vnr_menu_font_ranges[bool(index)])
                for index, char in enumerate(caption)
            )
        if not needs_fallback:
            return vnr_shipped_menu_caption(label, color, angle, size, xoffset, yoffset, max_width)
        text = Text(caption, font="base_font", size=size, color=color, layout="nobreak", outlines=[])
        width, height = text.size()
        zoom = min(1.0, float(max_width) / width) if width else 1.0
        return Transform(text, rotate=angle, rotate_pad=False, zoom=zoom, xoffset=xoffset,
                         yoffset=yoffset, subpixel=True, align=(0.5, 0.5))

# The nameplate artwork uses a fixed vertical position. Account for the
# different glyph heights and baselines of the name fonts used by each locale.
define vnr_nameplate_metrics = {
    "ar": (-17, 36),
    "fa": (-16, 38),
    "hi": (8, None),
    "th": (5, None),
    "el": (-5, None),
    "sr": (-7, None),
    "he": (-5, None),
    "ko": (-5, None),
    "zh": (-5, None),
    "zh_TW": (-5, None),
}

# The nested continue marker can extend left of the last RTL glyph.
# Reserve room at that edge while keeping the right edge fixed.
define vnr_rtl_dialogue_inset = 24

translate ar style say_dialogue:
    textalign 1.0
    xpos gui.dialogue_xpos + vnr_rtl_dialogue_inset
    xsize gui.dialogue_width - vnr_rtl_dialogue_inset

translate fa style say_dialogue:
    textalign 1.0
    xpos gui.dialogue_xpos + vnr_rtl_dialogue_inset
    xsize gui.dialogue_width - vnr_rtl_dialogue_inset

translate he style say_dialogue:
    textalign 1.0
    xpos gui.dialogue_xpos + vnr_rtl_dialogue_inset
    xsize gui.dialogue_width - vnr_rtl_dialogue_inset
