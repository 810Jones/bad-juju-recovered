class_name AnimLibrary
extends RefCounted






static var _real: = {}
static var _adapted: = {}


static func real_library(kind: String) -> AnimationLibrary:
	if not _real.has(kind):
		var path: String = AnimRoles.LIBS.get(kind, "")
		var lib: AnimationLibrary = null
		if path != "" and ResourceLoader.exists(path):
			lib = load(path) as AnimationLibrary
		_real[kind] = lib
	return _real[kind]



static func set_real_library(kind: String, lib: AnimationLibrary) -> void :
	_real[kind] = lib
	_adapted.clear()


static func clear_cache() -> void :
	_real.clear()
	_adapted.clear()



static func build(model_key: String, sk: Skeleton3D) -> Dictionary:
	var kind: = AnimRoles.kind_for(model_key)
	var lib: = AnimationLibrary.new()
	var sources: = {}
	for clip in ProceduralClips.clip_names(model_key):
		lib.add_animation(clip, ProceduralClips.get_clip(model_key, clip, sk))
	var real: = real_library(kind)
	var roles: = AnimRoles.roles(kind)
	for role in roles:
		var spec: Dictionary = roles[role]
		var a: Animation = null
		var clip_name: String = role
		if model_key == "survivor_f" and real and real.has_animation(role + "_f"):
			clip_name = role + "_f"
		if real and real.has_animation(clip_name):
			a = _adapt(kind, clip_name, real.get_animation(clip_name), sk)
			sources[role] = "mixamo"
		elif real and spec.has("alias") and real.has_animation(str(spec.alias.role)):

			a = _alias(kind, role, spec, real, sk)
			sources[role] = "mixamo"
		else:
			a = _placeholder(model_key, spec, sk)
			sources[role] = "placeholder:" + str(spec.ph)
		if lib.has_animation(role):
			lib.remove_animation(role)
		lib.add_animation(role, a)
	return {"lib": lib, "sources": sources}


static func _placeholder(model_key: String, spec: Dictionary, sk: Skeleton3D) -> Animation:
	var src: = ProceduralClips.get_clip(model_key, str(spec.ph), sk)
	var rate: = float(spec.get("ph_speed", 1.0))
	var want_loop: = bool(spec.get("loop", false))
	var is_loop: = src.loop_mode != Animation.LOOP_NONE
	if rate == 1.0 and want_loop == is_loop:
		return src
	var key: = "ph/%s/%s/%.2f/%s@%d" % [model_key, spec.ph, rate, want_loop, sk.get_instance_id()]
	if _adapted.has(key):
		return _adapted[key]
	var a: = _retime(src, rate)
	a.loop_mode = Animation.LOOP_LINEAR if want_loop else Animation.LOOP_NONE
	a.set_meta("placeholder", true)
	_adapted[key] = a
	return a



static func _retime(src: Animation, rate: float) -> Animation:
	var a: = Animation.new()
	var r: = absf(rate) if absf(rate) > 0.01 else 1.0
	a.length = src.length / r
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			var t: = (src.length - kt if rate < 0.0 else kt) / r
			a.track_insert_key(nt, t, src.track_get_key_value(ti, k))
	return a



static func _adapt(kind: String, role: String, src: Animation, sk: Skeleton3D) -> Animation:
	var hip: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin.length()
	var ref: = float(src.get_meta("hip_height", 0.0))
	if ref <= 0.0 or absf(hip / ref - 1.0) < 0.01:
		return src
	var key: = "%s/%s@%.4f" % [kind, role, hip]
	if _adapted.has(key):
		return _adapted[key]
	var a: Animation = src.duplicate(true)
	var s: = hip / ref
	var rest0: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin
	for ti in a.get_track_count():
		if a.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		for k in a.track_get_key_count(ti):
			var v: Vector3 = a.track_get_key_value(ti, k)

			a.track_set_key_value(ti, k, rest0 + (v - (src.get_meta("hip_rest", Vector3.ZERO) as Vector3)) * s)
	_adapted[key] = a
	return a


static func has_real(kind: String, role: String) -> bool:
	var real: = real_library(kind)
	if real == null:
		return false
	if real.has_animation(role):
		return true
	var spec: Dictionary = AnimRoles.roles(kind).get(role, {})
	return spec.has("alias") and real.has_animation(str(spec.alias.role))



static func _alias(kind: String, role: String, spec: Dictionary, real: AnimationLibrary, sk: Skeleton3D) -> Animation:
	var al: Dictionary = spec.alias
	var src_role: = str(al.role)
	var base: = _adapt(kind, src_role, real.get_animation(src_role), sk)
	var rate: = float(al.get("rate", 1.0))
	var trim: Array = al.get("trim", [])
	var want_loop: = bool(spec.get("loop", false))
	if rate == 1.0 and trim.is_empty() and (base.loop_mode != Animation.LOOP_NONE) == want_loop:
		return base
	var key: = "alias/%s/%s@%d" % [kind, role, sk.get_instance_id()]
	if _adapted.has(key):
		return _adapted[key]
	var cut: = base
	if trim.size() == 2:
		cut = _trim(base, float(trim[0]), float(trim[1]))
	var a: = _retime(cut, rate)
	a.loop_mode = Animation.LOOP_LINEAR if want_loop else Animation.LOOP_NONE
	for m in base.get_meta_list():
		a.set_meta(m, base.get_meta(m))
	if base.has_meta("authored_speed"):
		a.set_meta("authored_speed", float(base.get_meta("authored_speed")) * absf(rate))
	a.set_meta("alias_of", src_role)
	_adapted[key] = a
	return a



static func _trim(src: Animation, t0: float, t1: float) -> Animation:
	var a: = Animation.new()
	var e: = clampf(t1, t0 + 0.05, src.length)
	a.length = e - t0
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			if kt >= t0 - 0.0001 and kt <= e + 0.0001:
				a.track_insert_key(nt, kt - t0, src.track_get_key_value(ti, k))
	return a
