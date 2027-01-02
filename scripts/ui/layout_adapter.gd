class_name LayoutAdapter
extends RefCounted

## Responsive layout calculator optimized specifically for Samsung Galaxy Z Fold8:
## - Primary mode: Closed cover screen (1248 x 1972 portrait, 5.5", camera cutout & rounded corners)
## - Secondary mode: Unfolded inner screen (wide / near-square tablet aspect)
## Converts physical Android safe-area pixels into logical viewport coordinates so
## no controls are ever obscured by camera cutouts, rounded corners, or system navigation bars.

class LayoutMetrics extends RefCounted:
	var viewport_size: Vector2
	var safe_rect: Rect2
	var is_unfolded: bool
	var top_hud_rect: Rect2
	var board_rect: Rect2
	var bottom_bar_rect: Rect2
	var side_panel_rect: Rect2

static func compute_safe_rect(viewport: Viewport, override_size: Vector2 = Vector2.ZERO) -> Rect2:
	var vp_size := override_size if override_size.x > 0.0 and override_size.y > 0.0 else viewport.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1248.0, 1972.0)

	var min_top := 82.0 if OS.has_feature("android") else 24.0
	var min_bottom := 132.0 if OS.has_feature("android") else 24.0
	var min_side := 24.0

	var left := min_side
	var right := min_side
	var top := min_top
	var bottom := min_bottom

	var win_size := Vector2(DisplayServer.window_get_size())
	var raw_safe := Rect2(DisplayServer.get_display_safe_area())
	if override_size.x <= 0.0 and win_size.x > 100.0 and win_size.y > 100.0 and raw_safe.size.x > 100.0 and raw_safe.size.y > 100.0:
		var scale_x := vp_size.x / win_size.x
		var scale_y := vp_size.y / win_size.y
		left = clampf(raw_safe.position.x * scale_x, min_side, vp_size.x * 0.12)
		top = clampf(raw_safe.position.y * scale_y, min_top, vp_size.y * 0.12)
		right = clampf((win_size.x - (raw_safe.position.x + raw_safe.size.x)) * scale_x, min_side, vp_size.x * 0.12)
		bottom = clampf((win_size.y - (raw_safe.position.y + raw_safe.size.y)) * scale_y, min_bottom, vp_size.y * 0.12)

	return Rect2(
		Vector2(left, top),
		Vector2(maxf(320.0, vp_size.x - left - right), maxf(480.0, vp_size.y - top - bottom))
	)

static func compute_game_layout(viewport: Viewport, override_size: Vector2 = Vector2.ZERO) -> LayoutMetrics:
	var m := LayoutMetrics.new()
	m.viewport_size = override_size if override_size.x > 0.0 and override_size.y > 0.0 else viewport.get_visible_rect().size
	if m.viewport_size.x <= 1.0 or m.viewport_size.y <= 1.0:
		m.viewport_size = Vector2(1248.0, 1972.0)
	m.safe_rect = compute_safe_rect(viewport, m.viewport_size)

	var aspect := m.safe_rect.size.x / maxf(m.safe_rect.size.y, 1.0)
	# Closed Fold8 cover display is ~0.633 (1248/1972). Anything >= 0.76 is treated as unfolded.
	m.is_unfolded = aspect >= 0.76

	var sr := m.safe_rect
	var gap := 22.0

	if not m.is_unfolded:
		# === CLOSED GALAXY Z FOLD8 PORTRAIT LAYOUT ===
		# Maximize the 8x8 board size and place it in the ergonomic thumb reach zone!
		var top_h := clampf(sr.size.y * 0.165, 240.0, 320.0)
		var bot_h := clampf(sr.size.y * 0.105, 145.0, 210.0)
		var avail_h := sr.size.y - top_h - bot_h - gap * 2.0
		var board_side := floorf(minf(sr.size.x - 16.0, avail_h))

		m.top_hud_rect = Rect2(sr.position.x, sr.position.y, sr.size.x, top_h)

		var board_x := sr.position.x + (sr.size.x - board_side) * 0.5
		var mid_space := sr.size.y - top_h - bot_h
		var board_y := sr.position.y + top_h + (mid_space - board_side) * 0.5
		m.board_rect = Rect2(board_x, board_y, board_side, board_side)

		m.bottom_bar_rect = Rect2(
			sr.position.x,
			sr.position.y + sr.size.y - bot_h,
			sr.size.x,
			bot_h
		)
		m.side_panel_rect = Rect2()
	else:
		# === UNFOLDED GALAXY Z FOLD8 TABLET / SQUARE LAYOUT ===
		# Keep the 8x8 board crisply proportioned on the left; put rich HUD, stats,
		# objectives, special jewel guide & controls in a dedicated right side panel!
		var panel_w := clampf(sr.size.x * 0.34, 440.0, 620.0)
		var board_area_w := sr.size.x - panel_w - gap * 1.5
		var board_side := floorf(minf(board_area_w, sr.size.y - 24.0))

		var total_w := board_side + gap * 1.5 + panel_w
		var start_x := sr.position.x + (sr.size.x - total_w) * 0.5
		var board_y := sr.position.y + (sr.size.y - board_side) * 0.5

		m.board_rect = Rect2(start_x, board_y, board_side, board_side)
		m.side_panel_rect = Rect2(start_x + board_side + gap * 1.5, board_y, panel_w, board_side)
		m.top_hud_rect = Rect2(m.side_panel_rect.position.x, m.side_panel_rect.position.y, panel_w, 290.0)
		m.bottom_bar_rect = Rect2(
			m.side_panel_rect.position.x,
			m.side_panel_rect.position.y + m.side_panel_rect.size.y - 165.0,
			panel_w,
			165.0
		)

	return m
