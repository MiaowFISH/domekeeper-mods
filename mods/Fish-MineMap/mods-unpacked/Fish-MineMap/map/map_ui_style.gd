extends RefCounted

const COLOR_BACKGROUND: Color = Color("070d11")
const COLOR_PANEL: Color = Color("0b171b")
const COLOR_PANEL_INSET: Color = Color("050a0d")
const COLOR_BORDER: Color = Color("4f8d83")
const COLOR_BORDER_SOFT: Color = Color("2c4d49")
const COLOR_TEXT: Color = Color("d7ece6")
const COLOR_MUTED: Color = Color("82a8a1")
const COLOR_ACCENT: Color = Color("78edda")
const COLOR_DOME: Color = Color("f2bd66")
const COLOR_OUTLINE: Color = Color("020506")


static func panel_style(panel_color: Color, border_color: Color, border_width: int, margin: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = panel_color
	box.border_color = border_color
	box.set_border_width_all(border_width)
	box.set_content_margin_all(margin)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	box.shadow_size = 12
	return box


static func make_label(text: String, font_size: int, text_color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", load("res://gui/fonts/FontNormalMonospace.tres") as Font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", COLOR_OUTLINE)
	return label


static func make_rule(rule_color: Color, height: int = 1) -> ColorRect:
	var rule: ColorRect = ColorRect.new()
	rule.color = rule_color
	rule.custom_minimum_size = Vector2(0, height)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule
