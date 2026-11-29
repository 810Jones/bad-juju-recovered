class_name MixamoCharacter
extends Node3D
# Spawns a rigged character, retargets clips onto its skeleton, and plays them.




const MODELS: = {

	"zombie_walker_gaunt": preload("res://assets/chars/custom/zombie_walker_gaunt.glb"), 
	"zombie_brute_heavy": preload("res://assets/chars/custom/zombie_brute_heavy.glb"), 
	"zombie_runner_lean": preload("res://assets/chars/custom/zombie_runner_lean.glb"), 
	"zombie_spitter_bloat": preload("res://assets/chars/custom/zombie_spitter_bloat.glb"), 
	"zombie_boss_titan": preload("res://assets/chars/custom/zombie_boss_titan.glb"), 

	"survivor_m": preload("res://assets/chars/survivor/survivor_m.glb"), 
	"survivor_f": preload("res://assets/chars/survivor/survivor_f.glb"), 
	"agent_jones": preload("res://assets/chars/jones/agent_jones.scn"), 
}



# Past this distance the character uses a 256px copy. The imported textures stay full size up close.
const FAR_LOD_M: = 12.0
static var _far_tex: = {}


const LAZY_MODELS: = {
	"zombie_romero": "res://assets/chars/menu_zombies/zombie_romero.scn", 
	"zombie_girl": "res://assets/chars/menu_zombies/zombie_girl.scn", 
}

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var current_anim: = ""
var model_key: = ""
var sources: = {}
var animating: = true
var height: = 1.8
var _hit_materials: Array[StandardMaterial3D] = []
var _hit_colors: Array[Color] = []


func setup(p_model_key: String, target_height: = 1.8) -> void :
	model_key = p_model_key
	model = (MODELS[model_key] if MODELS.has(model_key) else load(LAZY_MODELS[model_key])).instantiate()
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false)

	if skeleton.get_parent() != model:
		var rest: = skeleton.transform
		var wrap: = skeleton.get_parent() as Node3D
		while wrap != model:
			rest = wrap.transform * rest
			wrap = wrap.get_parent() as Node3D
		skeleton.reparent(model, false)
		skeleton.transform = rest
	var aabb: = AABB()
	var first: = true
	var meshes: Array[MeshInstance3D] = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(mi)
		var xf: Transform3D = mi.transform
		var p: = mi.get_parent() as Node3D
		while p != null and p != model:
			xf = p.transform * xf
			p = p.get_parent() as Node3D
		var a: AABB = xf * mi.get_aabb()
		aabb = a if first else aabb.merge(a)
		first = false
	for mi in meshes:
		_solidify_mesh(mi)
		_add_far_lod(mi)
	height = target_height
	model.scale = Vector3.ONE * (target_height / maxf(aabb.size.y, 0.01))
	var rip: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	if rip:
		rip.queue_free()
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.root_node = NodePath("..")
	animating = AnimRoles.animation_enabled()
	if not animating:
		anim.active = false
		anim.add_animation_library("", AnimationLibrary.new())
		return
	var built: = AnimLibrary.build(model_key, skeleton)
	sources = built.sources
	anim.add_animation_library("", built.lib)



# The male survivor imported with albedo alpha 0.8 and ALPHA_DEPTH_PRE_PASS
# on body, shirt, pants and shoes, so the player read as a ghost. Hair and
# lashes keep a scissor. Body parts are forced opaque with alpha 1.
func _solidify_mesh(mi: MeshInstance3D) -> void:
	var keep: = _keeps_alpha(String(mi.name))
	if mi.material_override is StandardMaterial3D:
		var over: StandardMaterial3D = (mi.material_override as StandardMaterial3D).duplicate()
		_solidify_mat(over, keep)
		mi.material_override = over
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var src: Material = mi.get_active_material(i)
		if src is StandardMaterial3D:
			var d: StandardMaterial3D = src.duplicate()
			_solidify_mat(d, keep)
			mi.set_surface_override_material(i, d)


func _keeps_alpha(mesh_name: String) -> bool:
	var n: = mesh_name.to_lower()
	return n.find("lash") >= 0 or n.find("hair") >= 0


func _solidify_mat(m: StandardMaterial3D, keep_alpha: bool) -> void:
	var c: = m.albedo_color
	c.a = 1.0
	m.albedo_color = c
	if keep_alpha:
		if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
		m.proximity_fade_enabled = false


func _add_far_lod(src: MeshInstance3D) -> void:
	if src.mesh == null or src.get_parent() == null:
		return
	var far: MeshInstance3D = src.duplicate()
	far.name = String(src.name) + "Far"
	src.visibility_range_end = FAR_LOD_M + 2.0
	src.visibility_range_end_margin = 2.0
	far.visibility_range_begin = FAR_LOD_M
	far.visibility_range_begin_margin = 2.0
	far.visibility_range_end = 0.0
	src.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	far.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_apply_far_textures(far)
	src.get_parent().add_child(far)


func _apply_far_textures(mi: MeshInstance3D) -> void:
	if mi.material_override is BaseMaterial3D:
		var over: BaseMaterial3D = (mi.material_override as BaseMaterial3D).duplicate()
		_shrink_mat(over)
		mi.material_override = over
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var mat: Material = mi.mesh.surface_get_material(i)
		if mat is BaseMaterial3D:
			var copy: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
			_shrink_mat(copy)
			mi.set_surface_override_material(i, copy)


func _shrink_mat(m: BaseMaterial3D) -> void:
	if m.albedo_texture:
		m.albedo_texture = _far_texture(m.albedo_texture)
	if m.normal_enabled and m.normal_texture:
		m.normal_texture = _far_texture(m.normal_texture)
	if m.roughness_texture:
		m.roughness_texture = _far_texture(m.roughness_texture)


func _far_texture(tex: Texture2D) -> Texture2D:
	var key: = tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _far_tex.has(key):
		return _far_tex[key]
	var img: = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	if img.get_width() > 256 or img.get_height() > 256:
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var small: = ImageTexture.create_from_image(img)
	_far_tex[key] = small
	return small


func play(anim_name: String, speed: = 1.0) -> void :
	if not animating or not anim.has_animation(anim_name):
		return
	if current_anim != anim_name:
		anim.play(anim_name, 0.15)
		current_anim = anim_name
	anim.speed_scale = speed


func play_once(anim_name: String, speed: = 1.0) -> void :
	if not animating or not anim.has_animation(anim_name):
		return
	anim.play(anim_name, 0.1)
	anim.speed_scale = speed
	current_anim = anim_name




func hold_frame(anim_name: String, at: = 0.0) -> void :
	if not animating or not anim.has_animation(anim_name):
		return
	anim.play(anim_name, 0.0)
	anim.seek(at, true)
	anim.speed_scale = 0.0
	current_anim = anim_name


func is_done() -> bool:
	return not anim.is_playing()


func set_material(m: Material) -> void :
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


func set_tint(c: Color) -> void :
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(i)
			if src is StandardMaterial3D:
				var d: StandardMaterial3D = src.duplicate()
				d.albedo_color = c
				mi.set_surface_override_material(i, d)


func set_emission(c: Color) -> void :


	if _hit_materials.is_empty():
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var source: Material = mi.get_active_material(i)
				if source is StandardMaterial3D:
					var local: StandardMaterial3D = source.duplicate()
					local.emission_enabled = false
					mi.set_surface_override_material(i, local)
					_hit_materials.append(local)
					_hit_colors.append(local.albedo_color)
	for i in _hit_materials.size():
		_hit_materials[i].albedo_color = _hit_colors[i] if c == Color.BLACK else _hit_colors[i].lerp(Color("ed624c"), 0.65)
