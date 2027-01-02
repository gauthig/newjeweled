extends Node

## Versioned local offline persistence manager with backup recovery. Before each write the
## current file is copied to the backup; the write itself is not atomic.
## Stores active game session, high scores, lifetime statistics, challenge progress,
## tutorial state, and user settings strictly in local app storage (user://).

const SAVE_VERSION := 1
const SAVE_PATH := "user://jewel_cascade_save.json"
const BACKUP_PATH := "user://jewel_cascade_save.bak"

var save_path: String = SAVE_PATH
var backup_path: String = BACKUP_PATH
var data: Dictionary = {}

signal settings_changed

func _ready() -> void:
	load_all()

static func create_default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"tutorial_seen": false,
		"settings": {
			"music_volume": 0.75,
			"sfx_volume": 0.85,
			"haptics_enabled": true,
			"animation_intensity": 1.0, # 0.5 Low, 1.0 High
			"reduced_motion": false,
			"colorblind_symbols": false,
		},
		"high_scores": {
			"classic": [],   # Array of {"score": int, "level": int, "date": String}
			"timed": [],
			"blitz": [],
			"zen": [],
			"challenge": [],
		},
		"challenge": {
			"unlocked_level": 1,
			"completed_levels": {}, # "1": {"stars": 3, "best_score": 4500}
		},
		"statistics": {
			"games_played": 0,
			"total_moves": 0,
			"total_gems_cleared": 0,
			"total_score_earned": 0,
			"best_cascade": 0,
			"flames_created": 0,
			"lightnings_created": 0,
			"rainbows_created": 0,
			"novas_created": 0,
			"special_combos": 0,
			"highest_classic_level": 1,
			"highest_score": 0,
		},
		"active_session": {}, # Empty when no resumable session exists
	}

func load_all(custom_path: String = "") -> bool:
	var path := custom_path if custom_path != "" else save_path
	var bak := (custom_path + ".bak") if custom_path != "" else backup_path

	var loaded := _try_parse_file(path)
	if loaded.is_empty() and FileAccess.file_exists(bak):
		push_warning("Jewel Cascade SaveManager: Primary save unreadable, recovering from backup.")
		loaded = _try_parse_file(bak)

	if loaded.is_empty():
		data = create_default_data()
		return false

	data = _migrate_and_sanitize(loaded)
	return true

func _try_parse_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(txt) != OK:
		return {}
	if not (json.data is Dictionary):
		return {}
	return json.data

func _migrate_and_sanitize(raw: Dictionary) -> Dictionary:
	var clean := create_default_data()
	clean["version"] = SAVE_VERSION
	clean["tutorial_seen"] = bool(raw.get("tutorial_seen", false))

	# Merge settings safely
	if raw.get("settings") is Dictionary:
		var rs: Dictionary = raw["settings"]
		for k in clean["settings"].keys():
			if rs.has(k):
				clean["settings"][k] = rs[k]
		clean["settings"]["music_volume"] = clampf(float(clean["settings"]["music_volume"]), 0.0, 1.0)
		clean["settings"]["sfx_volume"] = clampf(float(clean["settings"]["sfx_volume"]), 0.0, 1.0)
		clean["settings"]["animation_intensity"] = clampf(float(clean["settings"]["animation_intensity"]), 0.25, 1.0)
		clean["settings"]["haptics_enabled"] = bool(clean["settings"]["haptics_enabled"])
		clean["settings"]["reduced_motion"] = bool(clean["settings"]["reduced_motion"])
		clean["settings"]["colorblind_symbols"] = bool(clean["settings"]["colorblind_symbols"])

	# Merge high scores
	if raw.get("high_scores") is Dictionary:
		var rhs: Dictionary = raw["high_scores"]
		for mode_key in clean["high_scores"].keys():
			if rhs.get(mode_key) is Array:
				var valid_list: Array = []
				for entry in rhs[mode_key]:
					if entry is Dictionary and entry.has("score"):
						valid_list.append({
							"score": int(entry.get("score", 0)),
							"level": int(entry.get("level", 1)),
							"date": String(entry.get("date", "")),
						})
				clean["high_scores"][mode_key] = valid_list

	# Merge challenge progress
	if raw.get("challenge") is Dictionary:
		var rc: Dictionary = raw["challenge"]
		clean["challenge"]["unlocked_level"] = clampi(int(rc.get("unlocked_level", 1)), 1, ChallengeLevels.TOTAL_LEVELS)
		if rc.get("completed_levels") is Dictionary:
			clean["challenge"]["completed_levels"] = rc["completed_levels"].duplicate(true)

	# Merge statistics
	if raw.get("statistics") is Dictionary:
		var rst: Dictionary = raw["statistics"]
		for k in clean["statistics"].keys():
			if rst.has(k):
				clean["statistics"][k] = int(rst[k])

	# Merge active session
	if raw.get("active_session") is Dictionary:
		clean["active_session"] = raw["active_session"].duplicate(true)

	return clean

func save_all(custom_path: String = "") -> bool:
	var path := custom_path if custom_path != "" else save_path
	var bak := (custom_path + ".bak") if custom_path != "" else backup_path
	data["version"] = SAVE_VERSION

	# Copy the existing non-empty file to the backup first (contents are not validated)
	if FileAccess.file_exists(path):
		var old_txt := FileAccess.get_file_as_string(path)
		if not old_txt.is_empty():
			var bf := FileAccess.open(bak, FileAccess.WRITE)
			if bf != null:
				bf.store_string(old_txt)
				bf.close()

	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Jewel Cascade SaveManager: Failed to write save file at " + path)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

# --- Settings API ---

func get_setting(key: String, default_val = null):
	return data.get("settings", {}).get(key, default_val)

func set_setting(key: String, value) -> void:
	if not (data.get("settings") is Dictionary):
		data["settings"] = create_default_data()["settings"]
	data["settings"][key] = value
	save_all()
	settings_changed.emit()

# --- Active Session API ---

func has_active_session() -> bool:
	var sess = data.get("active_session", {})
	return sess is Dictionary and not sess.is_empty() and sess.has("grid")

func get_active_session() -> Dictionary:
	return data.get("active_session", {}).duplicate(true)

func save_active_session(session_dict: Dictionary) -> void:
	data["active_session"] = session_dict.duplicate(true)
	save_all()

func clear_active_session() -> void:
	data["active_session"] = {}
	save_all()

# --- High Scores API ---

static func mode_to_key(mode: int) -> String:
	match mode:
		GemTypes.GameMode.CLASSIC: return "classic"
		GemTypes.GameMode.TIMED: return "timed"
		GemTypes.GameMode.ZEN: return "zen"
		GemTypes.GameMode.CHALLENGE: return "challenge"
		GemTypes.GameMode.BLITZ: return "blitz"
	return "classic"

func record_high_score(mode: int, score: int, level: int) -> bool:
	if score <= 0:
		return false
	var key := mode_to_key(mode)
	var list: Array = data["high_scores"].get(key, [])
	var dt := Time.get_date_dict_from_system()
	var date_str := "%04d-%02d-%02d" % [dt["year"], dt["month"], dt["day"]]
	list.append({"score": score, "level": level, "date": date_str})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["score"]) > int(b["score"])
	)
	if list.size() > 10:
		list.resize(10)
	data["high_scores"][key] = list

	if score > int(data["statistics"].get("highest_score", 0)):
		data["statistics"]["highest_score"] = score
	save_all()
	return list.size() > 0 and int(list[0]["score"]) == score

func get_high_scores(mode: int) -> Array:
	return data.get("high_scores", {}).get(mode_to_key(mode), [])

func get_best_score(mode: int) -> int:
	var list := get_high_scores(mode)
	return int(list[0]["score"]) if not list.is_empty() else 0

# --- Challenge Progress API ---

func get_unlocked_challenge_level() -> int:
	return clampi(int(data.get("challenge", {}).get("unlocked_level", 1)), 1, ChallengeLevels.TOTAL_LEVELS)

func get_challenge_record(level: int) -> Dictionary:
	return data.get("challenge", {}).get("completed_levels", {}).get(str(level), {})

func record_challenge_win(level: int, score: int, moves_left: int, total_moves: int) -> int:
	var ratio := float(moves_left) / float(maxi(total_moves, 1))
	var stars := 1
	if ratio >= 0.30:
		stars = 3
	elif ratio >= 0.14:
		stars = 2

	var ch: Dictionary = data["challenge"]
	var comp: Dictionary = ch["completed_levels"]
	var k := str(level)
	var prev: Dictionary = comp.get(k, {})
	comp[k] = {
		"stars": maxi(stars, int(prev.get("stars", 0))),
		"best_score": maxi(score, int(prev.get("best_score", 0))),
	}
	if level >= int(ch.get("unlocked_level", 1)) and level < ChallengeLevels.TOTAL_LEVELS:
		ch["unlocked_level"] = level + 1

	record_high_score(GemTypes.GameMode.CHALLENGE, score, level)
	return stars

# --- Statistics API ---

func record_move_stats(swap_result: Dictionary, mode: int, current_level: int) -> void:
	var st: Dictionary = data["statistics"]
	st["total_moves"] = int(st.get("total_moves", 0)) + 1
	st["total_gems_cleared"] = int(st.get("total_gems_cleared", 0)) + int(swap_result.get("total_gems_cleared", 0))
	st["total_score_earned"] = int(st.get("total_score_earned", 0)) + int(swap_result.get("total_score", 0))
	st["best_cascade"] = maxi(int(st.get("best_cascade", 0)), int(swap_result.get("max_cascade", 0)))

	var sp_created: Dictionary = swap_result.get("specials_created", {})
	st["flames_created"] = int(st.get("flames_created", 0)) + int(sp_created.get(GemTypes.SpecialType.FLAME, 0))
	st["lightnings_created"] = int(st.get("lightnings_created", 0)) + int(sp_created.get(GemTypes.SpecialType.LIGHTNING, 0))
	st["rainbows_created"] = int(st.get("rainbows_created", 0)) + int(sp_created.get(GemTypes.SpecialType.RAINBOW, 0))
	st["novas_created"] = int(st.get("novas_created", 0)) + int(sp_created.get(GemTypes.SpecialType.NOVA, 0))

	for step in swap_result.get("steps", []):
		for act in step.get("special_activations", []):
			if String(act.get("combo", "")) != "":
				st["special_combos"] = int(st.get("special_combos", 0)) + 1

	if mode == GemTypes.GameMode.CLASSIC:
		st["highest_classic_level"] = maxi(int(st.get("highest_classic_level", 1)), current_level)

func increment_games_played() -> void:
	data["statistics"]["games_played"] = int(data["statistics"].get("games_played", 0)) + 1
	save_all()

func is_tutorial_seen() -> bool:
	return bool(data.get("tutorial_seen", false))

func mark_tutorial_seen() -> void:
	data["tutorial_seen"] = true
	save_all()
