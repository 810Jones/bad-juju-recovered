
extends RefCounted











const SCALE: = Vector3(1.85, 1.65, 1.85)
const BLEND: = 0.3
const A_DEPTH: = 10.0
const A_RUN_DEPTH: = 19.0
const B_DEPTH: = 14.0
const OFF_MARGIN: = 2.2
const WAIT_OFF: = 3.0
const WALK_RATE: = 1.2
const RUN_RATE: = 1.0




static func spawn_bg(m: Node) -> void :
	var side_a: = -1.0 if randf() < 0.5 else 1.0
	var phase_a: = randf()
	var phase_b: = fposmod(phase_a + randf_range(0.35, 0.65), 1.0)
	var a: = _new_zombie(m, "walker", "zombie_walker_gaunt")
	a.set_meta("mz", {
		"who": "A", "state": "wait", "t": randf_range(0.15, 0.7), "side": side_a,
		"pace": randf_range(0.85, 1.15), "phase": phase_a,
		"depth": randf_range(8.5, 11.5), "heading": randf_range(-0.35, 0.35),
	})
	var b: = _new_zombie(m, "runner", "zombie_runner_lean")
	b.set_meta("mz", {
		"who": "B", "state": "wait", "t": randf_range(0.35, 1.1), "side": - side_a,
		"pace": randf_range(0.85, 1.15), "phase": phase_b,
		"depth": randf_range(18.0, 24.0), "heading": randf_range(-0.55, 0.55),
	})
	a.visible = false
	b.visible = false


# Play-model libraries are built from zombie.res roles and may omit the
# menu-only mz_* clips. Copy those clips onto the character if missing.
static func _ensure_menu_clips(mc: MixamoCharacter) -> void:
	if mc.anim.has_animation("mz_walk"):
		return
	if not ResourceLoader.exists("res://assets/anim/zombie.res"):
		return
	var real: AnimationLibrary = load("res://assets/anim/zombie.res")
	var dest: AnimationLibrary = mc.anim.get_animation_library("")
	if dest == null:
		dest = AnimationLibrary.new()
		mc.anim.add_animation_library("", dest)
	for n in real.get_animation_list():
		if n.begins_with("mz_") and not dest.has_animation(n):
			dest.add_animation(n, real.get_animation(n))


static func _new_zombie(m: Node, kind: String, model_key: = "") -> Zombie:
	var z: = Zombie.new()
	m.add_child(z)
	z.init_zombie(kind, 3, m.skins, model_key)
	z.scale = SCALE
	var mc: = z.body
	if mc and mc.animating:
		_ensure_menu_clips(mc)
		var a: = mc.anim.get_animation("mz_walk")
		if a and a.has_meta("root_motion"):
			var rm: PackedVector3Array = a.get_meta("root_motion")
			var w: = mc.skeleton.global_transform.basis * rm[rm.size() - 1]
			if Vector2(w.x, w.z).dot(Vector2(z.global_transform.basis.z.x, z.global_transform.basis.z.z)) < 0.0:
				mc.model.rotate_y(PI)
	z.set_meta("assault", true)
	m.zombies.append(z)
	return z


static func tick_bg(m: Node, delta: float) -> void :
	for z in m.zombies:
		if is_instance_valid(z) and z.has_meta("mz") and not z.dead:
			var st: Dictionary = z.get_meta("mz")
			if st.who == "A":
				_tick_a(m, z, st, delta)
			elif st.who == "B":
				_tick_b(m, z, st, delta)




static func _half_width(m: Node, depth: float) -> float:
	var cam: Camera3D = m.camera
	var vp: Vector2 = m.get_viewport().get_visible_rect().size
	var aspect: = vp.x / maxf(vp.y, 1.0)
	var fov: = deg_to_rad(cam.fov if cam else 70.0)
	var th: = tan(fov * 0.5)
	if cam and cam.keep_aspect == Camera3D.KEEP_WIDTH:
		return depth * th
	return depth * th * aspect


static func _ground(m: Node, depth: float, x: float) -> Vector3:
	var e: Vector3 = m.menu_eye
	var p: Vector3 = Vector3(e.x, 0, e.z) + (m.menu_fwd as Vector3) * depth + (m.menu_right as Vector3) * x
	p.y = 0.0
	return p


static func _lateral(m: Node, z: Zombie) -> float:
	var e: Vector3 = m.menu_eye
	return (z.position - Vector3(e.x, 0, e.z)).dot(m.menu_right)


static func _face(z: Zombie, dir: Vector3) -> void :
	z.rotation.y = atan2(dir.x, dir.z)




static func play(z: Zombie, role: String, rate: = 1.0, blend: = BLEND) -> void :
	var mc: = z.body
	if mc == null or not mc.animating or not mc.anim.has_animation(role):
		return
	var a: = mc.anim.get_animation(role)
	if mc.current_anim == role and mc.anim.is_playing() and a.loop_mode != Animation.LOOP_NONE:
		mc.anim.speed_scale = rate
		return
	mc.anim.play(role, blend)
	mc.anim.speed_scale = rate
	mc.current_anim = role
	var at: = 0.0
	if a.loop_mode != Animation.LOOP_NONE and a.length > 0.0:
		var phase: = float(z.get_meta("mz", {}).get("phase", -1.0))
		if phase >= 0.0:
			at = fposmod(phase, 1.0) * a.length
			mc.anim.seek(at, true)
	if _logging():
		_log(z, role, rate)
	z.set_meta("mz_rm", [role, at, Time.get_ticks_usec()])


static func done(z: Zombie) -> bool:
	return z.body == null or not z.body.animating or not z.body.anim.is_playing()


static func _sample(a: Animation, t: float) -> Vector3:
	var rm: PackedVector3Array = a.get_meta("root_motion")
	var fps: = float(a.get_meta("root_fps", 30.0))
	var f: = clampf(t, 0.0, a.length) * fps
	var i: = mini(int(floor(f)), rm.size() - 1)
	var j: = mini(i + 1, rm.size() - 1)
	return rm[i].lerp(rm[j], f - float(i))




static func root_step(z: Zombie, delta: float) -> Vector3:
	var mc: = z.body
	if mc == null or not mc.anim.has_animation(mc.current_anim):
		return Vector3.ZERO
	var a: = mc.anim.get_animation(mc.current_anim)
	if not a.has_meta("root_motion"):
		return Vector3.ZERO
	var sk: = mc.skeleton
	var hip: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin.length()
	var s: = hip / maxf(float(a.get_meta("hip_height", hip)), 0.001)
	var d: = Vector3.ZERO
	if not mc.animating:
		var rm: PackedVector3Array = a.get_meta("root_motion")
		d = rm[rm.size() - 1] / maxf(a.length, 0.01) * delta
	else:
		var st: Array = z.get_meta("mz_rm", [mc.current_anim, 0.0, 0])
		var prev: = float(st[1]) if st[0] == mc.current_anim else 0.0
		var pos: = a.length if not mc.anim.is_playing() else mc.anim.current_animation_position
		var loop: = a.loop_mode != Animation.LOOP_NONE
		if loop and pos + 0.0001 < prev:
			d = _sample(a, a.length) - _sample(a, prev) + _sample(a, pos)
		else:
			d = _sample(a, pos) - _sample(a, maxf(prev, 0.0)) if pos >= prev else Vector3.ZERO
		z.set_meta("mz_rm", [mc.current_anim, pos, st[2] if st.size() > 2 else 0])
	var w: = sk.global_transform.basis * (d * s)
	w.y = 0.0
	return w


static func _move(z: Zombie, delta: float) -> void :
	z.position += root_step(z, delta)
	z.position.y = 0.0




static func _tick_a(m: Node, z: Zombie, st: Dictionary, delta: float) -> void :
	var side: float = st.side
	match st.state:
		"wait":
			st.t -= delta
			if st.t <= 0.0:
				var depth: = float(st.get("depth", A_DEPTH))
				var hw: = _half_width(m, depth) + OFF_MARGIN + randf_range(0.6, 2.4)
				z.position = _ground(m, depth, side * hw)
				_face(z, ((m.menu_right as Vector3) * - side).rotated(Vector3.UP, float(st.get("heading", 0.0))))
				st.stop = side * - randf_range(0.15, 0.55) * _half_width(m, depth)
				st.state = "walk_in"
				z.visible = true
				play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)), 0.0)
		"walk_in":
			play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if (_lateral(m, z) - float(st.stop)) * side <= 0.0:
				st.state = "scratch"
				play(z, "mz_scratch")
		"scratch":
			if done(z):
				st.state = "walk_out"
				play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
		"walk_out":
			play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if - side * _lateral(m, z) > _half_width(m, A_DEPTH) + OFF_MARGIN:
				st.state = "off_walk"
				st.t = WAIT_OFF
				z.visible = false
		"off_walk":
			st.t -= delta
			if st.t <= 0.0:

				var depth: = float(st.get("depth", A_DEPTH)) + 6.0
				var hw: = _half_width(m, depth) + OFF_MARGIN + randf_range(0.8, 2.8)
				z.position = _ground(m, depth, - side * hw)
				_face(z, ((m.menu_right as Vector3) * side).rotated(Vector3.UP, - float(st.get("heading", 0.0))))
				st.state = "run"
				z.visible = true
				play(z, "mz_run", RUN_RATE * float(st.get("pace", 1.0)), 0.0)
		"run":
			play(z, "mz_run", RUN_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if side * _lateral(m, z) > _half_width(m, A_RUN_DEPTH) + OFF_MARGIN:
				st.state = "wait"
				st.t = WAIT_OFF
				z.visible = false
	z.set_meta("mz", st)




static func _tick_b(m: Node, z: Zombie, st: Dictionary, delta: float) -> void :
	var side: float = st.side
	match st.state:
		"wait":
			st.t -= delta
			if st.t <= 0.0:
				var depth: = float(st.get("depth", B_DEPTH))
				var hw: = _half_width(m, depth) + OFF_MARGIN + randf_range(1.2, 3.6)
				z.position = _ground(m, depth, side * hw)
				_face(z, ((m.menu_right as Vector3) * - side).rotated(Vector3.UP, float(st.get("heading", 0.0))))
				st.stop = - side * randf_range(0.05, 0.35) * _half_width(m, depth)
				st.state = "walk_across"
				z.visible = true
				play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)), 0.0)
		"walk_across":
			play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if (_lateral(m, z) - float(st.stop)) * side <= 0.0:
				st.state = "agonize"
				play(z, "mz_agonize")
		"agonize":
			if done(z):
				st.state = "run_off"
				play(z, "mz_run", RUN_RATE * float(st.get("pace", 1.0)))
		"run_off":
			play(z, "mz_run", RUN_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if - side * _lateral(m, z) > _half_width(m, B_DEPTH) + OFF_MARGIN:
				st.state = "off"
				st.t = 2.0
				z.visible = false
		"off":
			st.t -= delta
			if st.t <= 0.0:

				var depth: = float(st.get("depth", B_DEPTH)) + randf_range(-1.5, 1.5)
				var hw: = _half_width(m, depth) + OFF_MARGIN + randf_range(1.0, 3.0)
				z.position = _ground(m, depth, - side * hw)
				_face(z, ((m.menu_right as Vector3) * side).rotated(Vector3.UP, - float(st.get("heading", 0.0)) * 0.6))
				st.stop = - side * randf_range(0.1, 0.4) * _half_width(m, depth)
				st.state = "walk_back"
				z.visible = true
				play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)), 0.0)
		"walk_back":
			play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if (_lateral(m, z) - float(st.stop)) * - side <= 0.0:
				st.state = "look"
				play(z, "mz_look")
		"look":
			if done(z):
				st.state = "leave"
				play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
		"leave":
			play(z, "mz_walk", WALK_RATE * float(st.get("pace", 1.0)))
			_move(z, delta)
			if side * _lateral(m, z) > _half_width(m, B_DEPTH) + OFF_MARGIN:
				st.state = "wait"
				st.t = 3.0
				z.visible = false
	z.set_meta("mz", st)





static func run_step(z: Zombie, delta: float) -> float:
	play(z, "mz_run", RUN_RATE, 0.15)
	return root_step(z, delta).length()



static func c_fall(z: Zombie) -> void :
	z.set_meta("mz_c", {"state": "death", "t": 0.0})
	play(z, "mz_death", 1.0, 0.15)



static func c_tick(m: Node, z: Zombie, delta: float) -> bool:
	var st: Dictionary = z.get_meta("mz_c", {"state": "death", "t": 0.0})
	st.t += delta
	match st.state:
		"death":
			_move(z, delta)
			if done(z):
				st.state = "lie"
				st.t = 0.0
		"lie":
			if st.t > 0.6:
				st.state = "standup"
				play(z, "mz_standup", 1.0, 0.2)
		"standup":
			_move(z, delta)
			if done(z):
				st.state = "scream"
				play(z, "mz_scream", 1.0, BLEND)
		"scream":
			if done(z):
				st.state = "turn"
				st.t = 0.0
				st.from = z.rotation.y
				var away: Vector3 = m.menu_fwd
				st.to = atan2(away.x, away.z)
				play(z, "mz_walk", 1.4, BLEND)
		"turn":

			var k: = clampf(st.t / 0.9, 0.0, 1.0)
			z.rotation.y = lerp_angle(float(st.from), float(st.to), k * k * (3.0 - 2.0 * k))
			_move(z, delta)
			if k >= 1.0:
				st.state = "run_away"
				play(z, "mz_run", RUN_RATE, BLEND)
		"run_away":
			_move(z, delta)
			var e: Vector3 = m.menu_eye
			var far: float = e.distance_to(m.menu_look) + 9.0
			if (z.position - Vector3(e.x, 0, e.z)).dot(m.menu_fwd) > far:
				z.set_meta("mz_c", st)
				return true
	z.position.y = 0.0
	z.set_meta("mz_c", st)
	return false




static func _logging() -> bool:
	return OS.is_debug_build() and OS.get_cmdline_user_args().has("--mz-log")


static func _log(z: Zombie, role: String, rate: float) -> void :
	var mc: = z.body
	var a: = mc.anim.get_animation(role)
	var line: = "MZ t=%.2f who=%s clip=%s rate=%.2f pos=%s rot=%.2f" % [Time.get_ticks_msec() / 1000.0, 
		str(z.get_meta("mz", {}).get("who", "C")), role, rate, z.position, z.rotation.y]
	if a.has_meta("root_motion"):
		var rm: PackedVector3Array = a.get_meta("root_motion")
		var sk: = mc.skeleton
		var hip: = sk.get_bone_rest(maxi(sk.find_bone("Hips"), 0)).origin.length()
		var s: = hip / maxf(float(a.get_meta("hip_height", hip)), 0.001)
		var w: = sk.global_transform.basis * (rm[rm.size() - 1] * s)
		var fwd: = z.global_transform.basis.z.normalized()
		line += " cycle=%.3fs travel_world=%.3fm speed_world=%.3fm/s (x rate %.3f) along_facing=%.2f" % [a.length, 
			Vector2(w.x, w.z).length(), Vector2(w.x, w.z).length() / a.length, Vector2(w.x, w.z).length() / a.length * rate, 
			Vector3(w.x, 0, w.z).normalized().dot(Vector3(fwd.x, 0, fwd.z).normalized())]
	print(line)
