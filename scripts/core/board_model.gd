class_name BoardModel
extends RefCounted

## Pure, deterministic 8x8 Match-3 game engine.
## Handles board generation, swap validation, special jewel creation & activation,
## special+special combos, chain reactions, gravity, refill, dead-board detection,
## and score-preserving reshuffling. Zero UI dependencies.
##
## Cells are addressed as Vector2i(column, row), so the grid is indexed grid[pos.y][pos.x].
## Row 0 is the top; gravity moves gems toward row GRID_SIZE - 1.

const GRID_SIZE := 8

var grid: Array = [] # Array of 8 rows, each an Array of 8 GemData
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var num_colors: int = GemTypes.COLOR_COUNT
var _next_gem_id: int = 1

func _init(p_seed: int = -1, p_num_colors: int = GemTypes.COLOR_COUNT) -> void:
	num_colors = clampi(p_num_colors, 4, GemTypes.COLOR_COUNT)
	if p_seed >= 0:
		rng.seed = p_seed
	else:
		rng.randomize()
	_init_empty_grid()

func set_seed(p_seed: int) -> void:
	rng.seed = p_seed

func _init_empty_grid() -> void:
	grid = []
	for r in range(GRID_SIZE):
		var row: Array = []
		row.resize(GRID_SIZE)
		grid.append(row)

func _alloc_gem(color: int, special: int = GemTypes.SpecialType.NONE) -> GemData:
	var g := GemData.new(_next_gem_id, color, special)
	_next_gem_id += 1
	return g

func get_gem(pos: Vector2i) -> GemData:
	if not in_bounds(pos):
		return null
	return grid[pos.y][pos.x]

func set_gem(pos: Vector2i, gem: GemData) -> void:
	if in_bounds(pos):
		grid[pos.y][pos.x] = gem

func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < GRID_SIZE and pos.y >= 0 and pos.y < GRID_SIZE

## Generates an 8x8 board guaranteed to have ZERO automatic matches and >= 1 valid move.
func generate_initial_board(p_num_colors: int = -1) -> void:
	if p_num_colors > 0:
		num_colors = clampi(p_num_colors, 4, GemTypes.COLOR_COUNT)

	for _attempt in range(100):
		_init_empty_grid()
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				var candidates: Array[int] = []
				for col in range(num_colors):
					if _would_create_initial_match(c, r, col):
						continue
					candidates.append(col)
				var chosen: int = candidates[rng.randi_range(0, candidates.size() - 1)]
				grid[r][c] = _alloc_gem(chosen, GemTypes.SpecialType.NONE)

		if has_valid_moves():
			return

	# Deterministic fallback guaranteeing at least one valid move without pre-match
	_force_valid_move_without_match()

func _would_create_initial_match(c: int, r: int, col: int) -> bool:
	if c >= 2:
		var g1: GemData = grid[r][c - 1]
		var g2: GemData = grid[r][c - 2]
		if g1 != null and g2 != null and g1.color == col and g2.color == col:
			return true
	if r >= 2:
		var g1: GemData = grid[r - 1][c]
		var g2: GemData = grid[r - 2][c]
		if g1 != null and g2 != null and g1.color == col and g2.color == col:
			return true
	return false

func _force_valid_move_without_match() -> void:
	# Last resort when 100 random boards had no legal move. Row 0 becomes A A B A, so
	# swapping columns 2 and 3 makes three A's. Row 1 is recolored where needed so that it
	# does not share a color with the gem above it.
	var a := 0
	var b := 1
	var c := 2
	grid[0][0] = _alloc_gem(a)
	grid[0][1] = _alloc_gem(a)
	grid[0][2] = _alloc_gem(b)
	grid[0][3] = _alloc_gem(a)
	if grid[1][0].color == a: grid[1][0].color = c
	if grid[1][1].color == a: grid[1][1].color = c
	if grid[1][2].color == b: grid[1][2].color = c
	if grid[1][3].color == a: grid[1][3].color = c

func has_valid_moves() -> bool:
	return not MatchFinder.find_all_valid_moves(grid).is_empty()

func get_best_hint() -> Dictionary:
	var moves := MatchFinder.find_all_valid_moves(grid)
	if moves.is_empty():
		return {}
	moves.sort_custom(func(m1: Dictionary, m2: Dictionary) -> bool:
		return int(m1["priority"]) > int(m2["priority"])
	)
	return moves[0]

func can_swap(a: Vector2i, b: Vector2i) -> bool:
	return MatchFinder.is_valid_swap(grid, a, b)

## Attempts to swap two adjacent cells and resolves ALL resulting matches,
## special activations, combos, cascades, and dead-board reshuffles.
## Returns a detailed result dictionary driving visuals, scoring, and objectives.
## On rejection the result is {"valid": false, "reason": ...} and the grid is unchanged.
## On success "steps" lists each cascade in order, for the view to replay.
func try_swap(
	a: Vector2i,
	b: Vector2i,
	level: int = 1,
	mode: int = GemTypes.GameMode.CLASSIC
) -> Dictionary:
	if not in_bounds(a) or not in_bounds(b):
		return {"valid": false, "reason": "out_of_bounds"}
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return {"valid": false, "reason": "not_adjacent"}

	var ga: GemData = grid[a.y][a.x]
	var gb: GemData = grid[b.y][b.x]
	if ga == null or gb == null:
		return {"valid": false, "reason": "empty_cell"}

	if not can_swap(a, b):
		return {"valid": false, "reason": "no_match"}

	# Perform swap in model
	grid[a.y][a.x] = gb
	grid[b.y][b.x] = ga

	var steps: Array[Dictionary] = []
	var total_score := 0
	var total_bonus_time := 0.0
	var total_cleared_by_color: Dictionary = {}
	var total_specials_created: Dictionary = {}
	var total_specials_activated := 0
	var total_gems_cleared := 0
	var max_cascade := 0

	var cascade_index := 0
	var preferred: Array[Vector2i] = [a, b]

	# Check if this swap itself is a direct Special Combo or Rainbow+Gem swap
	var is_direct_special := (ga.is_rainbow() or gb.is_rainbow() or (ga.is_special() and gb.is_special()))

	if is_direct_special:
		cascade_index = 1
		max_cascade = 1
		var special_step := _resolve_direct_special_swap(a, b, level, mode)
		steps.append(special_step)
		total_score += int(special_step["step_score"])
		total_bonus_time += float(special_step["bonus_time"])
		total_gems_cleared += special_step["cleared_cells"].size()
		total_specials_activated += special_step["special_activations"].size()
		_accumulate_cleared_colors(total_cleared_by_color, special_step["cleared_cells"])
		preferred = []

	# Main cascade resolution loop
	while true:
		var groups := MatchFinder.find_matches(grid, preferred)
		preferred = []
		if groups.is_empty():
			break

		cascade_index += 1
		max_cascade = maxi(max_cascade, cascade_index)

		var step := _resolve_match_step(groups, cascade_index, level, mode)
		steps.append(step)
		total_score += int(step["step_score"])
		total_bonus_time += float(step["bonus_time"])
		total_gems_cleared += step["cleared_cells"].size()
		total_specials_activated += step["special_activations"].size()
		_accumulate_cleared_colors(total_cleared_by_color, step["cleared_cells"])
		for sp in step["spawned_specials"]:
			var st: int = int(sp["special"])
			total_specials_created[st] = int(total_specials_created.get(st, 0)) + 1

	# Dead-board check & automatic score-preserving reshuffle
	var reshuffled := false
	if not has_valid_moves():
		reshuffle_board()
		reshuffled = true

	return {
		"valid": true,
		"a": a,
		"b": b,
		"steps": steps,
		"total_score": total_score,
		"total_bonus_time": total_bonus_time,
		"max_cascade": max_cascade,
		"total_gems_cleared": total_gems_cleared,
		"cleared_by_color": total_cleared_by_color,
		"specials_created": total_specials_created,
		"specials_activated": total_specials_activated,
		"reshuffled": reshuffled,
		"final_snapshot": serialize_grid(),
	}

func _resolve_direct_special_swap(a: Vector2i, b: Vector2i, level: int, mode: int) -> Dictionary:
	# Note: grid[a] currently holds gb, grid[b] holds ga (already swapped)
	var g1: GemData = grid[a.y][a.x]
	var g2: GemData = grid[b.y][b.x]

	var to_clear: Dictionary = {} # Vector2i -> true
	var activations: Array[Dictionary] = []
	var triggered_specials: Dictionary = {a: true, b: true}
	var pending_chain: Array[Vector2i] = []

	to_clear[a] = true
	to_clear[b] = true

	var s1 := g1.special
	var s2 := g2.special

	# Case 1: Rainbow + Rainbow -> FULL BOARD WIPE SUPERNOVA!
	if s1 == GemTypes.SpecialType.RAINBOW and s2 == GemTypes.SpecialType.RAINBOW:
		var all_cells: Array[Vector2i] = []
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				var p := Vector2i(c, r)
				to_clear[p] = true
				all_cells.append(p)
		activations.append({
			"special": GemTypes.SpecialType.RAINBOW,
			"combo": "BOARD_WIPE",
			"pos": b,
			"other_pos": a,
			"targets": all_cells,
			"color": GemTypes.GemColor.NONE,
		})
	# Case 2: Rainbow + Other (Normal or Special)
	elif s1 == GemTypes.SpecialType.RAINBOW or s2 == GemTypes.SpecialType.RAINBOW:
		var rainbow_pos := a if s1 == GemTypes.SpecialType.RAINBOW else b
		var other_pos := b if s1 == GemTypes.SpecialType.RAINBOW else a
		var other_gem: GemData = grid[other_pos.y][other_pos.x]
		var target_color := other_gem.color
		if target_color < 0:
			target_color = _most_common_color()

		var targets: Array[Vector2i] = []
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				var cg: GemData = grid[r][c]
				if cg != null and cg.color == target_color:
					var p := Vector2i(c, r)
					targets.append(p)
					to_clear[p] = true
					# If Rainbow was swapped with a Flame/Lightning/Nova, convert & trigger every matching color!
					if other_gem.is_special() and not other_gem.is_rainbow():
						if not triggered_specials.has(p):
							# Upgrade temporarily for chain detonation
							cg.special = other_gem.special
							pending_chain.append(p)
					elif cg.is_special() and not triggered_specials.has(p):
						pending_chain.append(p)

		var combo_name := ""
		if other_gem.special == GemTypes.SpecialType.FLAME:
			combo_name = "RAINBOW_FLAME"
		elif other_gem.special == GemTypes.SpecialType.LIGHTNING:
			combo_name = "RAINBOW_LIGHTNING"
		elif other_gem.special == GemTypes.SpecialType.NOVA:
			combo_name = "RAINBOW_NOVA"

		activations.append({
			"special": GemTypes.SpecialType.RAINBOW,
			"combo": combo_name,
			"pos": rainbow_pos,
			"other_pos": other_pos,
			"targets": targets,
			"color": target_color,
		})
	# Case 3: Nova + Flame / Lightning / Nova -> 5x5 area plus a 3-wide cross
	elif s1 == GemTypes.SpecialType.NOVA or s2 == GemTypes.SpecialType.NOVA:
		var blast := _collect_area_cells(b, 2)
		blast.append_array(_collect_cross_cells(b, 1))
		for p in blast:
			to_clear[p] = true
			if not triggered_specials.has(p) and grid[p.y][p.x] != null and grid[p.y][p.x].is_special():
				pending_chain.append(p)
		activations.append({
			"special": GemTypes.SpecialType.NOVA,
			"combo": "NOVA_COMBO",
			"pos": b,
			"other_pos": a,
			"targets": blast,
			"color": g1.color,
		})
	# Case 4: Flame + Lightning -> Nova Cross (3 full rows + 3 full columns!)
	elif (s1 == GemTypes.SpecialType.FLAME and s2 == GemTypes.SpecialType.LIGHTNING) or (s1 == GemTypes.SpecialType.LIGHTNING and s2 == GemTypes.SpecialType.FLAME):
		var blast := _collect_cross_cells(b, 1)
		for p in blast:
			to_clear[p] = true
			if not triggered_specials.has(p) and grid[p.y][p.x] != null and grid[p.y][p.x].is_special():
				pending_chain.append(p)
		activations.append({
			"special": GemTypes.SpecialType.LIGHTNING,
			"combo": "NOVA_CROSS",
			"pos": b,
			"other_pos": a,
			"targets": blast,
			"color": g1.color,
		})
	# Case 5: Lightning + Lightning -> Triple Cross Storm
	elif s1 == GemTypes.SpecialType.LIGHTNING and s2 == GemTypes.SpecialType.LIGHTNING:
		var blast := _collect_cross_cells(b, 1)
		for p in blast:
			to_clear[p] = true
			if not triggered_specials.has(p) and grid[p.y][p.x] != null and grid[p.y][p.x].is_special():
				pending_chain.append(p)
		activations.append({
			"special": GemTypes.SpecialType.LIGHTNING,
			"combo": "TRIPLE_CROSS",
			"pos": b,
			"other_pos": a,
			"targets": blast,
			"color": g1.color,
		})
	# Case 6: Flame + Flame -> Mega Blast 5x5!
	elif s1 == GemTypes.SpecialType.FLAME and s2 == GemTypes.SpecialType.FLAME:
		var blast := _collect_area_cells(b, 2)
		for p in blast:
			to_clear[p] = true
			if not triggered_specials.has(p) and grid[p.y][p.x] != null and grid[p.y][p.x].is_special():
				pending_chain.append(p)
		activations.append({
			"special": GemTypes.SpecialType.FLAME,
			"combo": "MEGA_BLAST",
			"pos": b,
			"other_pos": a,
			"targets": blast,
			"color": g1.color,
		})

	# Process chain-triggered specials caught in the blast
	_expand_special_chains(pending_chain, triggered_specials, to_clear, activations)

	return _finalize_clear_and_refill([], to_clear, [], activations, 1, level, mode)

func _resolve_match_step(groups: Array, cascade_index: int, level: int, mode: int) -> Dictionary:
	var to_clear: Dictionary = {}
	var spawns_info: Array[Dictionary] = []
	var spawn_positions: Dictionary = {} # Vector2i -> Dictionary(color, special)
	var activations: Array[Dictionary] = []
	var triggered_specials: Dictionary = {}
	var pending_chain: Array[Vector2i] = []

	for grp in groups:
		for pos in grp.cells:
			to_clear[pos] = true
			var g: GemData = grid[pos.y][pos.x]
			if g != null and g.is_special() and not triggered_specials.has(pos):
				pending_chain.append(pos)

		if grp.special_to_spawn != GemTypes.SpecialType.NONE and grp.spawn_cell.x >= 0:
			var sc: Vector2i = grp.spawn_cell
			var sp_color: int = GemTypes.GemColor.NONE if grp.special_to_spawn == GemTypes.SpecialType.RAINBOW else int(grp.color)
			spawn_positions[sc] = {
				"pos": sc,
				"color": sp_color,
				"special": grp.special_to_spawn,
			}

	# Trigger all special jewels caught inside matched cells (and chain reactions!)
	_expand_special_chains(pending_chain, triggered_specials, to_clear, activations)

	for sc in spawn_positions.keys():
		spawns_info.append(spawn_positions[sc])

	return _finalize_clear_and_refill(groups, to_clear, spawns_info, activations, cascade_index, level, mode)

func _expand_special_chains(
	pending_chain: Array[Vector2i],
	triggered_specials: Dictionary,
	to_clear: Dictionary,
	activations: Array[Dictionary]
) -> void:
	while not pending_chain.is_empty():
		var pos: Vector2i = pending_chain.pop_front()
		if triggered_specials.has(pos):
			continue
		triggered_specials[pos] = true
		var g: GemData = grid[pos.y][pos.x]
		if g == null or not g.is_special():
			continue

		var targets: Array[Vector2i] = []
		match g.special:
			GemTypes.SpecialType.FLAME:
				targets = _collect_area_cells(pos, 1) # 3x3 blast
			GemTypes.SpecialType.LIGHTNING:
				targets = _collect_cross_cells(pos, 0) # Full row + column
			GemTypes.SpecialType.NOVA:
				targets = _collect_area_cells(pos, 2) # 5x5, plus a 1-wide cross below
				for p in _collect_cross_cells(pos, 0):
					if not targets.has(p):
						targets.append(p)
			GemTypes.SpecialType.RAINBOW:
				var col := _most_common_color()
				for r in range(GRID_SIZE):
					for c in range(GRID_SIZE):
						var cg: GemData = grid[r][c]
						if cg != null and cg.color == col:
							targets.append(Vector2i(c, r))

		activations.append({
			"special": g.special,
			"combo": "",
			"pos": pos,
			"targets": targets,
			"color": g.color,
		})

		for t in targets:
			to_clear[t] = true
			var tg: GemData = grid[t.y][t.x]
			if tg != null and tg.is_special() and not triggered_specials.has(t):
				pending_chain.append(t)

func _finalize_clear_and_refill(
	groups: Array,
	to_clear: Dictionary,
	spawns_info: Array[Dictionary],
	activations: Array[Dictionary],
	cascade_index: int,
	level: int,
	mode: int
) -> Dictionary:
	var cleared_cells: Array[Dictionary] = []
	var clear_positions: Array[Vector2i] = []
	for p in to_clear.keys():
		clear_positions.append(p)
	clear_positions.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y if a.y != b.y else a.x < b.x
	)

	for pos in clear_positions:
		var g: GemData = grid[pos.y][pos.x]
		if g != null:
			cleared_cells.append({
				"pos": pos,
				"id": g.id,
				"color": g.color,
				"special": g.special,
			})
			grid[pos.y][pos.x] = null

	# Spawn newly created special jewels in place before gravity
	var spawned_specials: Array[Dictionary] = []
	for sp in spawns_info:
		var pos: Vector2i = sp["pos"]
		var ng := _alloc_gem(int(sp["color"]), int(sp["special"]))
		grid[pos.y][pos.x] = ng
		spawned_specials.append({
			"pos": pos,
			"id": ng.id,
			"color": ng.color,
			"special": ng.special,
		})

	# Apply gravity column by column and spawn new gems from above
	var falls: Array[Dictionary] = []
	var spawns: Array[Dictionary] = []

	for c in range(GRID_SIZE):
		var write_row := GRID_SIZE - 1
		for r in range(GRID_SIZE - 1, -1, -1):
			var g: GemData = grid[r][c]
			if g != null:
				if write_row != r:
					grid[write_row][c] = g
					grid[r][c] = null
					falls.append({
						"id": g.id,
						"from": Vector2i(c, r),
						"to": Vector2i(c, write_row),
						"color": g.color,
						"special": g.special,
					})
				write_row -= 1

		# Fill empty slots at top of column
		var empty_count := write_row + 1
		for idx in range(empty_count):
			var target_row := write_row - idx
			var spawn_offset := -(idx + 1)
			var col := rng.randi_range(0, num_colors - 1)
			var ng := _alloc_gem(col, GemTypes.SpecialType.NONE)
			grid[target_row][c] = ng
			spawns.append({
				"id": ng.id,
				"col": c,
				"spawn_row": spawn_offset,
				"to": Vector2i(c, target_row),
				"color": ng.color,
				"special": ng.special,
			})

	var step_score := ScoringSystem.calculate_step_score(
		groups, cleared_cells.size(), activations, cascade_index, level, mode
	)
	var bonus_time := 0.0
	if mode == GemTypes.GameMode.TIMED:
		bonus_time = ScoringSystem.calculate_timed_bonus_seconds(groups, activations, cascade_index)

	return {
		"cascade_index": cascade_index,
		"cleared_cells": cleared_cells,
		"spawned_specials": spawned_specials,
		"special_activations": activations,
		"falls": falls,
		"spawns": spawns,
		"step_score": step_score,
		"bonus_time": bonus_time,
	}

func _collect_area_cells(center: Vector2i, radius: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dr in range(-radius, radius + 1):
		for dc in range(-radius, radius + 1):
			var p := Vector2i(center.x + dc, center.y + dr)
			if in_bounds(p):
				cells.append(p)
	return cells

## Cells in the full row(s) and column(s) through center. half_width 0 is a single row and
## column; 1 widens both to three.
func _collect_cross_cells(center: Vector2i, half_width: int) -> Array[Vector2i]:
	var seen: Dictionary = {}
	var cells: Array[Vector2i] = []
	for d in range(-half_width, half_width + 1):
		var rr := center.y + d
		if rr >= 0 and rr < GRID_SIZE:
			for c in range(GRID_SIZE):
				var p := Vector2i(c, rr)
				if not seen.has(p):
					seen[p] = true
					cells.append(p)
		var cc := center.x + d
		if cc >= 0 and cc < GRID_SIZE:
			for r in range(GRID_SIZE):
				var p := Vector2i(cc, r)
				if not seen.has(p):
					seen[p] = true
					cells.append(p)
	return cells

func _most_common_color() -> int:
	var counts: Array[int] = []
	counts.resize(GemTypes.COLOR_COUNT)
	counts.fill(0)
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var g: GemData = grid[r][c]
			if g != null and g.color >= 0 and g.color < GemTypes.COLOR_COUNT:
				counts[g.color] += 1
	var best_col := 0
	var best_cnt := -1
	for i in range(GemTypes.COLOR_COUNT):
		if counts[i] > best_cnt:
			best_cnt = counts[i]
			best_col = i
	return best_col

func _accumulate_cleared_colors(target: Dictionary, cleared_cells: Array) -> void:
	for item in cleared_cells:
		var col: int = int(item["color"])
		if col >= 0:
			target[col] = int(target.get(col, 0)) + 1

## Reshuffles the board when no valid moves remain. Up to 60 shuffles of the existing gems
## are tried, keeping the first with no automatic match and at least one valid move. If all
## fail, a fresh board is generated and up to 6 special jewels are re-applied at random
## cells; that fallback does not re-check for matches.
func reshuffle_board() -> void:
	var pool: Array[GemData] = []
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			if grid[r][c] != null:
				pool.append(grid[r][c])

	# Try Fisher-Yates shuffles preserving exact gems (including specials!)
	for _attempt in range(60):
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := pool[i]
			pool[i] = pool[j]
			pool[j] = tmp

		var idx := 0
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				grid[r][c] = pool[idx]
				idx += 1

		if MatchFinder.find_matches(grid).is_empty() and has_valid_moves():
			return

	# If gem color distribution was mathematically un-shufflable (e.g. 60 of 1 color),
	# regenerate cleanly while re-placing any existing special jewels.
	var saved_specials: Array[int] = []
	for g in pool:
		if g.is_special():
			saved_specials.append(g.special)

	generate_initial_board(num_colors)
	for i in range(mini(saved_specials.size(), 6)):
		var r := rng.randi_range(0, GRID_SIZE - 1)
		var c := rng.randi_range(0, GRID_SIZE - 1)
		var st := saved_specials[i]
		grid[r][c].special = st
		if st == GemTypes.SpecialType.RAINBOW:
			grid[r][c].color = GemTypes.GemColor.NONE

func serialize_grid() -> Array:
	var rows: Array = []
	for r in range(GRID_SIZE):
		var row: Array = []
		for c in range(GRID_SIZE):
			var g: GemData = grid[r][c]
			row.append(g.to_dict() if g != null else null)
		rows.append(row)
	return rows

func deserialize_grid(rows: Array, p_num_colors: int = GemTypes.COLOR_COUNT) -> bool:
	if rows.size() != GRID_SIZE:
		return false
	num_colors = clampi(p_num_colors, 4, GemTypes.COLOR_COUNT)
	var max_id := 0
	var new_grid: Array = []
	for r in range(GRID_SIZE):
		if not (rows[r] is Array) or rows[r].size() != GRID_SIZE:
			return false
		var row: Array = []
		for c in range(GRID_SIZE):
			if not (rows[r][c] is Dictionary):
				return false
			var gd := GemData.from_dict(rows[r][c])
			max_id = maxi(max_id, gd.id)
			row.append(gd)
		new_grid.append(row)
	grid = new_grid
	_next_gem_id = max_id + 1
	return true
