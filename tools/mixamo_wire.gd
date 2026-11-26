extends SceneTree
# Retargets the Mixamo FBX clips in res://_mixamo-src/ onto the survivor rig and stores them in
# res://assets/anim/player.res under their roles. Run: godot --headless --path . --script res://tools/mixamo_wire.gd
const MAP: = [
	["Standing Idle", "idle", true], ["Walking", "walk", true], ["Running", "run", true], ["Fast Run", "sprint", true],
	["Crouched Walking", "crouch_walk", true], ["Talking", "talk", true], ["Yelling", "yell", true],
	["Baseball Idle", "bat_idle", true], ["Baseball Hit", "bat_swing", false],
	["Old Man Idle", "omj_idle", true], ["Old Man Walk", "omj_walk", true], ["Picking Up", "pickup", false],
]
func _init() -> void:
	_run()
	quit()

func _first(n: Node, cls: String) -> Node:
	var l: = n.find_children("*", cls, true, false)
	return l[0] if l.size() > 0 else null

func _run() -> void:
	var lib: AnimationLibrary = load("res://assets/anim/player.res")
	var dst_scene: Node = (load("res://assets/chars/survivor/survivor_m.glb") as PackedScene).instantiate()
	var dst: Skeleton3D = _first(dst_scene, "Skeleton3D")
	if lib == null or dst == null:
		print("WIRE: missing lib or rig"); return
	print("WIRE: dst Hips rest ", dst.get_bone_rest(dst.find_bone("Hips")).origin)
	for m in MAP:
		var ps: = load("res://_mixamo-src/%s.fbx" % m[0]) as PackedScene
		if ps == null:
			print("WIRE: cannot load ", m[0]); continue
		var inst: = ps.instantiate()
		var sk: Skeleton3D = _first(inst, "Skeleton3D")
		var ap: AnimationPlayer = _first(inst, "AnimationPlayer")
		if sk == null or ap == null or ap.get_animation_list().is_empty():
			print("WIRE: no rig/anim in ", m[0]); inst.free(); continue
		var best: Animation = null
		for an in ap.get_animation_list():
			var a: = ap.get_animation(an)
			if best == null or a.length > best.length:
				best = a
		var out: = Retarget.retarget(sk, best, dst, bool(m[2]), true)
		inst.free()
		if out == null:
			print("WIRE: retarget failed ", m[0]); continue
		out.set_meta("source_file", "%s.fbx" % m[0])
		out.set_meta("source", "mixamo")
		if lib.has_animation(m[1]):
			lib.remove_animation(m[1])
		lib.add_animation(m[1], out)
		print("WIRE: %s <- %s len=%.2f speed=%s (%s)" % [m[1], m[0], out.length, out.get_meta("authored_speed"), out.get_meta("speed_source")])
		if m[1] == "bat_swing":
			out = _swing_window(out)
			lib.remove_animation("bat_swing")
			lib.add_animation("bat_swing", out)
		if m[1] == "pickup":
			out = _bend_window(out)
			lib.remove_animation("pickup")
			lib.add_animation("pickup", out)
			print("WIRE: pickup trimmed to the bend, len=%.2f" % out.length)
			var g: = _tail(out, 0.45)
			g.set_meta("source_file", "Picking Up.fbx (end held)")
			if lib.has_animation("give"):
				lib.remove_animation("give")
			lib.add_animation("give", g)
			print("WIRE: give <- Picking Up tail len=%.2f" % g.length)
	dst_scene.free()
	var err: = ResourceSaver.save(lib, "res://assets/anim/player.res", ResourceSaver.FLAG_COMPRESS)
	print("WIRE: saved err=", err, " anims=", lib.get_animation_list().size())

# Baseball Hit: contact = fastest torso turn. Keep 0.5 s wind-up + 0.45 s follow-through, store contact_t.
func _swing_window(src: Animation) -> Animation:
	var tracks: = []
	for ti in src.get_track_count():
		var nm: = String(src.track_get_path(ti))
		if src.track_get_type(ti) == Animation.TYPE_ROTATION_3D and (nm.ends_with(":Spine") or nm.ends_with(":Chest") or nm.ends_with(":RightUpperArm")):
			tracks.append(ti)
	var best: = 0.0
	var tc: = src.length * 0.5
	var dt: = 1.0 / 30.0
	var t: = dt
	while t < src.length:
		var w: = 0.0
		for ti in tracks:
			var a: Quaternion = src.rotation_track_interpolate(ti, t - dt)
			var b: Quaternion = src.rotation_track_interpolate(ti, t)
			w += a.angle_to(b)
		if w > best:
			best = w
			tc = t
		t += dt
	var a0: = maxf(tc - 0.5, 0.0)
	var b0: = minf(tc + 0.45, src.length)
	var out: = Animation.new()
	out.length = b0 - a0
	for ti in src.get_track_count():
		var nt: = out.add_track(src.track_get_type(ti))
		out.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			if kt >= a0 - 0.001 and kt <= b0 + 0.001:
				out.track_insert_key(nt, maxf(kt - a0, 0.0), src.track_get_key_value(ti, k))
	for mm in src.get_meta_list():
		out.set_meta(mm, src.get_meta(mm))
	out.set_meta("contact_t", tc - a0)
	print("WIRE: bat_swing contact at %.2fs of %.2fs, window %.2f-%.2f" % [tc, src.length, a0, b0])
	return out


# Picking Up ships with long idle lead-in/out; keep only the dip of the hips (bend down, grab, stand up).
func _bend_window(src: Animation) -> Animation:
	var ht: = -1
	for ti in src.get_track_count():
		if src.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			ht = ti
	if ht < 0:
		return src
	var up: Vector3 = (src.get_meta("hip_rest", Vector3.UP) as Vector3).normalized()
	var h0: = src.position_track_interpolate(ht, 0.0).dot(up)
	var tmin: = 0.0
	var hmin: = h0
	var t: = 0.0
	while t <= src.length:
		var h: = src.position_track_interpolate(ht, t).dot(up)
		if h < hmin:
			hmin = h
			tmin = t
		t += 1.0 / 30.0
	var thr: = h0 - (h0 - hmin) * 0.12
	var a: = tmin
	while a > 0.0 and src.position_track_interpolate(ht, a).dot(up) < thr:
		a -= 1.0 / 30.0
	var b: = tmin
	while b < src.length and src.position_track_interpolate(ht, b).dot(up) < thr:
		b += 1.0 / 30.0
	a = maxf(a - 0.25, 0.0)
	b = minf(b + 0.35, src.length)
	print("WIRE: pickup dip %.2fm at %.2fs, window %.2f-%.2f" % [h0 - hmin, tmin, a, b])
	var out: = Animation.new()
	out.length = b - a
	for ti in src.get_track_count():
		var nt: = out.add_track(src.track_get_type(ti))
		out.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			if kt >= a - 0.001 and kt <= b + 0.001:
				out.track_insert_key(nt, maxf(kt - a, 0.0), src.track_get_key_value(ti, k))
	for mm in src.get_meta_list():
		out.set_meta(mm, src.get_meta(mm))
	return out


# Last `keep` seconds of a clip as a one-shot that ends (and holds) on the final pose.
func _tail(src: Animation, keep: float) -> Animation:
	var a: = Animation.new()
	var t0: = maxf(src.length - keep, 0.0)
	a.length = src.length - t0
	a.loop_mode = Animation.LOOP_NONE
	for ti in src.get_track_count():
		var nt: = a.add_track(src.track_get_type(ti))
		a.track_set_path(nt, src.track_get_path(ti))
		for k in src.track_get_key_count(ti):
			var kt: = src.track_get_key_time(ti, k)
			if kt >= t0 - 0.001:
				a.track_insert_key(nt, maxf(kt - t0, 0.0), src.track_get_key_value(ti, k))
	for mm in src.get_meta_list():
		a.set_meta(mm, src.get_meta(mm))
	return a
