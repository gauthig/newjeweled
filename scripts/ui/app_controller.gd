extends Control

## Root Application Controller for Jewel Cascade.
## Manages screen navigation, smooth fade transitions, Galaxy Z Fold8 fold/unfold
## dynamic viewport resizing, Android back button, and OS pause/background auto-saving.

enum ScreenState {
	MENU,
	MODES,
	GAME,
	OVERLAY,
}

var _state: int = ScreenState.MENU
var _return_to_game_after_overlay: bool = false

var _main_menu: MainMenuScreen
var _mode_select: ModeSelectScreen
var _game_screen: GameScreen
var _overlays: OverlaysScreen
var _fade_rect: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().set_auto_accept_quit(false)

	_main_menu = MainMenuScreen.new()
	_main_menu.play_pressed.connect(func(): _start_game(GemTypes.GameMode.CLASSIC, 1))
	_main_menu.continue_pressed.connect(_resume_game)
	_main_menu.modes_pressed.connect(func(): _show_screen(ScreenState.MODES))
	_main_menu.high_scores_pressed.connect(func(): _open_overlay("scores", false))
	_main_menu.statistics_pressed.connect(func(): _open_overlay("stats", false))
	_main_menu.settings_pressed.connect(func(): _open_overlay("settings", false))
	_main_menu.help_pressed.connect(func(): _open_overlay("help", false))
	add_child(_main_menu)

	_mode_select = ModeSelectScreen.new()
	_mode_select.mode_chosen.connect(_start_game)
	_mode_select.back_pressed.connect(func(): _show_screen(ScreenState.MENU))
	add_child(_mode_select)

	_game_screen = GameScreen.new()
	_game_screen.exit_to_menu.connect(func(): _show_screen(ScreenState.MENU))
	_game_screen.open_settings_requested.connect(func(): _open_overlay("settings", true))
	add_child(_game_screen)

	_overlays = OverlaysScreen.new()
	_overlays.closed.connect(_on_overlay_closed)
	add_child(_overlays)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.03, 0.08, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.z_index = 200
	add_child(_fade_rect)

	# Listen for live Fold8 fold/unfold, rotation, or multi-window resize!
	get_viewport().size_changed.connect(_on_viewport_resized)

	_show_screen(ScreenState.MENU, false)
	if AudioManager != null:
		AudioManager.play_music("classic")

	call_deferred("_on_viewport_resized")

func _on_viewport_resized() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	_main_menu.apply_layout(vp)
	_mode_select.apply_layout(vp)
	_game_screen.apply_layout(vp)
	_overlays.apply_layout(vp)

	# Auto-save game progress on every fold/unfold configuration change!
	if _state == ScreenState.GAME:
		_game_screen.save_current_session()

func _show_screen(target: int, animate: bool = true) -> void:
	var reduced := SaveManager != null and bool(SaveManager.get_setting("reduced_motion", false))
	if animate and not reduced:
		var tw := create_tween()
		tw.tween_property(_fade_rect, "color:a", 1.0, 0.12)
		await tw.finished

	_state = target
	_main_menu.visible = (target == ScreenState.MENU)
	_mode_select.visible = (target == ScreenState.MODES)
	_game_screen.visible = (target == ScreenState.GAME)
	_overlays.visible = (target == ScreenState.OVERLAY)

	if target == ScreenState.MENU:
		_main_menu.refresh_state()
		if AudioManager != null:
			AudioManager.play_music("classic")
	elif target == ScreenState.MODES:
		_mode_select.refresh_state()

	_on_viewport_resized()

	if animate and not reduced:
		var tw2 := create_tween()
		tw2.tween_property(_fade_rect, "color:a", 0.0, 0.16)

func _start_game(mode: int, challenge_level: int = 1) -> void:
	await _show_screen(ScreenState.GAME)
	_game_screen.start_new_game(mode, challenge_level)
	_on_viewport_resized()

func _resume_game() -> void:
	if SaveManager == null or not SaveManager.has_active_session():
		_start_game(GemTypes.GameMode.CLASSIC, 1)
		return
	var sess := SaveManager.get_active_session()
	await _show_screen(ScreenState.GAME)
	_game_screen.resume_saved_session(sess)
	_on_viewport_resized()

func _open_overlay(page: String, from_game: bool) -> void:
	_return_to_game_after_overlay = from_game
	_overlays.open_page(page)
	_show_screen(ScreenState.OVERLAY)

func _on_overlay_closed() -> void:
	if _return_to_game_after_overlay:
		_return_to_game_after_overlay = false
		_show_screen(ScreenState.GAME)
	else:
		_show_screen(ScreenState.MENU)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _state == ScreenState.GAME and _game_screen != null:
				_game_screen.save_current_session()
				_game_screen.pause_game()
			elif SaveManager != null:
				SaveManager.save_all()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if _state == ScreenState.GAME and _game_screen != null:
				_game_screen.save_current_session()
			elif SaveManager != null:
				SaveManager.save_all()
			get_tree().quit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_android_back()

func _handle_android_back() -> void:
	match _state:
		ScreenState.OVERLAY:
			_on_overlay_closed()
		ScreenState.MODES:
			_mode_select._on_back()
		ScreenState.GAME:
			_game_screen.handle_back_button()
		ScreenState.MENU:
			if SaveManager != null:
				SaveManager.save_all()
			get_tree().quit()
