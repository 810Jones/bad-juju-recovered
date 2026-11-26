class_name Retarget
extends RefCounted






const FPS: = 30.0
const MIXAMO_TO_PROFILE: = {
	"Hips": "Hips", "Spine": "Spine", "Spine1": "Chest", "Spine2": "UpperChest", "Neck": "Neck", "Head": "Head", 
	"LeftShoulder": "LeftShoulder", "LeftArm": "LeftUpperArm", "LeftForeArm": "LeftLowerArm", "LeftHand": "LeftHand", 
	"RightShoulder": "RightShoulder", "RightArm": "RightUpperArm", "RightForeArm": "RightLowerArm", "RightHand": "RightHand", 
	"LeftUpLeg": "LeftUpperLeg", "LeftLeg": "LeftLowerLeg", "LeftFoot": "LeftFoot", "LeftToeBase": "LeftToes", 
	"RightUpLeg": "RightUpperLeg", "RightLeg": "RightLowerLeg", "RightFoot": "RightFoot", "RightToeBase": "RightToes", 
	"LeftHandThumb1": "LeftThumbMetacarpal", "LeftHandThumb2": "LeftThumbProximal", "LeftHandThumb3": "LeftThumbDistal", 
	"RightHandThumb1": "RightThumbMetacarpal", "RightHandThumb2": "RightThumbProximal", "RightHandThumb3": "RightThumbDistal", 
}
const FINGERS: = {"Index": "Index", "Middle": "Middle", "Ring": "Ring", "Pinky": "Little"}
const JOINTS: = ["Proximal", "Intermediate", "Distal"]



static func profile_name(src_bone: String) -> String:
	var n: = src_bone
	var cut: = maxi(n.rfind(":"), -1)
	if cut >= 0:
		n = n.substr(cut + 1)
	elif n.begins_with("mixamorig"):
		var i: = n.find("_")
		if i >= 0:
			n = n.substr(i + 1)
	if MIXAMO_TO_PROFILE.has(n):
		return MIXAMO_TO_PROFILE[n]
	for side in ["Left", "Right"]:
		for f in FINGERS:
			for j in 3:
				if n == "%sHand%s%d" % [side, f, j + 1]:
					return "%s%s%s" % [side, FINGERS[f], JOINTS[j]]
	return ""



static func body_frame(sk: Skeleton3D, hips: int, neck: int, l_arm: int, r_arm: int) -> Basis:
	var up: = (sk.get_bone_global_rest(neck).origin - sk.get_bone_global_rest(hips).origin).normalized()
	var right: = sk.get_bone_global_rest(r_arm).origin - sk.get_bone_global_rest(l_arm).origin
	right = (right - up * right.dot(up)).normalized()
	return Basis(right, up, right.cross(up)).orthonormalized()


static func _src_index(src: Skeleton3D) -> Dictionary:
	var out: = {}
	for i in src.get_bone_count():
		var p: = profile_name(src.get_bone_name(i))
		if p != "":
			out[p] = i
	return out




static func retarget(src: Skeleton3D, src_anim: Animation, dst: Skeleton3D, loop: = false, in_place: = true) -> Animation:
	var sidx: = _src_index(src)
	for need in ["Hips", "Neck", "LeftUpperArm", "RightUpperArm"]:
		if not sidx.has(need) or dst.find_bone(need) < 0:
			push_error("Retarget: missing bone " + need)
			return null
	var sframe: = body_frame(src, sidx.Hips, sidx.Neck, sidx.LeftUpperArm, sidx.RightUpperArm)
	var dframe: = body_frame(dst, dst.find_bone("Hips"), dst.find_bone("Neck"), dst.find_bone("LeftUpperArm"), dst.find_bone("RightUpperArm"))
	var A: = dframe * sframe.inverse()
	var A_inv: = A.inverse()

	var rot_t: = {}
	var pos_t: = {}
	for ti in src_anim.get_track_count():
		var path: = src_anim.track_get_path(ti)
		var bone_name: = String(path.get_concatenated_subnames())
		var bi: = src.find_bone(bone_name)
		if bi < 0:
			continue
		match src_anim.track_get_type(ti):
			Animation.TYPE_ROTATION_3D:
				rot_t[bi] = ti
			Animation.TYPE_POSITION_3D:
				pos_t[bi] = ti
	var s_rest_g: Array[Basis] = []
	for i in src.get_bone_count():
		s_rest_g.append(src.get_bone_global_rest(i).basis.orthonormalized())
	var d_rest_g: Array[Basis] = []
	for i in dst.get_bone_count():
		d_rest_g.append(dst.get_bone_global_rest(i).basis.orthonormalized())
	var d_to_s: = {}
	for prof in sidx:
		var di: = dst.find_bone(prof)
		if di >= 0:
			d_to_s[di] = sidx[prof]
	var s_hips: = int(sidx.Hips)
	var d_hips: = dst.find_bone("Hips")
	var s_up: = sframe.y
	var d_up: = dframe.y
	var s_hip_rest: = src.get_bone_global_rest(s_hips).origin
	var d_hip_rest: = dst.get_bone_rest(d_hips).origin
	var s_hip_h: = absf(s_hip_rest.dot(s_up))
	var d_hip_h: = absf(dst.get_bone_global_rest(d_hips).origin.dot(d_up))
	if s_hip_h < 0.0001:
		s_hip_h = 1.0
	var out: = Animation.new()
	out.length = src_anim.length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks: = {}
	for di in d_to_s:
		var ti: = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(ti, NodePath("Skeleton3D:" + dst.get_bone_name(di)))
		tracks[di] = ti
	var hip_track: = out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(hip_track, NodePath("Skeleton3D:" + dst.get_bone_name(d_hips)))
	var frames: = maxi(1, int(ceil(src_anim.length * FPS)))
	var feet: = [sidx.get("LeftFoot", -1), sidx.get("RightFoot", -1)]
	var foot_samples: = []
	var s_fwd: = sframe.z
	var hip_first: = Vector3.ZERO
	var hip_last: = Vector3.ZERO
	for f in frames + 1:
		var t: = minf(f / FPS, src_anim.length)
		var s_g: Array[Basis] = []
		var s_o: Array[Vector3] = []
		for i in src.get_bone_count():
			var lr: = src.get_bone_rest(i)
			var q: = lr.basis.get_rotation_quaternion()
			var o: = lr.origin
			if rot_t.has(i):
				q = src_anim.rotation_track_interpolate(rot_t[i], t)
			if pos_t.has(i):
				o = src_anim.position_track_interpolate(pos_t[i], t)
			var p: = src.get_bone_parent(i)
			var b: = Basis(q)
			if p < 0:
				s_g.append(b)
				s_o.append(o)
			else:
				s_g.append(s_g[p] * b)
				s_o.append(s_o[p] + s_g[p] * o)
		var d_g: Array[Basis] = []
		for i in dst.get_bone_count():
			var p: = dst.get_bone_parent(i)
			var g: Basis
			if d_to_s.has(i):
				var si: int = d_to_s[i]
				var delta: = s_g[si] * s_rest_g[si].inverse()
				g = (A * delta * A_inv) * d_rest_g[i]
			else:
				g = (d_g[p] if p >= 0 else Basis()) * dst.get_bone_rest(i).basis.orthonormalized()
			d_g.append(g)
			if tracks.has(i):
				var parent_g: Basis = d_g[p] if p >= 0 else Basis()
				out.rotation_track_insert_key(tracks[i], t, (parent_g.inverse() * g).get_rotation_quaternion())
		var off: = s_o[s_hips] - s_hip_rest
		if f == 0:
			hip_first = s_o[s_hips]
		hip_last = s_o[s_hips]
		if in_place:
			off = s_up * off.dot(s_up)
		out.position_track_insert_key(hip_track, t, d_hip_rest + A * off * (d_hip_h / s_hip_h))
		var fs: = []
		for fi in feet:
			if fi >= 0:
				fs.append([(s_o[fi] - s_o[s_hips]).dot(s_fwd) / s_hip_h, s_o[fi].dot(s_up) / s_hip_h])
		foot_samples.append(fs)
	out.set_meta("hip_height", dst.get_bone_rest(d_hips).origin.length())
	out.set_meta("hip_rest", d_hip_rest)


	var travel: = hip_last - hip_first
	travel -= s_up * travel.dot(s_up)
	var root_speed: = snappedf(travel.length() / maxf(src_anim.length, 0.001) / s_hip_h * 0.95, 0.01)
	out.set_meta("root_speed", root_speed)
	if root_speed >= 0.15:
		out.set_meta("authored_speed", root_speed)
		out.set_meta("speed_source", "root")
	else:
		out.set_meta("authored_speed", _planted_speed(foot_samples, 1.0 / FPS))
		out.set_meta("speed_source", "foot")
	return out




static func _planted_speed(samples: Array, dt: float) -> float:
	var v: = []
	for i in range(1, samples.size()):
		var a: Array = samples[i - 1]
		var b: Array = samples[i]
		if a.size() < 2 or b.size() < 2:
			continue
		var low: = 0 if b[0][1] <= b[1][1] else 1
		v.append(absf(b[low][0] - a[low][0]) / dt)
	if v.is_empty():
		return 0.0
	v.sort()
	return snappedf(v[v.size() / 2] * 0.95, 0.01)
