class_name CombatPose
extends SkeletonModifier3D
# Procedural upper-body layer on top of the clips: arm two-bone IK for aim,
# swing, throw, reload, relaxed/talk arms and the watch look, plus a small
# spine yaw/pitch. Also computes `grip` / `grip_dir` for the held weapon.






const Bones: = preload("res://scripts/bones.gd")
const SWING: = {

	"light": [[0.0, 0.35, 0.05, 0.3, 0.0], [0.16, 0.6, 0.55, -0.1, 0.55], [0.26, 0.05, 0.12, 0.95, 0.0], 
		[0.36, -0.6, -0.05, 0.45, -0.5], [0.62, 0.3, 0.0, 0.35, 0.0]], 
	"heavy": [[0.0, 0.3, 0.05, 0.3, 0.0], [0.24, 0.15, 0.95, -0.15, 0.25], [0.38, 0.05, -0.2, 0.9, -0.1], 
		[0.5, 0.0, -0.55, 0.6, -0.15], [0.85, 0.3, 0.0, 0.35, 0.0]], 
}
const HIT_AT: = {"light": 0.26, "heavy": 0.38}
const THROW: = [[0.0, 0.3, 0.1, 0.3], [0.18, 0.4, 0.65, -0.45], [0.3, 0.1, 0.55, 0.85], [0.5, 0.15, -0.1, 0.55]]

var stance: = "none"
var aiming: = false
var aim_w: = 0.0
var action: = ""
var action_t: = 0.0
var action_len: = 0.0
var action_speed: = 1.0
var recoil: = 0.0
var flinch: = 0.0
var enabled_w: = 1.0


var mode: = "ik"
var support: Variant = null





var relax_w: = 0.0
var talk_mode: = ""
var talk_w: = 0.0
var move_speed: = 0.0
# 0..1. Omj intro raises the right wrist so the survivor looks at the watch.
var watch_w: = 0.0
var _talk_last: = "talk"
var _talk_t: = 0.0
var _stride: = 0.0

var _b: = {}
var _len: = 1.0
var grip: = Vector3.ZERO
var grip_dir: = Vector3.FORWARD


var _F: = Vector3(0, 0, 1)
var _U: = Vector3.UP
var _R: = Vector3(-1, 0, 0)


func setup(sk: Skeleton3D) -> void :
	for n in ["Hips", "Spine2", "Neck", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand", "RightHandMiddle1"]:
		_b[n] = Bones.find(sk, n)
		if _b[n] < 0:
			# A rig without this bone gets no IK/grip; _b empty skips the modifier.
			push_warning("CombatPose: no %s bone on %s, IK off" % [n, sk.get_path()])
			_b.clear()
			return
	var a: = sk.get_bone_global_rest(_b.RightArm).origin
	var e: = sk.get_bone_global_rest(_b.RightForeArm).origin
	var h: = sk.get_bone_global_rest(_b.RightHand).origin
	_len = a.distance_to(e) + e.distance_to(h)
	var up: = sk.get_bone_global_rest(_b.Neck).origin - sk.get_bone_global_rest(_b.Hips).origin
	var right: = a - sk.get_bone_global_rest(_b.LeftArm).origin
	if up.length() > 0.001 and right.length() > 0.001:
		_U = up.normalized()
		_R = (right - _U * right.dot(_U)).normalized()
		_F = _U.cross(_R).normalized()



func swing(heavy: bool, max_len: = 10.0) -> float:
	_start("heavy" if heavy else "light")
	action_speed = maxf(1.0, action_len / maxf(max_len * 0.95, 0.05))
	return HIT_AT[action] / action_speed


func throw_item() -> void :
	_start("throw")


func reload(dur: float) -> void :
	_start("reload", dur)


func fire() -> void :
	recoil = 1.0
	aim_w = maxf(aim_w, 0.85)


func hurt() -> void :
	flinch = 1.0


func _start(a: String, dur: = 0.0) -> void :
	action = a
	action_t = 0.0
	action_speed = 1.0
	match a:
		"light", "heavy":
			action_len = SWING[a][-1][0]
		"throw":
			action_len = THROW[-1][0]
		_:
			action_len = dur


func tick(delta: float) -> void :
	var want_aim: = aiming and stance in ["pistol", "rifle"]
	aim_w = move_toward(aim_w, 1.0 if want_aim else 0.0, delta * (6.0 if want_aim else 3.0))
	recoil = maxf(0.0, recoil - delta * 7.0)
	relax_w = move_toward(relax_w, 1.0 if stance in ["none", "melee"] else 0.0, delta * 5.0)
	talk_w = move_toward(talk_w, 1.0 if talk_mode != "" else 0.0, delta * 5.0)
	if talk_mode != "":
		_talk_last = talk_mode
	_talk_t += delta * (1.6 if _talk_last == "yell" else 1.0)
	_stride += delta * TAU * clampf(move_speed, 0.0, 6.0) / 1.8
	flinch = maxf(0.0, flinch - delta * 3.5)
	if action != "":
		action_t += delta * action_speed
		if action_t >= action_len:
			action = ""


func _process_modification_with_delta(delta: float) -> void :
	tick(delta)
	var sk: = get_skeleton()
	if _b.is_empty() or enabled_w <= 0.0:
		return
	var F: = _F
	var U: = _U
	var R: = _R
	var chest: = sk.get_bone_global_pose(_b.Spine2).origin
	var L: = _len
	var yaw: = 0.0
	var pitch: = -0.25 * flinch - 0.06 * recoil
	var rh = null
	var lh = null
	var w: = 0.0
	var rpole: = R - U
	var lpole: = - R - U

	var kick: = (U * 0.14 - F * 0.1) * recoil * L
	if stance == "pistol" and aim_w > 0.0:
		rh = chest + (F * 0.95 + U * 0.28 + R * 0.08) * L + kick
		lh = rh - R * 0.08 * L - U * 0.05 * L
		w = aim_w
	elif stance == "rifle" and aim_w > 0.0:
		rh = chest + (F * 0.42 + U * 0.16 + R * 0.2) * L + kick
		lh = chest + (F * 0.95 + U * 0.22 + R * 0.04) * L + kick
		rpole = R * 1.0 - U * 0.5
		w = aim_w

	if action in ["light", "heavy"]:
		var k: = _sample(SWING[action], action_t)
		var g: Vector3 = chest + (R * k[0] + U * k[1] + F * k[2]) * L
		rh = g
		lh = g - (R * 0.02 + U * 0.07) * L
		yaw = k[3]
		w = _env(action_t, action_len)
	elif action == "throw":
		var k: = _sample(THROW, action_t)
		rh = chest + (R * k[0] + U * k[1] + F * k[2]) * L
		rpole = R - U * 0.3
		w = maxf(w, _env(action_t, action_len))
	elif action == "reload":
		var p: = action_t / maxf(action_len, 0.01)
		var hold: = chest + (F * 0.5 + U * 0.02 + R * 0.12) * L
		var pouch: = chest + ( - R * 0.3 - U * 0.75 + F * 0.12) * L
		var s: = sin(clampf(p, 0.0, 1.0) * PI)
		rh = hold
		lh = hold.lerp(pouch, s) - R * 0.08 * L
		w = maxf(w, _env(action_t, action_len))


	var bw: = maxf(relax_w, talk_w)
	if bw > 0.001 and not (stance in ["pistol", "rifle"] and aim_w > 0.0):
		var rel: = _relaxed(chest, F, U, R, L)
		var rb: Vector3 = rel[0]
		var lb: Vector3 = rel[1]
		if talk_w > 0.0:
			var tk: = _talk_targets(chest, F, U, R, L)
			rb = rb.lerp(tk[0], talk_w)
			lb = lb.lerp(tk[1], talk_w)
			pitch += (0.12 if _talk_last == "yell" else 0.03) * talk_w
		rh = rb if rh == null else rb.lerp(rh, clampf(w, 0.0, 1.0))
		lh = lb if lh == null else lb.lerp(lh, clampf(w, 0.0, 1.0))
		rpole = rpole.lerp(R * 0.35 - F * 0.8 - U * 0.2, bw * (1.0 - clampf(w, 0.0, 1.0)))
		lpole = lpole.lerp( - R * 0.35 - F * 0.8 - U * 0.2, bw * (1.0 - clampf(w, 0.0, 1.0)))
		w = maxf(w, bw)
	if watch_w > 0.001:
		var look_at: Vector3 = chest + (R * 0.38 + U * 0.06 + F * 0.7) * L
		rh = look_at if rh == null else (rh as Vector3).lerp(look_at, watch_w)
		rpole = U * 0.85 + R * 0.2
		pitch += 0.32 * watch_w
		w = maxf(w, watch_w)
	if mode == "bone" and stance in ["pistol", "rifle"]:
		rh = null
		lh = support if action == "" and stance in ["pistol", "rifle"] else null
		w = 1.0 if lh != null else 0.0
		yaw = 0.0
	w *= enabled_w
	if yaw != 0.0 or pitch != 0.0:
		var sp: Transform3D = sk.get_bone_global_pose(_b.Spine2)
		var rot: = Basis(U, yaw * w) * Basis(R, pitch)
		_set_global_basis(sk, _b.Spine2, rot * sp.basis)

		if rh != null:
			rh = chest + rot * (rh - chest)
		if lh != null:
			lh = chest + rot * (lh - chest)
	if w <= 0.001:
		_update_grip(sk, F)
		return
	if rh != null:
		_two_bone(sk, _b.RightArm, _b.RightForeArm, _b.RightHand, rh, rpole, w)
	if lh != null:
		_two_bone(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, lh, lpole, w)
	_update_grip(sk, F)



func _update_grip(sk: Skeleton3D, F: Vector3) -> void :
	if _b.is_empty():
		return
	var hand: = sk.get_bone_global_pose(_b.RightHand).origin
	var palm: = sk.get_bone_global_pose(_b.RightHandMiddle1).origin
	grip = hand.lerp(palm, 0.6)
	var fore: = (hand - sk.get_bone_global_pose(_b.RightForeArm).origin).normalized()
	var shoulder: = sk.get_bone_global_pose(_b.RightArm).origin
	var out: = (grip - shoulder).normalized()
	if stance == "rifle" and aim_w > 0.3:
		grip_dir = (sk.get_bone_global_pose(_b.LeftHand).origin - hand).normalized().lerp(F, 0.3).normalized()
	elif stance == "pistol" and aim_w > 0.3:
		grip_dir = fore.lerp(F, 0.5).normalized()
	else:
		grip_dir = out.lerp(fore, 0.5).normalized()
		if stance == "melee" and action == "" and relax_w > 0.0:

			var carry: = ( - _U * 0.8 + F * 0.5 + _R * 0.12).normalized()
			grip_dir = grip_dir.lerp(carry, relax_w * (1.0 - talk_w)).normalized()



func _relaxed(chest: Vector3, F: Vector3, U: Vector3, R: Vector3, L: float) -> Array:
	var sw: = sin(_stride) * clampf(move_speed / 1.6, 0.0, 1.0)
	var rh: = chest + (R * 0.4 - U * 0.84 + F * (0.12 + 0.2 * sw)) * L
	var lh: = chest + ( - R * 0.4 - U * 0.86 + F * (0.06 - 0.2 * sw)) * L
	if stance == "melee":
		rh += (F * 0.06 + U * 0.04) * L
	return [rh, lh]





func _talk_targets(chest: Vector3, F: Vector3, U: Vector3, R: Vector3, L: float) -> Array:
	var t: = _talk_t
	var yell: = _talk_last == "yell"
	var big: = 1.6 if yell else 1.0
	var b1: = maxf(0.0, sin(t * 3.1)) * (0.45 + 0.55 * maxf(0.0, sin(t * 0.9 + 0.6)))
	var b2: = maxf(0.0, sin(t * 2.6 + 1.9)) * (0.45 + 0.55 * maxf(0.0, sin(t * 0.7 + 2.2)))
	var lift: = 0.3 if yell else 0.0
	var wide: = 0.42 if yell else 0.27

	var rh: = chest + (R * (wide + 0.2 * b1 * big) - U * (0.26 - lift - 0.3 * b1 * big) + F * (0.55 + 0.08 * sin(t * 1.7))) * L
	var lh: = chest + ( - R * (wide + 0.2 * b2 * big) - U * (0.3 - lift - 0.3 * b2 * big) + F * (0.52 + 0.08 * sin(t * 1.3 + 1.0))) * L
	if _talk_last == "give":
		rh = chest + (R * 0.16 - U * 0.12 + F * 0.92) * L
		lh = chest + ( - R * 0.4 - U * 0.84 + F * 0.08) * L
	return [rh, lh]


func _sample(keys: Array, t: float) -> Array:
	if t <= keys[0][0]:
		return keys[0].slice(1)
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var f: = smoothstep(0.0, 1.0, (t - a[0]) / maxf(b[0] - a[0], 0.001))
			var out: = []
			for j in range(1, a.size()):
				out.append(lerpf(a[j], b[j], f))
			return out
	return keys[-1].slice(1)



func _env(t: float, length: float) -> float:
	return minf(clampf(t / 0.08, 0.0, 1.0), clampf((length - t) / 0.18, 0.0, 1.0))


func _set_global_basis(sk: Skeleton3D, bone: int, b: Basis) -> void :
	var parent: = sk.get_bone_parent(bone)
	var pb: = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	sk.set_bone_pose_rotation(bone, (pb.orthonormalized().inverse() * b.orthonormalized()).get_rotation_quaternion())


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void :
	var g: = sk.get_bone_global_pose(bone)
	var cur: = sk.get_bone_global_pose(child).origin - g.origin
	if cur.length() < 0.0001 or to.length() < 0.0001:
		return
	var q: = Quaternion(cur.normalized(), to.normalized())
	q = Quaternion.IDENTITY.slerp(q, w)
	_set_global_basis(sk, bone, Basis(q) * g.basis)


func _two_bone(sk: Skeleton3D, upper: int, fore: int, hand: int, target: Vector3, pole: Vector3, w: float) -> void :
	var s: = sk.get_bone_global_pose(upper).origin
	var a: = s.distance_to(sk.get_bone_global_pose(fore).origin)
	var b: = sk.get_bone_global_pose(fore).origin.distance_to(sk.get_bone_global_pose(hand).origin)
	var to: = target - s
	var d: = clampf(to.length(), 0.01, (a + b) * 0.999)
	var dir: = to.normalized()
	var x: = (a * a - b * b + d * d) / (2.0 * d)
	var h: = sqrt(maxf(0.0, a * a - x * x))
	var perp: = (pole - dir * pole.dot(dir))
	perp = perp.normalized() if perp.length() > 0.001 else Vector3.UP
	var elbow: = s + dir * x + perp * h
	_aim(sk, upper, fore, elbow - s, w)
	var e: = sk.get_bone_global_pose(fore).origin
	_aim(sk, fore, hand, (s + dir * d) - e, w)
