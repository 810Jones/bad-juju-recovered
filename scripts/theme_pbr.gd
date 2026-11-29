class_name ThemePBR
extends RefCounted





const MAT_DIR: = "res://assets/cc0/materials/"
const MODEL_DIR: = "res://assets/cc0/models/"
const HDRI_DIR: = "res://assets/cc0/hdri/"
const LICENSE_PATH: = "res://LICENSES/CC0_ASSETS.md"

const BUILDING_MAP: = {
	"siding": "WoodSiding009", 
	"siding_red": "WoodSiding009", 
	"siding_blue": "WoodSiding009", 
	"siding_yellow": "WoodSiding009", 
	"shingle": "RoofingTiles009", 
	"roof_tar": "RoofingTiles009", 
	"floor_wood": "WoodFloor041", 
	"floor_lino": "WoodFloor041", 
	"floor_carpet": "WoodFloor041", 
	"wood_dark": "wood_planks", 
	"wood_light": "wood_planks", 
	"planks_weathered": "raw_plank_wall", 
	"planks_grey": "raw_plank_wall", 
	"floor_concrete": "Concrete034", 
	"floor_tile": "Concrete034", 
	"floor_bath": "Concrete034", 
	"block": "Concrete034", 
	"block_green": "Concrete034", 
	"wall_utility": "Concrete034", 
	"brick": "Bricks097", 
	"asphalt": "asphalt_02", 
	"steel": "Metal032", 
	"steel_green": "Metal032", 
	"metal_siding": "Metal032", 
	"wall_living": "PaintedPlaster017", 
	"wall_kitchen": "PaintedPlaster017", 
	"wall_bedroom": "PaintedPlaster017", 
	"wall_store": "PaintedPlaster017", 
	"wall_bathroom": "PaintedPlaster017", 
}

const TINTS: = {
	"siding_red": Color(0.85, 0.55, 0.48), 
	"siding_blue": Color(0.55, 0.65, 0.82), 
	"siding_yellow": Color(0.92, 0.84, 0.52), 
	"block_green": Color(0.7, 0.85, 0.7), 
	"steel_green": Color(0.7, 0.85, 0.7), 
}

static var _mats: = {}


static func covers_building(name: String) -> bool:
	return BUILDING_MAP.has(name)


static func web_tex_path(path: String) -> String:

	const MARKER: = "res://assets/cc0/materials/"
	if path.begins_with(MARKER):
		return "res://assets/cc0/web_1k/" + path.substr(MARKER.length())
	return ""


static func material(id: String) -> StandardMaterial3D:
	if _mats.has(id):
		return _mats[id]
	var dir: = MAT_DIR + id + "/"
	var diff: = dir + "diff.jpg"
	var has_diff: = ResourceLoader.exists(diff)
	# Native falls back to web_1k too (rusty_metal_02 only ships there).
	if not has_diff:
		var alt: = web_tex_path(diff)
		has_diff = alt != "" and ResourceLoader.exists(alt)
	if not has_diff:
		return null
	var m: = StandardMaterial3D.new()
	m.albedo_texture = _tex(dir + "diff.jpg")
	var nrm: = _tex(dir + "nor_gl.jpg")
	if nrm:
		m.normal_enabled = true
		m.normal_texture = nrm
	var rough: = _tex(dir + "rough.jpg")
	if rough:
		m.roughness_texture = rough
	var ao: = _tex(dir + "ao.jpg")
	if ao:
		m.ao_enabled = true
		m.ao_texture = ao
		m.ao_light_affect = 0.5
	var metal: = _tex(dir + "metal.jpg")
	if metal:
		m.metallic = 1.0
		m.metallic_texture = metal
	elif ao == null or rough == null:
		var arm: = _tex(dir + "arm.jpg")
		if arm:
			if ao == null:
				m.ao_enabled = true
				m.ao_texture = arm
				m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			if rough == null:
				m.roughness_texture = arm
				m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			if metal == null:
				m.metallic = 1.0
				m.metallic_texture = arm
				m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = true
	_mats[id] = m
	return m


static func building_mat(name: String) -> StandardMaterial3D:
	if not BUILDING_MAP.has(name):
		return null
	var base: = material(str(BUILDING_MAP[name]))
	if base == null:
		return null
	var m: StandardMaterial3D = base.duplicate()
	var spec: Array = BuildingMaterials.SPECS[name]
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE / float(spec[0])
	if TINTS.has(name):
		m.albedo_color = TINTS[name]
	return m


static func ground_mat() -> StandardMaterial3D:
	var m: = material("forest_ground_04")
	if m == null:
		return null
	m = m.duplicate()
	m.uv1_scale = Vector3(MapLayout.GROUND_SIZE / 5.4, MapLayout.GROUND_SIZE / 5.4, 1)
	return m


static func road_mat(length: float = 12.0) -> StandardMaterial3D:
	var m: = material("asphalt_02")
	if m == null:
		return null
	m = m.duplicate()
	m.uv1_scale = Vector3(length / 12.0, 1, 1)
	return m


static func road_pad_mat() -> StandardMaterial3D:
	var m: = material("asphalt_02")
	if m == null:
		return null
	m = m.duplicate()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / 12.0
	return m




static func try_apply_ibl(env: Environment) -> void :
	if env == null:
		return
	if env.background_mode == Environment.BG_SKY and env.sky and env.sky.sky_material is ShaderMaterial:
		return
	var tex: = hdri_texture("phalzer_forest_01")
	if tex == null:
		return
	var sky: = Sky.new()
	var pan: = PanoramaSkyMaterial.new()
	pan.panorama = tex
	sky.sky_material = pan
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflection_source = Environment.REFLECTION_SOURCE_SKY


static func hdri_texture(id: String) -> Texture2D:
	return _tex(HDRI_DIR + id + "_1k.hdr")


static func place_camp_dressing(world: Node3D, c: Vector3) -> void :
	var root: = Node3D.new()
	root.name = "CC0Dressing"
	world.add_child(root)
	var gravel: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(14.0, 18.0)
	gravel.mesh = pm
	var gm: = material("Gravel015")
	if gm:
		gm = gm.duplicate()
		gm.uv1_scale = Vector3(14.0 / 4.0, 18.0 / 4.0, 1.0)
		gravel.material_override = gm
	gravel.position = c + Vector3(24, 0.02, 0)
	gravel.name = "cc0_gravel_apron"
	root.add_child(gravel)
	_place_model(world, root, "rock_moss_set_01", c + Vector3(-44, 0, -18), 0.4, 1.0, true)
	_place_model(world, root, "rock_moss_set_01", c + Vector3(-44, 0, 22), 2.1, 0.85, true)
	_place_model(world, root, "rock_07", c + Vector3(-40, 0, -36), 0.2, 1.2, true)
	_place_model(world, root, "rock_07", c + Vector3(36, 0, -40), 1.7, 1.0, true)
	_place_model(world, root, "rock_07", c + Vector3(38, 0, 40), 4.0, 1.15, true)
	_place_model(world, root, "barrel_03", c + Vector3(-9.2, 0, -16.5), 0.3, 1.0, true)
	_place_model(world, root, "barrel_03", c + Vector3(-8.4, 0, -17.4), 1.8, 1.0, true)
	_place_model(world, root, "barrel_03", c + Vector3(-15.2, 0, 16.8), 0.6, 1.0, true)
	_place_model(world, root, "wooden_crate_01", c + Vector3(-11.0, 0, -6.2), 0.15, 1.0, true)
	_place_model(world, root, "wooden_crate_01", c + Vector3(-13.4, 0, -9.5), 1.2, 1.0, true)
	_place_model(world, root, "wooden_crate_01", c + Vector3(-10.4, 0, -9.0), 2.4, 1.0, true)
	_place_stump(root, c + Vector3(-26, 0, -20), 0.28, 0.55)
	_place_stump(root, c + Vector3(18, 0, 22), 0.32, 0.45)
	_place_ruin(root, c + Vector3(-8, 0, -38), Vector3(2.4, 1.1, 1.2), 0.3)
	_place_ruin(root, c + Vector3(-5.5, 0, -39), Vector3(1.4, 0.7, 1.1), -0.4)
	_place_ruin(root, c + Vector3(10, 0, 38), Vector3(2.0, 0.9, 1.3), 0.5)


static func _place_model(world: Node3D, parent: Node3D, id: String, pos: Vector3, rot_y: float, scale: float, solid: bool) -> void :
	var path: = "%s%s/%s_1k.gltf" % [MODEL_DIR, id, id]
	var packed: = load(path) as PackedScene
	if packed == null:
		push_warning("ThemePBR: missing model %s" % path)
		return
	var o: Node3D = packed.instantiate()
	o.name = "cc0_%s_%d_%d" % [id, int(pos.x), int(pos.z)]
	o.position = pos
	o.rotation.y = rot_y
	o.scale = Vector3.ONE * scale
	parent.add_child(o)
	if solid and world.has_method("_add_collider"):
		world.call("_add_collider", o)
		_carve_nav(o)


static func _place_stump(parent: Node3D, pos: Vector3, radius: float, height: float) -> void :
	var mi: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 1.08
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	var mat: = material("bark_brown_02")
	if mat:
		mat = mat.duplicate()
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE / 0.8
		mi.material_override = mat
	mi.position = pos + Vector3(0, height * 0.5, 0)
	mi.name = "cc0_stump"
	parent.add_child(mi)


static func _place_ruin(parent: Node3D, pos: Vector3, size: Vector3, rot_y: float) -> void :
	var mi: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat: = material("rock_wall")
	if mat:
		mat = mat.duplicate()
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE / 2.0
		mi.material_override = mat
	mi.position = pos + Vector3(0, size.y * 0.5, 0)
	mi.rotation.y = rot_y
	mi.name = "cc0_ruin"
	parent.add_child(mi)


static func _tex(path: String) -> Texture2D:
	if OS.has_feature("web") or not ResourceLoader.exists(path):
		var alt: = web_tex_path(path)
		if alt != "" and ResourceLoader.exists(alt):
			path = alt
	if not ResourceLoader.exists(path):
		return null
	var cached: = load(path) as Texture2D
	if cached:
		return cached
	var img: = Image.new()
	if img.load(path) != OK:
		return null
	return ImageTexture.create_from_image(img)





static func _carve_nav(o: Node3D) -> void :
	for body in o.find_children("*", "StaticBody3D", false, false):
		var cs: CollisionShape3D = null
		if body.get_child_count() > 0:
			cs = body.get_child(0) as CollisionShape3D
		if cs == null or not (cs.shape is BoxShape3D):
			continue
		var sz: Vector3 = (cs.shape as BoxShape3D).size * o.scale
		var h: = maxf(sz.x, sz.z) * 0.5 + 0.5
		var ob: = NavigationObstacle3D.new()
		ob.name = "nav_carve"
		ob.avoidance_enabled = false
		ob.affect_navigation_mesh = true
		ob.height = 2.0
		ob.vertices = PackedVector3Array([Vector3( - h, 0, - h), Vector3(h, 0, - h), Vector3(h, 0, h), Vector3( - h, 0, h)])
		ob.position = cs.position * Vector3(1, 0, 1)
		ob.add_to_group("nav_source")
		o.add_child(ob)
