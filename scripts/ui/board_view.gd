class_name BoardView
extends Control

## Interactive 8x8 Jewel Board visual controller.
## Orchestrates silky touch gestures (swipe + tap-to-swap with accidental-double-move protection),
## smooth swap/shatter/gravity/cascade/reshuffle animations strictly driven by BoardModel,
## and crisp responsive scaling for closed & unfolded Galaxy Z Fold8 screens.

signal swap_completed(swap_result: Dictionary)
signal move_started
signal banner_requested(text: String, accent: Color)

const GRID_SIZE := BoardModel.GRID_SIZE

var model: BoardModel
var current_level: int = 1
var current_mode: int = GemTypes.GameMode.CLASSIC

var _cell_size: float = 140.0
var _board_inner_pad: float = 14.0

var _frame_panel: Panel
var _tile_canvas: Node2D
var _clip_container: Control
var _gems_root: Node2D
var _selection_ring: Sprite2D
var _fx_layer: FxLayer

var _gem_nodes: Dictionary = {} # gem_id (int) -> GemVisual
var _selected_cell: Vector2i = Vector2i(-1, -1)
var _hint_cells: Array[Vector2i] = []

# Touch gesture tracking
var _dragging: bool = false
var _drag_start_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_swapped: bool = false

# Animation & interaction lock
var _is_animating: bool = false
var _input_enabled: bool = true
var _idle_hint_timer: float = 0.0
var _auto_hint_delay: float = 11.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_board_hierarchy()
	if SaveManager != null:
		SaveManager.settings_changed.connect(_on_settings_changed)

func _build_board_hierarchy() -> void:
	# Outer luxury gilded frame
	_frame_panel = Panel.new()
	_frame_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.032, 0.044, 0.105, 0.88)
	sb.border_color = Color(0.92, 0.74, 0.34, 0.82)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0.0, 0.0, 0.05, 0.65)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(0, 10)
	_frame_panel.add_theme_stylebox_override("panel", sb)
	add_child(_frame_panel)

	# Clip container so newly spawning gems enter cleanly from top border of board
	_clip_container = Control.new()
	_clip_container.clip_contents = true
	_clip_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip_container)

	_tile_canvas = Node2D.new()
	_clip_container.add_child(_tile_canvas)

	_gems_root = Node2D.new()
	_clip_container.add_child(_gems_root)

	_selection_ring = Sprite2D.new()
	_selection_ring.texture = load("res://assets/images/fx/fx_selection.png")
	_selection_ring.visible = false
	_selection_ring.z_index = 15
	_clip_container.add_child(_selection_ring)

	# FX layer sits OUTSIDE clip container so explosions & floating popups spill dramatically over the rim!
	_fx_layer = FxLayer.new()
	_fx_layer.z_index = 30
	add_child(_fx_layer)

func set_board_rect(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	_frame_panel.position = Vector2.ZERO
	_frame_panel.size = size

	var inner := size.x - _board_inner_pad * 2.0
	_cell_size = inner / float(GRID_SIZE)
	_clip_container.position = Vector2(_board_inner_pad, _board_inner_pad)
	_clip_container.size = Vector2(inner, inner)
	_fx_layer.position = Vector2(_board_inner_pad, _board_inner_pad)
	_fx_layer.set_shake_target(_gems_root, Vector2.ZERO)

	_selection_ring.scale = Vector2.ONE * ((_cell_size * 1.06) / 256.0)
	_redraw_checkerboard()
	_reposition_all_gems()

func _redraw_checkerboard() -> void:
	for ch in _tile_canvas.get_children():
		ch.queue_free()

	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var tile := Panel.new()
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.position = Vector2(c * _cell_size + 3.0, r * _cell_size + 3.0)
			tile.size = Vector2(_cell_size - 6.0, _cell_size - 6.0)
			var sb := StyleBoxFlat.new()
			var is_light := (r + c) % 2 == 0
			sb.bg_color = Color(0.11, 0.14, 0.28, 0.56) if is_light else Color(0.06, 0.08, 0.18, 0.64)
			sb.border_color = Color(0.45, 0.56, 0.85, 0.14)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(14)
			tile.add_theme_stylebox_override("panel", sb)
			_tile_canvas.add_child(tile)

func _cell_center(grid_pos: Vector2i) -> Vector2:
	return Vector2((float(grid_pos.x) + 0.5) * _cell_size, (float(grid_pos.y) + 0.5) * _cell_size)

func _pixel_to_cell(local_pos: Vector2) -> Vector2i:
	var rel := local_pos - _clip_container.position
	if rel.x < 0 or rel.y < 0 or rel.x >= _clip_container.size.x or rel.y >= _clip_container.size.y:
		return Vector2i(-1, -1)
	var cx := clampi(int(floorf(rel.x / _cell_size)), 0, GRID_SIZE - 1)
	var cy := clampi(int(floorf(rel.y / _cell_size)), 0, GRID_SIZE - 1)
	return Vector2i(cx, cy)

func bind_model(p_model: BoardModel, p_mode: int, p_level: int) -> void:
	model = p_model
	current_mode = p_mode
	current_level = p_level
	_is_animating = false
	_clear_selection()
	_clear_hints()
	_rebuild_gem_nodes_from_model(true)

func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		_dragging = false

func is_busy() -> bool:
	return _is_animating

func _rebuild_gem_nodes_from_model(animate_drop: bool = false) -> void:
	for ch in _gems_root.get_children():
		ch.queue_free()
	_gem_nodes.clear()
	if model == null:
		return

	var reduced := SaveManager != null and bool(SaveManager.get_setting("reduced_motion", false))
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var gd: GemData = model.get_gem(Vector2i(c, r))
			if gd == null:
				continue
			var gv := _create_gem_visual(gd, Vector2i(c, r))
			var target := _cell_center(Vector2i(c, r))
			if animate_drop and not reduced:
				gv.position = target - Vector2(0, _cell_size * (1.8 + float(GRID_SIZE - r) * 0.25))
				gv.modulate.a = 0.0
				var tw := create_tween()
				var delay := float(c) * 0.025 + float(GRID_SIZE - 1 - r) * 0.02
				tw.tween_property(gv, "position", target, 0.34).set_delay(delay).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(gv, "modulate:a", 1.0, 0.16).set_delay(delay)
			else:
				gv.position = target

func _create_gem_visual(gd: GemData, grid_pos: Vector2i) -> GemVisual:
	var gv := GemVisual.new()
	gv.setup(gd.id, gd.color, gd.special, grid_pos, _cell_size)
	_gems_root.add_child(gv)
	_gem_nodes[gd.id] = gv
	return gv

func _reposition_all_gems() -> void:
	for id in _gem_nodes.keys():
		var gv: GemVisual = _gem_nodes[id]
		if is_instance_valid(gv):
			gv.update_cell_size(_cell_size)
			if not _is_animating:
				gv.position = _cell_center(gv.grid_pos)
	if _selected_cell.x >= 0:
		_selection_ring.position = _cell_center(_selected_cell)

func _on_settings_changed() -> void:
	for id in _gem_nodes.keys():
		var gv: GemVisual = _gem_nodes[id]
		if is_instance_valid(gv):
			gv.refresh_accessibility()

func _process(delta: float) -> void:
	if _selection_ring.visible:
		var pulse := 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.008)
		_selection_ring.scale = Vector2.ONE * ((_cell_size * 1.06 * pulse) / 256.0)

	# Gentle automatic hint in Zen & Classic after idle period
	if _input_enabled and not _is_animating and model != null and _hint_cells.is_empty():
		if current_mode == GemTypes.GameMode.ZEN or current_mode == GemTypes.GameMode.CLASSIC:
			_idle_hint_timer += delta
			if _idle_hint_timer >= _auto_hint_delay:
				show_hint(false)

func show_hint(play_sound: bool = true) -> bool:
	if model == null or _is_animating:
		return false
	_clear_hints()
	var hint := model.get_best_hint()
	if hint.is_empty():
		return false
	var a: Vector2i = hint["a"]
	var b: Vector2i = hint["b"]
	_hint_cells = [a, b]
	for p in _hint_cells:
		var gd := model.get_gem(p)
		if gd != null and _gem_nodes.has(gd.id):
			_gem_nodes[gd.id].set_hinted(true)
			_fx_layer.spawn_shockwave(_cell_center(p), Color(1.0, 0.90, 0.45, 0.9), _cell_size * 0.65, 0.55)
	if play_sound and AudioManager != null:
		AudioManager.play_sfx("select", 1.15)
	return true

func _clear_hints() -> void:
	for p in _hint_cells:
		if model != null:
			var gd := model.get_gem(p)
			if gd != null and _gem_nodes.has(gd.id):
				_gem_nodes[gd.id].set_hinted(false)
	_hint_cells.clear()
	_idle_hint_timer = 0.0

func _select_cell(pos: Vector2i) -> void:
	_clear_selection()
	if model == null or not model.in_bounds(pos):
		return
	var gd := model.get_gem(pos)
	if gd == null or not _gem_nodes.has(gd.id):
		return
	_selected_cell = pos
	_gem_nodes[gd.id].set_selected(true)
	_selection_ring.position = _cell_center(pos)
	_selection_ring.visible = true
	if AudioManager != null:
		AudioManager.play_sfx("select")
	if HapticsManager != null:
		HapticsManager.tap()

func _clear_selection() -> void:
	if _selected_cell.x >= 0 and model != null:
		var gd := model.get_gem(_selected_cell)
		if gd != null and _gem_nodes.has(gd.id):
			_gem_nodes[gd.id].set_selected(false)
	_selected_cell = Vector2i(-1, -1)
	_selection_ring.visible = false

# =========================================================
# TOUCH & MOUSE INPUT (Swipe + Tap-to-Swap)
# =========================================================

func _gui_input(event: InputEvent) -> void:
	if not _input_enabled or _is_animating or model == null:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var cell := _pixel_to_cell(event.position)
			if cell.x < 0:
				_clear_selection()
				return
			_idle_hint_timer = 0.0
			_dragging = true
			_drag_start_cell = cell
			_drag_start_pos = event.position
			_drag_swapped = false

			# Check tap-to-swap with already selected adjacent gem
			if _selected_cell.x >= 0:
				if _selected_cell == cell:
					_clear_selection()
					_dragging = false
					return
				if absi(_selected_cell.x - cell.x) + absi(_selected_cell.y - cell.y) == 1:
					var first := _selected_cell
					_clear_selection()
					_dragging = false
					_execute_swap(first, cell)
					return
			_select_cell(cell)
		else:
			_dragging = false
			_drag_swapped = false

	elif event is InputEventMouseMotion and _dragging and not _drag_swapped:
		var delta_px: Vector2 = event.position - _drag_start_pos
		var threshold := _cell_size * 0.24
		if delta_px.length() >= threshold:
			var dir := Vector2i.ZERO
			if absf(delta_px.x) >= absf(delta_px.y):
				dir = Vector2i(1 if delta_px.x > 0 else -1, 0)
			else:
				dir = Vector2i(0, 1 if delta_px.y > 0 else -1)
			var target := _drag_start_cell + dir
			if model.in_bounds(target):
				_drag_swapped = true
				_dragging = false
				_clear_selection()
				_execute_swap(_drag_start_cell, target)

# =========================================================
# ANIMATED SWAP & CASCADE RESOLUTION
# =========================================================

func _execute_swap(a: Vector2i, b: Vector2i) -> void:
	if _is_animating or model == null:
		return
	_is_animating = true
	_clear_hints()
	move_started.emit()

	var ga_before := model.get_gem(a)
	var gb_before := model.get_gem(b)
	if ga_before == null or gb_before == null:
		_is_animating = false
		return

	var gv_a: GemVisual = _gem_nodes.get(ga_before.id)
	var gv_b: GemVisual = _gem_nodes.get(gb_before.id)

	var result := model.try_swap(a, b, current_level, current_mode)

	# 1. Animate physical swap
	if AudioManager != null:
		AudioManager.play_sfx("swap")
	if HapticsManager != null:
		HapticsManager.swap()

	var swap_dur := 0.14 if not _is_reduced_motion() else 0.09
	var tw := create_tween().set_parallel(true)
	if is_instance_valid(gv_a):
		tw.tween_property(gv_a, "position", _cell_center(b), swap_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(gv_b):
		tw.tween_property(gv_b, "position", _cell_center(a), swap_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished

	# 2. Invalid move -> animate smooth bounce back & unlock
	if not result["valid"]:
		if AudioManager != null:
			AudioManager.play_sfx("invalid")
		if HapticsManager != null:
			HapticsManager.invalid()
		var rev := create_tween().set_parallel(true)
		if is_instance_valid(gv_a):
			rev.tween_property(gv_a, "position", _cell_center(a), swap_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		if is_instance_valid(gv_b):
			rev.tween_property(gv_b, "position", _cell_center(b), swap_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await rev.finished
		_is_animating = false
		return

	# Update grid_pos metadata for the swapped pair
	if is_instance_valid(gv_a): gv_a.grid_pos = b
	if is_instance_valid(gv_b): gv_b.grid_pos = a

	# 3. Play back every deterministic cascade step
	var steps: Array = result["steps"]
	for step in steps:
		await _animate_cascade_step(step)

	# 4. Handle automatic reshuffle animation if board had no remaining moves
	if bool(result.get("reshuffled", false)):
		await _animate_reshuffle()

	# 5. Final exact visual sync safety pass (guarantees visuals can never desync from BoardModel!)
	_ensure_visual_sync()
	_is_animating = false
	swap_completed.emit(result)

func _animate_cascade_step(step: Dictionary) -> void:
	var cascade_idx: int = int(step["cascade_index"])
	var cleared: Array = step["cleared_cells"]
	var activations: Array = step["special_activations"]
	var spawned_specials: Array = step["spawned_specials"]
	var falls: Array = step["falls"]
	var spawns: Array = step["spawns"]
	var step_score: int = int(step["step_score"])

	# A. Trigger Special Jewel Visual & Audio Spectacles!
	if not activations.is_empty():
		for act in activations:
			_play_special_fx(act)
		await get_tree().create_timer(0.16 if not _is_reduced_motion() else 0.08).timeout

	# B. Audio & Haptic feedback for match cascade
	if AudioManager != null:
		AudioManager.play_match_cascade(cascade_idx)
	if HapticsManager != null:
		HapticsManager.match_pulse(cascade_idx)

	# C. Pop & Shatter cleared gems + crystal particle bursts
	var centroid := Vector2.ZERO
	var pop_tw := create_tween().set_parallel(true)
	var pop_dur := 0.19 if not _is_reduced_motion() else 0.10
	for item in cleared:
		var pos: Vector2i = item["pos"]
		var center := _cell_center(pos)
		centroid += center
		var col := GemTypes.get_color_rgb(int(item["color"]))
		_fx_layer.spawn_gem_burst(center, col, _cell_size, 1.0 if cleared.size() <= 10 else 0.55)

		var gid: int = int(item["id"])
		if _gem_nodes.has(gid):
			var gv: GemVisual = _gem_nodes[gid]
			_gem_nodes.erase(gid)
			if is_instance_valid(gv):
				pop_tw.tween_property(gv, "scale", Vector2.ONE * 1.32, pop_dur * 0.4)
				pop_tw.tween_property(gv, "scale", Vector2.ZERO, pop_dur * 0.6).set_delay(pop_dur * 0.4)
				pop_tw.tween_property(gv, "modulate:a", 0.0, pop_dur)
				pop_tw.chain().tween_callback(gv.queue_free)

	# Floating score & combo celebration popup!
	if not cleared.is_empty():
		centroid /= float(cleared.size())
		var txt := "+%d" % step_score
		var col := ThemeBuilder.COL_GOLD_BRIGHT
		var fsize := 44
		if cascade_idx >= 2:
			var mult := ScoringSystem.get_cascade_multiplier(cascade_idx)
			txt = "+%d  (x%.1f!)" % [step_score, mult]
			col = Color(0.45, 0.98, 1.0) if cascade_idx < 4 else Color(1.0, 0.58, 0.95)
			fsize = mini(64, 46 + cascade_idx * 4)
		_fx_layer.spawn_floating_text(centroid, txt, col, fsize)

		if cascade_idx == 3:
			banner_requested.emit("GREAT CASCADE!", Color(0.42, 0.95, 1.0))
		elif cascade_idx == 4:
			banner_requested.emit("SPECTACULAR!", Color(1.0, 0.85, 0.35))
		elif cascade_idx >= 5:
			banner_requested.emit("UNSTOPPABLE x%d!" % cascade_idx, Color(1.0, 0.52, 0.92))

	await get_tree().create_timer(pop_dur).timeout

	# D. Spawn newly forged special jewels with radiant starburst!
	if not spawned_specials.is_empty():
		if AudioManager != null:
			AudioManager.play_sfx("special_create")
		for sp in spawned_specials:
			var pos: Vector2i = sp["pos"]
			var gd := GemData.new(int(sp["id"]), int(sp["color"]), int(sp["special"]))
			var gv := _create_gem_visual(gd, pos)
			gv.position = _cell_center(pos)
			gv.scale = Vector2.ZERO
			var stw := create_tween()
			stw.tween_property(gv, "scale", Vector2.ONE * 1.18, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			stw.tween_property(gv, "scale", Vector2.ONE, 0.10)
			_fx_layer.spawn_shockwave(_cell_center(pos), ThemeBuilder.COL_GOLD_BRIGHT, _cell_size * 0.85, 0.38)

	# E. Animate Gravity Falls & New Spawns from Above!
	var fall_tw := create_tween().set_parallel(true)
	var max_fall_dur := 0.0
	var base_step_time := 0.065 if not _is_reduced_motion() else 0.035

	for f in falls:
		var gid: int = int(f["id"])
		var from_p: Vector2i = f["from"]
		var to_p: Vector2i = f["to"]
		var dist := maxi(1, to_p.y - from_p.y)
		var dur := clampf(0.11 + sqrt(float(dist)) * base_step_time, 0.12, 0.34)
		max_fall_dur = maxf(max_fall_dur, dur)
		if _gem_nodes.has(gid):
			var gv: GemVisual = _gem_nodes[gid]
			gv.grid_pos = to_p
			fall_tw.tween_property(gv, "position", _cell_center(to_p), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fall_tw.tween_callback(gv.play_land_bounce).set_delay(dur)

	for s in spawns:
		var gid: int = int(s["id"])
		var to_p: Vector2i = s["to"]
		var spawn_row: int = int(s["spawn_row"])
		var gd := GemData.new(gid, int(s["color"]), int(s["special"]))
		var gv := _create_gem_visual(gd, to_p)
		gv.position = _cell_center(Vector2i(to_p.x, spawn_row))
		var dist := maxi(1, to_p.y - spawn_row)
		var dur := clampf(0.13 + sqrt(float(dist)) * base_step_time, 0.14, 0.38)
		max_fall_dur = maxf(max_fall_dur, dur)
		fall_tw.tween_property(gv, "position", _cell_center(to_p), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall_tw.tween_callback(gv.play_land_bounce).set_delay(dur)

	if max_fall_dur > 0.0:
		await get_tree().create_timer(max_fall_dur + 0.04).timeout

func _play_special_fx(act: Dictionary) -> void:
	var sp_type: int = int(act.get("special", GemTypes.SpecialType.NONE))
	var combo: String = String(act.get("combo", ""))
	var pos: Vector2i = act.get("pos", Vector2i(3, 3))
	var center := _cell_center(pos)

	if combo != "":
		var pretty := combo.replace("_", " ") + "!"
		banner_requested.emit(pretty, ThemeBuilder.COL_GOLD_BRIGHT)
		_fx_layer.add_shake(0.85)
		if HapticsManager != null:
			HapticsManager.special_blast(true)
	else:
		_fx_layer.add_shake(0.45)
		if HapticsManager != null:
			HapticsManager.special_blast(false)

	match sp_type:
		GemTypes.SpecialType.FLAME:
			if AudioManager != null: AudioManager.play_sfx("flame")
			var rad := _cell_size * (2.9 if combo != "" else 1.85)
			_fx_layer.spawn_shockwave(center, Color(1.0, 0.52, 0.14, 0.95), rad, 0.44)
			_fx_layer.spawn_gem_burst(center, Color(1.0, 0.62, 0.18), _cell_size, 1.8)
		GemTypes.SpecialType.LIGHTNING:
			if AudioManager != null: AudioManager.play_sfx("lightning")
			var rows_off := [-1, 0, 1] if combo != "" else [0]
			for d in rows_off:
				var rr := clampi(pos.y + d, 0, GRID_SIZE - 1)
				var cc := clampi(pos.x + d, 0, GRID_SIZE - 1)
				_fx_layer.spawn_lightning_beam(
					_cell_center(Vector2i(0, rr)) - Vector2(_cell_size * 0.4, 0),
					_cell_center(Vector2i(GRID_SIZE - 1, rr)) + Vector2(_cell_size * 0.4, 0),
					Color(0.35, 0.92, 1.0),
					18.0
				)
				_fx_layer.spawn_lightning_beam(
					_cell_center(Vector2i(cc, 0)) - Vector2(0, _cell_size * 0.4),
					_cell_center(Vector2i(cc, GRID_SIZE - 1)) + Vector2(0, _cell_size * 0.4),
					Color(0.35, 0.92, 1.0),
					18.0
				)
			_fx_layer.spawn_shockwave(center, Color(0.45, 0.95, 1.0), _cell_size * 1.4, 0.35)
		GemTypes.SpecialType.RAINBOW:
			if AudioManager != null: AudioManager.play_sfx("rainbow")
			var targets: Array = act.get("targets", [])
			var col := GemTypes.get_color_rgb(int(act.get("color", GemTypes.GemColor.NONE)))
			_fx_layer.spawn_shockwave(center, Color(1.0, 0.95, 1.0), _cell_size * 2.4, 0.5)
			var beam_limit := mini(targets.size(), 18)
			for i in range(beam_limit):
				var tpos: Vector2i = targets[i]
				var beam_col := Color.from_hsv(float(i) / float(maxi(beam_limit, 1)), 0.78, 1.0) if combo == "BOARD_WIPE" else col
				_fx_layer.spawn_lightning_beam(center, _cell_center(tpos), beam_col, 11.0)
		GemTypes.SpecialType.NOVA:
			if AudioManager != null: AudioManager.play_sfx("nova")
			_fx_layer.spawn_shockwave(center, Color(1.0, 0.85, 0.32), _cell_size * 3.4, 0.52)
			_fx_layer.spawn_shockwave(center, Color(0.68, 0.42, 1.0), _cell_size * 2.4, 0.42)
			_fx_layer.spawn_lightning_beam(_cell_center(Vector2i(0, pos.y)), _cell_center(Vector2i(GRID_SIZE - 1, pos.y)), Color(1.0, 0.88, 0.42), 20.0)
			_fx_layer.spawn_lightning_beam(_cell_center(Vector2i(pos.x, 0)), _cell_center(Vector2i(pos.x, GRID_SIZE - 1)), Color(1.0, 0.88, 0.42), 20.0)

func _animate_reshuffle() -> void:
	banner_requested.emit("NO MOVES — RESHUFFLING!", Color(0.45, 0.92, 1.0))
	if AudioManager != null:
		AudioManager.play_sfx("reshuffle")

	var center := Vector2(_clip_container.size.x * 0.5, _clip_container.size.y * 0.5)
	var tw := create_tween().set_parallel(true)
	for id in _gem_nodes.keys():
		var gv: GemVisual = _gem_nodes[id]
		if is_instance_valid(gv):
			tw.tween_property(gv, "position", center, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(gv, "scale", Vector2.ONE * 0.35, 0.28)
	await tw.finished

	_fx_layer.spawn_shockwave(center, Color(0.55, 0.94, 1.0), _clip_container.size.x * 0.55, 0.45)

	# Rebuild gems cleanly at center and burst outward to their newly shuffled positions!
	for ch in _gems_root.get_children():
		ch.queue_free()
	_gem_nodes.clear()

	var tw2 := create_tween().set_parallel(true)
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var gd := model.get_gem(Vector2i(c, r))
			if gd == null:
				continue
			var gv := _create_gem_visual(gd, Vector2i(c, r))
			gv.position = center
			gv.scale = Vector2.ONE * 0.35
			tw2.tween_property(gv, "position", _cell_center(Vector2i(c, r)), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_property(gv, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished

func _ensure_visual_sync() -> void:
	if model == null:
		return
	var expected_ids: Dictionary = {}
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var gd := model.get_gem(Vector2i(c, r))
			if gd == null:
				continue
			expected_ids[gd.id] = true
			if not _gem_nodes.has(gd.id) or not is_instance_valid(_gem_nodes[gd.id]):
				var gv := _create_gem_visual(gd, Vector2i(c, r))
				gv.position = _cell_center(Vector2i(c, r))
			else:
				var gv: GemVisual = _gem_nodes[gd.id]
				gv.grid_pos = Vector2i(c, r)
				gv.position = _cell_center(Vector2i(c, r))
				gv.scale = Vector2.ONE
				gv.modulate.a = 1.0
				if gv.gem_color != gd.color or gv.gem_special != gd.special:
					gv.setup(gd.id, gd.color, gd.special, Vector2i(c, r), _cell_size)

	for id in _gem_nodes.keys().duplicate():
		if not expected_ids.has(id):
			var gv: GemVisual = _gem_nodes[id]
			if is_instance_valid(gv):
				gv.queue_free()
			_gem_nodes.erase(id)

func _is_reduced_motion() -> bool:
	return SaveManager != null and bool(SaveManager.get_setting("reduced_motion", false))
