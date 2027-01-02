class_name FxLayer
extends Node2D

## High-performance 60-120 FPS visual effects layer for Jewel Cascade.
## Renders gem shatter crystal bursts, Flame shockwaves, Lightning cross bolts,
## Rainbow prism laser beams, Nova supernovas, floating score popups, and screen shake
## (applied to the gem layer).

var _tex_sparkle: Texture2D
var _tex_glow: Texture2D
var _tex_ring: Texture2D
var _shake_target: Node2D
var _shake_trauma: float = 0.0
var _base_target_pos: Vector2 = Vector2.ZERO
var _particles: Array[Dictionary] = []

func _ready() -> void:
	_tex_sparkle = load("res://assets/images/fx/fx_sparkle.png")
	_tex_glow = load("res://assets/images/fx/fx_glow.png")
	_tex_ring = load("res://assets/images/fx/fx_ring.png")

func set_shake_target(target: Node2D, base_pos: Vector2) -> void:
	_shake_target = target
	_base_target_pos = base_pos

func _intensity() -> float:
	if SaveManager == null:
		return 1.0
	if bool(SaveManager.get_setting("reduced_motion", false)):
		return 0.25
	return float(SaveManager.get_setting("animation_intensity", 1.0))

func _is_reduced() -> bool:
	return SaveManager != null and bool(SaveManager.get_setting("reduced_motion", false))

func add_shake(amount: float) -> void:
	if _is_reduced():
		return
	_shake_trauma = minf(1.0, _shake_trauma + amount * _intensity())

func _process(delta: float) -> void:
	# Update damped screen shake
	if _shake_trauma > 0.001 and _shake_target != null:
		var mag := _shake_trauma * _shake_trauma * 18.0
		_shake_target.position = _base_target_pos + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.8)
	elif _shake_target != null and _shake_target.position != _base_target_pos:
		_shake_target.position = _base_target_pos

	# Update sparkle particles; each is freed when its lifetime ends
	var i := _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		var life: float = float(p["life"])
		var sp: Sprite2D = p["node"]
		if float(p["age"]) >= life or not is_instance_valid(sp):
			if is_instance_valid(sp):
				sp.queue_free()
			_particles.remove_at(i)
		else:
			var vel: Vector2 = p["vel"]
			vel.y += float(p["gravity"]) * delta
			vel *= (1.0 - minf(delta * 2.6, 0.5))
			p["vel"] = vel
			sp.position += vel * delta
			sp.rotation += float(p["spin"]) * delta
			var t := float(p["age"]) / life
			var fade := 1.0 - (t * t)
			sp.modulate.a = fade
			sp.scale = Vector2.ONE * (float(p["scale"]) * (0.45 + 0.55 * fade))
		i -= 1

func spawn_gem_burst(pos: Vector2, color: Color, cell_size: float, count_mult: float = 1.0) -> void:
	var inten := _intensity()
	var count := maxi(3, int(round(10.0 * inten * count_mult)))
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Quick central glow flash
	var flash := Sprite2D.new()
	flash.texture = _tex_glow
	flash.material = mat
	flash.position = pos
	flash.modulate = color.lightened(0.35)
	flash.scale = Vector2.ONE * (cell_size * 0.65 / 256.0)
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "scale", Vector2.ONE * (cell_size * 1.45 / 256.0), 0.22).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.24)
	tw.tween_callback(flash.queue_free)

	for _k in range(count):
		var sp := Sprite2D.new()
		sp.texture = _tex_sparkle
		sp.material = mat
		sp.position = pos + Vector2(randf_range(-16, 16), randf_range(-16, 16))
		sp.modulate = color.lightened(randf_range(0.15, 0.72))
		var sc := randf_range(0.14, 0.34) * (cell_size / 140.0)
		sp.scale = Vector2.ONE * sc
		add_child(sp)
		var ang := randf() * TAU
		var spd := randf_range(160.0, 520.0) * (cell_size / 140.0)
		_particles.append({
			"node": sp,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -110.0),
			"gravity": 780.0,
			"spin": randf_range(-8.0, 8.0),
			"scale": sc,
			"age": 0.0,
			"life": randf_range(0.32, 0.62),
		})

func spawn_shockwave(pos: Vector2, color: Color, radius_px: float, duration: float = 0.42) -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var ring := Sprite2D.new()
	ring.texture = _tex_ring
	ring.material = mat
	ring.position = pos
	ring.modulate = color
	ring.scale = Vector2.ONE * 0.15
	add_child(ring)

	var end_scale := (radius_px * 2.0) / 256.0
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE * end_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, duration)
	tw.tween_callback(ring.queue_free)

func spawn_lightning_beam(from_pos: Vector2, to_pos: Vector2, color: Color = Color(0.55, 0.94, 1.0, 1.0), width: float = 16.0) -> void:
	# Core white bolt + colored electric glow aura
	var line_outer := Line2D.new()
	line_outer.width = width * 2.2
	line_outer.default_color = Color(color.r, color.g, color.b, 0.55)
	line_outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line_outer.end_cap_mode = Line2D.LINE_CAP_ROUND

	var line_core := Line2D.new()
	line_core.width = width * 0.65
	line_core.default_color = Color(1.0, 1.0, 1.0, 0.98)
	line_core.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line_core.end_cap_mode = Line2D.LINE_CAP_ROUND

	var pts := PackedVector2Array()
	var segs := 12
	var dir := to_pos - from_pos
	var perp := Vector2(-dir.y, dir.x).normalized()
	for s in range(segs + 1):
		var t := float(s) / float(segs)
		var jitter := 0.0 if (s == 0 or s == segs or _is_reduced()) else randf_range(-16.0, 16.0)
		pts.append(from_pos.lerp(to_pos, t) + perp * jitter)

	line_outer.points = pts
	line_core.points = pts
	add_child(line_outer)
	add_child(line_core)

	var tw := create_tween()
	tw.tween_property(line_outer, "modulate:a", 0.0, 0.34).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(line_core, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(line_outer.queue_free)
	tw.tween_callback(line_core.queue_free)

func spawn_floating_text(pos: Vector2, text: String, color: Color = Color(1.0, 0.92, 0.48), font_size: int = 44) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeBuilder.style_label(lbl, font_size, color, 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 40
	add_child(lbl)

	# Center around pos
	lbl.position = pos - Vector2(180, font_size * 0.7)
	lbl.custom_minimum_size = Vector2(360, font_size * 1.6)
	lbl.pivot_offset = Vector2(180, font_size * 0.7)
	lbl.scale = Vector2.ONE * 0.6

	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE * 1.12, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(lbl, "position:y", lbl.position.y - 95.0, 0.85).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.45)
	tw.tween_callback(lbl.queue_free)
