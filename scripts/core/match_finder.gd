class_name MatchFinder
extends RefCounted

## Pure match detection and valid-move discovery algorithms for an NxN match-3 board.
## Supports 3-in-a-row, 4-in-a-row, 5-in-a-row, 6+, L-shapes, T-shapes,
## simultaneous matches, and direct Special+Special / Rainbow swaps.

## One connected cluster of matched cells and the special jewel (if any) it forges.
class MatchGroup extends RefCounted:
	var color: int = GemTypes.GemColor.NONE
	var cells: Array[Vector2i] = []
	var max_h_len: int = 0
	var max_v_len: int = 0
	var has_horizontal: bool = false
	var has_vertical: bool = false
	var intersection_cells: Array[Vector2i] = []
	var special_to_spawn: int = GemTypes.SpecialType.NONE
	var spawn_cell: Vector2i = Vector2i(-1, -1)

## Finds all connected same-color match groups: cells in 3+ horizontal or vertical runs,
## merged when orthogonally adjacent. preferred_cells (the swapped pair) choose where a
## new special jewel appears.
static func find_matches(grid: Array, preferred_cells: Array[Vector2i] = []) -> Array[MatchGroup]:
	var size: int = grid.size()
	if size == 0:
		return []

	var h_cells: Dictionary = {} # Vector2i -> max horizontal run length at that cell
	var v_cells: Dictionary = {} # Vector2i -> max vertical run length at that cell

	# 1. Scan horizontal runs
	for r in range(size):
		var c := 0
		while c < size:
			var g: GemData = grid[r][c]
			if g == null or g.color < 0 or g.is_rainbow():
				c += 1
				continue
			var run_end := c + 1
			while run_end < size:
				var g2: GemData = grid[r][run_end]
				if g2 != null and not g2.is_rainbow() and g2.color == g.color:
					run_end += 1
				else:
					break
			var run_len := run_end - c
			if run_len >= 3:
				for x in range(c, run_end):
					var pos := Vector2i(x, r)
					h_cells[pos] = maxi(int(h_cells.get(pos, 0)), run_len)
			c = run_end

	# 2. Scan vertical runs
	for c in range(size):
		var r := 0
		while r < size:
			var g: GemData = grid[r][c]
			if g == null or g.color < 0 or g.is_rainbow():
				r += 1
				continue
			var run_end := r + 1
			while run_end < size:
				var g2: GemData = grid[run_end][c]
				if g2 != null and not g2.is_rainbow() and g2.color == g.color:
					run_end += 1
				else:
					break
			var run_len := run_end - r
			if run_len >= 3:
				for y in range(r, run_end):
					var pos := Vector2i(c, y)
					v_cells[pos] = maxi(int(v_cells.get(pos, 0)), run_len)
			r = run_end

	# 3. Combine all matched cells into same-color connected components (BFS)
	var all_matched: Dictionary = {}
	for pos in h_cells.keys():
		all_matched[pos] = true
	for pos in v_cells.keys():
		all_matched[pos] = true

	var visited: Dictionary = {}
	var groups: Array[MatchGroup] = []
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

	for start_pos in all_matched.keys():
		if visited.has(start_pos):
			continue
		var start_gem: GemData = grid[start_pos.y][start_pos.x]
		if start_gem == null:
			continue

		var grp := MatchGroup.new()
		grp.color = start_gem.color
		var queue: Array[Vector2i] = [start_pos]
		visited[start_pos] = true

		while not queue.is_empty():
			var cur: Vector2i = queue.pop_front()
			grp.cells.append(cur)

			var hl: int = int(h_cells.get(cur, 0))
			var vl: int = int(v_cells.get(cur, 0))
			if hl > 0:
				grp.has_horizontal = true
				grp.max_h_len = maxi(grp.max_h_len, hl)
			if vl > 0:
				grp.has_vertical = true
				grp.max_v_len = maxi(grp.max_v_len, vl)
			if hl > 0 and vl > 0:
				grp.intersection_cells.append(cur)

			for d in dirs:
				var nxt: Vector2i = cur + d
				if not all_matched.has(nxt) or visited.has(nxt):
					continue
				var ng: GemData = grid[nxt.y][nxt.x]
				if ng != null and ng.color == grp.color:
					visited[nxt] = true
					queue.append(nxt)

		# Sort cells deterministically (row-major) for reproducible behavior
		grp.cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.y < b.y if a.y != b.y else a.x < b.x
		)

		# Classify special jewel creation
		grp.special_to_spawn = _classify_special(grp)
		if grp.special_to_spawn != GemTypes.SpecialType.NONE:
			grp.spawn_cell = _choose_spawn_cell(grp, preferred_cells)

		groups.append(grp)

	# Sort groups deterministically by first cell
	groups.sort_custom(func(a: MatchGroup, b: MatchGroup) -> bool:
		var fa := a.cells[0]
		var fb := b.cells[0]
		return fa.y < fb.y if fa.y != fb.y else fa.x < fb.x
	)
	return groups

static func _classify_special(grp: MatchGroup) -> int:
	# 6+ gems in one connected cluster (e.g. mega T/L or 6-in-a-row) -> NOVA JEWEL
	if grp.cells.size() >= 6:
		return GemTypes.SpecialType.NOVA
	# 5 in a straight line -> RAINBOW PRISM JEWEL
	if grp.max_h_len >= 5 or grp.max_v_len >= 5:
		return GemTypes.SpecialType.RAINBOW
	# L-shape or T-shape (both horizontal and vertical 3+ intersecting) -> LIGHTNING JEWEL
	if grp.has_horizontal and grp.has_vertical:
		return GemTypes.SpecialType.LIGHTNING
	# 4 in a straight line -> FLAME JEWEL
	if grp.max_h_len == 4 or grp.max_v_len == 4:
		return GemTypes.SpecialType.FLAME
	return GemTypes.SpecialType.NONE

static func _choose_spawn_cell(grp: MatchGroup, preferred_cells: Array[Vector2i]) -> Vector2i:
	# Prefer the cell the player actively moved into this match
	for p in preferred_cells:
		if grp.cells.has(p):
			return p
	# Prefer L/T intersection cell
	if not grp.intersection_cells.is_empty():
		return grp.intersection_cells[0]
	# Otherwise pick the middle cell of the sorted group
	return grp.cells[grp.cells.size() / 2]

## Returns true if swapping a and b is a legal move (special combo or creates a match).
static func is_valid_swap(grid: Array, a: Vector2i, b: Vector2i) -> bool:
	var size: int = grid.size()
	if not _in_bounds(a, size) or not _in_bounds(b, size):
		return false
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return false
	var ga: GemData = grid[a.y][a.x]
	var gb: GemData = grid[b.y][b.x]
	if ga == null or gb == null:
		return false
	# Rainbow can swap with ANY adjacent gem!
	if ga.is_rainbow() or gb.is_rainbow():
		return true
	# Any two Special jewels can combine directly!
	if ga.is_special() and gb.is_special():
		return true
	# Identical normal colors cannot create a new match if neither is special
	if ga.color == gb.color:
		return false

	# Temporarily swap and test for matches around a and b
	grid[a.y][a.x] = gb
	grid[b.y][b.x] = ga
	var ok := _has_match_at(grid, a) or _has_match_at(grid, b)
	# Revert
	grid[a.y][a.x] = ga
	grid[b.y][b.x] = gb
	return ok

## Fast local match check around a single coordinate.
static func _has_match_at(grid: Array, pos: Vector2i) -> bool:
	var size: int = grid.size()
	var g: GemData = grid[pos.y][pos.x]
	if g == null or g.color < 0 or g.is_rainbow():
		return false
	var col := g.color

	# Horizontal count
	var h := 1
	var x := pos.x - 1
	while x >= 0 and grid[pos.y][x] != null and not grid[pos.y][x].is_rainbow() and grid[pos.y][x].color == col:
		h += 1
		x -= 1
	x = pos.x + 1
	while x < size and grid[pos.y][x] != null and not grid[pos.y][x].is_rainbow() and grid[pos.y][x].color == col:
		h += 1
		x += 1
	if h >= 3:
		return true

	# Vertical count
	var v := 1
	var y := pos.y - 1
	while y >= 0 and grid[y][pos.x] != null and not grid[y][pos.x].is_rainbow() and grid[y][pos.x].color == col:
		v += 1
		y -= 1
	y = pos.y + 1
	while y < size and grid[y][pos.x] != null and not grid[y][pos.x].is_rainbow() and grid[y][pos.x].color == col:
		v += 1
		y += 1
	return v >= 3

## Finds all valid swaps on the board. Each entry: { "a": Vector2i, "b": Vector2i, "priority": int }
static func find_all_valid_moves(grid: Array) -> Array[Dictionary]:
	var size: int = grid.size()
	var moves: Array[Dictionary] = []
	for r in range(size):
		for c in range(size):
			var a := Vector2i(c, r)
			# Only check right and down to avoid duplicate pairs
			if c + 1 < size:
				var b := Vector2i(c + 1, r)
				if is_valid_swap(grid, a, b):
					moves.append({"a": a, "b": b, "priority": _score_move_priority(grid, a, b)})
			if r + 1 < size:
				var b := Vector2i(c, r + 1)
				if is_valid_swap(grid, a, b):
					moves.append({"a": a, "b": b, "priority": _score_move_priority(grid, a, b)})
	return moves

static func _score_move_priority(grid: Array, a: Vector2i, b: Vector2i) -> int:
	var ga: GemData = grid[a.y][a.x]
	var gb: GemData = grid[b.y][b.x]
	if ga.is_special() and gb.is_special():
		return 100
	if ga.is_rainbow() or gb.is_rainbow():
		return 90
	grid[a.y][a.x] = gb
	grid[b.y][b.x] = ga
	var groups := find_matches(grid, [a, b])
	grid[a.y][a.x] = ga
	grid[b.y][b.x] = gb
	var best := 0
	for grp in groups:
		best += grp.cells.size() * 10
		if grp.special_to_spawn != GemTypes.SpecialType.NONE:
			best += 40
	return best

static func _in_bounds(p: Vector2i, size: int) -> bool:
	return p.x >= 0 and p.x < size and p.y >= 0 and p.y < size
