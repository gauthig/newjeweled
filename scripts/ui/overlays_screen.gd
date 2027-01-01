class_name OverlaysScreen
extends Control

## Multi-purpose full-screen luxury overlay for:
## - High Scores (all 5 modes)
## - Lifetime Statistics
## - Accessibility & Audio Settings (Music, SFX, Haptics, Animation Intensity, Reduced Motion, Colorblind Symbols)
## - Visual Help & How-to-Play Guide

signal closed

var _bg: TextureRect
var _safe_root: Control
var _title_lbl: Label
var _body_box: VBoxContainer
var _current_tab: String = "scores"
var _selected_score_mode: int = GemTypes.GameMode.CLASSIC

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()

func _build_shell() -> void:
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/images/bg_classic.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.09, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_safe_root = Control.new()
	add_child(_safe_root)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 20)
	_safe_root.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	vb.add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← BACK"
	back_btn.custom_minimum_size = Vector2(210, 96)
	ThemeBuilder.style_button(back_btn, "ghost", 34, 96.0)
	back_btn.pressed.connect(func():
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		if HapticsManager != null: HapticsManager.tap()
		closed.emit()
	)
	top.add_child(back_btn)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_title_lbl, 52, ThemeBuilder.COL_GOLD_BRIGHT, 5)
	top.add_child(_title_lbl)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(120, 10)
	top.add_child(sp)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_body_box = VBoxContainer.new()
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_box.add_theme_constant_override("separation", 18)
	scroll.add_child(_body_box)

func open_page(page: String) -> void:
	_current_tab = page
	_clear_body()
	match page:
		"scores":
			_title_lbl.text = "HIGH SCORES"
			_build_high_scores()
		"stats":
			_title_lbl.text = "STATISTICS"
			_build_statistics()
		"settings":
			_title_lbl.text = "SETTINGS"
			_build_settings()
		"help":
			_title_lbl.text = "HOW TO PLAY"
			_build_help()

func _clear_body() -> void:
	for ch in _body_box.get_children():
		ch.queue_free()

# =========================================================
# 1. HIGH SCORES
# =========================================================

func _build_high_scores() -> void:
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	_body_box.add_child(tab_row)

	for m in [GemTypes.GameMode.CLASSIC, GemTypes.GameMode.TIMED, GemTypes.GameMode.BLITZ, GemTypes.GameMode.CHALLENGE, GemTypes.GameMode.ZEN]:
		var btn := Button.new()
		btn.text = GemTypes.get_mode_name(m).to_upper()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var variant := "gold" if m == _selected_score_mode else "ghost"
		ThemeBuilder.style_button(btn, variant, 24, 88.0)
		var captured: int = m
		btn.pressed.connect(func():
			if AudioManager != null: AudioManager.play_sfx("ui_click")
			_selected_score_mode = captured
			open_page("scores")
		)
		tab_row.add_child(btn)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 12))
	_body_box.add_child(card)

	var list_vb := VBoxContainer.new()
	list_vb.add_theme_constant_override("separation", 14)
	card.add_child(list_vb)

	var scores := SaveManager.get_high_scores(_selected_score_mode) if SaveManager != null else []
	if scores.is_empty():
		var empty := Label.new()
		empty.text = "No scores recorded yet for %s mode.\nPlay a game to claim the #1 crown!" % GemTypes.get_mode_name(_selected_score_mode)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeBuilder.style_label(empty, 32, ThemeBuilder.COL_TEXT_MUTED, 2)
		list_vb.add_child(empty)
	else:
		for i in range(scores.size()):
			var entry: Dictionary = scores[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 16)
			list_vb.add_child(row)

			var rank := Label.new()
			rank.text = "#%d" % (i + 1)
			rank.custom_minimum_size = Vector2(90, 0)
			ThemeBuilder.style_label(rank, 38, ThemeBuilder.COL_GOLD_BRIGHT if i < 3 else ThemeBuilder.COL_TEXT_MUTED, 3)
			row.add_child(rank)

			var sc := Label.new()
			sc.text = GameScreen._fmt_num(int(entry.get("score", 0)))
			sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ThemeBuilder.style_label(sc, 40, Color.WHITE, 3)
			row.add_child(sc)

			var meta := Label.new()
			meta.text = "Lvl %d  •  %s" % [int(entry.get("level", 1)), String(entry.get("date", ""))]
			ThemeBuilder.style_label(meta, 26, ThemeBuilder.COL_TEXT_MUTED, 2)
			row.add_child(meta)

# =========================================================
# 2. STATISTICS
# =========================================================

func _build_statistics() -> void:
	var st: Dictionary = SaveManager.data.get("statistics", {}) if SaveManager != null else {}
	var ch_comp: int = SaveManager.data.get("challenge", {}).get("completed_levels", {}).size() if SaveManager != null else 0

	var rows := [
		["Games Played", str(int(st.get("games_played", 0)))],
		["Highest Score", GameScreen._fmt_num(int(st.get("highest_score", 0)))],
		["Lifetime Score", GameScreen._fmt_num(int(st.get("total_score_earned", 0)))],
		["Total Moves Made", GameScreen._fmt_num(int(st.get("total_moves", 0)))],
		["Total Jewels Cleared", GameScreen._fmt_num(int(st.get("total_gems_cleared", 0)))],
		["Best Cascade Chain", "%dx" % int(st.get("best_cascade", 0))],
		["Highest Classic Level", "Level %d" % int(st.get("highest_classic_level", 1))],
		["Challenge Vaults Cleared", "%d / %d" % [ch_comp, ChallengeLevels.TOTAL_LEVELS]],
		["Flame Jewels Forged", str(int(st.get("flames_created", 0)))],
		["Lightning Jewels Forged", str(int(st.get("lightnings_created", 0)))],
		["Rainbow Prisms Forged", str(int(st.get("rainbows_created", 0)))],
		["Nova Stars Forged", str(int(st.get("novas_created", 0)))],
		["Special Mega Combos", str(int(st.get("special_combos", 0)))],
	]

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 12))
	_body_box.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	for r in rows:
		var hb := HBoxContainer.new()
		vb.add_child(hb)
		var k := Label.new()
		k.text = r[0]
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeBuilder.style_label(k, 32, ThemeBuilder.COL_TEXT_MUTED, 2)
		hb.add_child(k)

		var v := Label.new()
		v.text = r[1]
		ThemeBuilder.style_label(v, 36, ThemeBuilder.COL_GOLD_BRIGHT, 3)
		hb.add_child(v)

# =========================================================
# 3. SETTINGS & ACCESSIBILITY
# =========================================================

func _build_settings() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 12))
	_body_box.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 26)
	card.add_child(vb)

	# Music Volume Slider
	_add_slider_row(vb, "Music Volume", "music_volume", 0.75)
	# SFX Volume Slider
	_add_slider_row(vb, "Sound Effects Volume", "sfx_volume", 0.85)
	# Haptics Toggle
	_add_toggle_row(vb, "Haptic Feedback (Vibration)", "haptics_enabled", true)
	# Animation Intensity (High / Low)
	var cur_int := float(SaveManager.get_setting("animation_intensity", 1.0)) if SaveManager != null else 1.0
	var int_row := HBoxContainer.new()
	int_row.add_theme_constant_override("separation", 18)
	vb.add_child(int_row)
	var int_lbl := Label.new()
	int_lbl.text = "Visual Effects Quality"
	int_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_label(int_lbl, 34, Color.WHITE, 2)
	int_row.add_child(int_lbl)

	var int_btn := Button.new()
	int_btn.text = "HIGH" if cur_int >= 0.8 else "LOW (BATTERY)"
	int_btn.custom_minimum_size = Vector2(280, 96)
	ThemeBuilder.style_button(int_btn, "gold" if cur_int >= 0.8 else "primary", 30, 96.0)
	int_btn.pressed.connect(func():
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		if SaveManager != null:
			var next_v := 0.5 if float(SaveManager.get_setting("animation_intensity", 1.0)) >= 0.8 else 1.0
			SaveManager.set_setting("animation_intensity", next_v)
		open_page("settings")
	)
	int_row.add_child(int_btn)

	# Reduced Motion Toggle
	_add_toggle_row(vb, "Reduced Motion (No Shake / Bounce)", "reduced_motion", false)
	# Colorblind Symbols Toggle
	_add_toggle_row(vb, "Colorblind Jewel Labels (R/S/E/A/T/D/Q)", "colorblind_symbols", false)

	# Replay Tutorial button
	var tut_btn := Button.new()
	tut_btn.text = "SHOW TUTORIAL ON NEXT GAME"
	ThemeBuilder.style_button(tut_btn, "purple", 32, 104.0)
	tut_btn.pressed.connect(func():
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		if SaveManager != null:
			SaveManager.data["tutorial_seen"] = false
			SaveManager.save_all()
		tut_btn.text = "✓ TUTORIAL READY FOR NEXT GAME"
	)
	vb.add_child(tut_btn)

func _add_slider_row(parent: VBoxContainer, label_text: String, key: String, default_v: float) -> void:
	var val := float(SaveManager.get_setting(key, default_v)) if SaveManager != null else default_v
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	parent.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)
	var l := Label.new()
	l.text = label_text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_label(l, 34, Color.WHITE, 2)
	top.add_child(l)

	var pct := Label.new()
	pct.text = "%d%%" % int(round(val * 100.0))
	ThemeBuilder.style_label(pct, 34, ThemeBuilder.COL_GOLD_BRIGHT, 2)
	top.add_child(pct)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = val
	slider.custom_minimum_size = Vector2(0, 68)
	slider.value_changed.connect(func(v: float):
		pct.text = "%d%%" % int(round(v * 100.0))
		if SaveManager != null:
			SaveManager.set_setting(key, v)
	)
	box.add_child(slider)

func _add_toggle_row(parent: VBoxContainer, label_text: String, key: String, default_v: bool) -> void:
	var val := bool(SaveManager.get_setting(key, default_v)) if SaveManager != null else default_v
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)

	var l := Label.new()
	l.text = label_text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeBuilder.style_label(l, 32, Color.WHITE, 2)
	row.add_child(l)

	var btn := Button.new()
	btn.text = "ON" if val else "OFF"
	btn.custom_minimum_size = Vector2(190, 94)
	ThemeBuilder.style_button(btn, "emerald" if val else "ghost", 32, 94.0)
	btn.pressed.connect(func():
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		if SaveManager != null:
			SaveManager.set_setting(key, not bool(SaveManager.get_setting(key, default_v)))
		open_page("settings")
	)
	row.add_child(btn)

# =========================================================
# 4. HELP & GUIDE
# =========================================================

func _build_help() -> void:
	var sections := [
		["HOW TO PLAY", "Swipe any jewel horizontally or vertically — or tap one jewel and tap an adjacent jewel — to swap them and align 3 or more matching gemstones. Matching jewels shatter, new gems cascade from above, and chain reactions multiply your score!"],
		["SPECIAL JEWELS", "• FLAME JEWEL (Match 4): Blasts all jewels in a 3×3 radius.\n• LIGHTNING JEWEL (L or T Match): Zaps the entire row AND column.\n• RAINBOW PRISM (Match 5): Swap with ANY jewel to vaporize every jewel of that color on the board.\n• NOVA STAR (6+ Cluster): Unleashes a massive 5×5 + full cross cosmic shockwave!"],
		["SPECIAL + SPECIAL COMBOS", "Swap ANY two adjacent Special Jewels directly — no color match needed!\n• Flame + Flame → 5×5 Mega Blast\n• Flame + Lightning → 3-Row & 3-Column Nova Cross\n• Rainbow + Flame / Lightning / Nova → Converts EVERY gem of that color into that Special and detonates them all!\n• Rainbow + Rainbow → Complete 64-Jewel Supernova Board Wipe!"],
		["FIVE GAME MODES", "• CLASSIC: Endless level progression with zero timer.\n• TIMED: Race the clock — combos & specials add bonus seconds.\n• ZEN: Peaceful endless play with soothing music.\n• CHALLENGE: 35 handcrafted levels with move limits & unique goals.\n• BLITZ: High-intensity 60-second scoring rush!"],
		["PRIVACY & OFFLINE", "Jewel Cascade runs 100% offline with zero internet permissions, zero ads, and zero tracking. Your progress auto-saves locally after every move and when folding or unfolding your device."],
	]

	for s in sections:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 24, 2, 10))
		_body_box.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		card.add_child(vb)

		var h := Label.new()
		h.text = s[0]
		ThemeBuilder.style_label(h, 34, ThemeBuilder.COL_GOLD_BRIGHT, 3)
		vb.add_child(h)

		var p := Label.new()
		p.text = s[1]
		p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeBuilder.style_label(p, 28, ThemeBuilder.COL_TEXT_PRIMARY, 2)
		vb.add_child(p)

func apply_layout(viewport: Viewport) -> void:
	var sr := LayoutAdapter.compute_safe_rect(viewport)
	_safe_root.position = sr.position
	_safe_root.size = sr.size
