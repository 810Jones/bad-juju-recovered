class_name Minimap
extends Control


const PHONE_SIZE: = Vector2(156, 156)
const DESKTOP_SIZE: = Vector2(228, 200)
const ZOMBIE_RANGE: = 90.0
const C_FRAME: = Color(0.05, 0.05, 0.06, 0.92)
const C_GROUND: = Color(0.18, 0.28, 0.18)
const C_ROAD: = Color(0.78, 0.74, 0.62)
const C_BUILDING: = Color(0.12, 0.11, 0.12)
const C_EDGE: = Color(0.25, 0.95, 0.4, 1)
const C_CAMP: = Color(1.0, 0.82, 0.25)
const C_STORE: = Color(1.0, 0.92, 0.35)
const C_INK: = Color(0.04, 0.03, 0.02)
const C_ZOMBIE: = Color(1.0, 0.28, 0.18)
const C_PLAYER: = Color(0.95, 0.98, 1.0)
const C_LABEL: = Color(0.95, 0.95, 0.9, 0.95)


const ICONS: = {"shop": "store"}

var player_pos: = Vector3.ZERO
var player_yaw: = 0.0
var zombie_positions: PackedVector3Array = []
var zombie_range: = ZOMBIE_RANGE
var markers: Array = []
var env_run: Dictionary = {}


var round_style: = false:
	set(v):
		if round_style == v:
			return
		round_style = v
		material = _round_mask() if v else null
		_apply_fit()
const ROUND_SPAN: = 170.0
const C_GLOW: = Color(0.4, 1.0, 0.45)
const MASK: = "\nshader_type canvas_item;\nuniform vec2 centre = vec2(64.0);\nuniform float radius = 60.0;\nvarying vec2 local;\nvoid vertex() { local = VERTEX; }\nvoid fragment() {\n\tfloat d = length(local - centre);\n\tCOLOR.a *= 1.0 - smoothstep(radius - 1.0, radius + 0.5, d);\n}\n"












func _round_mask() -> ShaderMaterial:
	var sh: = Shader.new()
	sh.code = MASK
	var m: = ShaderMaterial.new()
	m.shader = sh
	return m


func _init() -> void :
	clip_contents = true


var _fit_size: = Vector2.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)
	_fit()


func fit_for(view_size: Vector2) -> void :
	_fit_size = view_size
	_apply_fit()


func _fit() -> void :
	_apply_fit()


func _apply_fit() -> void :
	var vp: = _fit_size if _fit_size.x > 0.0 else get_viewport_rect().size
	var phone: = vp.x > 0.0 and (vp.x < 700.0 or vp.y > vp.x)
	var portrait: = vp.y > vp.x or (vp.x > 0.0 and vp.x < 500.0)
	if round_style:
		var d: = 112.0 if portrait else (132.0 if phone else 168.0)
		custom_minimum_size = Vector2(d, d)
		size = Vector2(d, d)
		queue_redraw()
		return
	if portrait:
		custom_minimum_size = Vector2(112, 112)
		size = Vector2(112, 112)
	else:
		custom_minimum_size = PHONE_SIZE if phone else DESKTOP_SIZE
	queue_redraw()


func _box() -> Vector2:
	var s: = size
	if s.x < 8.0 or s.y < 8.0:
		return custom_minimum_size
	return s


func _to_map(p: Vector3) -> Vector2:
	var box: = _box()
	if round_style:
		var kr: = box.x / ROUND_SPAN
		return box * 0.5 + (Vector2(p.x, p.z) - Vector2(player_pos.x, player_pos.z)) * kr
	var safe: Rect2 = EnvMinimap.bounds()
	var k: = minf(box.x / maxf(1.0, safe.size.x), box.y / maxf(1.0, safe.size.y))
	var origin: = (box - safe.size * k) * 0.5
	return origin + (Vector2(p.x, p.z) - safe.position) * k


func zone_icons() -> Array:
	var out: = []
	var box: = _box()
	for zone in ICONS:
		var at: = _to_map(MapLayout.ZONES[zone].center)
		if Rect2(Vector2.ZERO, box).grow(-6).has_point(at):
			out.append({"kind": ICONS[zone], "at": at})
	var camp: = _to_map(Omj.CAMP)
	if Rect2(Vector2.ZERO, box).grow(-6).has_point(camp):
		out.append({"kind": "camp", "at": camp})
	return out


func _draw() -> void :
	var box: = _box()
	if round_style and material is ShaderMaterial:
		material.set_shader_parameter("centre", box * 0.5)
		material.set_shader_parameter("radius", box.x * 0.5)
	draw_rect(Rect2(Vector2.ZERO, box), C_FRAME)
	var safe: Rect2 = EnvMinimap.bounds()
	var tl: = _to_map(Vector3(safe.position.x, 0, safe.position.y))
	var br: = _to_map(Vector3(safe.end.x, 0, safe.end.y))
	var jobs: Rect2 = MapLayout.SAFE_RECT
	var ja: = _to_map(Vector3(jobs.position.x, 0, jobs.position.y))
	for f in EnvMinimap.region_fills():
		var ra: = _to_map(Vector3(f.rect.position.x, 0, f.rect.position.y))
		draw_rect(Rect2(ra, _to_map(Vector3(f.rect.end.x, 0, f.rect.end.y)) - ra), f.color)
	draw_rect(Rect2(ja, _to_map(Vector3(jobs.end.x, 0, jobs.end.y)) - ja), C_GROUND)
	for seg in MapLayout.ROADS:
		draw_line(_to_map(Vector3(seg[0].x, 0, seg[0].y)), _to_map(Vector3(seg[1].x, 0, seg[1].y)), C_ROAD, 3)
	for b in MapLayout.building_rects(false):
		var a: = _to_map(Vector3(b.position.x, 0, b.position.y))
		var e: = _to_map(Vector3(b.end.x, 0, b.end.y))
		draw_rect(Rect2(a, (e - a).max(Vector2(3, 3))), C_BUILDING)
	for b in EnvMinimap.home_rects():
		var a: = _to_map(Vector3(b.position.x, 0, b.position.y))
		draw_rect(Rect2(a, (_to_map(Vector3(b.end.x, 0, b.end.y)) - a).max(Vector2(3, 3))), C_BUILDING)
	for seg in EnvMinimap.edges():
		draw_line(_to_map(Vector3(seg[0].x, 0, seg[0].y)), _to_map(Vector3(seg[1].x, 0, seg[1].y)), C_EDGE, 2.4)
	for icon in EnvMinimap.site_icons(env_run):
		var at: = _to_map(icon.pos)
		var c: Color = EnvMinimap.C_SITE if icon.open else EnvMinimap.C_SITE_LOCKED
		draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), C_INK)
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), c)
	for icon in zone_icons():
		_draw_icon(icon.kind, icon.at)
	for zp in zombie_positions:
		if zp.distance_to(player_pos) <= zombie_range:
			draw_circle(_to_map(zp), 3.4, C_ZOMBIE)
			draw_arc(_to_map(zp), 3.4, 0, TAU, 12, C_INK, 1)
	for m in markers:
		var mp: = _to_map(m.pos)
		draw_arc(mp, 7, 0, TAU, 20, m.color, 2.4)
		draw_circle(mp, 3.0, m.color)
	var me: = _to_map(player_pos)
	if zombie_range < ZOMBIE_RANGE:
		draw_arc(me, zombie_range * (br.x - tl.x) / maxf(1.0, safe.size.x), 0, TAU, 32, Color(0.85, 0.85, 0.85, 0.4), 1.2)
	var fwd: = Vector2(sin(player_yaw), cos(player_yaw))
	var side: = Vector2(fwd.y, - fwd.x)
	var arrow: = PackedVector2Array([me + fwd * 9, me - fwd * 5 + side * 5.5, me - fwd * 2, me - fwd * 5 - side * 5.5])
	draw_colored_polygon(arrow, C_PLAYER)
	arrow.append(arrow[0])
	draw_polyline(arrow, C_INK, 1.4)
	if round_style:
		_draw_compass(box)
		return

	var font: = get_theme_default_font()
	draw_string(font, Vector2(box.x - 22, 16), "N", HORIZONTAL_ALIGNMENT_LEFT, 20, 14, C_LABEL)
	draw_line(Vector2(box.x - 16, 18), Vector2(box.x - 16, 28), Color(0.9, 0.3, 0.25), 2)
	draw_rect(Rect2(Vector2.ZERO, box), Color(1, 1, 1, 0.28), false, 1.5)


func _draw_icon(kind: String, at: Vector2) -> void :
	var font: = get_theme_default_font()
	match kind:
		"camp":
			var roof: = PackedVector2Array([at + Vector2(-7, -1), at + Vector2(0, -8), at + Vector2(7, -1)])
			draw_rect(Rect2(at + Vector2(-7, -2), Vector2(14, 10)).grow(1), C_INK)
			draw_colored_polygon(PackedVector2Array([roof[0] + Vector2(-1, 1), roof[1] + Vector2(0, -1.5), roof[2] + Vector2(1, 1)]), C_INK)
			draw_rect(Rect2(at + Vector2(-5, -2), Vector2(10, 8)), C_CAMP)
			draw_colored_polygon(roof, C_CAMP)
			draw_string(font, at + Vector2(-16, 18), "Camp", HORIZONTAL_ALIGNMENT_LEFT, 40, 11, C_LABEL)
		"store":
			draw_circle(at, 8, C_INK)
			draw_circle(at, 7, C_STORE)
			draw_string(font, at + Vector2(-5, 5), "$", HORIZONTAL_ALIGNMENT_CENTER, 12, 13, C_INK)
			draw_string(font, at + Vector2(-16, 20), "Store", HORIZONTAL_ALIGNMENT_LEFT, 40, 11, C_LABEL)



func _draw_compass(box: Vector2) -> void :
	var c: = box * 0.5
	var r: = box.x * 0.5
	draw_arc(c, r * 0.55, 0, TAU, 48, Color(C_GLOW, 0.18), 1.0)
	for i in 24:
		var a: = TAU * i / 24.0
		var dir: = Vector2(sin(a), - cos(a))
		var l: = 7.0 if i % 6 == 0 else 3.5
		draw_line(c + dir * (r - 2.0), c + dir * (r - 2.0 - l), Color(C_GLOW, 0.75 if i % 6 == 0 else 0.4), 1.6)
	draw_arc(c, r - 1.5, 0, TAU, 64, Color(0.02, 0.05, 0.03, 0.9), 3.0)
	draw_arc(c, r - 3.0, 0, TAU, 64, Color(C_GLOW, 0.95), 2.0)
	var font: = get_theme_default_font()
	var fs: = 14 if r > 70.0 else 12
	draw_string_outline(font, c + Vector2(-5, - r + 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
	draw_string(font, c + Vector2(-5, - r + 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C_GLOW)
