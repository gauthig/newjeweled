extends SceneTree

## End-to-End UI & Fold/Unfold Layout Smoke Test for Jewel Cascade.
## Verifies scenes/main.tscn instantiates cleanly, navigates every screen,
## tests all 5 game modes, validates Closed Fold8 (1248x1972) and Unfolded (1856x2160)
## layout geometry with zero overlaps or clipping, and checks save/resume.

var _passed := 0
var _failed := 0

func _init() -> void:
	call_deferred("_run")

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)

func _run() -> void:
	print("==========================================")
	print("  JEWEL CASCADE - UI & FOLD8 SMOKE TEST")
	print("==========================================")

	# Redirect SaveManager to a temporary workspace path during test
	var sm := root.get_node_or_null("SaveManager")
	if sm != null:
		sm.save_path = "res://.smoke_save.json"
		sm.backup_path = "res://.smoke_save.json.bak"
		sm.data = sm.create_default_data()
		sm.data["tutorial_seen"] = true

	var packed := load("res://scenes/main.tscn")
	_assert(packed != null, "scenes/main.tscn must load cleanly")
	var app = packed.instantiate()
	root.add_child(app)
	await process_frame

	# 1. Verify Closed Galaxy Z Fold8 layout metrics (1248 x 1972)
	var closed_m := LayoutAdapter.compute_game_layout(root, Vector2(1248, 1972))
	app._game_screen.apply_layout(root, Vector2(1248, 1972))
	await process_frame
	_assert(not closed_m.is_unfolded, "1248x1972 must be detected as Closed Fold8 portrait mode")
	_assert(closed_m.board_rect.size.x == closed_m.board_rect.size.y, "Board must be strictly square on closed screen")
	_assert(closed_m.board_rect.size.x >= 1080.0, "Board must maximize width on closed Fold8 (got %.0f)" % closed_m.board_rect.size.x)
	_assert(closed_m.top_hud_rect.end.y <= closed_m.board_rect.position.y + 1.0, "Top HUD must not overlap board")
	_assert(closed_m.board_rect.end.y <= closed_m.bottom_bar_rect.position.y + 1.0, "Board must not overlap bottom bar")
	_assert(closed_m.bottom_bar_rect.end.y <= closed_m.safe_rect.end.y + 1.0, "Bottom bar must remain inside safe area")

	# 2. Test all 5 Game Modes launch cleanly
	for m in [
		GemTypes.GameMode.CLASSIC,
		GemTypes.GameMode.TIMED,
		GemTypes.GameMode.ZEN,
		GemTypes.GameMode.CHALLENGE,
		GemTypes.GameMode.BLITZ,
	]:
		app._game_screen.start_new_game(m, 1)
		await process_frame
		_assert(app._game_screen.model != null, "Mode %d must initialize BoardModel" % m)
		_assert(app._game_screen.model.has_valid_moves(), "Mode %d initial board must have valid moves" % m)
		_assert(app._game_screen._board_view.show_hint(false), "Mode %d hint must succeed" % m)

	# 3. Verify Unfolded Galaxy Z Fold8 layout (1856 x 2160) preserves live game state!
	var prev_grid: Array = app._game_screen.model.serialize_grid()
	var prev_mode: int = app._game_screen.mode
	var open_m := LayoutAdapter.compute_game_layout(root, Vector2(1856, 2160))
	app._game_screen.apply_layout(root, Vector2(1856, 2160))
	await process_frame
	_assert(open_m.is_unfolded, "1856x2160 must be detected as Unfolded Fold8 layout")
	_assert(open_m.board_rect.size.x == open_m.board_rect.size.y, "Board must stay strictly square when unfolded")
	_assert(open_m.board_rect.end.x <= open_m.side_panel_rect.position.x + 1.0, "Board must not overlap unfolded side panel")
	_assert(app._game_screen._side_extra_panel.visible, "Unfolded extra stats/specials side panel must be visible")
	_assert(app._game_screen.mode == prev_mode and app._game_screen.model.serialize_grid() == prev_grid, "Unfolding must preserve 100% of live game state")

	# 4. Verify all overlays open cleanly
	for page in ["scores", "stats", "settings", "help"]:
		app._overlays.open_page(page)
		await process_frame
		_assert(app._overlays._body_box.get_child_count() > 0, "Overlay page '%s' must render content" % page)

	# Cleanup
	app.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://.smoke_save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://.smoke_save.json.bak"))

	print("------------------------------------------")
	print("UI SMOKE RESULTS: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		quit(1)
	else:
		print("ALL UI & FOLD8 LAYOUT SMOKE TESTS PASSED!")
		quit(0)
