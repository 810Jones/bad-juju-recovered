extends Control





var _t: = 0.0
var _cracked: = false
var _kick_flash: = 0.0
var _impact: = Vector2(0.62, 0.56)
var _segs: Array[PackedVector2Array] = []
var _player: AudioStreamPlayer


const GROW_SECONDS: = 0.07
const CRACK_TEX: Texture2D = preload("res://assets/ui/cracked_glass.png")
var _grow: = 1.0
var _crack_rect: TextureRect
var _spin: = 0.0
var _nudge: = Vector2.ZERO


func _ready() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player = AudioStreamPlayer.new()
	_player.volume_db = 0.0
	add_child(_player)
	set_process(true)
	# Photographed glass, not a line shader. Alpha keeps the scene visible between the cracks.
	_crack_rect = TextureRect.new()
	_crack_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crack_rect.texture = CRACK_TEX
	_crack_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crack_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_crack_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_crack_rect.visible = false
	add_child(_crack_rect)


func _process(delta: float) -> void :

	if not is_visible_in_tree():
		if _player and _player.playing:
			_player.stop()
		return
	_t += delta

	if _kick_flash > 0.0:

		_kick_flash = maxf(0.0, _kick_flash - delta * (6.0 if _kick_flash > 0.5 else 1.6))
		queue_redraw()
	if _grow < 1.0:
		_grow = minf(1.0, _grow + delta / GROW_SECONDS)
		queue_redraw()
	_sync_crack()


func _sync_crack() -> void :
	if _crack_rect == null:
		return
	_crack_rect.visible = _cracked
	if not _cracked:
		return
	var vp: = size
	if vp.x < 8.0:
		vp = get_viewport_rect().size
	var cover: = maxf(vp.x, vp.y) * lerpf(1.15, 1.7, _grow)
	var cx: = _impact.x * vp.x + _nudge.x
	var cy: = _impact.y * vp.y + _nudge.y
	_crack_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_crack_rect.offset_left = cx - cover * 0.5
	_crack_rect.offset_top = cy - cover * 0.5
	_crack_rect.offset_right = cx + cover * 0.5
	_crack_rect.offset_bottom = cy + cover * 0.5
	_crack_rect.pivot_offset = Vector2(cover * 0.5, cover * 0.5)
	_crack_rect.rotation = _spin
	_crack_rect.modulate = Color(1, 1, 1, clampf(_grow, 0.0, 1.0))


func _do_hit() -> void :
	_cracked = true
	_kick_flash = 1.0
	_grow = 0.0
	var rng: = RandomNumberGenerator.new()
	rng.randomize()
	_spin = rng.randf_range(-0.35, 0.35)
	var vp: = size if size.x > 8.0 else get_viewport_rect().size
	_nudge = Vector2(rng.randf_range(-0.06, 0.06) * vp.x, rng.randf_range(-0.06, 0.06) * vp.y)
	_play_crack()



func kick_now() -> void :
	_do_hit()
	queue_redraw()


func has_crack() -> bool:
	return _cracked



func clear_crack() -> void :
	_cracked = false
	_kick_flash = 0.0
	queue_redraw()



func set_impact(p: Vector2) -> void :
	_impact = Vector2(clampf(p.x, 0.15, 0.85), clampf(p.y, 0.2, 0.8))
	queue_redraw()




var _rad: Array[PackedVector2Array] = []
var _rings: Array[PackedVector2Array] = []
var _chips: Array[PackedVector2Array] = []
var _shards: Array[PackedVector2Array] = []


func _build_crack() -> void :
	_segs.clear()
	_rad.clear()
	_rings.clear()
	_chips.clear()
	_shards.clear()
	var rng: = RandomNumberGenerator.new()
	rng.seed = 40291
	var n: = 16
	var ring_r: = [0.035, 0.085, 0.16, 0.27]
	var ring_pts: Array = []
	for r in ring_r.size():
		ring_pts.append([])
	for i in n:
		var ang: = TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / float(n)
		var reach: = rng.randf_range(0.28, 0.5) if i % 3 != 1 else rng.randf_range(0.18, 0.3)
		var pts: = PackedVector2Array([Vector2.ZERO])
		var p: = Vector2.ZERO
		var dist: = 0.0
		var heading: = ang
		var next_ring: = 0
		while dist < reach:
			var step: = rng.randf_range(0.018, 0.045)
			heading = ang + rng.randf_range(-0.16, 0.16)
			p += Vector2.from_angle(heading) * step
			dist += step
			pts.append(p)
			while next_ring < ring_r.size() and dist >= float(ring_r[next_ring]):
				(ring_pts[next_ring] as Array).append(p)
				next_ring += 1
			if dist > 0.12 and rng.randf() < 0.18:
				var b: = PackedVector2Array([p])
				var bh: = heading + rng.randf_range(0.45, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
				var q: = p
				for k in 2 + rng.randi() % 3:
					q += Vector2.from_angle(bh + rng.randf_range(-0.2, 0.2)) * rng.randf_range(0.015, 0.035)
					b.append(q)
				_segs.append(b)
		while next_ring < ring_r.size():
			(ring_pts[next_ring] as Array).append(null)
			next_ring += 1
		_rad.append(pts)

	for r in ring_r.size():
		var row: Array = ring_pts[r]
		for i in n:
			var a: Variant = row[i]
			var b: Variant = row[(i + 1) % n]
			if a == null or b == null or rng.randf() < 0.15 + 0.15 * r:
				continue
			var arc: = PackedVector2Array([a])
			var mid: Vector2 = ((a as Vector2) + (b as Vector2)) * 0.5
			arc.append(mid * rng.randf_range(0.93, 1.07) + Vector2(rng.randf_range(-0.004, 0.004), rng.randf_range(-0.004, 0.004)))
			arc.append(b)
			_rings.append(arc)
			if r <= 1:
				var inner: Variant = (ring_pts[r - 1] as Array)[i] if r > 0 else Vector2.ZERO
				var inner_b: Variant = (ring_pts[r - 1] as Array)[(i + 1) % n] if r > 0 else Vector2.ZERO
				if inner != null and inner_b != null and rng.randf() < 0.55:
					_shards.append(PackedVector2Array([inner, a, b, inner_b]))

	for i in 10:
		var c: = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.004, 0.03)
		var f: = PackedVector2Array()
		var k: = 3 + rng.randi() % 2
		for j in k:
			f.append(c + Vector2.from_angle(TAU * j / k + rng.randf() * 0.6) * rng.randf_range(0.004, 0.011))
		_chips.append(f)


func _play_crack() -> void :
	var sr: = 22050
	var n: = int(sr * 0.5)
	var samples: = PackedVector2Array()
	samples.resize(n)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 881 + int(_t * 10.0)
	for i in n:
		var t: = float(i) / float(sr)
		var env: = exp( - t * 7.0)

		var f0: = 58.0 - 18.0 * minf(t / 0.12, 1.0)
		var thud: = (sin(TAU * f0 * t) * 0.85 + sin(TAU * f0 * 1.9 * t) * 0.3) * exp( - t * 9.0)
		var glass: = (rng.randf() * 2.0 - 1.0) * exp( - t * 22.0) * 0.55
		var tick: = 0.0
		if t > 0.02 and t < 0.08:
			tick = sin(TAU * 2400.0 * t) * exp( - (t - 0.02) * 60.0) * 0.25
		var v: = clampf(thud + glass + tick, -1.0, 1.0) * env
		samples[i] = Vector2(v, v)
	var wav: = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = true
	var data: = PackedByteArray()
	data.resize(n * 4)
	for i in n:
		var s: = int(clampf(samples[i].x, -1.0, 1.0) * 32767.0)
		data[i * 4] = s & 255
		data[i * 4 + 1] = (s >> 8) & 255
		data[i * 4 + 2] = s & 255
		data[i * 4 + 3] = (s >> 8) & 255
	wav.data = data
	_player.stream = wav
	_player.play()


const GLASS_TINT: = Color(0.55, 0.7, 0.85, 0.05)


func _draw() -> void :
	var s: = size
	if s.x < 2.0 or s.y < 2.0:
		return
	# The crack itself is the shader overlay. This flash is only the kick.
	if _kick_flash > 0.0:
		var f: = _kick_flash * _kick_flash
		draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.16 * f))



func _draw_dent(s: Vector2) -> void :
	var c: = Vector2(_impact.x * s.x, _impact.y * s.y)
	var h: = s.y
	var r: = 0.085 * h
	for k in 6:
		var t: = float(k) / 5.0
		draw_circle(c, r * (1.0 - 0.14 * k), Color(0.0, 0.01, 0.02, 0.05 + 0.03 * t))
	draw_arc(c + Vector2(0.006, 0.008) * h, r * 0.82, PI * 0.05, PI * 0.75, 28, Color(0.95, 0.98, 1.0, 0.32), 2.2 * (h / 720.0), true)
	draw_arc(c - Vector2(0.004, 0.005) * h, r * 0.9, PI * 1.05, PI * 1.7, 28, Color(0.0, 0.0, 0.0, 0.45), 3.0 * (h / 720.0), true)


func _draw_glass(s: Vector2) -> void :
	var c: = Vector2(_impact.x * s.x, _impact.y * s.y)
	var h: = s.y
	var g: = _grow * (2.0 - _grow)
	var to_px: = func(p: Vector2) -> Vector2: return c + p * h * g
	var dark: = Color(0.01, 0.02, 0.03, 0.6)
	var edge: = Color(0.92, 0.96, 1.0, 0.85)
	var refr: = Color(0.55, 0.85, 1.0, 0.28)

	for i in _shards.size():
		var poly: = PackedVector2Array()
		for p in _shards[i]:
			poly.append(to_px.call(p))
		if Geometry2D.triangulate_polygon(poly).size() > 0:
			draw_colored_polygon(poly, Color(0.85, 0.95, 1.0, 0.1) if i % 2 == 0 else Color(0.0, 0.04, 0.07, 0.18))

	for seg in _rad:
		for i in seg.size() - 1:
			var t: = float(i) / float(maxi(seg.size() - 1, 1))
			var w: = lerpf(3.4, 0.7, sqrt(t)) * (h / 720.0)
			var a: Vector2 = to_px.call(seg[i])
			var b: Vector2 = to_px.call(seg[i + 1])
			draw_line(a + Vector2(1.2, 1.4), b + Vector2(1.2, 1.4), dark, w + 1.6, true)
			draw_line(a + Vector2(-1.0, 0.6), b + Vector2(-1.0, 0.6), refr, w + 0.8, true)
			draw_line(a, b, edge, w, true)
	for group in [_rings, _segs]:
		for seg in group:
			var pts: = PackedVector2Array()
			for p in seg:
				pts.append(to_px.call(p))
			var w: = (1.5 if group == _rings else 0.9) * (h / 720.0)
			draw_polyline(pts, dark, w + 1.4, true)
			draw_polyline(pts, edge * Color(1, 1, 1, 0.75), w, true)

	for k in 4:
		draw_circle(c, (0.045 - 0.01 * k) * h, Color(0.9, 0.95, 1.0, 0.05 + 0.03 * k))
	draw_circle(c, 0.012 * h, Color(0.95, 0.98, 1.0, 0.35 + 0.4 * _kick_flash))
	for f in _chips:
		var poly: = PackedVector2Array()
		for p in f:
			poly.append(to_px.call(p))
		if Geometry2D.triangulate_polygon(poly).size() > 0:
			draw_colored_polygon(poly, Color(0.9, 0.95, 1.0, 0.45))
			var closed: = poly.duplicate()
			closed.append(poly[0])
			draw_polyline(closed, dark, 1.0, true)
