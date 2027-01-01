class_name GemTypes
extends RefCounted

## Core enumerations and static metadata for Jewel Cascade.

enum GemColor {
	NONE = -1,
	RUBY = 0,
	SAPPHIRE = 1,
	EMERALD = 2,
	AMETHYST = 3,
	TOPAZ = 4,
	DIAMOND = 5,
	AQUAMARINE = 6,
}

const COLOR_COUNT := 7

enum SpecialType {
	NONE = 0,
	FLAME = 1,
	LIGHTNING = 2,
	RAINBOW = 3,
	NOVA = 4,
}

enum GameMode {
	CLASSIC = 0,
	TIMED = 1,
	ZEN = 2,
	CHALLENGE = 3,
	BLITZ = 4,
}

const COLOR_NAMES: Dictionary = {
	GemColor.RUBY: "Ruby",
	GemColor.SAPPHIRE: "Sapphire",
	GemColor.EMERALD: "Emerald",
	GemColor.AMETHYST: "Amethyst",
	GemColor.TOPAZ: "Topaz",
	GemColor.DIAMOND: "Diamond",
	GemColor.AQUAMARINE: "Aquamarine",
}

const COLOR_BADGES: Dictionary = {
	GemColor.RUBY: "R",
	GemColor.SAPPHIRE: "S",
	GemColor.EMERALD: "E",
	GemColor.AMETHYST: "A",
	GemColor.TOPAZ: "T",
	GemColor.DIAMOND: "D",
	GemColor.AQUAMARINE: "Q",
}

const COLOR_RGB: Dictionary = {
	GemColor.RUBY: Color(0.98, 0.18, 0.30, 1.0),
	GemColor.SAPPHIRE: Color(0.18, 0.56, 1.00, 1.0),
	GemColor.EMERALD: Color(0.08, 0.88, 0.48, 1.0),
	GemColor.AMETHYST: Color(0.76, 0.30, 1.00, 1.0),
	GemColor.TOPAZ: Color(1.00, 0.76, 0.12, 1.0),
	GemColor.DIAMOND: Color(0.88, 0.95, 1.00, 1.0),
	GemColor.AQUAMARINE: Color(0.12, 0.92, 0.98, 1.0),
	GemColor.NONE: Color(1.00, 0.96, 0.82, 1.0),
}

const TEXTURE_PATHS: Dictionary = {
	GemColor.RUBY: "res://assets/images/gems/gem_ruby.png",
	GemColor.SAPPHIRE: "res://assets/images/gems/gem_sapphire.png",
	GemColor.EMERALD: "res://assets/images/gems/gem_emerald.png",
	GemColor.AMETHYST: "res://assets/images/gems/gem_amethyst.png",
	GemColor.TOPAZ: "res://assets/images/gems/gem_topaz.png",
	GemColor.DIAMOND: "res://assets/images/gems/gem_diamond.png",
	GemColor.AQUAMARINE: "res://assets/images/gems/gem_aquamarine.png",
}

const SPECIAL_NAMES: Dictionary = {
	SpecialType.NONE: "Normal",
	SpecialType.FLAME: "Flame Jewel",
	SpecialType.LIGHTNING: "Lightning Jewel",
	SpecialType.RAINBOW: "Rainbow Prism",
	SpecialType.NOVA: "Nova Star",
}

const MODE_NAMES: Dictionary = {
	GameMode.CLASSIC: "Classic",
	GameMode.TIMED: "Timed",
	GameMode.ZEN: "Zen",
	GameMode.CHALLENGE: "Challenge",
	GameMode.BLITZ: "Blitz",
}

const MODE_SUBTITLES: Dictionary = {
	GameMode.CLASSIC: "Timeless match-3 progression with endless mastery",
	GameMode.TIMED: "Beat the clock — earn bonus seconds with combos",
	GameMode.ZEN: "Relaxing, endless play with zero pressure",
	GameMode.CHALLENGE: "35 handcrafted puzzle quests with unique goals",
	GameMode.BLITZ: "High-octane 60-second scoring rush",
}

static func get_color_name(color: int) -> String:
	return COLOR_NAMES.get(color, "Gem")

static func get_color_rgb(color: int) -> Color:
	return COLOR_RGB.get(color, Color.WHITE)

static func get_mode_name(mode: int) -> String:
	return MODE_NAMES.get(mode, "Classic")
