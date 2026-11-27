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
	# One logical pixel per window pixel, expanded to the window, so portrait is not a cropped 16:9.
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.size.x < 2 or win.size.y < 2:
		return
	var px := Vector2(win.size)
	var dpr := DisplayServer.screen_get_scale()
	if dpr < 1.05:
		dpr = 1.0
	var css := px / dpr
	var want := Vector2i(px)
	# A phone framebuffer is CSS pixels times the device pixel ratio. Lay the UI out in CSS pixels
	# so the loading screen stays large after the canvas resizes.
	if dpr > 1.2 and css.x >= 280.0 and css.x <= 1400.0 and px.x > css.x * 1.35:
		want = Vector2i(maxi(2, int(css.x)), maxi(2, int(css.y)))
	if want == win.content_scale_size and applied_size == want:
		return
	applied_size = want
	win.content_scale_size = want
	print("phone_scale: content_scale_size %s" % str(want))
