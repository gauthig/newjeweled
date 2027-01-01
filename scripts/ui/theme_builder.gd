class_name ThemeBuilder
extends RefCounted

## Programmatic luxury Royal Sapphire & Burnished Gold UI theme factory.
## Guarantees high-contrast readability, generous Fold8 touch targets,
## and cohesive commercial polish across all screens and modals.

const COL_BG_DEEP := Color(0.043, 0.055, 0.125, 1.0)
const COL_PANEL_BG := Color(0.062, 0.082, 0.185, 0.88)
const COL_PANEL_DARK := Color(0.035, 0.048, 0.115, 0.94)
const COL_GOLD := Color(0.96, 0.78, 0.34, 1.0)
const COL_GOLD_SOFT := Color(0.90, 0.72, 0.32, 0.52)
const COL_GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 1.0)
const COL_TEXT_PRIMARY := Color(0.97, 0.97, 1.0, 1.0)
const COL_TEXT_MUTED := Color(0.74, 0.79, 0.92, 1.0)
const COL_ACCENT_BLUE := Color(0.14, 0.44, 0.88, 1.0)
const COL_ACCENT_EMERALD := Color(0.08, 0.66, 0.42, 1.0)
const COL_ACCENT_CRIMSON := Color(0.84, 0.18, 0.30, 1.0)
const COL_ACCENT_PURPLE := Color(0.50, 0.22, 0.82, 1.0)

static func make_panel_style(
	bg_color: Color = COL_PANEL_BG,
	border_color: Color = COL_GOLD_SOFT,
	radius: int = 24,
	border_width: int = 2,
	shadow_size: int = 12
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.04, 0.45)
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb

static func make_button_style(
	base_color: Color,
	border_color: Color = COL_GOLD,
	radius: int = 22,
	border_width: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = base_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.05, 0.42)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

static func style_button(
	btn: Button,
	variant: String = "primary",
	font_size: int = 38,
	min_height: float = 104.0
) -> void:
	btn.custom_minimum_size.y = min_height
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.68, 0.7))

	var normal_col := Color(0.14, 0.22, 0.46, 0.94)
	var border_col := COL_GOLD_SOFT
	match variant:
		"gold":
			normal_col = Color(0.78, 0.54, 0.12, 0.98)
			border_col = COL_GOLD_BRIGHT
			btn.add_theme_color_override("font_color", Color(0.06, 0.05, 0.10, 1.0))
			btn.add_theme_color_override("font_hover_color", Color(0.04, 0.03, 0.08, 1.0))
			btn.add_theme_color_override("font_pressed_color", Color(0.04, 0.03, 0.08, 1.0))
		"emerald":
			normal_col = Color(0.08, 0.54, 0.34, 0.96)
			border_col = Color(0.45, 0.96, 0.72, 0.85)
		"crimson":
			normal_col = Color(0.68, 0.14, 0.24, 0.95)
			border_col = Color(1.0, 0.52, 0.60, 0.82)
		"purple":
			normal_col = Color(0.40, 0.18, 0.68, 0.95)
			border_col = Color(0.84, 0.58, 1.0, 0.82)
		"ghost":
			normal_col = Color(0.08, 0.11, 0.24, 0.82)
			border_col = Color(0.62, 0.70, 0.90, 0.45)

	var hover_col := normal_col.lightened(0.12)
	var press_col := normal_col.darkened(0.15)
	var dis_col := Color(0.12, 0.14, 0.22, 0.55)

	btn.add_theme_stylebox_override("normal", make_button_style(normal_col, border_col))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_col, COL_GOLD_BRIGHT))
	btn.add_theme_stylebox_override("pressed", make_button_style(press_col, COL_GOLD))
	btn.add_theme_stylebox_override("disabled", make_button_style(dis_col, Color(0.35, 0.38, 0.48, 0.35)))

static func style_label(
	lbl: Label,
	font_size: int = 34,
	color: Color = COL_TEXT_PRIMARY,
	outline_size: int = 3
) -> void:
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.88))
		lbl.add_theme_constant_override("outline_size", outline_size)

static func style_progress_bar(bar: ProgressBar, fill_color: Color = COL_GOLD) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.06, 0.14, 0.92)
	bg.border_color = Color(0.75, 0.68, 0.45, 0.45)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(14)

	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.set_corner_radius_all(12)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	bar.show_percentage = false
