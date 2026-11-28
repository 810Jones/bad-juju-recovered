extends SceneTree
# One-shot packer: shrink Mixamo characters to glb and retarget clips onto the male rig.
# Source FBX stay in _mixamo-src (gitignored, excluded from the web pack).


const MALE_FBX: = "res://_mixamo-src/Ch01_male.fbx"
const FEMALE_FBX: = "res://_mixamo-src/Ch02_female.fbx"
const OUT_M: = "res://assets/chars/survivor/survivor_m.glb"
const OUT_F: = "res://assets/chars/survivor/survivor_f.glb"
const LIB_PATH: = "res://assets/anim/player.res"


func _init() -> void:
	_run()
	quit()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/chars/mixamo"))
	var male: Node = (load(MALE_FBX) as PackedScene).instantiate()
	var female: Node = (load(FEMALE_FBX) as PackedScene).instantiate()
	root.add_child(male)
	root.add_child(female)
	var sk_m: Skeleton3D = _skel(male)
	var sk_f: Skeleton3D = _skel(female)
	print("BONES male ", sk_m.get_bone_count(), " female ", sk_f.get_bone_count(), " first ", sk_m.get_bone_name(0))
	_shrink(male, "ch01")
	_shrink(female, "ch02")
	_write_glb(male, OUT_M)
	_write_glb(female, OUT_F)
	var lib: = AnimationLibrary.new()
	var roles: Dictionary = {
		"idle": "res://_mixamo-src/Basic_Locomotion_Pack/idle.fbx",
		"walk": "res://_mixamo-src/Basic_Locomotion_Pack/walking.fbx",
		"run": "res://_mixamo-src/Male_Locomotion_Pack/standard run.fbx",
		"sprint": "res://_mixamo-src/Male_Locomotion_Pack/standard run.fbx",
		"jump_up": "res://_mixamo-src/Basic_Locomotion_Pack/jump.fbx",
		"jump_air": "res://_mixamo-src/Action_Adventure_Pack/falling idle.fbx",
		"land": "res://_mixamo-src/Action_Adventure_Pack/hard landing.fbx",
		"strafe_l": "res://_mixamo-src/Basic_Locomotion_Pack/left strafe walking.fbx",
		"strafe_r": "res://_mixamo-src/Basic_Locomotion_Pack/right strafe walking.fbx",
		"turn_l": "res://_mixamo-src/Basic_Locomotion_Pack/left turn 90.fbx",
		"turn_r": "res://_mixamo-src/Basic_Locomotion_Pack/right turn 90.fbx",
		"aim_pistol": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol idle.fbx",
		"aim_pistol_move": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol walk.fbx",
		"pistol_run": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol run.fbx",
		"pistol_back": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol walk backward.fbx",
		"pistol_strafe": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol strafe.fbx",
		"pistol_strafe_r": "res://_mixamo-src/Pistol_Handgun_Locomotion_Pack/pistol strafe (2).fbx",
		"melee_swing": "res://_mixamo-src/Lite_Sword_and_Shield_Pack/sword and shield attack.fbx",
		"melee_blade": "res://_mixamo-src/Lite_Sword_and_Shield_Pack/sword and shield attack (2).fbx",
		"gesture_nod": "res://_mixamo-src/Gestures_Pack_Basic/head nod yes.fbx",
		"gesture_ack": "res://_mixamo-src/Gestures_Pack_Basic/acknowledging.fbx",
		"gesture_think": "res://_mixamo-src/Gestures_Pack_Basic/thoughtful head shake.fbx",
		"gesture_shake": "res://_mixamo-src/Gestures_Pack_Basic/shaking head no.fbx",
		"yell": "res://_mixamo-src/Gestures_Pack_Basic/angry gesture.fbx",
		"talk": "res://_mixamo-src/Gestures_Pack_Basic/acknowledging.fbx",
		"idle_f": "res://_mixamo-src/Female_Locomotion_Pack/idle.fbx",
		"walk_f": "res://_mixamo-src/Female_Locomotion_Pack/walking.fbx",
		"run_f": "res://_mixamo-src/Female_Locomotion_Pack/running.fbx",
		"jump_up_f": "res://_mixamo-src/Female_Locomotion_Pack/jump.fbx",
		"strafe_l_f": "res://_mixamo-src/Female_Locomotion_Pack/left strafe walk.fbx",
		"strafe_r_f": "res://_mixamo-src/Female_Locomotion_Pack/right strafe walk.fbx",
	}
	for role in roles:
		var anim: Animation = _take(str(roles[role]), sk_m)
		if anim == null:
			print("MISS ", role)
			continue
		anim.loop_mode = Animation.LOOP_LINEAR if role in ["idle", "walk", "run", "sprint", "jump_air", "strafe_l", "strafe_r", "aim_pistol", "aim_pistol_move", "pistol_run", "pistol_back", "pistol_strafe", "pistol_strafe_r", "idle_f", "walk_f", "run_f", "strafe_l_f", "strafe_r_f"] else Animation.LOOP_NONE
		lib.add_animation(role, anim)
		print("CLIP ", role, " ", snapped(anim.length, 0.01), " tracks ", anim.get_track_count())
	_add_all(lib, sk_m)
	var err: = ResourceSaver.save(lib, LIB_PATH, ResourceSaver.FLAG_COMPRESS)
	print("LIB ", err, " ", lib.get_animation_list().size())
	male.free()
	female.free()


func _skel(n: Node) -> Skeleton3D:
	var found: Array = n.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if found.size() else null


func _shrink(n: Node, tag: String) -> void:
	var i: = 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(s)
			if mat == null:
				continue
			var copy: Material = mat.duplicate()
			_shrink_mat(copy, "%s_%d_%d" % [tag, i, s])
			mesh.surface_set_material(s, copy)
		i += 1


func _shrink_mat(mat: Material, tag: String) -> void:
	if mat is StandardMaterial3D:
		var sm: StandardMaterial3D = mat
		sm.albedo_texture = _small(sm.albedo_texture, tag + "_alb")
		sm.normal_texture = _small(sm.normal_texture, tag + "_nor")
	elif mat is BaseMaterial3D:
		var bm: BaseMaterial3D = mat
		bm.albedo_texture = _small(bm.albedo_texture, tag + "_alb")


func _small(tex: Texture2D, tag: String) -> Texture2D:
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	var cap: = 512
	if img.get_width() > cap or img.get_height() > cap:
		img.resize(cap, cap, Image.INTERPOLATE_LANCZOS)
	var path: = "res://assets/chars/mixamo/%s.png" % tag
	print("TEX ", tag, " ", img.get_width())
	return ImageTexture.create_from_image(img)


func _write_glb(n: Node, path: String) -> void:
	var sk: Skeleton3D = _skel(n)
	if sk:
		sk.name = "Skeleton3D"
	var doc: = GLTFDocument.new()
	var state: = GLTFState.new()
	doc.append_from_scene(n, state)
	var err: = doc.write_to_filesystem(state, path)
	print("GLB ", path, " ", err)


func _take(path: String, dst: Skeleton3D) -> Animation:
	if not ResourceLoader.exists(path):
		return null
	var inst: Node = (load(path) as PackedScene).instantiate()
	var found: Array = inst.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = found[0] as AnimationPlayer if found.size() else null
	if ap == null or ap.get_animation_list().is_empty():
		inst.free()
		return null
	var best: Animation = null
	for name in ap.get_animation_list():
		var a: Animation = ap.get_animation(name)
		if best == null or a.length > best.length:
			best = a
	var out: = _remap(best, dst)
	inst.free()
	return out


func _remap(src: Animation, dst: Skeleton3D) -> Animation:
	var out: = Animation.new()
	out.length = src.length
	out.loop_mode = src.loop_mode
	for ti in src.get_track_count():
		var bone: = _bone(str(src.track_get_path(ti)), dst)
		if bone == "":
			continue
		var nt: = out.add_track(src.track_get_type(ti))
		out.track_set_path(nt, NodePath("Skeleton3D:" + bone))
		for k in src.track_get_key_count(ti):
			out.track_insert_key(nt, src.track_get_key_time(ti, k), src.track_get_key_value(ti, k))
	var hip: = dst.find_bone("Hips")
	if hip < 0:
		hip = dst.find_bone("mixamorig:Hips")
	if hip >= 0:
		out.set_meta("hip_height", dst.get_bone_rest(hip).origin.length())
		out.set_meta("hip_rest", dst.get_bone_rest(hip).origin)
	out.set_meta("source", "mixamo")
	return out


func _semantic(bone: String) -> String:
	if bone.contains(":"):
		bone = bone.get_slice(":", bone.get_slice_count(":") - 1)
	if bone.begins_with("mixamorig"):
		var cut: = bone.find("_")
		if cut >= 0:
			return bone.substr(cut + 1)
	return bone


func _bone(path: String, dst: Skeleton3D) -> String:
	var want: = _semantic(path)
	for i in dst.get_bone_count():
		if _semantic(dst.get_bone_name(i)) == want:
			return dst.get_bone_name(i)
	return ""


func _add_all(lib: AnimationLibrary, dst: Skeleton3D) -> void:
	# Pack folders only. Loose root FBX and the character files are not part of this set.
	var da: = DirAccess.open("res://_mixamo-src")
	if da == null:
		return
	da.list_dir_begin()
	var name: = da.get_next()
	while name != "":
		if not name.begins_with(".") and da.current_is_dir():
			var sub: = DirAccess.open("res://_mixamo-src".path_join(name))
			if sub:
				_walk(sub, "res://_mixamo-src".path_join(name), lib, dst)
		name = da.get_next()


func _walk(da: DirAccess, dir: String, lib: AnimationLibrary, dst: Skeleton3D) -> void:
	da.list_dir_begin()
	var name: = da.get_next()
	while name != "":
		if name.begins_with("."):
			name = da.get_next()
			continue
		var path: = dir.path_join(name)
		if da.current_is_dir():
			var sub: = DirAccess.open(path)
			if sub:
				_walk(sub, path, lib, dst)
		elif name.get_extension().to_lower() == "fbx" and not name.begins_with("Ch0"):
			var clip: = _clean(name.get_basename())
			if lib.has_animation(clip):
				clip = dir.get_file().to_lower() + "_" + clip
			if not lib.has_animation(clip):
				var anim: = _take(path, dst)
				if anim and anim.get_track_count() > 0:
					var low: = clip
					if low.contains("idle") or low.contains("walk") or low.contains("run") or low.contains("strafe") or low.contains("sneak"):
						anim.loop_mode = Animation.LOOP_LINEAR
					lib.add_animation(clip, anim)
					print("EXTRA ", clip, " ", anim.get_track_count())
		name = da.get_next()


func _clean(raw: String) -> String:
	var s: = raw.to_lower().replace("mixamo.com", "")
	s = s.replace("(", "").replace(")", "")
	s = s.replace("-", " ").strip_edges()
	var parts: = s.split(" ", false)
	return "_".join(parts)
