class_name GameScreen
extends Control

## Complete Gameplay Screen supporting all 5 Game Modes (Classic, Timed, Zen, Challenge, Blitz),
## Closed & Unfolded Samsung Galaxy Z Fold8 responsive layouts, first-run tutorial card,
## pause & completion modals, live audio/haptics, and instant offline auto-save.

signal exit_to_menu
signal open_settings_requested

var mode: int = GemTypes.GameMode.CLASSIC
var level: int = 1
var score: int = 0
var display_score: float = 0.0
var level_start_score: int = 0
var target_score: int = 2500
var time_remaining: float = 0.0
var max_time: float = 60.0
var moves_remaining: int = 0
var total_moves_budget: int = 20
var best_session_cascade: int = 0
var session_gems_cleared: int = 0
var session_specials_created: int = 0

var challenge_def: Dictionary = {}
var challenge_progress: Dictionary = {}

var model: BoardModel
var _is_paused: bool = false
var _is_game_over: bool = false
var _last_tick_second: int = -1

# Visual nodes
var _bg: TextureRect
var _top_hud_panel: PanelContainer
var _side_extra_panel: PanelContainer
var _bottom_bar_panel: PanelContainer
var _board_view: BoardView

# HUD Labels & Controls
var _mode_lvl_lbl: Label
var _score_lbl: Label
var _combo_lbl: Label
var _goal_lbl: Label
var _progress_bar: ProgressBar
var _counter_box: PanelContainer
var _counter_title: Label
var _counter_val: Label
var _objectives_row: HBoxContainer
var _side_stats_lbl: Label

var _hint_btn: Button
var _pause_btn: Button
var _mute_btn: Button

# Overlays
var _banner_lbl: Label
var _modal_dimmer: ColorRect
var _modal_panel: PanelContainer
var _modal_vbox: VBoxContainer
var _tutorial_dimmer: ColorRect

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
	shade.color = Color(0.02, 0.03, 0.09, 0.36)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# === TOP HUD CARD ===
	_top_hud_panel = PanelContainer.new()
	_top_hud_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 12))
	add_child(_top_hud_panel)

	var hud_vbox := VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 10)
	_top_hud_panel.add_child(hud_vbox)

	var hud_row1 := HBoxContainer.new()
	hud_row1.add_theme_constant_override("separation", 14)
	hud_vbox.add_child(hud_row1)

	var score_col := VBoxContainer.new()
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_col.add_theme_constant_override("separation", 2)
	hud_row1.add_child(score_col)

	_mode_lvl_lbl = Label.new()
	_mode_lvl_lbl.text = "CLASSIC • LEVEL 1"
	ThemeBuilder.style_label(_mode_lvl_lbl, 28, ThemeBuilder.COL_GOLD, 2)
	score_col.add_child(_mode_lvl_lbl)

	var sc_line := HBoxContainer.new()
	sc_line.add_theme_constant_override("separation", 16)
	score_col.add_child(sc_line)

	_score_lbl = Label.new()
	_score_lbl.text = "0"
	ThemeBuilder.style_label(_score_lbl, 60, Color.WHITE, 4)
	sc_line.add_child(_score_lbl)

	_combo_lbl = Label.new()
	_combo_lbl.text = ""
	ThemeBuilder.style_label(_combo_lbl, 34, Color(0.45, 0.96, 1.0), 3)
	sc_line.add_child(_combo_lbl)

	# Right-side Timer / Moves pill
	_counter_box = PanelContainer.new()
	_counter_box.custom_minimum_size = Vector2(230, 110)
	_counter_box.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.12, 0.28, 0.92), ThemeBuilder.COL_GOLD, 20, 2, 4))
	hud_row1.add_child(_counter_box)

	var c_vb := VBoxContainer.new()
	c_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_counter_box.add_child(c_vb)

	_counter_title = Label.new()
	_counter_title.text = "BEST"
	_counter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_counter_title, 22, ThemeBuilder.COL_TEXT_MUTED, 2)
	c_vb.add_child(_counter_title)

	_counter_val = Label.new()
	_counter_val.text = "0"
	_counter_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(_counter_val, 44, ThemeBuilder.COL_GOLD_BRIGHT, 3)
	c_vb.add_child(_counter_val)

	# Goal / Progress row
	_goal_lbl = Label.new()
	_goal_lbl.text = "Goal: 2,500"
	ThemeBuilder.style_label(_goal_lbl, 26, ThemeBuilder.COL_TEXT_MUTED, 2)
	hud_vbox.add_child(_goal_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(100, 26)
	ThemeBuilder.style_progress_bar(_progress_bar, ThemeBuilder.COL_GOLD)
	hud_vbox.add_child(_progress_bar)

	_objectives_row = HBoxContainer.new()
	_objectives_row.add_theme_constant_override("separation", 12)
	_objectives_row.visible = false
	hud_vbox.add_child(_objectives_row)

	# === UNFOLDED FOLD8 EXTRA STATS & SPECIALS PANEL ===
	_side_extra_panel = PanelContainer.new()
	_side_extra_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 10))
	_side_extra_panel.visible = false
	add_child(_side_extra_panel)

	var side_vb := VBoxContainer.new()
	side_vb.add_theme_constant_override("separation", 14)
	_side_extra_panel.add_child(side_vb)

	var st_head := Label.new()
	st_head.text = "SESSION OVERVIEW"
	ThemeBuilder.style_label(st_head, 28, ThemeBuilder.COL_GOLD, 2)
	side_vb.add_child(st_head)

	_side_stats_lbl = Label.new()
	_side_stats_lbl.text = "Best Cascade: 0x\nJewels Cleared: 0\nSpecials Forged: 0"
	ThemeBuilder.style_label(_side_stats_lbl, 28, ThemeBuilder.COL_TEXT_PRIMARY, 2)
	side_vb.add_child(_side_stats_lbl)

	var sep := HSeparator.new()
	side_vb.add_child(sep)

	var sp_head := Label.new()
	sp_head.text = "SPECIAL JEWELS"
	ThemeBuilder.style_label(sp_head, 26, ThemeBuilder.COL_GOLD, 2)
	side_vb.add_child(sp_head)

	var sp_guide := Label.new()
	sp_guide.text = "• Match 4  →  Flame (3×3 Blast)\n• L or T   →  Lightning (Cross)\n• Match 5  →  Rainbow (Color Wipe)\n• 6+ Match →  Nova (5×5 + Cross)\n• Swap 2 Specials → Mega Combo!"
	sp_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeBuilder.style_label(sp_guide, 24, ThemeBuilder.COL_TEXT_MUTED, 2)
	side_vb.add_child(sp_guide)

	# === CENTERPIECE 8x8 BOARD ===
	_board_view = BoardView.new()
	_board_view.swap_completed.connect(_on_swap_completed)
	_board_view.banner_requested.connect(_show_banner)
	add_child(_board_view)

	# === BOTTOM ACTION BAR ===
	_bottom_bar_panel = PanelContainer.new()
	_bottom_bar_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_BG, ThemeBuilder.COL_GOLD_SOFT, 26, 2, 10))
	add_child(_bottom_bar_panel)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 18)
	_bottom_bar_panel.add_child(bot_row)

	_hint_btn = Button.new()
	_hint_btn.text = "★ HINT"
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_hint_btn, "gold", 34, 106.0)
	_hint_btn.pressed.connect(_on_hint_pressed)
	bot_row.add_child(_hint_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "❚❚ PAUSE"
	_pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(_pause_btn, "primary", 34, 106.0)
	_pause_btn.pressed.connect(_on_pause_pressed)
	bot_row.add_child(_pause_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "♪ ON"
	_mute_btn.custom_minimum_size = Vector2(180, 106)
	ThemeBuilder.style_button(_mute_btn, "ghost", 32, 106.0)
	_mute_btn.pressed.connect(_on_quick_mute)
	bot_row.add_child(_mute_btn)

	# === FLOATING CELEBRATION BANNER ===
	_banner_lbl = Label.new()
	_banner_lbl.visible = false
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl.z_index = 60
	ThemeBuilder.style_label(_banner_lbl, 66, ThemeBuilder.COL_GOLD_BRIGHT, 8)
	add_child(_banner_lbl)

	# === MODAL OVERLAY (Pause / Level Up / Game Over) ===
	_modal_dimmer = ColorRect.new()
	_modal_dimmer.color = Color(0.01, 0.02, 0.06, 0.78)
	_modal_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_dimmer.visible = false
	_modal_dimmer.z_index = 80
	add_child(_modal_dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_dimmer.add_child(center)

	_modal_panel = PanelContainer.new()
	_modal_panel.custom_minimum_size = Vector2(860, 0)
	_modal_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_DARK, ThemeBuilder.COL_GOLD, 32, 3, 24))
	center.add_child(_modal_panel)

	_modal_vbox = VBoxContainer.new()
	_modal_vbox.add_theme_constant_override("separation", 22)
	_modal_panel.add_child(_modal_vbox)

	_build_tutorial_overlay()

func _build_tutorial_overlay() -> void:
	_tutorial_dimmer = ColorRect.new()
	_tutorial_dimmer.color = Color(0.01, 0.02, 0.07, 0.84)
	_tutorial_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_dimmer.visible = false
	_tutorial_dimmer.z_index = 95
	add_child(_tutorial_dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_dimmer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 0)
	panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(ThemeBuilder.COL_PANEL_DARK, ThemeBuilder.COL_GOLD, 32, 3, 24))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	panel.add_child(vb)

	var t := Label.new()
	t.text = "WELCOME TO JEWEL CASCADE"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(t, 48, ThemeBuilder.COL_GOLD_BRIGHT, 4)
	vb.add_child(t)

	var b1 := Label.new()
	b1.text = "• SWIPE any jewel or TAP two adjacent jewels to swap them.\n• Match 3 or more identical jewels to score points & trigger cascades!"
	b1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeBuilder.style_label(b1, 30, ThemeBuilder.COL_TEXT_PRIMARY, 2)
	vb.add_child(b1)

	# Visual row of the 4 Special Jewels!
	var sp_row := HBoxContainer.new()
	sp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sp_row.add_theme_constant_override("separation", 22)
	vb.add_child(sp_row)

	var sp_items := [
		["res://assets/images/gems/gem_ruby.png", "Match 4\nFLAME\n3×3 Blast"],
		["res://assets/images/gems/gem_sapphire.png", "L / T Match\nLIGHTNING\nRow + Col"],
		["res://assets/images/gems/gem_rainbow.png", "Match 5\nRAINBOW\nColor Wipe"],
		["res://assets/images/gems/gem_nova.png", "6+ Match\nNOVA\nMega Blast"],
	]
	for item in sp_items:
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.custom_minimum_size = Vector2(180, 0)
		sp_row.add_child(cv)
		var tr := TextureRect.new()
		tr.texture = load(item[0])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(110, 110)
		cv.add_child(tr)
		var l := Label.new()
		l.text = item[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeBuilder.style_label(l, 24, ThemeBuilder.COL_GOLD_BRIGHT, 2)
		cv.add_child(l)

	var tip := Label.new()
	tip.text = "PRO TIP: Swap ANY two Special Jewels together for explosive Mega Combos!"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(tip, 28, Color(0.55, 0.96, 0.82), 2)
	vb.add_child(tip)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 20)
	vb.add_child(btn_row)

	var skip_btn := Button.new()
	skip_btn.text = "SKIP"
	skip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(skip_btn, "ghost", 34, 108.0)
	skip_btn.pressed.connect(_dismiss_tutorial)
	btn_row.add_child(skip_btn)

	var go_btn := Button.new()
	go_btn.text = "LET'S PLAY!"
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeBuilder.style_button(go_btn, "gold", 38, 108.0)
	go_btn.pressed.connect(_dismiss_tutorial)
	btn_row.add_child(go_btn)

func _dismiss_tutorial() -> void:
	if AudioManager != null: AudioManager.play_sfx("ui_click")
	_tutorial_dimmer.visible = false
	_is_paused = false
	_board_view.set_input_enabled(true)
	if SaveManager != null:
		SaveManager.mark_tutorial_seen()

# =========================================================
# START / RESUME / SAVE SESSION
# =========================================================

func start_new_game(p_mode: int, p_level: int = 1) -> void:
	mode = p_mode
	level = p_level
	score = 0
	display_score = 0.0
	level_start_score = 0
	best_session_cascade = 0
	session_gems_cleared = 0
	session_specials_created = 0
	_is_paused = false
	_is_game_over = false
	_last_tick_second = -1
	_modal_dimmer.visible = false

	_configure_mode_rules()

	var color_cnt := int(challenge_def.get("colors", ScoringSystem.get_active_color_count(mode, level))) if mode == GemTypes.GameMode.CHALLENGE else ScoringSystem.get_active_color_count(mode, level)
	model = BoardModel.new(-1, color_cnt)
	model.generate_initial_board(color_cnt)

	_apply_mode_theme()
	_board_view.bind_model(model, mode, level)
	_board_view.set_input_enabled(true)
	_refresh_hud()
	_refresh_mute_button()

	if SaveManager != null:
		SaveManager.increment_games_played()
	save_current_session()

	# First-time skippable interactive tutorial
	if SaveManager != null and not SaveManager.is_tutorial_seen():
		_show_tutorial()

func resume_saved_session(sess: Dictionary) -> bool:
	if sess.is_empty() or not sess.has("grid"):
		return false

	mode = int(sess.get("mode", GemTypes.GameMode.CLASSIC))
	level = int(sess.get("level", 1))
	score = int(sess.get("score", 0))
	display_score = float(score)
	level_start_score = int(sess.get("level_start_score", 0))
	best_session_cascade = int(sess.get("best_cascade", 0))
	session_gems_cleared = int(sess.get("gems_cleared", 0))
	session_specials_created = int(sess.get("specials_created", 0))
	_is_paused = false
	_is_game_over = false
	_last_tick_second = -1
	_modal_dimmer.visible = false

	_configure_mode_rules()
	if sess.has("time_remaining"):
		time_remaining = maxf(1.0, float(sess["time_remaining"]))
	if sess.has("moves_remaining"):
		moves_remaining = maxi(1, int(sess["moves_remaining"]))
	if sess.get("challenge_progress") is Dictionary:
		challenge_progress = sess["challenge_progress"].duplicate(true)

	var color_cnt := int(sess.get("num_colors", ScoringSystem.get_active_color_count(mode, level)))
	model = BoardModel.new(-1, color_cnt)
	if not model.deserialize_grid(sess["grid"], color_cnt):
		start_new_game(mode, level)
		return false

	_apply_mode_theme()
	_board_view.bind_model(model, mode, level)
	_board_view.set_input_enabled(true)
	_refresh_hud()
	_refresh_mute_button()
	return true

func _configure_mode_rules() -> void:
	challenge_def = {}
	challenge_progress = {
		"score": 0,
		"cleared_by_color": {},
		"specials_created": {},
		"total_cleared": 0,
	}
	match mode:
		GemTypes.GameMode.CLASSIC:
			target_score = level_start_score + ScoringSystem.get_level_target_score(level, mode)
			time_remaining = 0.0
			moves_remaining = 0
		GemTypes.GameMode.TIMED:
			target_score = level_start_score + ScoringSystem.get_level_target_score(level, mode)
			max_time = ScoringSystem.get_initial_timer(mode, level)
			time_remaining = max_time
			moves_remaining = 0
		GemTypes.GameMode.BLITZ:
			target_score = 0
			max_time = 60.0
			time_remaining = 60.0
			moves_remaining = 0
		GemTypes.GameMode.ZEN:
			target_score = 0
			time_remaining = 0.0
			moves_remaining = 0
		GemTypes.GameMode.CHALLENGE:
			challenge_def = ChallengeLevels.get_level(level)
			total_moves_budget = int(challenge_def["moves"])
			moves_remaining = total_moves_budget
			time_remaining = 0.0

func _apply_mode_theme() -> void:
	match mode:
		GemTypes.GameMode.ZEN:
			_bg.texture = load("res://assets/images/bg_zen.png")
		GemTypes.GameMode.TIMED, GemTypes.GameMode.BLITZ:
			_bg.texture = load("res://assets/images/bg_blitz.png")
		_:
			_bg.texture = load("res://assets/images/bg_classic.png")
	if AudioManager != null:
		AudioManager.play_music_for_mode(mode)

func _show_tutorial() -> void:
	_is_paused = true
	_board_view.set_input_enabled(false)
	_tutorial_dimmer.visible = true

func save_current_session() -> void:
	if SaveManager == null or model == null or _is_game_over:
		return
	SaveManager.save_active_session({
		"mode": mode,
		"level": level,
		"score": score,
		"level_start_score": level_start_score,
		"time_remaining": time_remaining,
		"moves_remaining": moves_remaining,
		"num_colors": model.num_colors,
		"best_cascade": best_session_cascade,
		"gems_cleared": session_gems_cleared,
		"specials_created": session_specials_created,
		"challenge_progress": challenge_progress,
		"grid": model.serialize_grid(),
	})

# =========================================================
# LIVE LOOP & SWAP OUTCOMES
# =========================================================

func _process(delta: float) -> void:
	# Smooth animated score rollup
	if display_score < float(score):
		display_score = move_toward(display_score, float(score), maxf(1200.0, float(score - int(display_score)) * 8.0) * delta)
		_score_lbl.text = _fmt_num(int(round(display_score)))

	# Countdown timer for Timed & Blitz modes
	if not _is_paused and not _is_game_over and (mode == GemTypes.GameMode.TIMED or mode == GemTypes.GameMode.BLITZ):
		time_remaining = maxf(0.0, time_remaining - delta)
		var sec_ceil := int(ceilf(time_remaining))
		_counter_val.text = "%ds" % sec_ceil

		if sec_ceil <= 10 and sec_ceil > 0:
			_counter_val.add_theme_color_override("font_color", Color(1.0, 0.34, 0.38))
			if sec_ceil != _last_tick_second:
				_last_tick_second = sec_ceil
				if AudioManager != null:
					AudioManager.play_sfx("tick", 1.0 + float(10 - sec_ceil) * 0.04)
		else:
			_counter_val.add_theme_color_override("font_color", ThemeBuilder.COL_GOLD_BRIGHT)

		if time_remaining <= 0.0 and not _board_view.is_busy():
			_trigger_game_over("TIME'S UP!")

func _on_swap_completed(result: Dictionary) -> void:
	var gained := int(result.get("total_score", 0))
	score += gained
	var max_casc := int(result.get("max_cascade", 1))
	best_session_cascade = maxi(best_session_cascade, max_casc)
	session_gems_cleared += int(result.get("total_gems_cleared", 0))

	var sp_created: Dictionary = result.get("specials_created", {})
	for k in sp_created.keys():
		session_specials_created += int(sp_created[k])

	if max_casc >= 2:
		_combo_lbl.text = "x%.1f" % ScoringSystem.get_cascade_multiplier(max_casc)
	else:
		_combo_lbl.text = ""

	# Record global statistics
	if SaveManager != null:
		SaveManager.record_move_stats(result, mode, level)

	# Mode-specific progression
	match mode:
		GemTypes.GameMode.CLASSIC:
			if score >= target_score:
				_advance_level()
				return
		GemTypes.GameMode.TIMED:
			var bonus_t := float(result.get("total_bonus_time", 0.0))
			if bonus_t > 0.1:
				time_remaining = minf(max_time + 15.0, time_remaining + bonus_t)
				if bonus_t >= 2.0:
					_show_banner("+%.1fs BONUS!" % bonus_t, Color(0.45, 0.98, 0.68))
			if score >= target_score:
				_advance_level()
				return
		GemTypes.GameMode.ZEN:
			if SaveManager != null and score > SaveManager.get_best_score(GemTypes.GameMode.ZEN):
				SaveManager.record_high_score(GemTypes.GameMode.ZEN, score, level)
		GemTypes.GameMode.BLITZ:
			if time_remaining <= 0.0:
				_trigger_game_over("BLITZ COMPLETE!")
				return
		GemTypes.GameMode.CHALLENGE:
			moves_remaining = maxi(0, moves_remaining - 1)
			challenge_progress["score"] = score
			challenge_progress["total_cleared"] = int(challenge_progress.get("total_cleared", 0)) + int(result.get("total_gems_cleared", 0))
			var by_c: Dictionary = challenge_progress["cleared_by_color"]
			for col_k in result.get("cleared_by_color", {}).keys():
				by_c[col_k] = int(by_c.get(col_k, 0)) + int(result["cleared_by_color"][col_k])
			var sp_p: Dictionary = challenge_progress["specials_created"]
			for sp_k in sp_created.keys():
				sp_p[sp_k] = int(sp_p.get(sp_k, 0)) + int(sp_created[sp_k])

			var eval := ChallengeLevels.evaluate_objectives(challenge_def, challenge_progress)
			if eval["completed"]:
				_trigger_challenge_victory()
				return
			elif moves_remaining <= 0:
				_trigger_game_over("OUT OF MOVES")
				return

	_refresh_hud()
	save_current_session()

func _advance_level() -> void:
	_is_paused = true
	_board_view.set_input_enabled(false)
	if AudioManager != null: AudioManager.play_sfx("level_up")
	if HapticsManager != null: HapticsManager.fanfare()

	var cleared_lvl := level
	if SaveManager != null:
		SaveManager.record_high_score(mode, score, cleared_lvl)

	_show_modal(
		"LEVEL %d COMPLETE!" % cleared_lvl,
		"Score: %s\nBest Cascade: %dx\nReady for Level %d?" % [_fmt_num(score), best_session_cascade, cleared_lvl + 1],
		[
			{"label": "NEXT LEVEL →", "variant": "gold", "cb": _do_next_level},
			{"label": "SAVE & MENU", "variant": "ghost", "cb": _do_save_and_menu_next_level},
		]
	)

func _do_next_level() -> void:
	level += 1
	level_start_score = score
	_configure_mode_rules()
	var c_cnt := ScoringSystem.get_active_color_count(mode, level)
	model = BoardModel.new(-1, c_cnt)
	model.generate_initial_board(c_cnt)
	_board_view.bind_model(model, mode, level)
	_modal_dimmer.visible = false
	_is_paused = false
	_board_view.set_input_enabled(true)
	_refresh_hud()
	save_current_session()

func _do_save_and_menu_next_level() -> void:
	level += 1
	level_start_score = score
	_configure_mode_rules()
	save_current_session()
	exit_to_menu.emit()

func _trigger_challenge_victory() -> void:
	_is_game_over = true
	_is_paused = true
	_board_view.set_input_enabled(false)
	if AudioManager != null: AudioManager.play_sfx("level_up")
	if HapticsManager != null: HapticsManager.fanfare()

	var move_bonus := moves_remaining * 250
	score += move_bonus
	var stars := 3
	if SaveManager != null:
		stars = SaveManager.record_challenge_win(level, score, moves_remaining, total_moves_budget)
		SaveManager.clear_active_session()

	var star_txt := "★ ".repeat(stars) + "☆ ".repeat(3 - stars)
	var btns: Array[Dictionary] = []
	if level < ChallengeLevels.TOTAL_LEVELS:
		btns.append({"label": "NEXT LEVEL (%d) →" % (level + 1), "variant": "gold", "cb": _do_next_challenge})
	btns.append({"label": "REPLAY LEVEL", "variant": "primary", "cb": _do_restart})
	btns.append({"label": "MAIN MENU", "variant": "ghost", "cb": _do_exit_menu})

	_show_modal(
		"QUEST COMPLETE!\n%s" % star_txt.strip_edges(),
		"Level %d: %s\nMove Bonus: +%d\nFinal Score: %s" % [level, challenge_def.get("title", ""), move_bonus, _fmt_num(score)],
		btns
	)

func _do_next_challenge() -> void:
	start_new_game(GemTypes.GameMode.CHALLENGE, level + 1)

func _do_restart() -> void:
	start_new_game(mode, level)

func _do_exit_menu() -> void:
	exit_to_menu.emit()

func _trigger_game_over(headline: String) -> void:
	_is_game_over = true
	_is_paused = true
	_board_view.set_input_enabled(false)
	if AudioManager != null: AudioManager.play_sfx("game_over")

	var is_new_best := false
	if SaveManager != null:
		is_new_best = SaveManager.record_high_score(mode, score, level)
		SaveManager.clear_active_session()

	var best_banner := "\n★ NEW HIGH SCORE! ★" if is_new_best else ""
	_show_modal(
		headline,
		"Final Score: %s%s\nBest Cascade: %dx  •  Jewels Cleared: %d" % [_fmt_num(score), best_banner, best_session_cascade, session_gems_cleared],
		[
			{"label": "PLAY AGAIN", "variant": "gold", "cb": func(): start_new_game(mode, level)},
			{"label": "MAIN MENU", "variant": "ghost", "cb": func(): exit_to_menu.emit()},
		]
	)

# =========================================================
# HUD & BUTTON ACTIONS
# =========================================================

func _refresh_hud() -> void:
	_score_lbl.text = _fmt_num(score)
	_side_stats_lbl.text = "Best Cascade: %dx\nJewels Cleared: %d\nSpecials Forged: %d" % [
		best_session_cascade, session_gems_cleared, session_specials_created
	]

	_objectives_row.visible = false
	_progress_bar.visible = true

	match mode:
		GemTypes.GameMode.CLASSIC:
			_mode_lvl_lbl.text = "CLASSIC  •  LEVEL %d" % level
			_counter_title.text = "BEST"
			var best := maxi(score, SaveManager.get_best_score(mode) if SaveManager != null else 0)
			_counter_val.text = _fmt_num(best)
			var lvl_need := maxi(1, target_score - level_start_score)
			var lvl_prog := clampi(score - level_start_score, 0, lvl_need)
			_goal_lbl.text = "Level Goal: %s / %s" % [_fmt_num(score), _fmt_num(target_score)]
			_progress_bar.max_value = lvl_need
			_progress_bar.value = lvl_prog
		GemTypes.GameMode.TIMED:
			_mode_lvl_lbl.text = "TIMED  •  LEVEL %d" % level
			_counter_title.text = "TIME"
			_counter_val.text = "%ds" % int(ceilf(time_remaining))
			var lvl_need := maxi(1, target_score - level_start_score)
			var lvl_prog := clampi(score - level_start_score, 0, lvl_need)
			_goal_lbl.text = "Level Goal: %s / %s" % [_fmt_num(score), _fmt_num(target_score)]
			_progress_bar.max_value = lvl_need
			_progress_bar.value = lvl_prog
		GemTypes.GameMode.BLITZ:
			_mode_lvl_lbl.text = "BLITZ  •  60s RUSH"
			_counter_title.text = "TIME"
			_counter_val.text = "%ds" % int(ceilf(time_remaining))
			var best := maxi(score, SaveManager.get_best_score(mode) if SaveManager != null else 0)
			_goal_lbl.text = "Best Blitz: %s" % _fmt_num(best)
			_progress_bar.max_value = 60.0
			_progress_bar.value = time_remaining
		GemTypes.GameMode.ZEN:
			_mode_lvl_lbl.text = "ZEN SANCTUARY  •  ENDLESS"
			_counter_title.text = "CLEARED"
			_counter_val.text = _fmt_num(session_gems_cleared)
			_goal_lbl.text = "Relax & enjoy endless cascades — no time limit"
			_progress_bar.visible = false
		GemTypes.GameMode.CHALLENGE:
			_mode_lvl_lbl.text = "CHALLENGE %d  •  %s" % [level, String(challenge_def.get("title", "")).to_upper()]
			_counter_title.text = "MOVES"
			_counter_val.text = "%d" % moves_remaining
			if moves_remaining <= 5:
				_counter_val.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
			else:
				_counter_val.add_theme_color_override("font_color", ThemeBuilder.COL_GOLD_BRIGHT)
			_progress_bar.visible = false
			_goal_lbl.text = "Quest Objectives:"
			_objectives_row.visible = true
			_rebuild_objective_pills()

func _rebuild_objective_pills() -> void:
	for ch in _objectives_row.get_children():
		ch.queue_free()
	var eval := ChallengeLevels.evaluate_objectives(challenge_def, challenge_progress)
	for item in eval["items"]:
		var pill := PanelContainer.new()
		var done: bool = bool(item["done"])
		var border := Color(0.35, 0.96, 0.62) if done else ThemeBuilder.COL_GOLD_SOFT
		pill.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.11, 0.24, 0.92), border, 16, 2, 2))
		_objectives_row.add_child(pill)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pill.add_child(hb)

		var col_id: int = int(item.get("color", -1))
		if col_id >= 0 and GemTypes.TEXTURE_PATHS.has(col_id):
			var ico := TextureRect.new()
			ico.texture = load(GemTypes.TEXTURE_PATHS[col_id])
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.custom_minimum_size = Vector2(36, 36)
			hb.add_child(ico)

		var lbl := Label.new()
		var prefix := "✓ " if done else ""
		lbl.text = "%s%s %d/%d" % [prefix, item["label"], int(item["current"]), int(item["target"])]
		ThemeBuilder.style_label(lbl, 24, Color(0.55, 1.0, 0.72) if done else Color.WHITE, 2)
		hb.add_child(lbl)

func _on_hint_pressed() -> void:
	if _is_paused or _is_game_over:
		return
	_board_view.show_hint(true)

func _on_pause_pressed() -> void:
	if _is_game_over or _tutorial_dimmer.visible:
		return
	if AudioManager != null: AudioManager.play_sfx("ui_click")
	pause_game()

func pause_game() -> void:
	if _is_paused or _is_game_over:
		return
	_is_paused = true
	_board_view.set_input_enabled(false)
	save_current_session()
	_show_modal(
		"GAME PAUSED",
		"%s  •  Score: %s" % [GemTypes.get_mode_name(mode), _fmt_num(score)],
		[
			{"label": "RESUME GAME", "variant": "gold", "cb": _do_resume},
			{"label": "RESTART", "variant": "primary", "cb": _do_restart},
			{"label": "SETTINGS", "variant": "purple", "cb": _do_open_settings},
			{"label": "SAVE & MAIN MENU", "variant": "ghost", "cb": _do_save_and_menu},
		]
	)

func _do_resume() -> void:
	_modal_dimmer.visible = false
	_is_paused = false
	_board_view.set_input_enabled(true)

func _do_open_settings() -> void:
	open_settings_requested.emit()

func _do_save_and_menu() -> void:
	save_current_session()
	exit_to_menu.emit()

func _on_quick_mute() -> void:
	if SaveManager == null:
		return
	var mv := float(SaveManager.get_setting("music_volume", 0.75))
	var sv := float(SaveManager.get_setting("sfx_volume", 0.85))
	if mv > 0.01 or sv > 0.01:
		SaveManager.set_setting("music_volume", 0.0)
		SaveManager.set_setting("sfx_volume", 0.0)
	else:
		SaveManager.set_setting("music_volume", 0.75)
		SaveManager.set_setting("sfx_volume", 0.85)
		if AudioManager != null: AudioManager.play_sfx("ui_click")
	_refresh_mute_button()

func _refresh_mute_button() -> void:
	if SaveManager == null:
		return
	var on := float(SaveManager.get_setting("music_volume", 0.75)) > 0.01 or float(SaveManager.get_setting("sfx_volume", 0.85)) > 0.01
	_mute_btn.text = "♪ ON" if on else "♪ OFF"

func _show_modal(title: String, body: String, buttons: Array) -> void:
	for ch in _modal_vbox.get_children():
		ch.queue_free()

	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(t, 52, ThemeBuilder.COL_GOLD_BRIGHT, 5)
	_modal_vbox.add_child(t)

	var b := Label.new()
	b.text = body
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeBuilder.style_label(b, 32, ThemeBuilder.COL_TEXT_PRIMARY, 2)
	_modal_vbox.add_child(b)

	for binfo in buttons:
		var btn := Button.new()
		btn.text = binfo["label"]
		ThemeBuilder.style_button(btn, binfo["variant"], 36, 108.0)
		var cb: Callable = binfo["cb"]
		btn.pressed.connect(func():
			if AudioManager != null: AudioManager.play_sfx("ui_click")
			if HapticsManager != null: HapticsManager.tap()
			cb.call()
		)
		_modal_vbox.add_child(btn)

	_modal_dimmer.visible = true

func _show_banner(text: String, accent: Color) -> void:
	_banner_lbl.text = text
	ThemeBuilder.style_label(_banner_lbl, 64, accent, 8)
	_banner_lbl.visible = true
	_banner_lbl.modulate.a = 0.0
	_banner_lbl.scale = Vector2.ONE * 0.7

	var br := _board_view.get_rect()
	_banner_lbl.size = Vector2(br.size.x, 110)
	_banner_lbl.position = Vector2(br.position.x, br.position.y + br.size.y * 0.42)
	_banner_lbl.pivot_offset = _banner_lbl.size * 0.5

	var tw := create_tween()
	tw.tween_property(_banner_lbl, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(_banner_lbl, "scale", Vector2.ONE * 1.05, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner_lbl, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(0.75)
	tw.tween_property(_banner_lbl, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func(): _banner_lbl.visible = false)

func apply_layout(viewport: Viewport, override_size: Vector2 = Vector2.ZERO) -> void:
	var m := LayoutAdapter.compute_game_layout(viewport, override_size)
	_top_hud_panel.position = m.top_hud_rect.position
	_top_hud_panel.size = m.top_hud_rect.size
	_board_view.set_board_rect(m.board_rect)
	_bottom_bar_panel.position = m.bottom_bar_rect.position
	_bottom_bar_panel.size = m.bottom_bar_rect.size

	if m.is_unfolded:
		_side_extra_panel.visible = true
		var ex_y := m.top_hud_rect.position.y + m.top_hud_rect.size.y + 18.0
		var ex_h := maxf(180.0, m.bottom_bar_rect.position.y - ex_y - 18.0)
		_side_extra_panel.position = Vector2(m.side_panel_rect.position.x, ex_y)
		_side_extra_panel.size = Vector2(m.side_panel_rect.size.x, ex_h)
	else:
		_side_extra_panel.visible = false

	# Keep modal comfortable on both closed & unfolded screens
	_modal_panel.custom_minimum_size.x = minf(m.safe_rect.size.x - 72.0, 880.0)

func handle_back_button() -> void:
	if _tutorial_dimmer.visible:
		_dismiss_tutorial()
	elif _modal_dimmer.visible and not _is_game_over:
		_modal_dimmer.visible = false
		_is_paused = false
		_board_view.set_input_enabled(true)
	elif not _is_game_over:
		pause_game()
	else:
		exit_to_menu.emit()

static func _fmt_num(n: int) -> String:
	var s := str(n)
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[i] + out
		cnt += 1
	return out
