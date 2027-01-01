class_name ModeSelectScreen
extends Control

## Mode Selection screen for all 5 Game Modes (Classic, Timed, Zen, Challenge, Blitz)
## plus a 35-Level Challenge Quest Selector grid with star ratings!

signal mode_chosen(mode: int, challenge_level: int)
signal back_pressed

var _bg: TextureRect
var _safe_container: Control
var _header_lbl: Label
var _back_btn: Button
var _modes_scroll: ScrollContainer
var _modes_list: VBoxContainer
var _challenge_panel: VBoxContainer
var _challenge_grid: GridContainer
var _showing_challenge_picker: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/images/bg_classic.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.10, 0.56)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_safe_container = Control.new()
	add_child(_safe_container)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 20)
	_safe_container.add_child(root_vbox)

	# Top Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 18)
	root_vbox.add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.text = "← BACK"
	_back_btn.custom_minimum_size = Vector2(210, 96)
	ThemeBuilder.style_button(_back_btn, "ghost", 34, 96.0)
	_back_btn.pressed.connect(_on_back)
	top_bar.add_child(_back_btn)

	_header_lbl = Label.new()
	_header_lbl.text = "SELECT GAME MODE"
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_header_lbl, 52, ThemeBuilder.COL_GOLD_BRIGHT, 5)
	top_bar.add_child(_header_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(120, 10)
	top_bar.add_child(spacer)

	# Modes list container
	_modes_scroll = ScrollContainer.new()
	_modes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(_modes_scroll)

	_modes_list = VBoxContainer.new()
	_modes_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modes_list.add_theme_constant_override("separation", 22)
	_modes_scroll.add_child(_modes_list)

	# Challenge 35-Level picker container (toggled when Challenge is selected)
	_challenge_panel = VBoxContainer.new()
	_challenge_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_challenge_panel.visible = false
	_challenge_panel.add_theme_constant_override("separation", 16)
	root_vbox.add_child(_challenge_panel)

	var ch_sub := Label.new()
	ch_sub.text = "Complete objectives within the move limit to unlock all 35 royal vaults!"
	ch_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ch_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(ch_sub, 28, ThemeBuilder.COL_TEXT_MUTED, 2)
	_challenge_panel.add_child(ch_sub)

	var ch_scroll := ScrollContainer.new()
	ch_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_challenge_panel.add_child(ch_scroll)

	_challenge_grid = GridContainer.new()
	_challenge_grid.columns = 5
	_challenge_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_challenge_grid.add_theme_constant_override("h_separation", 14)
	_challenge_grid.add_theme_constant_override("v_separation", 14)
	ch_scroll.add_child(_challenge_grid)

func refresh_state() -> void:
	_showing_challenge_picker = false
	_modes_scroll.visible = true
	_challenge_panel.visible = false
	_header_lbl.text = "SELECT GAME MODE"
	_populate_mode_cards()

func _populate_mode_cards() -> void:
	for ch in _modes_list.get_children():
		ch.queue_free()

	var cards := [
		{
			"mode": GemTypes.GameMode.CLASSIC,
			"variant": "gold",
			"icon": "res://assets/images/gems/gem_sapphire.png",
			"title": "CLASSIC",
			"desc": "Timeless match-3 play with level progression and no timer.",
			"meta": "Best: %d" % (SaveManager.get_best_score(GemTypes.GameMode.CLASSIC) if SaveManager != null else 0),
		},
		{
			"mode": GemTypes.GameMode.TIMED,
			"variant": "crimson",
			"icon": "res://assets/images/gems/gem_ruby.png",
			"title": "TIMED",
			"desc": "Race the countdown clock! Combos & specials award bonus seconds.",
			"meta": "Best: %d" % (SaveManager.get_best_score(GemTypes.GameMode.TIMED) if SaveManager != null else 0),
		},
		{
			"mode": GemTypes.GameMode.ZEN,
			"variant": "emerald",
			"icon": "res://assets/images/gems/gem_emerald.png",
			"title": "ZEN",
			"desc": "Serene, endless jewel matching with soothing sanctuary music.",
			"meta": "Best: %d" % (SaveManager.get_best_score(GemTypes.GameMode.ZEN) if SaveManager != null else 0),
		},
		{
			"mode": GemTypes.GameMode.CHALLENGE,
			"variant": "purple",
			"icon": "res://assets/images/gems/gem_amethyst.png",
			"title": "CHALLENGE  (35 LEVELS)",
			"desc": "Master 35 handcrafted puzzle quests with target scores & gem goals.",
			"meta": _challenge_progress_text(),
		},
		{
			"mode": GemTypes.GameMode.BLITZ,
			"variant": "primary",
			"icon": "res://assets/images/gems/gem_nova.png",
			"title": "BLITZ  (60 SECONDS)",
			"desc": "Explosive 60-second high-score sprint with boosted multipliers!",
			"meta": "Best: %d" % (SaveManager.get_best_score(GemTypes.GameMode.BLITZ) if SaveManager != null else 0),
		},
	]

	for c in cards:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 10))
		_modes_list.add_child(panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		panel.add_child(row)

		var ico := TextureRect.new()
		ico.texture = load(c["icon"])
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(124, 124)
		row.add_child(ico)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 6)
		row.add_child(info)

		var title := Label.new()
		title.text = c["title"]
		ThemeBuilder.style_label(title, 38, ThemeBuilder.COL_GOLD_BRIGHT, 3)
		info.add_child(title)

		var desc := Label.new()
		desc.text = c["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeBuilder.style_label(desc, 26, ThemeBuilder.COL_TEXT_PRIMARY, 2)
		info.add_child(desc)

		var meta := Label.new()
		meta.text = c["meta"]
		ThemeBuilder.style_label(meta, 25, Color(0.55, 0.92, 0.78), 2)
		info.add_child(meta)

		var play_btn := Button.new()
		play_btn.text = "LEVELS" if int(c["mode"]) == GemTypes.GameMode.CHALLENGE else "PLAY"
		play_btn.custom_minimum_size = Vector2(195, 112)
		ThemeBuilder.style_button(play_btn, c["variant"], 34, 112.0)
		var m_id: int = int(c["mode"])
		play_btn.pressed.connect(func(): _on_mode_card_pressed(m_id))
		row.add_child(play_btn)

func _challenge_progress_text() -> String:
	if SaveManager == null:
		return "Level 1 / %d Unlocked" % ChallengeLevels.TOTAL_LEVELS
	var comp: Dictionary = SaveManager.data.get("challenge", {}).get("completed_levels", {})
	return "Completed: %d / %d" % [comp.size(), ChallengeLevels.TOTAL_LEVELS]

func _on_mode_card_pressed(mode: int) -> void:
	if AudioManager != null: AudioManager.play_sfx("ui_click")
	if HapticsManager != null: HapticsManager.tap()
	if mode == GemTypes.GameMode.CHALLENGE:
		_open_challenge_picker()
	else:
		mode_chosen.emit(mode, 1)

func _open_challenge_picker() -> void:
	_showing_challenge_picker = true
	_modes_scroll.visible = false
	_challenge_panel.visible = true
	_header_lbl.text = "CHALLENGE LEVELS"

	for ch in _challenge_grid.get_children():
		ch.queue_free()

	var unlocked := SaveManager.get_unlocked_challenge_level() if SaveManager != null else 1
	for lvl in range(1, ChallengeLevels.TOTAL_LEVELS + 1):
		var rec := SaveManager.get_challenge_record(lvl) if SaveManager != null else {}
		var stars := int(rec.get("stars", 0))
		var is_unlocked := lvl <= unlocked

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var star_str := ""
		if stars > 0:
			star_str = "\n" + "★".repeat(stars) + "☆".repeat(3 - stars)
		elif is_unlocked:
			star_str = "\nPLAY"
		else:
			star_str = "\nLOCKED"

		btn.text = "%d%s" % [lvl, star_str]
		btn.disabled = not is_unlocked
		var variant := "emerald" if stars == 3 else ("gold" if stars > 0 else ("primary" if is_unlocked else "ghost"))
		ThemeBuilder.style_button(btn, variant, 30, 128.0)
		var captured_lvl := lvl
		btn.pressed.connect(func():
			if AudioManager != null: AudioManager.play_sfx("ui_click")
			if HapticsManager != null: HapticsManager.tap()
			mode_chosen.emit(GemTypes.GameMode.CHALLENGE, captured_lvl)
		)
		_challenge_grid.add_child(btn)

func _on_back() -> void:
	if AudioManager != null: AudioManager.play_sfx("ui_click")
	if HapticsManager != null: HapticsManager.tap()
	if _showing_challenge_picker:
		refresh_state()
	else:
		back_pressed.emit()

func apply_layout(viewport: Viewport) -> void:
	var sr := LayoutAdapter.compute_safe_rect(viewport)
	_safe_container.position = sr.position
	_safe_container.size = sr.size
	var aspect := sr.size.x / maxf(sr.size.y, 1.0)
	_challenge_grid.columns = 7 if aspect >= 0.76 else 5
