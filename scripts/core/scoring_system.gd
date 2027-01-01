class_name ScoringSystem
extends RefCounted

## Pure scoring, combo multiplier, level progression, and bonus-time calculations.

static func get_cascade_multiplier(cascade_index: int) -> float:
	if cascade_index <= 1:
		return 1.0
	if cascade_index == 2:
		return 1.5
	if cascade_index == 3:
		return 2.0
	if cascade_index == 4:
		return 2.5
	if cascade_index == 5:
		return 3.0
	return 3.0 + float(cascade_index - 5) * 1.0

static func calculate_match_group_points(cell_count: int, special_created: int) -> int:
	var base := 100
	if cell_count == 3:
		base = 100
	elif cell_count == 4:
		base = 250
	elif cell_count == 5:
		base = 500
	else:
		base = 500 + (cell_count - 5) * 200

	match special_created:
		GemTypes.SpecialType.FLAME:
			base += 150
		GemTypes.SpecialType.LIGHTNING:
			base += 250
		GemTypes.SpecialType.RAINBOW:
			base += 400
		GemTypes.SpecialType.NOVA:
			base += 600
	return base

static func calculate_special_detonation_bonus(special_type: int, combo_name: String = "") -> int:
	if combo_name != "":
		match combo_name:
			"BOARD_WIPE":
				return 3000
			"RAINBOW_NOVA":
				return 2200
			"RAINBOW_LIGHTNING", "RAINBOW_FLAME":
				return 1600
			"NOVA_COMBO":
				return 1800
			"NOVA_CROSS":
				return 1200
			"TRIPLE_CROSS":
				return 1100
			"MEGA_BLAST":
				return 900
			_:
				return 800

	match special_type:
		GemTypes.SpecialType.FLAME:
			return 200
		GemTypes.SpecialType.LIGHTNING:
			return 350
		GemTypes.SpecialType.RAINBOW:
			return 500
		GemTypes.SpecialType.NOVA:
			return 800
		_:
			return 0

static func calculate_step_score(
	match_groups: Array,
	cleared_count: int,
	special_activations: Array,
	cascade_index: int,
	level: int = 1,
	mode: int = GemTypes.GameMode.CLASSIC
) -> int:
	var raw := 0
	for grp in match_groups:
		raw += calculate_match_group_points(grp.cells.size(), grp.special_to_spawn)

	for act in special_activations:
		raw += calculate_special_detonation_bonus(
			int(act.get("special", GemTypes.SpecialType.NONE)),
			String(act.get("combo", ""))
		)

	# Extra cleared jewels from blasts still reward points
	raw += cleared_count * 35

	var mult := get_cascade_multiplier(cascade_index)
	var level_scale := 1.0 + float(maxi(level - 1, 0)) * 0.12
	var mode_scale := 1.25 if mode == GemTypes.GameMode.BLITZ else 1.0
	return int(round(float(raw) * mult * level_scale * mode_scale))

## Score required to complete a given level in Classic or Timed mode.
static func get_level_target_score(level: int, mode: int = GemTypes.GameMode.CLASSIC) -> int:
	var l := maxi(level, 1)
	if mode == GemTypes.GameMode.TIMED:
		return 2200 + (l - 1) * 1600 + (l - 1) * (l - 1) * 280
	return 2500 + (l - 1) * 2000 + (l - 1) * (l - 1) * 350

## Bonus time awarded in Timed mode for combos and specials.
static func calculate_timed_bonus_seconds(
	match_groups: Array,
	special_activations: Array,
	cascade_index: int
) -> float:
	var bonus := 0.0
	for grp in match_groups:
		if grp.cells.size() == 4:
			bonus += 1.5
		elif grp.cells.size() >= 5:
			bonus += 3.0
		elif grp.cells.size() == 3:
			bonus += 0.4
	if cascade_index >= 2:
		bonus += 1.0 + float(mini(cascade_index - 2, 4)) * 0.5
	for act in special_activations:
		var combo := String(act.get("combo", ""))
		bonus += 3.5 if combo != "" else 1.5
	return minf(bonus, 12.0)

## Initial timer for Timed & Blitz modes.
static func get_initial_timer(mode: int, level: int = 1) -> float:
	if mode == GemTypes.GameMode.BLITZ:
		return 60.0
	if mode == GemTypes.GameMode.TIMED:
		return maxf(45.0, 90.0 - float(maxi(level - 1, 0)) * 3.0)
	return 0.0

## Number of active jewel colors by mode & level (smooth difficulty ramp!).
static func get_active_color_count(mode: int, level: int) -> int:
	match mode:
		GemTypes.GameMode.ZEN:
			return 6
		GemTypes.GameMode.BLITZ:
			return 6 # Snappier cascades in 60s Blitz!
		GemTypes.GameMode.CLASSIC, GemTypes.GameMode.TIMED:
			if level <= 2:
				return 6
			return 7
		GemTypes.GameMode.CHALLENGE:
			return 6 if level <= 10 else 7
	return 7
