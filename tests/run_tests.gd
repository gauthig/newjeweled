extends SceneTree

## Jewel Cascade - Comprehensive Deterministic Automated Test Suite
## Run via: godot --headless --script res://tests/run_tests.gd

var _passed := 0
var _failed := 0
var _failures: Array[String] = []

func _init() -> void:
	print("==========================================")
	print("  JEWEL CASCADE - AUTOMATED TEST SUITE")
	print("==========================================")

	_test_board_generation()
	_test_match_detection_shapes()
	_test_invalid_swaps()
	_test_cascading_matches()
	_test_special_jewel_creation()
	_test_special_jewel_activation_and_combos()
	_test_score_calculations_and_timers()
	_test_dead_board_detection_and_reshuffle()
	_test_save_load_and_corruption_recovery()
	_test_challenge_levels_and_objectives()

	print("------------------------------------------")
	print("RESULTS: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			printerr("  FAIL: " + f)
		quit(1)
	else:
		print("ALL TESTS PASSED!")
		quit(0)

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)
		printerr("  [FAIL] " + msg)

func _make_custom_board(layout: Array) -> BoardModel:
	## Helper: builds an 8x8 BoardModel from an 8-element array of 8-char strings ('0'..'6').
	var bm := BoardModel.new(12345, 7)
	for r in range(8):
		var row_str: String = layout[r]
		for c in range(8):
			var ch := row_str[c]
			var col := int(ch)
			bm.set_gem(Vector2i(c, r), GemData.new(r * 8 + c + 1, col, GemTypes.SpecialType.NONE))
	bm._next_gem_id = 100
	return bm

func _test_board_generation() -> void:
	print("[1/10] Board Generation (50 deterministic seeds)...")
	for seed_i in range(1, 51):
		var bm := BoardModel.new(seed_i * 777, 7 if seed_i % 2 == 0 else 6)
		bm.generate_initial_board()
		var matches := MatchFinder.find_matches(bm.grid)
		_assert(matches.is_empty(), "Seed %d produced initial automatic matches" % seed_i)
		_assert(bm.has_valid_moves(), "Seed %d produced board with no valid moves" % seed_i)

	# Verify determinism: same seed -> identical board
	var b1 := BoardModel.new(99999, 7)
	b1.generate_initial_board()
	var b2 := BoardModel.new(99999, 7)
	b2.generate_initial_board()
	var identical := true
	for r in range(8):
		for c in range(8):
			if b1.get_gem(Vector2i(c, r)).color != b2.get_gem(Vector2i(c, r)).color:
				identical = false
	_assert(identical, "Deterministic seed should produce identical initial boards")

func _test_match_detection_shapes() -> void:
	print("[2/10] Match Detection (3, 4, 5, L, T, 6+ Nova, simultaneous)...")
	# Base safe non-matching pattern (cycling 0,1,2,3,4,5,6 diagonally)
	var base := [
		"01234560",
		"23456012",
		"45601234",
		"60123456",
		"12345601",
		"34560123",
		"56012345",
		"01234560",
	]

	# Horizontal 3 + Vertical 3 simultaneous
	var bm := _make_custom_board(base)
	bm.get_gem(Vector2i(0, 0)).color = 0
	bm.get_gem(Vector2i(1, 0)).color = 0
	bm.get_gem(Vector2i(2, 0)).color = 0
	bm.get_gem(Vector2i(7, 4)).color = 4
	bm.get_gem(Vector2i(7, 5)).color = 4
	bm.get_gem(Vector2i(7, 6)).color = 4
	var grps := MatchFinder.find_matches(bm.grid)
	_assert(grps.size() == 2, "Should detect 2 simultaneous independent matches (got %d)" % grps.size())

	# 4-in-a-row -> FLAME (ensure neighboring cols 0 and 5 are not color 2)
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(0, 2)).color = 4
	bm.get_gem(Vector2i(5, 2)).color = 6
	for c in range(1, 5):
		bm.get_gem(Vector2i(c, 2)).color = 2
	grps = MatchFinder.find_matches(bm.grid, [Vector2i(3, 2)])
	_assert(grps.size() == 1 and grps[0].special_to_spawn == GemTypes.SpecialType.FLAME, "4-in-a-row must spawn FLAME")
	_assert(grps[0].spawn_cell == Vector2i(3, 2), "Spawn cell should prefer player's swapped cell")

	# 5-in-a-row -> RAINBOW
	bm = _make_custom_board(base)
	for c in range(1, 6):
		bm.get_gem(Vector2i(c, 3)).color = 1
	grps = MatchFinder.find_matches(bm.grid)
	_assert(grps.size() == 1 and grps[0].special_to_spawn == GemTypes.SpecialType.RAINBOW, "5-in-a-row must spawn RAINBOW")

	# L-shape (3 horizontal + 3 vertical sharing corner = 5 cells) -> LIGHTNING
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(1, 2)).color = 4
	bm.get_gem(Vector2i(5, 2)).color = 4
	bm.get_gem(Vector2i(2, 1)).color = 4
	bm.get_gem(Vector2i(2, 5)).color = 4
	for p in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(2, 3), Vector2i(2, 4)]:
		bm.get_gem(p).color = 5
	grps = MatchFinder.find_matches(bm.grid)
	_assert(grps.size() == 1 and grps[0].special_to_spawn == GemTypes.SpecialType.LIGHTNING, "L-shape must spawn LIGHTNING")
	_assert(grps[0].spawn_cell == Vector2i(2, 2), "L-shape default spawn cell should be intersection corner")

	# T-shape (3 horizontal + 3 vertical = 5 cells) -> LIGHTNING
	bm = _make_custom_board(base)
	for p in [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(3, 6), Vector2i(3, 7)]:
		bm.get_gem(p).color = 3
	grps = MatchFinder.find_matches(bm.grid)
	_assert(grps.size() == 1 and grps[0].special_to_spawn == GemTypes.SpecialType.LIGHTNING, "T-shape must spawn LIGHTNING")

	# 6-cell Mega T-shape -> NOVA
	bm = _make_custom_board(base)
	for p in [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(2, 5), Vector2i(2, 6)]:
		bm.get_gem(p).color = 6
	grps = MatchFinder.find_matches(bm.grid)
	_assert(grps.size() == 1 and grps[0].special_to_spawn == GemTypes.SpecialType.NOVA, "6-cell cluster must spawn NOVA")

func _test_invalid_swaps() -> void:
	print("[3/10] Invalid Swaps...")
	var base := [
		"01234560",
		"23456012",
		"45601234",
		"60123456",
		"12345601",
		"34560123",
		"56012345",
		"01234560",
	]
	var bm := _make_custom_board(base)
	var before := bm.serialize_grid()

	# Non-matching adjacent swap
	var r1 := bm.try_swap(Vector2i(0, 0), Vector2i(1, 0))
	_assert(not r1["valid"], "Non-matching swap must be rejected")
	_assert(bm.serialize_grid() == before, "Board must remain unchanged after invalid swap")

	# Non-adjacent swap
	var r2 := bm.try_swap(Vector2i(0, 0), Vector2i(2, 0))
	_assert(not r2["valid"] and r2["reason"] == "not_adjacent", "Non-adjacent swap must fail")

	# Out-of-bounds swap
	var r3 := bm.try_swap(Vector2i(0, 0), Vector2i(-1, 0))
	_assert(not r3["valid"] and r3["reason"] == "out_of_bounds", "Out-of-bounds swap must fail")

func _test_cascading_matches() -> void:
	print("[4/10] Cascading Matches...")
	# Construct a true 2-step gravity cascade:
	# Swap (0,5)=0 with (0,6)=4 -> Step 1 clears (0,6),(1,6),(2,6) [all color 0].
	# Then (2,5)=6 drops down into (2,6) and aligns with (3,6)=6 and (4,6)=6 -> Step 2 CASCADE!
	var base := [
		"01234560",
		"23456012",
		"45601234",
		"60123456",
		"12345601",
		"03651234",
		"40066123",
		"56123456",
	]
	var bm := _make_custom_board(base)
	_assert(MatchFinder.find_matches(bm.grid).is_empty(), "Cascade setup must have zero pre-matches")

	var res := bm.try_swap(Vector2i(0, 5), Vector2i(0, 6))
	_assert(res["valid"], "Cascade swap must succeed")
	_assert(int(res["max_cascade"]) >= 2, "Should trigger at least 2-step cascade (got %d)" % int(res["max_cascade"]))
	_assert(res["steps"].size() >= 2, "Steps array should record every cascade step")

func _test_special_jewel_creation() -> void:
	print("[5/10] Special Jewel Creation...")
	var base := [
		"01234560",
		"23456012",
		"45601234",
		"60123456",
		"12345601",
		"34560123",
		"56012345",
		"01234560",
	]
	var bm := _make_custom_board(base)
	# Setup 4-match on row 7 by swapping (2,6)=0 with (2,7)=2 -> row 7 cols 0,1,2,3 become 0,0,0,0!
	bm.get_gem(Vector2i(0, 7)).color = 0
	bm.get_gem(Vector2i(1, 7)).color = 0
	bm.get_gem(Vector2i(2, 7)).color = 2
	bm.get_gem(Vector2i(3, 7)).color = 0
	bm.get_gem(Vector2i(2, 6)).color = 0
	var res := bm.try_swap(Vector2i(2, 6), Vector2i(2, 7))
	_assert(res["valid"], "4-match swap must be valid")
	var sp_map: Dictionary = res["specials_created"]
	_assert(int(sp_map.get(GemTypes.SpecialType.FLAME, 0)) >= 1, "4-match must create a Flame Jewel")

func _test_special_jewel_activation_and_combos() -> void:
	print("[6/10] Special Jewel Activation & Combos...")
	var base := [
		"01234560",
		"23456012",
		"45601234",
		"60123456",
		"12345601",
		"34560123",
		"56012345",
		"01234560",
	]

	# A. Flame Jewel matched clears 3x3 area (>= 9 gems)
	var bm := _make_custom_board(base)
	bm.get_gem(Vector2i(3, 4)).color = 0
	bm.get_gem(Vector2i(3, 4)).special = GemTypes.SpecialType.FLAME
	bm.get_gem(Vector2i(2, 4)).color = 0
	bm.get_gem(Vector2i(4, 3)).color = 0
	var res := bm.try_swap(Vector2i(4, 3), Vector2i(4, 4))
	_assert(res["valid"] and int(res["total_gems_cleared"]) >= 9, "Flame match must clear >= 9 gems (got %d)" % int(res["total_gems_cleared"]))

	# B. Lightning Jewel matched clears full row + column (>= 15 gems)
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(3, 4)).color = 0
	bm.get_gem(Vector2i(3, 4)).special = GemTypes.SpecialType.LIGHTNING
	bm.get_gem(Vector2i(2, 4)).color = 0
	bm.get_gem(Vector2i(4, 3)).color = 0
	res = bm.try_swap(Vector2i(4, 3), Vector2i(4, 4))
	_assert(res["valid"] and int(res["total_gems_cleared"]) >= 15, "Lightning match must clear >= 15 gems (got %d)" % int(res["total_gems_cleared"]))

	# C. Rainbow + Normal clears ALL gems of that color
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(3, 3)).color = GemTypes.GemColor.NONE
	bm.get_gem(Vector2i(3, 3)).special = GemTypes.SpecialType.RAINBOW
	var target_col := bm.get_gem(Vector2i(4, 3)).color
	var expected_count := 0
	for r in range(8):
		for c in range(8):
			if bm.get_gem(Vector2i(c, r)).color == target_col:
				expected_count += 1
	res = bm.try_swap(Vector2i(3, 3), Vector2i(4, 3))
	_assert(res["valid"], "Rainbow + Normal swap must always be valid")
	_assert(res["steps"][0]["cleared_cells"].size() >= expected_count + 1, "Rainbow must clear all gems of swapped color + itself")

	# D. Rainbow + Rainbow -> FULL 64-GEM BOARD WIPE!
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(3, 3)).color = GemTypes.GemColor.NONE
	bm.get_gem(Vector2i(3, 3)).special = GemTypes.SpecialType.RAINBOW
	bm.get_gem(Vector2i(4, 3)).color = GemTypes.GemColor.NONE
	bm.get_gem(Vector2i(4, 3)).special = GemTypes.SpecialType.RAINBOW
	res = bm.try_swap(Vector2i(3, 3), Vector2i(4, 3))
	_assert(res["valid"] and res["steps"][0]["cleared_cells"].size() == 64, "Rainbow + Rainbow must clear all 64 gems!")

	# E. Flame + Lightning Combo -> Nova Cross (3 rows + 3 cols = 39 cells)
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(3, 3)).special = GemTypes.SpecialType.FLAME
	bm.get_gem(Vector2i(4, 3)).special = GemTypes.SpecialType.LIGHTNING
	res = bm.try_swap(Vector2i(3, 3), Vector2i(4, 3))
	_assert(res["valid"] and res["steps"][0]["cleared_cells"].size() == 39, "Flame + Lightning must clear 39 cells (got %d)" % res["steps"][0]["cleared_cells"].size())

	# F. Chain reaction: Flame blasts adjacent Lightning!
	bm = _make_custom_board(base)
	bm.get_gem(Vector2i(3, 4)).color = 0
	bm.get_gem(Vector2i(3, 4)).special = GemTypes.SpecialType.FLAME
	bm.get_gem(Vector2i(2, 4)).color = 0
	bm.get_gem(Vector2i(4, 3)).color = 0
	bm.get_gem(Vector2i(3, 5)).special = GemTypes.SpecialType.LIGHTNING # Inside Flame's 3x3 blast!
	res = bm.try_swap(Vector2i(4, 3), Vector2i(4, 4))
	_assert(res["steps"][0]["special_activations"].size() == 2, "Chain reaction must detonate both Flame and hit Lightning")

func _test_score_calculations_and_timers() -> void:
	print("[7/10] Scoring, Multipliers, and Timers...")
	_assert(ScoringSystem.get_cascade_multiplier(1) == 1.0, "Cascade 1 multiplier should be 1.0")
	_assert(ScoringSystem.get_cascade_multiplier(3) == 2.0, "Cascade 3 multiplier should be 2.0")
	_assert(ScoringSystem.get_cascade_multiplier(5) == 3.0, "Cascade 5 multiplier should be 3.0")
	_assert(ScoringSystem.get_level_target_score(2) > ScoringSystem.get_level_target_score(1), "Level targets must increase")
	_assert(ScoringSystem.get_initial_timer(GemTypes.GameMode.BLITZ) == 60.0, "Blitz timer must be 60s")
	_assert(ScoringSystem.get_initial_timer(GemTypes.GameMode.TIMED, 1) > 0.0, "Timed timer must be positive")
	_assert(ScoringSystem.calculate_special_detonation_bonus(GemTypes.SpecialType.RAINBOW, "BOARD_WIPE") >= 2500, "Board wipe bonus should be massive")

func _test_dead_board_detection_and_reshuffle() -> void:
	print("[8/10] Dead-Board Detection & Automatic Reshuffle...")
	# Pattern with ZERO matches and ZERO valid moves (cyclic Latin-square stride 3 across 7 colors)
	var dead_layout := [
		"01234560",
		"34560123",
		"60123456",
		"23456012",
		"56012345",
		"12345601",
		"45601234",
		"01234560",
	]
	var bm := _make_custom_board(dead_layout)
	_assert(MatchFinder.find_matches(bm.grid).is_empty(), "Dead board fixture must have 0 matches")
	_assert(not bm.has_valid_moves(), "Dead board fixture must report NO valid moves")

	bm.reshuffle_board()
	_assert(MatchFinder.find_matches(bm.grid).is_empty(), "Reshuffled board must have 0 automatic matches")
	_assert(bm.has_valid_moves(), "Reshuffled board MUST have at least 1 valid move")

func _test_save_load_and_corruption_recovery() -> void:
	print("[9/10] Save/Load Persistence & Corruption Recovery...")
	var sm_script := load("res://scripts/systems/save_manager.gd")
	var sm = sm_script.new()
	var test_path := "res://.test_jewel_cascade_save.json"
	sm.save_path = test_path
	sm.backup_path = test_path + ".bak"
	sm.data = sm_script.create_default_data()

	var bm := BoardModel.new(4242, 7)
	bm.generate_initial_board()
	sm.data["active_session"] = {
		"mode": GemTypes.GameMode.CLASSIC,
		"score": 12345,
		"level": 4,
		"grid": bm.serialize_grid(),
	}
	sm.record_high_score(GemTypes.GameMode.CLASSIC, 12345, 4)
	_assert(sm.save_all(test_path), "SaveManager should write save file cleanly")

	# Load into a fresh instance
	var sm2 = sm_script.new()
	_assert(sm2.load_all(test_path), "SaveManager should reload saved file")
	_assert(int(sm2.get_active_session().get("score", 0)) == 12345, "Active session score must persist")

	var bm2 := BoardModel.new()
	_assert(bm2.deserialize_grid(sm2.get_active_session()["grid"], 7), "BoardModel should deserialize saved grid")
	_assert(bm2.serialize_grid() == bm.serialize_grid(), "Deserialized board must match saved board exactly")

	# Corrupt primary file and verify graceful recovery from backup (or clean default)
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string("{corrupted_json_!!! not valid")
	f.close()
	var sm3 = sm_script.new()
	sm3.load_all(test_path) # Must NOT crash!
	_assert(sm3.data.has("settings") and sm3.data.has("high_scores"), "Corrupted save must recover cleanly without crashing")

	# Cleanup test files & Node instances
	sm.free()
	sm2.free()
	sm3.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))

func _test_challenge_levels_and_objectives() -> void:
	print("[10/10] Challenge Levels (35 levels) & Objectives...")
	_assert(ChallengeLevels.TOTAL_LEVELS >= 30, "Must provide at least 30 challenge levels")
	for lvl in range(1, ChallengeLevels.TOTAL_LEVELS + 1):
		var def := ChallengeLevels.get_level(lvl)
		_assert(int(def["level"]) == lvl, "Level %d numbering mismatch" % lvl)
		_assert(int(def["moves"]) >= 18 and int(def["moves"]) <= 36, "Level %d move budget must be reasonable" % lvl)
		_assert(def["objectives"].size() >= 1, "Level %d must have at least 1 objective" % lvl)
		for obj in def["objectives"]:
			_assert(int(obj["target"]) > 0, "Level %d objective target must be positive" % lvl)
			if obj["type"] == "clear_color":
				var c := int(obj["color"])
				_assert(c >= 0 and c < int(def["colors"]), "Level %d objective color %d must exist in level's color palette (%d)" % [lvl, c, int(def["colors"])])

	# Verify objective evaluation
	var def4 := ChallengeLevels.get_level(4)
	var eval_inc := ChallengeLevels.evaluate_objectives(def4, {"score": 1000, "specials_created": {GemTypes.SpecialType.FLAME: 1}})
	_assert(not eval_inc["completed"], "Incomplete level 4 objectives must not pass")
	var eval_ok := ChallengeLevels.evaluate_objectives(def4, {"score": 3200, "specials_created": {GemTypes.SpecialType.FLAME: 2}})
	_assert(eval_ok["completed"], "Completed level 4 objectives must pass")
