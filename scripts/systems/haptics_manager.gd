extends Node

## Android haptic feedback controller honoring user accessibility settings.

func _is_enabled() -> bool:
	if SaveManager == null:
		return true
	return bool(SaveManager.get_setting("haptics_enabled", true))

func tap() -> void:
	if _is_enabled():
		Input.vibrate_handheld(12, 0.35)

func swap() -> void:
	if _is_enabled():
		Input.vibrate_handheld(16, 0.45)

func invalid() -> void:
	if _is_enabled():
		Input.vibrate_handheld(28, 0.5)

func match_pulse(cascade_index: int = 1) -> void:
	if _is_enabled():
		var ms := clampi(18 + (cascade_index - 1) * 8, 18, 50)
		var amp := clampf(0.45 + float(cascade_index - 1) * 0.1, 0.45, 0.85)
		Input.vibrate_handheld(ms, amp)

func special_blast(heavy: bool = false) -> void:
	if _is_enabled():
		Input.vibrate_handheld(70 if heavy else 45, 0.95 if heavy else 0.75)

func fanfare() -> void:
	if _is_enabled():
		Input.vibrate_handheld(55, 0.8)
