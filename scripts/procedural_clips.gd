class_name ProceduralClips
extends RefCounted






const Bones: = preload("res://scripts/bones.gd")
const FPS: = 20.0
const DEG: = PI / 180.0
const LOOPING: = ["walk", "run", "idle", "strafe", "crouch_idle", "crouch_walk", "jump", "swim", "tread", "drown", "downed", 
	"downed_crawl", "revive_helper", "limp", "limp_idle", "carry", "drag", "wade"]
const LENGTHS: = {"walk": 1.0, "run": 0.6, "idle": 3.2, "attack": 1.0, "kick": 1.2, "headbutt": 1.0, "transition": 1.6, 
	"scream": 2.0, "hit": 0.5, "standup": 2.4, "death": 1.8, "death_b": 1.8, "death_c": 1.8}


const PLACEHOLDER_LENGTHS: = {"strafe": 0.9, "crouch_idle": 3.2, "crouch_walk": 1.2, "jump": 0.6, "land": 0.4, "swim": 1.4, 
	"tread": 2.0, "drown": 1.0, "downed_fall": 1.2, "downed": 2.0, "downed_crawl": 1.4, "revive_helper": 2.0, "build": 1.0, 
	"terminal": 1.2, "wave": 2.0, "cheer": 2.0, "point": 1.6, "salute": 2.0, "dance": 4.0, "taunt": 2.2, "clap": 2.0, 
	"victory": 2.4, 

	"chop": 1.0, "slash": 0.6, "med": 1.6, "eat": 1.6, "drink": 1.6, "vault": 0.7, "climb_out": 1.2, "gasp": 1.2, 
	"limp": 1.2, "limp_idle": 3.0, "carry": 2.0, "drag": 1.4, "refuel": 2.0, "wade": 1.4, "climb_window": 1.8, 
	"spit": 1.0, "grab": 1.4, "shove": 0.9}
const ENVELOPED: = ["build", "terminal", "wave", "cheer", "point", "salute", "dance", "taunt", "clap", "victory", 
	"med", "eat", "drink", "gasp", "refuel", "spit", "grab", "shove", "slash", "chop"]
const ZOMBIE_CLIPS: = ["walk", "run", "idle", "attack", "kick", "headbutt", "transition", "scream", "hit", "standup", "death", 
	"death_b", "death_c"]


static var _cache: = {}


static func clip_names(model_key: String) -> Array:
	if model_key.begins_with("zombie"):
		return ZOMBIE_CLIPS
	return ["idle", "walk", "run", "death"]


static func length_of(clip: String) -> float:
	return float(LENGTHS.get(clip, PLACEHOLDER_LENGTHS.get(clip, 1.0)))


static func has_clip(clip: String) -> bool:
	return LENGTHS.has(clip) or PLACEHOLDER_LENGTHS.has(clip)


static func get_clip(model_key: String, clip: String, skeleton: Skeleton3D) -> Animation:
	var key: = model_key + "/" + clip + "@" + skeleton.get_bone_name(0)
	if _cache.has(key):
		return _cache[key]
	var a: = _bake(model_key.begins_with("zombie"), clip, skeleton)
	_cache[key] = a
	return a


static func _bake(zombie: bool, clip: String, sk: Skeleton3D) -> Animation:
	var count: = sk.get_bone_count()
	var rest_g: Array[Basis] = []
	for i in count:
		var p: = sk.get_bone_parent(i)
		var local: = sk.get_bone_rest(i).basis
		rest_g.append(local if p < 0 else rest_g[p] * local)





	var up: = - rest_g[Bones.find(sk, "LeftUpLeg")].y.normalized()
	var left: = rest_g[Bones.find(sk, "LeftArm")].y.normalized()
	left = (left - up * left.dot(up)).normalized()
	var frame: = Basis(left, up, left.cross(up))
	var frame_inv: = frame.inverse()
	var drops: = {}
	for side in ["Left", "Right"]:
		var dir: = rest_g[Bones.find(sk, side + "Arm")].y.normalized()
		var drop: = Basis(Quaternion(dir, - up)) if dir.dot( - up) < 0.999 else Basis.IDENTITY
		drops[side + "Arm"] = drop
		drops[side + "ForeArm"] = drop
	var length: = length_of(clip)
	var a: = Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
	var tracks: = {}
	var hips_track: = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hips_track, NodePath("Skeleton3D:" + Bones.rig("Hips")))
	var hips_rest: = sk.get_bone_rest(0).origin
	var frames: = int(ceil(length * FPS))
	for f in frames + 1:
		var t: = minf(f / FPS, length)
		var pose: = _pose(zombie, clip, t, length)
		var deltas: Dictionary = pose.rot

		for arm in ["LeftArm", "RightArm"]:
			if not deltas.has(arm):
				deltas[arm] = Basis.IDENTITY
		for short in deltas:
			var bone: = Bones.find(sk, short)
			if bone < 0:
				continue
			if not tracks.has(short):
				var ti: = a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(ti, NodePath("Skeleton3D:" + Bones.rig(short)))
				tracks[short] = ti
			var p: = sk.get_bone_parent(bone)
			var parent_rest: Basis = rest_g[p] if p >= 0 else Basis.IDENTITY

			var delta: Basis = frame * (deltas[short] as Basis) * frame_inv


			if short.ends_with("ForeArm"):
				delta = drops[short].inverse() * delta * drops[short]
			elif drops.has(short):
				delta = delta * drops[short]
			var local: Basis = parent_rest.inverse() * delta * rest_g[bone]
			a.rotation_track_insert_key(tracks[short], t, local.get_rotation_quaternion())

		a.position_track_insert_key(hips_track, t, hips_rest + frame * (pose.hips as Vector3) * absf(hips_rest.dot(up)))
	return a


static func _x(deg: float) -> Basis:
	return Basis(Vector3.RIGHT, deg * DEG)


static func _y(deg: float) -> Basis:
	return Basis(Vector3.UP, deg * DEG)


static func _z(deg: float) -> Basis:
	return Basis(Vector3.BACK, deg * DEG)




static func _pose(zombie: bool, clip: String, t: float, length: float) -> Dictionary:
	var r: = {}
	var hips: = Vector3.ZERO
	var ph: = t / length * TAU
	var u: = t / length
	match clip:
		"idle":
			var b: = sin(ph)
			r["Spine1"] = _x(1.5 + 1.5 * b)
			r["Head"] = _x(-1.5 * b) * _y(2.0 * sin(ph * 0.5))
			for side in ["Left", "Right"]:
				var s: = 1.0 if side == "Left" else -1.0
				r[side + "Arm"] = _z(s * (8.0 + 1.0 * b))
				r[side + "ForeArm"] = _x(-8.0)
			hips.y = -0.004 * b
		"walk", "run":
			var run: = clip == "run"
			var swing: = (48.0 if run else (24.0 if zombie else 28.0)) * sin(ph)
			var knee_l: = maxf(0.0, cos(ph)) * (80.0 if run else 38.0)
			var knee_r: = maxf(0.0, - cos(ph)) * (80.0 if run else 38.0)
			r["LeftUpLeg"] = _x( - swing)
			r["RightUpLeg"] = _x(swing)
			r["LeftLeg"] = _x(knee_l)
			r["RightLeg"] = _x(knee_r)
			r["LeftFoot"] = _x( - knee_l * 0.3)
			r["RightFoot"] = _x( - knee_r * 0.3)
			var lean: = 14.0 if run else (10.0 if zombie else 3.0)
			r["Spine"] = _x(lean) * _y(6.0 * sin(ph))
			r["Spine2"] = _y(-6.0 * sin(ph))
			r["Head"] = _x( - lean * 0.5) * (_z(10.0 * sin(ph * 0.5)) if zombie else Basis.IDENTITY)
			if zombie:
				var out: = 8.0 * sin(ph)
				r["LeftArm"] = _x(-75.0 - out)
				r["RightArm"] = _x(-80.0 + out)
				r["LeftForeArm"] = _x(-18.0)
				r["RightForeArm"] = _x(-14.0)
			else:
				var arms: = (55.0 if run else 26.0) * sin(ph)
				r["LeftArm"] = _z(8.0) * _x(arms)
				r["RightArm"] = _z(-8.0) * _x( - arms)
				r["LeftForeArm"] = _x( - (85.0 if run else 14.0))
				r["RightForeArm"] = _x( - (85.0 if run else 14.0))
			hips.y = - (0.05 if run else 0.025) * absf(sin(ph))
			hips.x = 0.01 * sin(ph)
		"attack":
			var wind: = sin(clampf(u / 0.4, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((u - 0.4) / 0.2, 0.0, 1.0))
			var strike: = sin(clampf((u - 0.4) / 0.6, 0.0, 1.0) * PI)
			r["Spine"] = _x(-14.0 * wind + 24.0 * strike)
			r["LeftArm"] = _x(-95.0 + 20.0 * wind - 25.0 * strike)
			r["RightArm"] = _x(-95.0 + 20.0 * wind - 25.0 * strike)
			r["LeftForeArm"] = _x(-30.0 + 30.0 * strike)
			r["RightForeArm"] = _x(-30.0 + 30.0 * strike)
			r["Head"] = _x(-8.0 * wind + 14.0 * strike)
			hips.z = 0.03 * strike
		"kick":
			var k: = sin(clampf(u, 0.0, 1.0) * PI)
			r["RightUpLeg"] = _x(-80.0 * k)
			r["RightLeg"] = _x(20.0 * k)
			r["LeftUpLeg"] = _x(8.0 * k)
			r["Spine"] = _x(-18.0 * k)
			r["LeftArm"] = _x(-40.0 * k)
			r["RightArm"] = _x(20.0 * k)
		"headbutt":
			var w: = clampf(u / 0.5, 0.0, 1.0)
			var s: = clampf((u - 0.5) / 0.2, 0.0, 1.0) * (1.0 - clampf((u - 0.7) / 0.3, 0.0, 1.0))
			r["Spine"] = _x(-12.0 * sin(w * PI * 0.5) * (1.0 - s) + 30.0 * s)
			r["Neck"] = _x(-14.0 * sin(w * PI * 0.5) * (1.0 - s) + 30.0 * s)
			r["Head"] = _x(20.0 * s)
		"transition":
			var e: = 1.0 - u
			r["Spine"] = _x(45.0 * e)
			r["Spine1"] = _x(25.0 * e)
			r["Head"] = _x(-30.0 * e)
			r["LeftUpLeg"] = _x(-45.0 * e)
			r["RightUpLeg"] = _x(-45.0 * e)
			r["LeftLeg"] = _x(60.0 * e)
			r["RightLeg"] = _x(60.0 * e)
			r["LeftArm"] = _x(-60.0 * e)
			r["RightArm"] = _x(-60.0 * e)
			hips.y = -0.25 * e
		"scream":
			var s: = sin(clampf(u, 0.0, 1.0) * PI)
			r["Spine"] = _x(-18.0 * s)
			r["Spine2"] = _x(-12.0 * s)
			r["Head"] = _x(-35.0 * s)
			r["LeftArm"] = _z(50.0 * s)
			r["RightArm"] = _z(-50.0 * s)
			r["LeftForeArm"] = _x(-40.0 * s)
			r["RightForeArm"] = _x(-40.0 * s)
		"hit":
			var s: = sin(clampf(u, 0.0, 1.0) * PI)
			r["Spine"] = _x(-14.0 * s)
			r["Spine2"] = _x(-10.0 * s)
			r["Head"] = _x(-22.0 * s) * _z(10.0 * s)
			r["LeftArm"] = _x(-20.0 * s)
			r["RightArm"] = _x(-20.0 * s)
			hips.z = -0.03 * s
		"death", "standup":

			var f: = clampf(u, 0.0, 1.0)
			f = f * f * (3.0 - 2.0 * f)
			if clip == "standup":
				f = 1.0 - f
			r["Hips"] = _x(-88.0 * f)
			r["Spine1"] = _x(-8.0 * f)
			r["Head"] = _x(-15.0 * f)
			r["LeftUpLeg"] = _x(-10.0 * f)
			r["RightUpLeg"] = _x(-18.0 * f)
			r["LeftLeg"] = _x(20.0 * f)
			r["RightLeg"] = _x(30.0 * f)
			r["LeftArm"] = _z(35.0 * f)
			r["RightArm"] = _z(-35.0 * f)
			hips.y = -0.9 * f
			hips.z = -0.15 * f
	var more: = _placeholder_pose(clip, t, length)
	if not more.is_empty():
		r = more.rot
		hips = more.hips
	if not r.has("Hips"):
		r["Hips"] = Basis.IDENTITY
	return {"rot": r, "hips": hips}


static func _w(b: Basis, e: float) -> Basis:
	return Basis(Quaternion.IDENTITY.slerp(b.get_rotation_quaternion(), clampf(e, 0.0, 1.0)))




static func _placeholder_pose(clip: String, t: float, length: float) -> Dictionary:
	if not PLACEHOLDER_LENGTHS.has(clip) and clip not in ["death_b", "death_c"]:
		return {}
	var r: = {}
	var hips: = Vector3.ZERO
	var ph: = t / length * TAU
	var u: = t / length
	var f: = clampf(u, 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	match clip:
		"strafe":
			var s: = sin(ph)
			r["LeftUpLeg"] = _z(14.0 * s)
			r["RightUpLeg"] = _z(14.0 * s)
			r["LeftLeg"] = _x(maxf(0.0, cos(ph)) * 30.0)
			r["RightLeg"] = _x(maxf(0.0, - cos(ph)) * 30.0)
			r["LeftArm"] = _z(10.0)
			r["RightArm"] = _z(-10.0)
			hips.x = 0.02 * s
			hips.y = -0.02 * absf(s)
		"crouch_idle", "crouch_walk", "revive_helper":
			var b: = sin(ph)
			var sw: = 18.0 * sin(ph) if clip == "crouch_walk" else 0.0
			r["LeftUpLeg"] = _x(-70.0 - sw)
			r["RightUpLeg"] = _x(-70.0 + sw)
			r["LeftLeg"] = _x(100.0)
			r["RightLeg"] = _x(100.0)
			r["LeftFoot"] = _x(-30.0)
			r["RightFoot"] = _x(-30.0)
			r["Spine"] = _x(22.0 + 1.5 * b)
			r["Head"] = _x(-15.0)
			r["LeftArm"] = _z(10.0) * _x(-25.0)
			r["RightArm"] = _z(-10.0) * _x(-25.0)
			r["LeftForeArm"] = _x(-30.0)
			r["RightForeArm"] = _x(-30.0)
			hips.y = -0.3
			if clip == "revive_helper":
				r["RightUpLeg"] = _x(5.0)
				r["RightLeg"] = _x(115.0)
				r["Spine"] = _x(35.0)
				r["LeftArm"] = _x(-60.0 + 10.0 * sin(ph * 2.0))
				r["RightArm"] = _x(-60.0 - 10.0 * sin(ph * 2.0))
				hips.y = -0.38
		"jump":
			r["LeftUpLeg"] = _x(-35.0)
			r["RightUpLeg"] = _x(-30.0)
			r["LeftLeg"] = _x(60.0)
			r["RightLeg"] = _x(55.0)
			r["LeftArm"] = _z(40.0) * _x(-30.0)
			r["RightArm"] = _z(-40.0) * _x(-30.0)
			r["Spine"] = _x(8.0)
		"land":
			var k: = sin(f * PI)
			r["LeftUpLeg"] = _x(-40.0 * k)
			r["RightUpLeg"] = _x(-40.0 * k)
			r["LeftLeg"] = _x(70.0 * k)
			r["RightLeg"] = _x(70.0 * k)
			r["Spine"] = _x(15.0 * k)
			hips.y = -0.15 * k
		"swim":
			var c: = cos(ph)
			r["Hips"] = _x(70.0)
			r["Head"] = _x(-55.0)
			r["Neck"] = _x(-15.0)
			for side in ["Left", "Right"]:
				var s: = 1.0 if side == "Left" else -1.0
				r[side + "Arm"] = _z(s * (25.0 + 45.0 * maxf(0.0, sin(ph)))) * _x(-150.0 + 40.0 * c)
				r[side + "ForeArm"] = _x(-20.0 - 30.0 * maxf(0.0, - sin(ph)))
				r[side + "UpLeg"] = _x(s * 15.0 * sin(ph * 2.0))
				r[side + "Leg"] = _x(30.0 + 20.0 * sin(ph * 2.0 + s))
		"tread":
			for side in ["Left", "Right"]:
				var s: = 1.0 if side == "Left" else -1.0
				r[side + "Arm"] = _z(s * (55.0 + 10.0 * sin(ph * 2.0))) * _x(-20.0)
				r[side + "ForeArm"] = _x(-30.0 + 10.0 * cos(ph * 2.0))
				r[side + "UpLeg"] = _x(-30.0 + s * 20.0 * sin(ph))
				r[side + "Leg"] = _x(60.0 + s * 25.0 * cos(ph))
			hips.y = 0.01 * sin(ph * 2.0)
		"drown":
			for side in ["Left", "Right"]:
				var s: = 1.0 if side == "Left" else -1.0
				r[side + "Arm"] = _z(s * (150.0 + 20.0 * sin(ph + s)))
				r[side + "ForeArm"] = _x(-40.0 + 30.0 * sin(ph * 2.0 + s))
				r[side + "UpLeg"] = _x(-20.0 + s * 30.0 * sin(ph * 2.0))
				r[side + "Leg"] = _x(50.0 + s * 30.0 * cos(ph * 2.0))
			r["Head"] = _x(-35.0)
			r["Spine"] = _x(-10.0 + 8.0 * sin(ph))
			hips.y = 0.03 * sin(ph * 2.0)
		"downed_fall", "downed", "downed_crawl":
			var g: = f if clip == "downed_fall" else 1.0
			var reach: = 10.0 * sin(ph) if clip == "downed" else (35.0 * sin(ph) if clip == "downed_crawl" else 0.0)
			r["Hips"] = _x(82.0 * g)
			r["Head"] = _x(-55.0 * g)
			r["LeftArm"] = _x(-140.0 * g + reach)
			r["RightArm"] = _x(-140.0 * g - reach)
			r["LeftForeArm"] = _x(-20.0 * g)
			r["RightForeArm"] = _x(-20.0 * g)
			r["LeftUpLeg"] = _x(-10.0 * g + (20.0 * sin(ph) if clip == "downed_crawl" else 0.0))
			r["RightUpLeg"] = _x(-5.0 * g - (20.0 * sin(ph) if clip == "downed_crawl" else 0.0))
			r["LeftLeg"] = _x(25.0 * g)
			r["RightLeg"] = _x(10.0 * g)
			hips.y = -0.85 * g
			hips.z = 0.2 * g
		"death_b":
			r["Hips"] = _x(86.0 * f)
			r["Head"] = _x(-20.0 * f) * _y(40.0 * f)
			r["LeftArm"] = _x(-120.0 * f)
			r["RightArm"] = _z(-30.0 * f)
			r["LeftUpLeg"] = _x(-15.0 * f)
			r["RightLeg"] = _x(35.0 * f)
			hips.y = -0.9 * f
			hips.z = 0.25 * f
		"death_c":
			r["Hips"] = _z(-80.0 * f) * _x(-20.0 * f)
			r["Spine"] = _z(-12.0 * f)
			r["LeftArm"] = _z(70.0 * f)
			r["RightArm"] = _z(-20.0 * f)
			r["LeftLeg"] = _x(40.0 * f)
			r["RightLeg"] = _x(15.0 * f)
			hips.y = -0.88 * f
			hips.x = 0.22 * f
		"build":
			var k: = sin(ph)
			r["Spine"] = _x(18.0)
			r["RightArm"] = _x(-100.0 - 50.0 * k)
			r["RightForeArm"] = _x(-60.0 + 40.0 * k)
			r["LeftArm"] = _x(-55.0)
			r["LeftForeArm"] = _x(-40.0)
		"terminal":
			r["RightArm"] = _x(-70.0)
			r["RightForeArm"] = _x(-30.0 - 8.0 * maxf(0.0, sin(ph * 3.0)))
			r["Head"] = _x(10.0)
		"wave":
			r["RightArm"] = _z(-150.0)
			r["RightForeArm"] = _z(-30.0 * sin(ph * 3.0))
		"cheer":
			r["LeftArm"] = _z(160.0)
			r["RightArm"] = _z(-160.0)
			r["Head"] = _x(-15.0)
			hips.y = 0.05 * absf(sin(ph * 2.0))
		"point":
			r["RightArm"] = _x(-90.0)
			r["Spine"] = _y(-10.0)
			r["Head"] = _y(-8.0)
		"salute":
			r["RightArm"] = _x(-60.0) * _z(-70.0)
			r["RightForeArm"] = _x(-130.0)
		"dance":
			var d: = sin(ph * 2.0)
			r["Spine"] = _z(10.0 * d)
			r["Head"] = _z(-8.0 * d)
			r["LeftArm"] = _z(40.0 + 30.0 * sin(ph * 4.0))
			r["RightArm"] = _z(-40.0 - 30.0 * sin(ph * 4.0))
			r["LeftForeArm"] = _x(-60.0)
			r["RightForeArm"] = _x(-60.0)
			r["LeftLeg"] = _x(20.0 * maxf(0.0, d))
			r["RightLeg"] = _x(20.0 * maxf(0.0, - d))
			hips.x = 0.05 * d
			hips.y = -0.03 * absf(d)
		"taunt":
			var k: = absf(sin(ph * 3.0))
			r["Spine"] = _x(-12.0)
			r["LeftArm"] = _x(-35.0 - 10.0 * k)
			r["RightArm"] = _x(-35.0 - 10.0 * k)
			r["LeftForeArm"] = _x(-120.0)
			r["RightForeArm"] = _x(-120.0)
			r["Head"] = _x(-15.0)
		"clap":
			var k: = sin(ph * 6.0)
			r["LeftArm"] = _x(-60.0) * _z(-12.0 * k)
			r["RightArm"] = _x(-60.0) * _z(12.0 * k)
			r["LeftForeArm"] = _x(-60.0)
			r["RightForeArm"] = _x(-60.0)
		"victory":
			r["RightArm"] = _z(-165.0 + 15.0 * sin(ph * 3.0))
			r["LeftArm"] = _z(35.0)
			r["Head"] = _x(-15.0)
			hips.y = 0.04 * absf(sin(ph * 3.0))
		"chop":

			var up_k: = clampf(u / 0.4, 0.0, 1.0)
			var dn: = clampf((u - 0.4) / 0.3, 0.0, 1.0)
			var arm: = -60.0 - 110.0 * up_k + 130.0 * dn
			r["LeftArm"] = _x(arm) * _z(-15.0)
			r["RightArm"] = _x(arm) * _z(15.0)
			r["LeftForeArm"] = _x(-40.0 * (1.0 - dn))
			r["RightForeArm"] = _x(-40.0 * (1.0 - dn))
			r["Spine"] = _x(-12.0 * up_k + 37.0 * dn)
			r["LeftUpLeg"] = _x(-25.0 * dn)
			r["LeftLeg"] = _x(20.0 * dn)
			hips.y = -0.05 * dn
		"slash":

			r["RightArm"] = _x(-80.0) * _y(-70.0 + 130.0 * f)
			r["RightForeArm"] = _x(-35.0 + 25.0 * f)
			r["Spine"] = _y(25.0 - 45.0 * f)
			r["LeftArm"] = _x(-25.0)
			r["LeftForeArm"] = _x(-45.0)
		"eat":
			r["LeftArm"] = _x(-30.0)
			r["LeftForeArm"] = _x(-75.0)
			r["RightArm"] = _x(-50.0) * _z(-12.0)
			r["RightForeArm"] = _x(-122.0 + 12.0 * sin(ph * 3.0))
			r["Head"] = _x(6.0 + 4.0 * sin(ph * 3.0))
		"drink":
			var k: = sin(clampf(u, 0.0, 1.0) * PI)
			r["RightArm"] = _x(-55.0 - 30.0 * k) * _z(-10.0)
			r["RightForeArm"] = _x(-120.0)
			r["Head"] = _x(-28.0 * k)
			r["Neck"] = _x(-10.0 * k)
		"med":

			r["LeftArm"] = _x(-40.0)
			r["LeftForeArm"] = _x(-80.0)
			r["RightArm"] = _x(-45.0)
			r["RightForeArm"] = _x(-90.0 + 22.0 * sin(ph * 4.0))
			r["Spine"] = _x(10.0)
			r["Head"] = _x(25.0)
		"gasp":
			var k: = sin(clampf(u, 0.0, 1.0) * PI)
			var heave: = 0.5 + 0.5 * sin(ph * 3.0)
			r["Spine"] = _x(-14.0 * k * heave)
			r["Spine1"] = _x(-6.0 * k)
			r["Head"] = _x(-30.0 * k)
			r["LeftArm"] = _z(22.0 * k)
			r["RightArm"] = _z(-22.0 * k)
			hips.y = 0.02 * k * heave
		"vault":

			var k: = sin(f * PI)
			r["Spine"] = _x(30.0 * k)
			r["LeftArm"] = _x(-60.0 * k)
			r["RightArm"] = _x(-60.0 * k)
			r["Hips"] = _z(25.0 * k)
			r["LeftUpLeg"] = _x(-75.0 * k)
			r["RightUpLeg"] = _x(-65.0 * k)
			r["LeftLeg"] = _x(95.0 * k)
			r["RightLeg"] = _x(85.0 * k)
			hips.y = 0.28 * k
		"climb_out":

			var g: = 1.0 - f
			r["LeftArm"] = _x(-150.0 * g + 10.0)
			r["RightArm"] = _x(-150.0 * g + 10.0)
			r["LeftForeArm"] = _x(-50.0 * g)
			r["RightForeArm"] = _x(-50.0 * g)
			r["Spine"] = _x(40.0 * sin(f * PI))
			r["RightUpLeg"] = _x(-85.0 * sin(f * PI))
			r["RightLeg"] = _x(100.0 * sin(f * PI))
			hips.y = -0.6 * g
		"limp", "limp_idle":

			var walking: = clip == "limp"
			var sw: = 26.0 * sin(ph) if walking else 0.0
			r["LeftUpLeg"] = _x( - sw)
			r["RightUpLeg"] = _x(sw * 0.5)
			r["LeftLeg"] = _x(maxf(0.0, cos(ph)) * 40.0 if walking else 4.0)
			r["RightLeg"] = _x(5.0)
			r["Spine"] = _x(9.0) * _z(8.0 * sin(ph) if walking else 4.0 + 1.5 * sin(ph))
			r["Head"] = _x(6.0)
			r["RightArm"] = _x(-22.0)
			r["RightForeArm"] = _x(-78.0)
			r["LeftArm"] = _x(-12.0 * sin(ph)) * _z(8.0)
			hips.y = -0.04 * absf(sin(ph)) if walking else -0.01
			hips.x = -0.02
		"carry":
			var b: = sin(ph)
			r["LeftArm"] = _x(-55.0 + 4.0 * b) * _z(-8.0)
			r["RightArm"] = _x(-55.0 + 4.0 * b) * _z(8.0)
			r["LeftForeArm"] = _x(-50.0)
			r["RightForeArm"] = _x(-50.0)
			r["Spine"] = _x(-6.0 + 3.0 * b)
		"drag":

			var sw: = 15.0 * sin(ph)
			r["Spine"] = _x(38.0)
			r["Head"] = _x(-20.0)
			r["LeftArm"] = _x(-35.0)
			r["RightArm"] = _x(-35.0)
			r["LeftForeArm"] = _x(-15.0)
			r["RightForeArm"] = _x(-15.0)
			r["LeftUpLeg"] = _x(-25.0 + sw)
			r["RightUpLeg"] = _x(-25.0 - sw)
			r["LeftLeg"] = _x(40.0 + maxf(0.0, cos(ph)) * 20.0)
			r["RightLeg"] = _x(40.0 + maxf(0.0, - cos(ph)) * 20.0)
			hips.y = -0.12
		"refuel":
			var k: = sin(clampf(u, 0.0, 1.0) * PI)
			r["Spine"] = _x(20.0) * _y(10.0 * k)
			r["RightArm"] = _x(-70.0)
			r["LeftArm"] = _x(-60.0)
			r["RightForeArm"] = _x(-40.0) * _z(-25.0 * k)
			r["LeftForeArm"] = _x(-40.0)
		"wade":

			var sw: = 30.0 * sin(ph)
			r["LeftUpLeg"] = _x(-35.0 - sw)
			r["RightUpLeg"] = _x(-35.0 + sw)
			r["LeftLeg"] = _x(45.0 + maxf(0.0, cos(ph)) * 30.0)
			r["RightLeg"] = _x(45.0 + maxf(0.0, - cos(ph)) * 30.0)
			r["Spine"] = _x(15.0) * _y(8.0 * sin(ph))
			r["LeftArm"] = _x(-70.0 - 10.0 * sin(ph)) * _z(15.0)
			r["RightArm"] = _x(-70.0 + 10.0 * sin(ph)) * _z(-15.0)
			r["LeftForeArm"] = _x(-30.0)
			r["RightForeArm"] = _x(-30.0)
			hips.y = -0.1
		"climb_window":

			var k: = sin(f * PI)
			r["Spine"] = _x(60.0 * k)
			r["LeftArm"] = _x(-110.0 * (1.0 - f) - 30.0)
			r["RightArm"] = _x(-100.0 * (1.0 - f) - 30.0)
			r["LeftForeArm"] = _x(-40.0 * k)
			r["RightForeArm"] = _x(-40.0 * k)
			r["LeftUpLeg"] = _x(-90.0 * k)
			r["LeftLeg"] = _x(100.0 * k)
			r["RightUpLeg"] = _x(-20.0 * k)
			hips.y = 0.3 * k
		"spit":

			var back: = clampf(u / 0.45, 0.0, 1.0)
			var out: = clampf((u - 0.45) / 0.2, 0.0, 1.0)
			r["Spine"] = _x(-20.0 * back + 45.0 * out)
			r["Neck"] = _x(-10.0 * back + 15.0 * out)
			r["Head"] = _x(-30.0 * back + 40.0 * out)
			r["LeftArm"] = _z(25.0 * back) * _x(-20.0 * out)
			r["RightArm"] = _z(-25.0 * back) * _x(-20.0 * out)
		"grab":

			var reach: = clampf(u / 0.35, 0.0, 1.0)
			var pull: = clampf((u - 0.5) / 0.3, 0.0, 1.0)
			r["LeftArm"] = _x(-90.0 * reach) * _z(-10.0 * pull)
			r["RightArm"] = _x(-90.0 * reach) * _z(10.0 * pull)
			r["LeftForeArm"] = _x(-15.0 - 75.0 * pull)
			r["RightForeArm"] = _x(-15.0 - 75.0 * pull)
			r["Spine"] = _x(18.0 * reach - 8.0 * pull)
			r["LeftUpLeg"] = _x(-20.0 * reach)
		"shove":

			var k: = sin(f * PI)
			var ext: = clampf(u / 0.45, 0.0, 1.0)
			r["LeftArm"] = _x(-80.0 * k)
			r["RightArm"] = _x(-80.0 * k)
			r["LeftForeArm"] = _x(-100.0 * (1.0 - ext))
			r["RightForeArm"] = _x(-100.0 * (1.0 - ext))
			r["Spine"] = _x(22.0 * k)
			r["LeftUpLeg"] = _x(-28.0 * k)
			r["LeftLeg"] = _x(18.0 * k)
	if clip in ENVELOPED:
		var e: = minf(minf(u / 0.15, (1.0 - u) / 0.15), 1.0)
		for k in r:
			r[k] = _w(r[k], e)
		hips *= clampf(e, 0.0, 1.0)
	return {"rot": r, "hips": hips}
