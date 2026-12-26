extends Control
## Two pause bars with a ring that closes while the player holds A and D
const S := preload("style.gd")
var progress := 0.0: set = _p
func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; size = Vector2(64, 64)
func _p(v: float) -> void: if v != progress: progress = v; queue_redraw()
func _draw() -> void:
	var c := size * 0.5; var r := c.x - 4.0
	draw_circle(c, c.x + 1.0, Color(S.TROUGH, 0.42), true, -1.0, true)
	for x in [-9.0, 3.0]: draw_rect(Rect2(c.x + x, c.y - 11.0, 6.0, 22.0), S.FOAM)
	if progress > 0.0: draw_arc(c, r, 0, TAU, 72, Color(S.FOAM, 0.25), 4.0, true); draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * progress, maxi(4, int(72 * progress)), S.SUN, 5.0, true)
