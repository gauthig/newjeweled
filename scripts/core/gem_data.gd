class_name GemData
extends RefCounted

## Pure data representation of a single jewel tile on the board.
## Completely decoupled from visuals and Godot scene nodes.

var id: int = 0
var color: int = GemTypes.GemColor.NONE
var special: int = GemTypes.SpecialType.NONE

func _init(p_id: int = 0, p_color: int = GemTypes.GemColor.RUBY, p_special: int = GemTypes.SpecialType.NONE) -> void:
	id = p_id
	color = p_color
	special = p_special

func duplicate_gem() -> GemData:
	return GemData.new(id, color, special)

func is_special() -> bool:
	return special != GemTypes.SpecialType.NONE

func is_rainbow() -> bool:
	return special == GemTypes.SpecialType.RAINBOW

## Save-file form. Keys are short because all 64 cells are written after every move.
func to_dict() -> Dictionary:
	return {
		"id": id,
		"c": color,
		"s": special,
	}

static func from_dict(d: Dictionary) -> GemData:
	return GemData.new(
		int(d.get("id", 0)),
		int(d.get("c", GemTypes.GemColor.RUBY)),
		int(d.get("s", GemTypes.SpecialType.NONE))
	)
