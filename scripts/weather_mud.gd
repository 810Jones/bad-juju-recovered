class_name WeatherMud
extends Node3D






const SLOW: = 0.55
const COUNT: = 110

const FIRST_DAY_SHARE: = 0.6
const SEED: = 2718
const MUD_FROM: = 3
const MORE_MUD_FROM: = 6
const Y: = -0.025

static var _cache: Array[Dictionary] = []

var _first: MultiMeshInstance3D
var _extra: MultiMeshInstance3D


static func patches() -> Array[Dictionary]:
	if not _cache.is_empty():
		return _cache
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED
	var safe: Rect2 = MapLayout.SAFE_RECT.grow(-8)
	var rects: = MapLayout.building_rects()
	var out: Array[Dictionary] = []
	var tries: = 0
	while out.size() < COUNT and tries < COUNT * 40:
		tries += 1
		var r: = rng.randf_range(2.0, 4.5)
		var c: = Vector2(rng.randf_range(safe.position.x, safe.end.x), rng.randf_range(safe.position.y, safe.end.y))
		if not _clear_of_roads(c, r) or rects.any( func(b: Rect2): return b.grow(r + 1.0).has_point(c)):
			continue
		out.append({"pos": Vector3(c.x, 0, c.y), "radius": r, "extreme": out.size() >= int(COUNT * FIRST_DAY_SHARE)})
	_cache = out
	return out


static func _clear_of_roads(c: Vector2, r: float) -> bool:
	for seg in MapLayout.ROADS:
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c, seg[0], seg[1])) < MapLayout.ROAD_WIDTH * 0.5 + r + 0.5:
			return false
	return true



func factor(pos: Vector3, day: int) -> float:
	if Season.name_for(day) != "fall" or Season.season_day(day) < MUD_FROM:
		return 1.0
	var late: = Season.season_day(day) >= MORE_MUD_FROM
	for m in patches():
		if m.extreme and not late:
			continue

		if Vector2(pos.x - m.pos.x, pos.z - m.pos.z).length() < m.radius * 0.8:
			return SLOW
	return 1.0


func show_for(day: int) -> void :
	if _first == null:
		_first = _patch_mesh(false)
		_extra = _patch_mesh(true)
	var fall: = Season.name_for(day) == "fall"
	_first.visible = fall and Season.season_day(day) >= MUD_FROM
	_extra.visible = fall and Season.season_day(day) >= MORE_MUD_FROM


func _patch_mesh(extreme: bool) -> MultiMeshInstance3D:
	var list: = patches().filter( func(m): return m.extreme == extreme)
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad: = PlaneMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	mm.instance_count = list.size()
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + (1 if extreme else 0)
	for i in list.size():
		var m: Dictionary = list[i]
		var b: = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(m.radius, 1, m.radius * rng.randf_range(0.7, 1.0)))
		mm.set_instance_transform(i, Transform3D(b, m.pos + Vector3(0, Y, 0)))
	var inst: = MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = _mud_material()
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return inst



func _mud_material() -> StandardMaterial3D:

	var m: StandardMaterial3D = ThemePBR.material("brown_mud")
	if m != null:
		m = m.duplicate()

		var src: Texture2D = m.albedo_texture
		var src_img: Image = src.get_image() if src else null
		if src_img:
			if src_img.is_compressed():
				src_img.decompress()
			src_img.convert(Image.FORMAT_RGBA8)
			if src_img.get_width() > 256 or src_img.get_height() > 256:
				src_img.resize(256, 256, Image.INTERPOLATE_BILINEAR)
			var w: = src_img.get_width()
			var h: = src_img.get_height()
			var n: = FastNoiseLite.new()
			n.seed = SEED
			n.frequency = 0.09
			for x in w:
				for y in h:
					var d: = Vector2(x - (w - 1) * 0.5, y - (h - 1) * 0.5).length() / ((mini(w, h) - 1) * 0.5)
					var edge: = 0.78 + 0.2 * n.get_noise_2d(x * 64.0 / w, y * 64.0 / h)
					var c: = src_img.get_pixel(x, y)
					c.a = 1.0 if d < edge else 0.0
					src_img.set_pixel(x, y, c)
			m.albedo_texture = ImageTexture.create_from_image(src_img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.metallic_specular = 0.7
		return m
	var img: = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var n: = FastNoiseLite.new()
	n.seed = SEED
	n.frequency = 0.09
	var dirt: Image = null
	var src: Texture2D = Cc0Surfaces.mat("concrete_muddy").albedo_texture
	if src:
		dirt = src.get_image()
		if dirt and dirt.is_compressed():
			dirt.decompress()
	for x in 64:
		for y in 64:
			var d: = Vector2(x - 31.5, y - 31.5).length() / 31.5
			var edge: = 0.78 + 0.2 * n.get_noise_2d(x, y)
			var shade: = 0.85 + 0.15 * n.get_noise_2d(x * 3.0, y * 3.0)
			var col: = Color(0.2, 0.14, 0.09)
			if dirt:
				col = dirt.get_pixel(int(float(x) / 64.0 * dirt.get_width()) % dirt.get_width(), int(float(y) / 64.0 * dirt.get_height()) % dirt.get_height())
			img.set_pixel(x, y, Color(col.r * shade, col.g * shade, col.b * shade, 1.0 if d < edge else 0.0))
	var fallback: = StandardMaterial3D.new()
	fallback.albedo_texture = ImageTexture.create_from_image(img)
	fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fallback.alpha_scissor_threshold = 0.5
	fallback.roughness = 0.25
	fallback.metallic_specular = 0.7
	return fallback
