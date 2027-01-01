class_name ChallengeLevels
extends RefCounted

## 35 handcrafted, progressively challenging and mathematically achievable
## Challenge Mode levels with diverse objectives (Target Score, Clear Jewel Colors,
## Create Special Jewels, and Combined Multi-Objectives).

const TOTAL_LEVELS := 35

## Returns level definition dictionary for 1-indexed level_number (1..35):
## {
##   "level": int,
##   "title": String,
##   "moves": int,
##   "colors": int (6 or 7),
##   "objectives": Array[Dictionary] ->
##       {"type": "score", "target": int}
##       {"type": "clear_color", "color": int, "target": int}
##       {"type": "create_special", "special": int (-1 = any), "target": int}
##       {"type": "clear_total", "target": int}
## }
static func get_level(level_number: int) -> Dictionary:
	var n := clampi(level_number, 1, TOTAL_LEVELS)
	var defs := _all_levels()
	return defs[n - 1]

static func _all_levels() -> Array[Dictionary]:
	return [
		# Tier 1: Ruby Vault (Levels 1-7) — Friendly onboarding & core mechanics (6 colors)
		{"level": 1, "title": "First Spark", "moves": 20, "colors": 6, "objectives": [
			{"type": "score", "target": 2000}
		]},
		{"level": 2, "title": "Crimson Harvest", "moves": 22, "colors": 6, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.RUBY, "target": 18}
		]},
		{"level": 3, "title": "Twin Gleam", "moves": 22, "colors": 6, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.SAPPHIRE, "target": 16},
			{"type": "clear_color", "color": GemTypes.GemColor.EMERALD, "target": 16}
		]},
		{"level": 4, "title": "Ignite the Flame", "moves": 24, "colors": 6, "objectives": [
			{"type": "create_special", "special": GemTypes.SpecialType.FLAME, "target": 2},
			{"type": "score", "target": 3000}
		]},
		{"level": 5, "title": "Golden Cascade", "moves": 22, "colors": 6, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.TOPAZ, "target": 22},
			{"type": "score", "target": 3500}
		]},
		{"level": 6, "title": "Jewel Collector", "moves": 24, "colors": 6, "objectives": [
			{"type": "clear_total", "target": 85}
		]},
		{"level": 7, "title": "Amethyst Spire", "moves": 24, "colors": 6, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.AMETHYST, "target": 24},
			{"type": "create_special", "special": -1, "target": 2}
		]},

		# Tier 2: Sapphire Sanctum (Levels 8-14) — Introducing Lightning & tighter budgets
		{"level": 8, "title": "Starlight Surge", "moves": 24, "colors": 6, "objectives": [
			{"type": "score", "target": 5200}
		]},
		{"level": 9, "title": "Diamond Frost", "moves": 24, "colors": 6, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.DIAMOND, "target": 24},
			{"type": "clear_color", "color": GemTypes.GemColor.SAPPHIRE, "target": 20}
		]},
		{"level": 10, "title": "Thunder Forge", "moves": 26, "colors": 6, "objectives": [
			{"type": "create_special", "special": -1, "target": 3},
			{"type": "score", "target": 5500}
		]},
		{"level": 11, "title": "Aquamarine Tide", "moves": 25, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.AQUAMARINE, "target": 22},
			{"type": "score", "target": 5500}
		]},
		{"level": 12, "title": "Emerald Garden", "moves": 25, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.EMERALD, "target": 26},
			{"type": "clear_color", "color": GemTypes.GemColor.TOPAZ, "target": 22}
		]},
		{"level": 13, "title": "Radiant Trio", "moves": 26, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.RUBY, "target": 18},
			{"type": "clear_color", "color": GemTypes.GemColor.SAPPHIRE, "target": 18},
			{"type": "clear_color", "color": GemTypes.GemColor.EMERALD, "target": 18}
		]},
		{"level": 14, "title": "Vault Warden", "moves": 25, "colors": 7, "objectives": [
			{"type": "score", "target": 7200},
			{"type": "clear_total", "target": 110}
		]},

		# Tier 3: Emerald Observatory (Levels 15-21) — Mid-game mastery
		{"level": 15, "title": "Flame Dancer", "moves": 26, "colors": 7, "objectives": [
			{"type": "create_special", "special": GemTypes.SpecialType.FLAME, "target": 3},
			{"type": "score", "target": 7500}
		]},
		{"level": 16, "title": "Violet Echo", "moves": 25, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.AMETHYST, "target": 28},
			{"type": "clear_color", "color": GemTypes.GemColor.DIAMOND, "target": 24}
		]},
		{"level": 17, "title": "Cascade Weaver", "moves": 24, "colors": 7, "objectives": [
			{"type": "score", "target": 8500}
		]},
		{"level": 18, "title": "Storm Caller", "moves": 27, "colors": 7, "objectives": [
			{"type": "create_special", "special": -1, "target": 4},
			{"type": "clear_total", "target": 120}
		]},
		{"level": 19, "title": "Oceanic Crown", "moves": 26, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.AQUAMARINE, "target": 28},
			{"type": "clear_color", "color": GemTypes.GemColor.SAPPHIRE, "target": 26}
		]},
		{"level": 20, "title": "Solar Treasury", "moves": 26, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.TOPAZ, "target": 30},
			{"type": "score", "target": 9500}
		]},
		{"level": 21, "title": "Crystal Symphony", "moves": 27, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.RUBY, "target": 24},
			{"type": "clear_color", "color": GemTypes.GemColor.AMETHYST, "target": 24},
			{"type": "create_special", "special": -1, "target": 3}
		]},

		# Tier 4: Amethyst Citadel (Levels 22-28) — High strategy & combo focus
		{"level": 22, "title": "Prism Gate", "moves": 26, "colors": 7, "objectives": [
			{"type": "score", "target": 11000}
		]},
		{"level": 23, "title": "Glacier Gleam", "moves": 27, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.DIAMOND, "target": 32},
			{"type": "clear_color", "color": GemTypes.GemColor.AQUAMARINE, "target": 28}
		]},
		{"level": 24, "title": "Blazing Arc", "moves": 28, "colors": 7, "objectives": [
			{"type": "create_special", "special": GemTypes.SpecialType.FLAME, "target": 4},
			{"type": "score", "target": 11500}
		]},
		{"level": 25, "title": "Royal Cascade", "moves": 28, "colors": 7, "objectives": [
			{"type": "clear_total", "target": 150},
			{"type": "score", "target": 12000}
		]},
		{"level": 26, "title": "Crimson Monarch", "moves": 27, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.RUBY, "target": 35},
			{"type": "create_special", "special": -1, "target": 4}
		]},
		{"level": 27, "title": "Verdant Zenith", "moves": 28, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.EMERALD, "target": 34},
			{"type": "clear_color", "color": GemTypes.GemColor.TOPAZ, "target": 30}
		]},
		{"level": 28, "title": "Starfall Chamber", "moves": 28, "colors": 7, "objectives": [
			{"type": "score", "target": 13500},
			{"type": "create_special", "special": -1, "target": 4}
		]},

		# Tier 5: Celestial Crown (Levels 29-35) — Grandmaster challenges
		{"level": 29, "title": "Prismatic Surge", "moves": 29, "colors": 7, "objectives": [
			{"type": "clear_total", "target": 170},
			{"type": "create_special", "special": -1, "target": 5}
		]},
		{"level": 30, "title": "Sapphire Sovereign", "moves": 29, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.SAPPHIRE, "target": 36},
			{"type": "clear_color", "color": GemTypes.GemColor.DIAMOND, "target": 32},
			{"type": "score", "target": 14000}
		]},
		{"level": 31, "title": "Nebula Forge", "moves": 28, "colors": 7, "objectives": [
			{"type": "score", "target": 15500}
		]},
		{"level": 32, "title": "Astral Quartet", "moves": 30, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.RUBY, "target": 26},
			{"type": "clear_color", "color": GemTypes.GemColor.EMERALD, "target": 26},
			{"type": "clear_color", "color": GemTypes.GemColor.AMETHYST, "target": 26}
		]},
		{"level": 33, "title": "Supernova Trial", "moves": 30, "colors": 7, "objectives": [
			{"type": "create_special", "special": -1, "target": 6},
			{"type": "score", "target": 16500}
		]},
		{"level": 34, "title": "Diamond Horizon", "moves": 30, "colors": 7, "objectives": [
			{"type": "clear_color", "color": GemTypes.GemColor.DIAMOND, "target": 38},
			{"type": "clear_color", "color": GemTypes.GemColor.TOPAZ, "target": 34},
			{"type": "score", "target": 17500}
		]},
		{"level": 35, "title": "Grand Crown of Cascade", "moves": 32, "colors": 7, "objectives": [
			{"type": "score", "target": 20000},
			{"type": "clear_total", "target": 200},
			{"type": "create_special", "special": -1, "target": 6}
		]},
	]

## Evaluates current progress dictionary against level objectives.
## progress: { "score": int, "cleared_by_color": Dictionary, "specials_created": Dictionary, "total_cleared": int }
static func evaluate_objectives(level_def: Dictionary, progress: Dictionary) -> Dictionary:
	var items: Array[Dictionary] = []
	var all_complete := true
	for obj in level_def["objectives"]:
		var t: String = obj["type"]
		var target: int = int(obj["target"])
		var current := 0
		var label := ""
		match t:
			"score":
				current = int(progress.get("score", 0))
				label = "Score %d" % target
			"clear_color":
				var col: int = int(obj["color"])
				var by_col: Dictionary = progress.get("cleared_by_color", {})
				current = int(by_col.get(col, by_col.get(str(col), 0)))
				label = "%s" % GemTypes.get_color_name(col)
			"create_special":
				var sp: int = int(obj["special"])
				var sp_map: Dictionary = progress.get("specials_created", {})
				if sp < 0:
					for k in sp_map.keys():
						current += int(sp_map[k])
					label = "Specials"
				else:
					current = int(sp_map.get(sp, sp_map.get(str(sp), 0)))
					label = GemTypes.SPECIAL_NAMES.get(sp, "Special")
			"clear_total":
				current = int(progress.get("total_cleared", 0))
				label = "Jewels"
		var done := current >= target
		if not done:
			all_complete = false
		items.append({
			"type": t,
			"label": label,
			"current": mini(current, target),
			"target": target,
			"done": done,
			"color": int(obj.get("color", -1)),
		})
	return {
		"completed": all_complete,
		"items": items,
	}
