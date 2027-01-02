class_name MainMenuScreen
extends Control

## Luxury Main Menu optimized for closed Galaxy Z Fold8 (zero scrolling!)
## and responsive two-column layout when unfolded.

signal play_pressed
signal continue_pressed
signal modes_pressed
signal high_scores_pressed
signal statistics_pressed
signal settings_pressed
signal help_pressed

var _bg: TextureRect
var _content_root: Control
var _hero_box: VBoxContainer
var _menu_box: VBoxContainer
var _continue_btn: Button
var _play_btn: Button
var _modes_btn: Button
var _scores_btn: Button
var _stats_btn: Button
var _settings_btn: Button
var _help_btn: Button
var _emblem: TextureRect
var _title_lbl: Label
var _subtitle_lbl: Label
var _badge_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_state()

func _build_ui() -> void:
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/images/bg_classic.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	# Subtle dark radial readability wash
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.10, 0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_content_root = Control.new()
	add_child(_content_root)

	# === HERO CREST ===
	_hero_box = VBoxContainer.new()
	_hero_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hero_box.add_theme_constant_override("separation", 12)
	_content_root.add_child(_hero_box)

	var icon_wrap := CenterContainer.new()
	_hero_box.add_child(icon_wrap)

	_emblem = TextureRect.new()
	_emblem.texture = load("res://assets/images/menu_emblem.png")
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.custom_minimum_size = Vector2(270, 270)
	icon_wrap.add_child(_emblem)

	_title_lbl = Label.new()
	_title_lbl.text = "JEWEL CASCADE"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_title_lbl, 82, ThemeBuilder.COL_GOLD_BRIGHT, 7)
	_hero_box.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "ROYAL MATCH-3 PUZZLE"
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_subtitle_lbl, 30, ThemeBuilder.COL_TEXT_MUTED, 3)
	_hero_box.add_child(_subtitle_lbl)

	# === ACTION MENU ===
	_menu_box = VBoxContainer.new()
	_menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_box.add_theme_constant_override("separation", 20)
	_content_root.add_child(_menu_box)

	_continue_btn = Button.new()
	_continue_btn.text = "CONTINUE GAME"
	ThemeBuilder.style_button(_continue_btn, "emerald", 40, 114.0)
	_continue_btn.pressed.connect(func(): _click(); continue_pressed.emit())
	_menu_box.add_child(_continue_btn)

	_play_btn = Button.new()
	_play_btn.text = "PLAY CLASSIC"
	ThemeBuilder.style_button(_play_btn, "gold", 44, 122.0)
	_play_btn.pressed.connect(func(): _click(); play_pressed.emit())
	_menu_box.add_child(_play_btn)

	_modes_btn = Button.new()
	_modes_btn.text = "GAME MODES"
	ThemeBuilder.style_button(_modes_btn, "purple", 40, 112.0)
	_modes_btn.pressed.connect(func(): _click(); modes_pressed.emit())
	_menu_box.add_child(_modes_btn)

	# 2x2 Secondary Utility Grid (large ergonomic buttons, fits closed Fold8 with zero scrolling!)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_menu_box.add_child(grid)

	_scores_btn = Button.new()
	_scores_btn.text = "HIGH SCORES"
	_scores_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_scores_btn, "primary", 32, 102.0)
	_scores_btn.pressed.connect(func(): _click(); high_scores_pressed.emit())
	grid.add_child(_scores_btn)

	_stats_btn = Button.new()
	_stats_btn.text = "STATISTICS"
	_stats_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_stats_btn, "primary", 32, 102.0)
	_stats_btn.pressed.connect(func(): _click(); statistics_pressed.emit())
	grid.add_child(_stats_btn)

	_settings_btn = Button.new()
	_settings_btn.text = "SETTINGS"
	_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_settings_btn, "ghost", 32, 102.0)
	_settings_btn.pressed.connect(func(): _click(); settings_pressed.emit())
	grid.add_child(_settings_btn)

	_help_btn = Button.new()
	_help_btn.text = "HELP & GUIDE"
	_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_help_btn, "ghost", 32, 102.0)
	_help_btn.pressed.connect(func(): _click(); help_pressed.emit())
	grid.add_child(_help_btn)

	_badge_lbl = Label.new()
	_badge_lbl.text = "100% Offline  •  No Ads  •  v0.91"
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_badge_lbl, 24, Color(0.68, 0.74, 0.88, 0.82), 2)
	_menu_box.add_child(_badge_lbl)

func refresh_state() -> void:
	if SaveManager != null and SaveManager.has_active_session():
		var sess := SaveManager.get_active_session()
		var m_name := GemTypes.get_mode_name(int(sess.get("mode", 0)))
		var sc := int(sess.get("score", 0))
		_continue_btn.visible = true
		_continue_btn.text = "CONTINUE %s  (%d)" % [m_name.to_upper(), sc]
	else:
		_continue_btn.visible = false

func apply_layout(viewport: Viewport) -> void:
	var sr := LayoutAdapter.compute_safe_rect(viewport)
	_content_root.position = sr.position
	_content_root.size = sr.size
	var aspect := sr.size.x / maxf(sr.size.y, 1.0)
	var is_unfolded := aspect >= 0.76

	if not is_unfolded:
		# Closed Galaxy Z Fold8 Portrait layout: zero scroll, balanced upper crest + reachable lower buttons
		var hero_h := sr.size.y * 0.36
		_hero_box.position = Vector2(20, 16)
		_hero_box.size = Vector2(sr.size.x - 40, hero_h)
		_emblem.custom_minimum_size = Vector2(250, 250)
		_title_lbl.add_theme_font_size_override("font_size", 80)

		var menu_w := minf(sr.size.x - 56, 980.0)
		var menu_x := (sr.size.x - menu_w) * 0.5
		_menu_box.position = Vector2(menu_x, hero_h + 18)
		_menu_box.size = Vector2(menu_w, sr.size.y - hero_h - 36)
	else:
		# Unfolded Galaxy Z Fold8 two-column split!
		var left_w := sr.size.x * 0.46
		var right_w := minf(sr.size.x * 0.46, 760.0)
		_hero_box.position = Vector2(24, 24)
		_hero_box.size = Vector2(left_w - 24, sr.size.y - 48)
		_emblem.custom_minimum_size = Vector2(360, 360)
		_title_lbl.add_theme_font_size_override("font_size", 86)

		_menu_box.position = Vector2(left_w + 32, 24)
		_menu_box.size = Vector2(right_w, sr.size.y - 48)

func _click() -> void:
	if AudioManager != null: AudioManager.play_sfx("ui_click")
	if HapticsManager != null: HapticsManager.tap()
