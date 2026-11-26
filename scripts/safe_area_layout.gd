class_name SafeAreaLayout
extends RefCounted




static func margins(view_size: Vector2, safe: Rect2) -> Dictionary:
	var left: = maxf(0.0, safe.position.x)
	var top: = maxf(0.0, safe.position.y)
	var right: = maxf(0.0, view_size.x - safe.end.x)
	var bottom: = maxf(0.0, view_size.y - safe.end.y)

	if safe.size.x <= 1.0 or safe.size.y <= 1.0:
		left = 0.0
		top = 0.0
		right = 0.0
		bottom = 0.0
	return {"left": left, "top": top, "right": right, "bottom": bottom, "safe": safe}


static func current(view_size: Vector2) -> Dictionary:
	return margins(view_size, DisplayServer.get_display_safe_area())


static func inset_rect(view_size: Vector2, safe: Rect2) -> Rect2:
	var m: = margins(view_size, safe)
	return Rect2(m.left, m.top, maxf(1.0, view_size.x - m.left - m.right), maxf(1.0, view_size.y - m.top - m.bottom))


static func on_screen(rect: Rect2, view_size: Vector2, safe: Rect2, slop: = 1.0) -> bool:
	var area: = inset_rect(view_size, safe).grow(slop)
	return area.encloses(rect) or area.intersection(rect).get_area() >= rect.get_area() - 0.5
