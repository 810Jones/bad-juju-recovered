class_name AnimHooks
extends RefCounted





const AIM_RANGE: = 16.0


const HELPER_ANIM_RANGE: = 3.0


static func driver(main: Node) -> AnimDriver:
	var d: = main.get_node_or_null("AnimDriver") as AnimDriver
	if d == null:
		d = AnimDriver.new()
		d.name = "AnimDriver"
		d.main = main
		main.add_child(d)
		DownedAnim.connect_to(main)
	return d


static func _is_client(main: Node) -> bool:
	return main.coop != null and main.coop.role == CoopSession.Role.CLIENT



static func drive_local(main: Node, moving: bool, delta: float) -> void :
	var p: Player = main.player
	if p == null:
		return
	var d: = driver(main)
	p.motion.set_sprint(d.sprint_held())

	moving = _vault_step(p, moving, delta)
	p.motion.injured = _hp_share(main, p) < AnimRoles.LIMP_HP
	var depth: = WaterQuery.depth_at(main.get_tree(), p.position)
	var dmg: = p.motion.tick(delta, moving, depth)


	if dmg > 0.0 and main.get("env_world") == null and not _is_client(main) and main.mode == "play" and not p.motion.downed:
		main.run.hp -= dmg
		if main.run.hp <= 0:
			main._die("drowned")
	if moving and main.aim_target != null and _armed(main):
		p.strafe_face(main.aim_target.position)
	p.avatar.drive(p.motion, p.local_velocity())
	if p.avatar.anim_ctl and _helping(main, p):
		p.avatar.anim_ctl.set_state("helper")


static func _armed(main: Node) -> bool:
	return str(main.run.get("weapon", "")) != "melee" and not ShopStock.owned_guns(main.run).is_empty()


static func _helping(main: Node, p: Player) -> bool:
	if not bool(p.get_meta("revive_held", false)):
		return false
	for o in _all_players(main):
		if o != p and o.motion.downed and o.position.distance_to(p.position) <= HELPER_ANIM_RANGE:
			return true
	return false


static func _all_players(main: Node) -> Array:
	var out: = [main.player]
	for id in main.coop_avatars:
		var a: Player = main.coop_avatars[id]
		if a and is_instance_valid(a):
			out.append(a)
	return out



static func input_extras(main: Node) -> Dictionary:
	var d: = driver(main)
	var p: Player = main.player
	return {"cr": p.motion.crouch, "sp": d.sprint_held(), "jq": d.jump_seq, "em": d.emote_seq * 8 + maxi(d.emote_id, 0), 
		"rv": d.revive_held(), "pq": d.ping_seq, "pp": d.ping_req}



static func remote_move(main: Node, avatar: Player, move: Vector2, inp: Dictionary, delta: float) -> void :
	var m: = avatar.motion
	if typeof(inp.get("cr", null)) == TYPE_BOOL and bool(inp.cr) != m.crouch:
		m.toggle_crouch()
	m.set_sprint(bool(inp.get("sp", false)))
	var jq: = int(inp.get("jq", 0))
	if jq != int(avatar.get_meta("an_jq", 0)):
		avatar.set_meta("an_jq", jq)
		m.request_jump()
	var em: = int(inp.get("em", 0))
	if em != int(avatar.get_meta("an_em", 0)):
		avatar.set_meta("an_em", em)
		if em >= 8:
			m.start_emote(em % 8)
	avatar.set_meta("revive_held", bool(inp.get("rv", false)))
	Ping.from_input(main, avatar, inp)

	avatar.speed_mult = EnvWater.move_factor(avatar.position)
	var moving: = avatar.move(move, delta)
	moving = _vault_step(avatar, moving, delta)
	m.injured = _hp_share(main, avatar) < AnimRoles.LIMP_HP
	var dmg: = m.tick(delta, moving, WaterQuery.depth_at(main.get_tree(), avatar.position))
	if dmg > 0.0 and not m.downed:
		main._hurt_player(avatar, dmg, "drowned")
	if moving:
		var z = _nearest_zombie(main, avatar.position)
		if z != null:
			avatar.strafe_face(z.position)
	avatar.avatar.drive(m, avatar.local_velocity())


static func _nearest_zombie(main: Node, from: Vector3) -> Variant:
	var best = null
	var bd: = AIM_RANGE
	for z in main.zombies:
		if is_instance_valid(z) and not z.dead:
			var dd: float = z.position.distance_to(from)
			if dd < bd:
				bd = dd
				best = z
	return best




static func player_word(p: Player, revive_p: = 0.0) -> int:
	var c: = p.avatar
	var lv: = p.local_velocity()
	var stance: = "none"
	if c.held.begins_with("gun:"):
		stance = "pistol" if c.held.ends_with("pistol") or c.held.ends_with("revolver") else "rifle"
	elif c.held.begins_with("melee:"):
		stance = "melee"
	var st: = p.motion.state()
	if c.dead:
		st = Locomotion.State.DEAD
	return AnimNet.pack_player({"state": st, "dir": atan2(lv.x, lv.y), "speed": lv.length(), "emote": maxi(p.motion.emote, 0), 
		"stance": stance, "aiming": c.pose.aiming, "sprint": p.motion.sprinting, "revive": revive_p, "death": c.death_variant, 
		"injured": p.motion.injured, "carrying": p.motion.carrying, "dragging": p.motion.dragging})


static func pack_into(main: Node, state: Dictionary) -> void :
	var plist: Dictionary = state.get("players", {})
	for id in plist:
		var p: Player = main.player if int(id) == 1 and main.coop.role == CoopSession.Role.HOST else main.coop_avatars.get(id, null)
		if p == null or not is_instance_valid(p):
			continue
		plist[id]["a"] = player_word(p, float(p.get_meta("revive_progress", 0.0)))
		plist[id]["ev"] = p.avatar.ev_ring
	var za: = PackedByteArray()
	var zl: Dictionary = state.get("zombies", {})
	var by_id: = {}
	for z in main.zombies:
		if z.has_meta("coop_id"):
			by_id[int(z.get_meta("coop_id"))] = z
	for zid in zl:
		var z = by_id.get(int(zid), null)
		za.append_array(z.net_bytes() if z != null else PackedByteArray([0, 32, 0]))
	state["za"] = za
	var zd: = {}
	for z in main.zombies:
		if z.dead and z.has_meta("coop_id") and not z.has_meta("zd_sent"):
			z.set_meta("zd_sent", true)
			zd[int(z.get_meta("coop_id"))] = AnimRoles.variant(z.anim_seed(), 3)
	if not zd.is_empty():
		state["zd"] = zd

	state["pg"] = Ping.pack(main)
	state["cr"] = (main.run.get("crates", []) as Array).duplicate(true)



static func before_zombie_snap(main: Node, state: Dictionary) -> void :
	var zd: Variant = state.get("zd", {})
	if typeof(zd) != TYPE_DICTIONARY:
		return
	for zid in zd:
		var z = main._coop_find_zombie(int(zid))
		if z != null and not z.dead:
			z.kill_net()
			z.set_meta("coop_dying_ms", Time.get_ticks_msec())



static func keep_dying(main: Node, seen: Dictionary) -> void :
	var now: = Time.get_ticks_msec()
	for z in main.zombies:
		if z.has_meta("coop_dying_ms") and z.has_meta("coop_id") and now - int(z.get_meta("coop_dying_ms")) < 5000:
			seen[int(z.get_meta("coop_id"))] = true



static func apply_snap(main: Node, state: Dictionary) -> void :
	var d: = driver(main)
	var plist: Variant = state.get("players", {})
	if typeof(plist) == TYPE_DICTIONARY:
		for key in plist:
			var rec: Dictionary = plist[key]
			var id: = int(key)
			var p: Player = main.player if id == main.coop.local_id else main.coop_avatars.get(id, null)
			if p == null or not is_instance_valid(p):
				continue
			if rec.has("a"):
				var w: = AnimNet.unpack_player(int(rec.a))
				var was_down: = p.motion.downed
				p.motion.downed = int(w.state) == Locomotion.State.DOWNED
				if p == main.player and was_down != p.motion.downed:
					DownedAnim.play(p, "down" if p.motion.downed else "up")
				if p == main.player:
					p.motion.carrying = bool(w.carrying)
					p.motion.dragging = bool(w.dragging)
				if p != main.player:
					d.set_remote(p, w)
			if p != main.player and rec.has("ev"):
				var ring: = PackedInt32Array(rec.ev)
				var last: = int(p.get_meta("an_ev", 0))
				for e in AnimNet.new_events(ring, last):
					last = maxi(last, int(e[0]))
					var nm: = AnimNet.event_name(int(e[1]))
					if nm != "" and nm != "jump" and nm != "land":
						p.avatar.play_event(nm, int(e[1]) >> 8)
					elif nm == "jump":
						p.motion.request_jump()
				p.set_meta("an_ev", last)
	if state.has("pg"):
		Ping.apply(main, state.pg)
	if typeof(state.get("cr", null)) == TYPE_ARRAY and not main.run.is_empty():
		main.run["crates"] = (state.cr as Array).duplicate(true)
	var za: Variant = state.get("za", null)
	var zl: Variant = state.get("zombies", {})
	if za is PackedByteArray and typeof(zl) == TYPE_DICTIONARY:
		var i: = 0
		for zid in zl:
			var z = main._coop_find_zombie(int(zid))
			if z != null:
				z.apply_net(za, i * 3)
			i += 1












const VAULT_TIME: = 0.55
const VAULT_LOW: = 0.45
const VAULT_HIGH: = 1.3



static func _hp_share(main: Node, p: Player) -> float:
	var mx: = float(main._max_hp()) if main.has_method("_max_hp") else 100.0
	if mx <= 0.0:
		return 1.0
	var hp: = 0.0
	if p == main.player:
		var run: Dictionary = main.run if typeof(main.get("run")) == TYPE_DICTIONARY else {}
		if not run.has("hp"):
			return 1.0
		hp = float(run.hp)
	elif p.has_meta("coop_hp"):
		hp = float(p.get_meta("coop_hp"))
	else:
		return 1.0
	return hp / mx



static func _actor(main: Node) -> Player:
	var a: Variant = main._actor() if main.has_method("_actor") else main.player
	return a as Player if a != null and is_instance_valid(a) else null



static func consumed(main: Node, what: String) -> void :
	var p: = _actor(main)
	if p and p.avatar:
		p.avatar.act(what)



static func machine_used(main: Node, p: Player, text: String) -> void :
	if p == null or p.avatar == null:
		return
	if text.begins_with("Repair"):
		p.avatar.act("repair")
	elif text.begins_with("Refuel"):
		p.avatar.act("refuel")
	else:
		p.avatar.act("panel")



static func repaired(main: Node) -> void :
	var p: = _actor(main)
	if p and p.avatar:
		p.avatar.act("repair")




static func _vault_step(p: Player, moving: bool, delta: float) -> bool:
	var m: = p.motion
	if p.has_meta("vault"):
		var v: Dictionary = p.get_meta("vault")
		v.t = float(v.t) + delta / VAULT_TIME
		var k: = clampf(float(v.t), 0.0, 1.0)
		p.position = (v.from as Vector3).lerp(v.to, k)
		p.velocity = ((v.to as Vector3) - (v.from as Vector3)) / VAULT_TIME
		if k >= 1.0:
			p.remove_meta("vault")
		return true
	if not ("jump" in m.events) or not moving:
		return moving
	var to: Variant = vault_target(p)
	if to == null:
		return moving

	m.events.erase("jump")
	m.airborne = false
	m.air_y = 0.0
	m.air_v = 0.0
	p.set_meta("vault", {"from": p.position, "to": to, "t": 0.0})
	if p.avatar:
		p.avatar.act("vault")
	return true




static func vault_target(p: Player) -> Variant:
	if not p.is_inside_tree() or p.motion.in_deep_water() or p.motion.downed or p.motion.crouch or p.motion.dead:
		return null
	var space: = p.get_world_3d().direct_space_state
	if space == null:
		return null
	var fwd: = Vector3(sin(p.rotation.y), 0, cos(p.rotation.y))
	var base: = p.global_position
	var ex: Array[RID] = [p.get_rid()]
	var lo: = PhysicsRayQueryParameters3D.create(base + Vector3(0, VAULT_LOW, 0), base + Vector3(0, VAULT_LOW, 0) + fwd * 1.0, 1, ex)
	var hit: = space.intersect_ray(lo)
	if hit.is_empty():
		return null
	var hi: = PhysicsRayQueryParameters3D.create(base + Vector3(0, VAULT_HIGH, 0), base + Vector3(0, VAULT_HIGH, 0) + fwd * 1.8, 1, ex)
	if not space.intersect_ray(hi).is_empty():
		return null
	var near: = Vector2(hit.position.x - base.x, hit.position.z - base.z).length()
	var cap: = CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	for depth: float in [0.6, 1.0, 1.4]:
		var land: Vector3 = base + fwd * (near + depth + 0.45)
		land.y = base.y
		var q: = PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), land + Vector3(0, 0.95, 0))
		q.collision_mask = 1
		q.exclude = ex
		if space.intersect_shape(q, 1).is_empty():
			return land
	return null



static func barricade_bang(main: Node, pieces: Array) -> void :
	for z in main.zombies:
		if not is_instance_valid(z) or z.dead or not (z is Zombie):
			continue
		for pc in pieces:
			if pc is Node3D and pc.visible and Vector2(z.position.x - pc.position.x, z.position.z - pc.position.z).length() <= BaseRepair.HIT_RANGE:
				z.door_break()
				break





static func tick_world(main: Node, delta: float) -> void :
	if main.mode != "play" or main.run.is_empty():
		return
	Haul.tick(main, delta)
	Creatures.tick(main, delta)
	Ping.tick(main)


static func haul_text(main: Node) -> String:
	return Haul.interact_text(main)



static func haul_interact(main: Node, actor: Player) -> bool:
	return Haul.interact(main, actor)
