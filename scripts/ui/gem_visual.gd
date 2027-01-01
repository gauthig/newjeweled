class_name GemVisual
extends Node2D

## Visual representation of a single gemstone on the 8x8 board.
## Supports high-res faceted textures, animated Flame/Lightning/Rainbow/Nova auras,
## colorblind symbol badges, diamond ambient glints, selection glow, and squash-stretch bounce.

var gem_id: int = 0
var gem_color: int = GemTypes.GemColor.RUBY
var gem_special: int = GemTypes.SpecialType.NONE
var grid_pos: Vector2i = Vector2i.ZERO
var cell_size: float = 140.0

var _sprite: Sprite2D
var _aura_back: Sprite2D
var _aura_front: Sprite2D
var _glint: Sprite2D
var _badge_bg: Panel
var _badge_lbl: Label

var _anim_time: float = 0.0
var _glint_timer: float = 0.0
var _is_selected: bool = false
var _is_hinted: bool = false
var _base_scale: float = 1.0

static var _tex_cache: Dictionary = {}

static func get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func _ready() -> void:
	_anim_time = randf() * 10.0
	_glint_timer = randf_range(1.5, 6.5)

	_aura_back = Sprite2D.new()
	_aura_back.visible = false
	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_aura_back.material = mat_add
	add_child(_aura_back)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)

	_aura_front = Sprite2D.new()
	_aura_front.visible = false
	_aura_front.material = mat_add
	add_child(_aura_front)

	_glint = Sprite2D.new()
	_glint.texture = get_tex("res://assets/images/fx/fx_sparkle.png")
	_glint.material = mat_add
	_glint.modulate = Color(1, 1, 1, 0)
	add_child(_glint)

	# Colorblind accessibility badge (crisp high-contrast pill in bottom-right of gem)
	_badge_bg = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.12, 0.88)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	_badge_bg.add_theme_stylebox_override("panel", sb)
	_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_bg.visible = false
	add_child(_badge_bg)

	_badge_lbl = Label.new()
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeBuilder.style_label(_badge_lbl, 24, Color.WHITE, 2)
	_badge_bg.add_child(_badge_lbl)

	_refresh_visuals()

func setup(p_id: int, p_color: int, p_special: int, p_grid_pos: Vector2i, p_cell_size: float) -> void:
	gem_id = p_id
	gem_color = p_color
	gem_special = p_special
	grid_pos = p_grid_pos
	cell_size = p_cell_size
	if is_inside_tree():
		_refresh_visuals()

func update_cell_size(p_cell_size: float) -> void:
	cell_size = p_cell_size
	if is_inside_tree():
		_refresh_visuals()

func refresh_accessibility() -> void:
	if not is_inside_tree():
		return
	var show_cb := bool(SaveManager.get_setting("colorblind_symbols", false)) if SaveManager != null else false
	var show := show_cb and gem_special != GemTypes.SpecialType.RAINBOW and gem_color >= 0
	_badge_bg.visible = show
	if show:
		_badge_lbl.text = GemTypes.COLOR_BADGES.get(gem_color, "?")

func _refresh_visuals() -> void:
	var tex_path: String
	if gem_special == GemTypes.SpecialType.RAINBOW:
		tex_path = "res://assets/images/gems/gem_rainbow.png"
	elif gem_special == GemTypes.SpecialType.NOVA:
		tex_path = "res://assets/images/gems/gem_nova.png"
	else:
		tex_path = GemTypes.TEXTURE_PATHS.get(gem_color, "res://assets/images/gems/gem_ruby.png")

	var tex := get_tex(tex_path)
	_sprite.texture = tex
	if tex != null:
		_base_scale = (cell_size * 0.87) / float(tex.get_width())
		_sprite.scale = Vector2.ONE * _base_scale
		_sprite.modulate = Color.WHITE
		if gem_special == GemTypes.SpecialType.NOVA and gem_color >= 0:
			# Subtle color tint on Nova star crystal so its matched color is also clear
			_sprite.modulate = Color.WHITE.lerp(GemTypes.get_color_rgb(gem_color), 0.32)

	# Configure special overlays
	_aura_back.visible = false
	_aura_front.visible = false
	match gem_special:
		GemTypes.SpecialType.FLAME:
			_aura_back.visible = true
			_aura_back.texture = get_tex("res://assets/images/fx/fx_glow.png")
			_aura_back.modulate = Color(1.0, 0.45, 0.12, 0.85)
			_aura_back.scale = Vector2.ONE * ((cell_size * 1.18) / 256.0)

			_aura_front.visible = true
			_aura_front.texture = get_tex("res://assets/images/fx/fx_flame_overlay.png")
			_aura_front.modulate = Color(1.0, 0.88, 0.55, 0.92)
			_aura_front.scale = Vector2.ONE * ((cell_size * 1.05) / 256.0)
		GemTypes.SpecialType.LIGHTNING:
			_aura_back.visible = true
			_aura_back.texture = get_tex("res://assets/images/fx/fx_glow.png")
			_aura_back.modulate = Color(0.28, 0.86, 1.0, 0.85)
			_aura_back.scale = Vector2.ONE * ((cell_size * 1.16) / 256.0)

			_aura_front.visible = true
			_aura_front.texture = get_tex("res://assets/images/fx/fx_lightning_overlay.png")
			_aura_front.modulate = Color(0.75, 0.96, 1.0, 0.95)
			_aura_front.scale = Vector2.ONE * ((cell_size * 1.04) / 256.0)
		GemTypes.SpecialType.RAINBOW:
			_aura_back.visible = true
			_aura_back.texture = get_tex("res://assets/images/fx/fx_glow.png")
			_aura_back.modulate = Color(1.0, 0.95, 1.0, 0.85)
			_aura_back.scale = Vector2.ONE * ((cell_size * 1.24) / 256.0)
		GemTypes.SpecialType.NOVA:
			_aura_back.visible = true
			_aura_back.texture = get_tex("res://assets/images/fx/fx_glow.png")
			_aura_back.modulate = Color(1.0, 0.80, 0.35, 0.92)
			_aura_back.scale = Vector2.ONE * ((cell_size * 1.30) / 256.0)

			_aura_front.visible = true
			_aura_front.texture = get_tex("res://assets/images/fx/fx_ring.png")
			_aura_front.modulate = Color(0.70, 0.94, 1.0, 0.72)
			_aura_front.scale = Vector2.ONE * ((cell_size * 1.05) / 256.0)

	# Position glint near top-left crown highlight
	_glint.position = Vector2(-cell_size * 0.16, -cell_size * 0.18)
	_glint.scale = Vector2.ONE * (cell_size * 0.38 / 256.0)

	# Position colorblind badge
	var bsz := clampf(cell_size * 0.30, 32.0, 46.0)
	_badge_bg.size = Vector2(bsz, bsz)
	_badge_bg.position = Vector2(cell_size * 0.14, cell_size * 0.14)
	_badge_lbl.size = Vector2(bsz, bsz)
	_badge_lbl.add_theme_font_size_override("font_size", int(bsz * 0.62))
	refresh_accessibility()

func set_selected(sel: bool) -> void:
	_is_selected = sel
	if sel:
		z_index = 12
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE * 1.12, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		z_index = 2
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func set_hinted(h: bool) -> void:
	_is_hinted = h
	if not h and not _is_selected:
		scale = Vector2.ONE

func play_land_bounce() -> void:
	var reduced := bool(SaveManager.get_setting("reduced_motion", false)) if SaveManager != null else false
	if reduced:
		return
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2(_base_scale * 1.10, _base_scale * 0.90), 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "scale", Vector2(_base_scale * 0.96, _base_scale * 1.05), 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "scale", Vector2.ONE * _base_scale, 0.08).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_anim_time += delta
	var reduced := bool(SaveManager.get_setting("reduced_motion", false)) if SaveManager != null else false

	# Animate special auras smoothly at up to 120Hz
	if gem_special == GemTypes.SpecialType.FLAME:
		var pulse := 1.0 + 0.08 * sin(_anim_time * 7.5)
		_aura_front.scale = Vector2.ONE * ((cell_size * 1.04 * pulse) / 256.0)
		_aura_front.rotation = sin(_anim_time * 3.5) * 0.18 if not reduced else 0.0
		_aura_back.modulate.a = 0.65 + 0.28 * sin(_anim_time * 6.0)
	elif gem_special == GemTypes.SpecialType.LIGHTNING:
		if not reduced:
			_aura_front.rotation += delta * 2.2
		_aura_front.modulate.a = 0.72 + 0.28 * absf(sin(_anim_time * 12.0))
		_aura_back.modulate.a = 0.60 + 0.30 * sin(_anim_time * 8.0)
	elif gem_special == GemTypes.SpecialType.RAINBOW:
		if not reduced:
			_sprite.rotation += delta * 0.95
		var hue := fmod(_anim_time * 0.35, 1.0)
		_aura_back.modulate = Color.from_hsv(hue, 0.65, 1.0, 0.78)
	elif gem_special == GemTypes.SpecialType.NOVA:
		if not reduced:
			_sprite.rotation += delta * 0.55
			_aura_front.rotation -= delta * 1.4
		var p := 1.0 + 0.10 * sin(_anim_time * 5.0)
		_aura_front.scale = Vector2.ONE * ((cell_size * 1.04 * p) / 256.0)

	# Hint rhythmic pulse
	if _is_hinted and not _is_selected:
		var s := 1.0 + 0.10 * absf(sin(_anim_time * 5.5))
		scale = Vector2.ONE * s

	# Occasional luxury diamond sparkle glint
	if not reduced:
		_glint_timer -= delta
		if _glint_timer <= 0.0:
			_glint_timer = randf_range(3.2, 9.0)
			_trigger_sparkle_glint()

func _trigger_sparkle_glint() -> void:
	var tw := create_tween()
	_glint.rotation = randf_range(-0.4, 0.4)
	tw.tween_property(_glint, "modulate:a", 0.92, 0.14)
	tw.parallel().tween_property(_glint, "rotation", _glint.rotation + 0.6, 0.36)
	tw.tween_property(_glint, "modulate:a", 0.0, 0.24)
