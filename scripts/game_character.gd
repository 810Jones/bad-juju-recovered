class_name GameCharacter
extends Node3D





const RUN_SPEED: = 1.1

var body: MixamoCharacter
var model: Node3D
var body_key: = ""
var height_mult: = 1.0
var pose: CombatPose
var weapon: Node3D
var held: = ""
var _grip_local: = Vector3.ZERO
var dead: = false


var anim_ctl: PlayerAnim
var weapon_mode: = "ik"
var ev_ring: = PackedInt32Array()
var ev_seq: = 0
var death_variant: = 0
var _held_kind: = ""
var _held_id: = ""
var _held_gear: = ""
var _body_len: = 0.0
var _hidden_weapon: = false


var _act_t: = 0.0
var motion_carrying: = false

const ACTS: = {"eat": ["eat", "upper"], "drink": ["drink", "upper"], "med": ["use_med", "upper"], "gasp": ["gasp", "upper"], 
	"repair": ["build", "full"], "refuel": ["machine_refuel", "full"], "panel": ["terminal", "full"], "vault": ["vault", "full"], 
	"climb_out": ["climb_out", "full"]}


func setup(p_height_mult: = 1.0) -> void :
	height_mult = p_height_mult
	# Agent Jones uses his own Mixamo mesh. The player stays on Ch01 / Ch02.
	if has_meta("agent_jones"):
		_build("agent_jones")
		play("idle")
		return
	apply_look(Wardrobe.default_look())
	play("idle")


func _build(key: String) -> void :
	if body:
		remove_child(body)
		body.queue_free()
	body = MixamoCharacter.new()
	add_child(body)
	body.setup(key, Wardrobe.HEIGHTS[key] * height_mult)
	model = body.model
	body_key = key
	pose = CombatPose.new()
	body.skeleton.add_child(pose)
	pose.setup(body.skeleton)
	anim_ctl = null
	if body.animating:
		anim_ctl = PlayerAnim.new()
		body.add_child(anim_ctl)
		anim_ctl.setup(body, body.sources)

	weapon_mode = "bone" if AnimLibrary.has_real("player", "idle_aim") and AnimLibrary.has_real("player", "fire") else "ik"
	pose.mode = weapon_mode
	body.skeleton.skeleton_updated.connect(_place_weapon)

	var was: = held
	held = ""
	if was != "":
		hold(was.get_slice(":", 0), was.get_slice(":", 1), false)
	if dead:
		_play_death()
	else:
		play("idle")


func play(anim_name: String, speed: = 1.0) -> void :
	if dead:
		return
	if pose and not (anim_ctl and anim_ctl._driven):
		pose.move_speed = 0.0 if anim_name == "idle" else (1.4 if anim_name == "walk" else 3.6) * speed
	if anim_ctl:
		anim_ctl.legacy(anim_name, speed)
		return
	body.play(anim_name, speed * (RUN_SPEED if anim_name == "run" else 1.0))





var _talk_role: = ""


var _pickup_t: = -10.0


func pickup_anim() -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	if anim_ctl == null or dead or now - _pickup_t < 1.2 or not anim_ctl.is_real("pickup"):
		return
	_pickup_t = now
	anim_ctl.full("pickup", 1.6)



func use_old_man_gait() -> void :
	if body == null or body.anim == null or anim_ctl == null:
		return
	var lib: = body.anim.get_animation_library("")
	if lib == null:
		return
	for pair in [["idle", "omj_idle"], ["walk", "omj_walk"]]:
		if lib.has_animation(pair[1]) and anim_ctl.is_real(pair[1]):
			var a: Animation = lib.get_animation(pair[1]).duplicate()
			# keep the clip's own measured pace (0.34 m/s); "foot" speeds get overridden by the walk role's 1.4 spec
			a.set_meta("speed_source", "measured")
			lib.remove_animation(pair[0])
			lib.add_animation(pair[0], a)
	anim_ctl._measure_gaits()


func set_talk(mode: String) -> void :
	# Called every frame while a line is up. Keep the gesture that was already picked.
	if mode == "talk":
		if _talk_role.begins_with("gesture_") or _talk_role == "talk":
			return
		var pool: Array[String] = []
		if anim_ctl:
			for g in ["gesture_nod", "gesture_ack", "gesture_think", "gesture_shake", "talk"]:
				if anim_ctl.is_real(g):
					pool.append(g)
		if pool.is_empty():
			pose.talk_mode = mode
			return
		_talk_role = pool[randi() % pool.size()]
		pose.talk_mode = ""
		anim_ctl.set_hold(_talk_role, 1.0)
		return
	if mode in ["yell", "give"] and anim_ctl and anim_ctl.is_real(mode):
		if _talk_role == mode:
			return
		_talk_role = mode
		pose.talk_mode = ""
		anim_ctl.set_hold(_talk_role, 1.0)
		return
	if _talk_role == "" and pose.talk_mode == mode:
		return
	_talk_role = ""
	pose.talk_mode = mode
	if anim_ctl:
		anim_ctl.set_hold("", 0.0)



func hold(kind: String, id: String, aiming: bool, gear_sig: String = "") -> void :
	pose.aiming = aiming
	var key: = kind + ":" + id


	if key == held and _held_gear == gear_sig:
		return
	held = key
	_held_gear = gear_sig
	_held_kind = kind
	_held_id = id
	_body_len = 0.0
	if weapon:
		weapon.queue_free()
		weapon = null
	pose.stance = "none"
	if kind == "gun":
		weapon = ShopInterior.gun_model(id)
		var body_len: float = (weapon.get_child(0).mesh as BoxMesh).size.x
		_body_len = body_len
		_grip_local = Vector3( - body_len * 0.3, -0.09, 0)
		pose.stance = "pistol" if id in ["pistol", "revolver"] else "rifle"
	elif kind == "melee":
		weapon = ShopInterior._melee_model(id)
		_grip_local = Vector3(-0.3, 0, 0)
		pose.stance = "melee"




	var on_bone: = pose.stance == "rifle"
	pose.mode = weapon_mode if on_bone else "ik"
	if weapon:
		add_child(weapon)
		weapon.visible = not dead and not _hidden_weapon
		_event("draw")
		if anim_ctl and anim_ctl.is_real("draw"):
			anim_ctl.upper("draw")


func _place_weapon() -> void :
	if weapon == null:
		return
	var sk: = body.skeleton
	if pose.mode == "bone":
		_place_weapon_on_bone(sk)
		return
	var x: = pose.grip_dir
	var up: = Vector3.UP - x * x.dot(Vector3.UP)
	if up.length() < 0.01:
		up = Vector3(0, 0, 1)
	var b: = Basis(x, up.normalized(), x.cross(up.normalized()))
	var t: = sk.global_transform * Transform3D(b, pose.grip)
	var s: = sk.global_transform.basis.get_scale().x
	weapon.global_transform = Transform3D(t.basis.orthonormalized().scaled(Vector3.ONE * s), t.origin) * Transform3D(Basis(), - _grip_local)




func _place_weapon_on_bone(sk: Skeleton3D) -> void :
	var hand: = sk.find_bone("RightHand")
	if hand < 0:
		return
	var s: = sk.global_transform.basis.get_scale().x
	var hx: = sk.global_transform * sk.get_bone_global_pose(hand)
	weapon.global_transform = hx * WeaponGrips.offset(_held_id, _held_kind, 1.0 / maxf(s, 0.0001)) * Transform3D(Basis(), - _grip_local)
	var sup: Variant = WeaponGrips.support_local(_held_id, _held_kind, _body_len)
	pose.support = null if sup == null else sk.global_transform.affine_inverse() * weapon.to_global(_grip_local + (sup as Vector3))


func _event(name: String, arg: = 0) -> void :
	ev_seq += 1
	ev_ring = AnimNet.push_event(ev_ring, ev_seq, AnimNet.event_code(name) | (arg << 8))



func play_event(name: String, arg: = 0) -> void :
	match name:
		"fire":
			fire()
		"reload":
			reload(1.5)
		"throw":
			throw_item()
		"swing":
			swing(false)
		"swing_heavy":
			swing(true)
		"hurt":
			hurt()
		"jump":
			if anim_ctl:
				anim_ctl.full("jump_up")
		"land":
			if anim_ctl:
				anim_ctl.full("land")
		"die":
			die(arg)
		"revive":
			revive()
		"down":
			if anim_ctl:
				anim_ctl.full("downed_fall")
		_:
			if ACTS.has(name):
				_play_act(name)



func drive(motion: Locomotion, local_v: Vector2) -> void :
	position.y = motion.body_offset()
	motion_carrying = motion.carrying
	for e in motion.events:
		if e == "jump":
			_event("jump")
			if anim_ctl:
				anim_ctl.full("jump_up")
		elif e == "land":
			_event("land")
			if anim_ctl:
				anim_ctl.full("land")
		elif e == "climb_out":
			_play_act(e)
		elif e == "gasp":
			act(e)
	motion.events.clear()
	_act_t = maxf(0.0, _act_t - get_process_delta_time())
	var st: = motion.state()
	var busy: = st in [Locomotion.State.SWIM, Locomotion.State.TREAD, Locomotion.State.DROWN, Locomotion.State.DOWNED, 
		Locomotion.State.EMOTE, Locomotion.State.DEAD] or _act_t > 0.0 or motion.dragging or motion.carrying
	_hidden_weapon = busy
	if weapon:
		weapon.visible = not dead and not busy
	if not dead:
		pose.enabled_w = 0.0 if busy else 1.0
	if anim_ctl == null or dead:
		return
	pose.move_speed = local_v.length()
	anim_ctl.set_state(anim_ctl.from_locomotion(st, local_v.length() > 0.1, motion.emote, motion.injured, motion.dragging))
	anim_ctl.set_move(local_v)
	_drive_hold(busy)



func _drive_hold(busy: bool) -> void :
	var role: = ""
	if _talk_role != "":
		role = _talk_role
	elif motion_carrying:
		role = "carry"
	elif not busy and _held_kind == "melee" and _held_id.contains("bat") and anim_ctl.speed < 0.5 and anim_ctl.is_real("bat_idle"):
		role = "bat_idle"
	elif not busy and _held_kind == "gun" and str(_held_id) == "pistol":
		var v: Vector2 = anim_ctl.local_dir
		if anim_ctl.speed > 2.0 and anim_ctl.is_real("pistol_run"):
			role = "pistol_run"
		elif v.y < -0.25 and anim_ctl.is_real("pistol_back"):
			role = "pistol_back"
		elif v.x < -0.25 and anim_ctl.is_real("pistol_strafe"):
			role = "pistol_strafe"
		elif v.x > 0.25 and anim_ctl.is_real("pistol_strafe_r"):
			role = "pistol_strafe_r"
		elif anim_ctl.speed > 0.3 and anim_ctl.is_real("aim_pistol_move"):
			role = "aim_pistol_move"
		elif anim_ctl.is_real("aim_pistol"):
			role = "aim_pistol"
	elif not busy and _held_kind == "gun" and pose.mode == "bone" and pose.aiming:
		var r: = AnimRoles.gun_role("aim", _held_id)
		if r != "" and anim_ctl.is_real(r):
			role = r

	if role != "" and anim_ctl.speed > 0.5 and AnimRoles.PLAYER.has(role + "_move") and anim_ctl.is_real(role + "_move"):
		role += "_move"
	anim_ctl.set_hold(role, 1.0)



func muzzle_position() -> Vector3:
	if weapon and weapon.has_meta("muzzle_local"):
		var tip: Vector3 = weapon.get_meta("muzzle_local")
		return weapon.to_global(tip)
	return global_position + Vector3.UP * 1.25



func swing(heavy: bool, max_len: = 10.0) -> float:
	_event("swing_heavy" if heavy else "swing")
	var role: = AnimRoles.melee_role(_held_id) if _held_kind == "melee" else "melee_rifle"
	if anim_ctl:
		if _held_kind == "melee" and _held_id.contains("bat") and anim_ctl.is_real("bat_swing"):
			var ba: = body.anim.get_animation("bat_swing") if body and body.anim and body.anim.has_animation("bat_swing") else null
			var contact: = float(ba.get_meta("contact_t", 0.5)) if ba else 0.5
			anim_ctl.upper("bat_swing", contact / float(CombatPose.HIT_AT["heavy" if heavy else "light"]))
		elif role == "melee_2h" and anim_ctl.is_real(role):


			var r: = 0.85 if heavy or _held_id == "sledgehammer" else 1.0
			if anim_ctl.speed < 1.0:
				anim_ctl.full(role, r)
			else:
				anim_ctl.upper(role, r)
		elif role == "melee_blade":
			anim_ctl.upper(role, 1.0)
		elif anim_ctl.is_real(role):
			anim_ctl.upper(role)
		elif role != "melee_swing" and anim_ctl.is_real("melee_swing"):
			anim_ctl.upper("melee_swing")
	return pose.swing(heavy, max_len)


func fire() -> void :
	_event("fire")
	if anim_ctl:
		var role: = _gun_role("fire")
		if anim_ctl.is_real(role):
			anim_ctl.upper(role)
	pose.fire()


func throw_item() -> void :
	_event("throw")
	if anim_ctl and anim_ctl.is_real("throw"):
		anim_ctl.upper("throw")
	pose.throw_item()


func reload(dur: float) -> void :
	_event("reload")
	if anim_ctl:
		var role: = _gun_role("reload")
		if anim_ctl.is_real(role):

			var ln: = anim_ctl.length_of(role)
			anim_ctl.upper(role, clampf(ln / dur, 0.5, 2.0) if dur > 0.05 and ln > 0.0 else 1.0)
	pose.reload(dur)



func _gun_role(base: String) -> String:
	if _held_kind == "gun" and anim_ctl:
		var r: = AnimRoles.gun_role(base, _held_id)
		if r != "" and anim_ctl.is_real(r):
			return r
	return base



func act(name: String) -> void :
	if dead or not ACTS.has(name):
		return
	_event(name)
	_play_act(name)


func _play_act(name: String) -> void :
	if dead or not ACTS.has(name):
		return
	var spec: Array = ACTS[name]
	if anim_ctl == null:
		return
	var role: String = spec[0]
	if spec[1] == "full":
		anim_ctl.full(role)
	else:
		anim_ctl.upper(role)
	_act_t = maxf(_act_t, anim_ctl.length_of(role) * 0.9)


func hurt() -> void :
	_event("hurt")
	if anim_ctl and anim_ctl.is_real("hit_front"):
		anim_ctl.upper("hit_front")
	pose.hurt()



func die(variant: = 0) -> void :
	death_variant = AnimRoles.variant(get_instance_id(), 3) if variant < 0 else clampi(variant, 0, 2)
	dead = true
	_event("die", death_variant)
	pose.enabled_w = 0.0
	if weapon:
		weapon.visible = false
	_play_death()


func _play_death() -> void :
	var role: String = ["death", "death_b", "death_c"][death_variant]
	if anim_ctl:
		anim_ctl.die(death_variant)
		body.current_anim = role
	else:
		body.play_once(role)


func revive() -> void :
	dead = false
	_event("revive")
	pose.enabled_w = 1.0
	if weapon:
		weapon.visible = true
	body.current_anim = ""
	if anim_ctl:
		anim_ctl.revive()
	play("idle")


func _tint_surfaces(tint: Color) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		# Shirt only. Skin, pants, and shoes keep the authored Mixamo textures.
		if not String(mi.name).to_lower().contains("shirt") or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if mat is BaseMaterial3D:
				var tinted: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
				tinted.albedo_color = tint
				mi.set_surface_override_material(s, tinted)


func apply_look(look: Variant) -> void :
	if body_key == "agent_jones":
		return
	var l: = Wardrobe.normalize(look)
	if Wardrobe.model_key(l) != body_key:
		_build(Wardrobe.model_key(l))
	var worn: = Wardrobe.parts(l)
	var modular: = false
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in worn:
			modular = true
			break
	if not modular:
		# Mixamo meshes are one skinned body, so the old wardrobe parts do not apply.
		# shirt_tint (a Color) is the cheap way to tell Agent Jones apart from the player.
		var tint: Variant = l.get("shirt_tint", null)
		if tint is Color:
			_tint_surfaces(tint)
		return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.visible = String(mi.name) in worn
		if mi.visible:
			mi.material_override = Wardrobe.material(String(mi.name), l)
