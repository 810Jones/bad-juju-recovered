extends Node
# Picks the UI content size from the window so phones are not stuck on a 1280x720 layout.




















const BASE_SIZE: = Vector2i(1280, 720)

const PHONE_MAX_CSS_WIDTH: = 600.0

const LANDSCAPE_MAX_CSS_WIDTH: = 1000.0

const MIN_CSS: = Vector2(400.0, 280.0)

var applied_size: = BASE_SIZE





static func target_content_size(window_px: Vector2, screen_scale: float, touch: = false) -> Vector2i:
	var s: = screen_scale if screen_scale > 0.01 else 1.0
	var css: = window_px / s
	if css.x <= 1.0 or css.y <= 1.0:
		return BASE_SIZE
	var css_size: = Vector2i(maxi(1, roundi(css.x)), maxi(1, roundi(css.y)))
	if css.y > css.x and css.x < PHONE_MAX_CSS_WIDTH:
		return css_size
	if css.x < MIN_CSS.x or css.y < MIN_CSS.y:
		return BASE_SIZE
	if css.x >= css.y:
		# Short landscape (phones, 19.5:9) keeps a 720-tall layout so menus are not clipped.
		if css.y < 680.0:
			var k: = 720.0 / css.y
			return Vector2i(maxi(1280, roundi(css.x * k)), 720)
		if css.x < LANDSCAPE_MAX_CSS_WIDTH or touch:
			return css_size
	if touch:
		return css_size
	return BASE_SIZE




static func effective_scale(screen_scale: float, dpi: int, mobile_os: bool) -> float:
	if mobile_os and screen_scale <= 1.01 and dpi > 0:
		return maxf(1.0, float(dpi) / 160.0)
	return screen_scale if screen_scale > 0.01 else 1.0


func _ready() -> void :
	var win: = get_tree().root
	if win == null:
		return
	if not win.size_changed.is_connected(_apply):
		win.size_changed.connect(_apply)
	_apply()


func _apply() -> void :
	var win: = get_tree().root
	if win == null:
		return


	if win.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		return
	var mobile: = OS.has_feature("android") or OS.has_feature("ios")
	var scale: = effective_scale(DisplayServer.screen_get_scale(), DisplayServer.screen_get_dpi(), mobile)

	var touch: = DisplayServer.is_touchscreen_available() and (mobile or OS.has_feature("web"))
	var want: = target_content_size(Vector2(win.size), scale, touch)
	if want == win.content_scale_size:
		applied_size = want
		return
	applied_size = want
	win.content_scale_size = want
	print("phone_scale: window %s px, screen scale %.2f -> content_scale_size %s" % [str(win.size), scale, str(want)])
