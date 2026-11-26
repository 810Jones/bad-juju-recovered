extends RefCounted











const MAX_ACTIONS: = 32
const MAX_HITS: = 16
const MAX_DEFENSES: = 12
const MAX_LOOT: = 24
const MAX_ZOMBIES: = 40
const MOVE_STEP: = 0.2
const PLAYER_HP: = 100.0
const ZOMBIE_HP: = 60.0
const ZOMBIE_REACH: = 1.2
const ZOMBIE_DPS: = 8.0
const ZOMBIE_DEFENSE_DPS: = 10.0
const FIRE_RANGE: = 8.0
const FIRE_DAMAGE: = 35.0
const FIRE_COOLDOWN: = 0.25
const THROW_RADIUS: = 2.5
const THROW_DAMAGE: = 50.0
const THROW_COOLDOWN: = 3.0
const TOWER_RANGE: = 6.0
const TOWER_DAMAGE: = 20.0
const TOWER_COOLDOWN: = 1.0
const PICKUP_RANGE: = 6.0
const KILL_REWARD: = 10
const START_MONEY: = 50
const DEFENSE_COST: = {"barricade": 10, "tower": 20}
const DEFENSE_HP: = {"barricade": 100.0, "tower": 60.0}
const LOOT_KINDS: = ["ammo", "medkit"]


var day_seconds: = 20.0
var spawn_radius: = 14.0
var zombie_speed: = 1.6

var worlds: Dictionary = {}
var _rngs: Dictionary = {}


func state_for(session_id: String) -> Dictionary:
	if not worlds.has(session_id):
		worlds[session_id] = {
			"money": START_MONEY, 
			"day": 1, 
			"phase": "day", 
			"phase_t": 0.0, 
			"wave": 1, 
			"horde": 0, 
			"players": {}, 
			"zombies": {}, 
			"buildings": {}, 
			"defenses": [], 
			"barricade_hp": 0.0, 
			"loot": {}, 
			"actions": [], 
			"hits": [], 
			"kills": 0, 
			"zombies_spawned": 0, 
			"tower_hits": 0, 
			"loot_picked": 0, 
			"defenses_lost": 0, 
			"_next_zid": 1, 
			"_next_lid": 1, 
			"env": EnvSession.fresh(), 
		}
		var rng: = RandomNumberGenerator.new()
		rng.seed = session_id.hash()
		_rngs[session_id] = rng
	return worlds[session_id]


func has_world(session_id: String) -> bool:
	return worlds.has(session_id)


func count() -> int:
	return worlds.size()


func drop(session_id: String) -> void :
	worlds.erase(session_id)
	_rngs.erase(session_id)


func remove_player(session_id: String, slot: int) -> void :
	if worlds.has(session_id):
		worlds[session_id].players.erase(slot)


func pack(session_id: String) -> Dictionary:
	var out: = {}
	var w: = state_for(session_id)
	for k in w:
		if not str(k).begins_with("_"):
			out[k] = w[k]
	return out.duplicate(true)




func apply_input(session_id: String, slot: int, inp: Dictionary) -> void :
	var w: = state_for(session_id)
	var p: = _player(w, slot)
	var mv: Variant = inp.get("move", Vector2.ZERO)

	if typeof(mv) == TYPE_VECTOR2 and (mv as Vector2).is_finite():
		var m: Vector2 = (mv as Vector2).limit_length(1.0)
		if m.length() > 0.01:
			var np: Vector3 = p.pos + Vector3(m.x, 0.0, m.y) * MOVE_STEP


			var wr: Rect2 = Expansions.WORLD
			np.x = clampf(np.x, wr.position.x, wr.end.x)
			np.z = clampf(np.z, wr.position.y, wr.end.y)
			p["pos"] = np
			p["rot_y"] = atan2(m.x, m.y)


func apply_action(session_id: String, slot: int, act: String, msg: Dictionary = {}) -> void :
	var w: = state_for(session_id)
	var acts: Array = w.actions
	acts.append({"slot": slot, "act": act})
	while acts.size() > MAX_ACTIONS:
		acts.pop_front()
	var p: = _player(w, slot)
	match act:
		"fire":
			if float(p.fire_cd) > 0.0:
				return
			p["fire_cd"] = FIRE_COOLDOWN
			var zid: = _nearest_zombie(w, p.pos, FIRE_RANGE)
			if zid != -1:
				_damage_zombie(session_id, w, zid, FIRE_DAMAGE, slot)
		"throw":
			if float(p.throw_cd) > 0.0:
				return
			p["throw_cd"] = THROW_COOLDOWN
			var center: = _nearest_zombie(w, p.pos, FIRE_RANGE)
			if center == -1:
				return
			var at: Vector3 = w.zombies[center].pos
			for zid in w.zombies.keys():
				if w.zombies.has(zid) and (w.zombies[zid].pos as Vector3).distance_to(at) <= THROW_RADIUS:
					_damage_zombie(session_id, w, zid, THROW_DAMAGE, slot)
		"build":
			var kind: = str(msg.get("kind", "barricade"))
			if not DEFENSE_COST.has(kind) or (w.defenses as Array).size() >= MAX_DEFENSES:
				return
			if int(w.money) < int(DEFENSE_COST[kind]):
				return
			w["money"] = int(w.money) - int(DEFENSE_COST[kind])
			(w.defenses as Array).append({"kind": kind, "pos": p.pos, "hp": DEFENSE_HP[kind], "max_hp": DEFENSE_HP[kind], "cd": 0.0, "by": slot})
		"interact":
			if EnvSession.interact(w.env, p.pos) != "":
				return
			var best: = -1
			var best_d: = PICKUP_RANGE
			for lid in w.loot:
				var d: float = (w.loot[lid].pos as Vector3).distance_to(p.pos)
				if d <= best_d:
					best = lid
					best_d = d
			if best != -1:
				var lkind: String = w.loot[best].kind
				p.items[lkind] = int(p.items.get(lkind, 0)) + 1
				w.loot.erase(best)
				w["loot_picked"] = int(w.loot_picked) + 1
		"medicine":
			if int(p.items.get("medkit", 0)) > 0:
				p.items["medkit"] = int(p.items.medkit) - 1
				p["hp"] = minf(PLAYER_HP, float(p.hp) + 40.0)
		_:
			pass




func tick(session_id: String, delta: float, members: Array) -> void :
	var w: = state_for(session_id)
	_sync_players(w, members)
	w["phase_t"] = float(w.phase_t) + delta
	for slot in w.players:
		var p: Dictionary = w.players[slot]
		p["fire_cd"] = maxf(0.0, float(p.fire_cd) - delta)
		p["throw_cd"] = maxf(0.0, float(p.throw_cd) - delta)
	if w.phase == "day":
		if float(w.phase_t) >= day_seconds:
			_start_night(session_id, w)
	else:
		_move_and_attack(w, delta)
		_tick_towers(session_id, w, delta)
		if (w.zombies as Dictionary).is_empty():
			w["wave"] = int(w.wave) + 1
			w["day"] = int(w.wave)
			w["phase"] = "day"
			w["phase_t"] = 0.0
	EnvSession.on_day(w.env, int(w.day))
	EnvSession.tick(w.env, w.players, delta)
	w["horde"] = (w.zombies as Dictionary).size()
	var bhp: = 0.0
	for d in w.defenses:
		if d.kind == "barricade":
			bhp += float(d.hp)
	w["barricade_hp"] = bhp


func _start_night(session_id: String, w: Dictionary) -> void :
	w["phase"] = "night"
	w["phase_t"] = 0.0
	var rng: RandomNumberGenerator = _rngs[session_id]
	var n: = mini(2 + 2 * int(w.wave), MAX_ZOMBIES)
	var center: = _players_center(w)
	for i in range(n):
		var ang: = rng.randf() * TAU
		var zid: int = w._next_zid
		w["_next_zid"] = zid + 1
		w.zombies[zid] = {"type": "walker", "pos": center + Vector3(cos(ang), 0.0, sin(ang)) * spawn_radius, "rot_y": 0.0, "hp": ZOMBIE_HP, "dead": false}
	w["zombies_spawned"] = int(w.get("zombies_spawned", 0)) + n


func _move_and_attack(w: Dictionary, delta: float) -> void :
	for zid in w.zombies:
		var z: Dictionary = w.zombies[zid]
		var zpos: Vector3 = z.pos

		var blocked: = false
		for d in w.defenses:
			if (d.pos as Vector3).distance_to(zpos) <= ZOMBIE_REACH:
				d["hp"] = float(d.hp) - ZOMBIE_DEFENSE_DPS * delta
				blocked = true
				break
		if blocked:
			continue
		var target: = -1
		var best: = INF
		for slot in w.players:
			var dd: float = (w.players[slot].pos as Vector3).distance_to(zpos)
			if dd < best:
				best = dd
				target = slot
		if target == -1:
			continue
		var p: Dictionary = w.players[target]
		if best <= ZOMBIE_REACH:
			p["hp"] = float(p.hp) - ZOMBIE_DPS * delta
			if float(p.hp) <= 0.0:
				p["hp"] = PLAYER_HP
				p["pos"] = EnvSession.spawn_point(0)
				p["downs"] = int(p.downs) + 1
		else:
			var dir: Vector3 = ((p.pos as Vector3) - zpos).normalized()
			z["pos"] = zpos + dir * minf(zombie_speed * delta, best - ZOMBIE_REACH * 0.9)
			z["rot_y"] = atan2(dir.x, dir.z)
	var kept: = []
	for d in w.defenses:
		if float(d.hp) > 0.0:
			kept.append(d)
		else:
			w["defenses_lost"] = int(w.defenses_lost) + 1
	w["defenses"] = kept


func _tick_towers(session_id: String, w: Dictionary, delta: float) -> void :
	for d in w.defenses:
		if d.kind != "tower":
			continue
		d["cd"] = maxf(0.0, float(d.cd) - delta)
		if float(d.cd) > 0.0:
			continue
		var zid: = _nearest_zombie(w, d.pos, TOWER_RANGE)
		if zid == -1:
			continue
		d["cd"] = TOWER_COOLDOWN
		w["tower_hits"] = int(w.tower_hits) + 1
		_damage_zombie(session_id, w, zid, TOWER_DAMAGE, "tower")


func _damage_zombie(session_id: String, w: Dictionary, zid: int, dmg: float, by: Variant) -> void :
	if not w.zombies.has(zid):
		return
	var z: Dictionary = w.zombies[zid]
	z["hp"] = float(z.hp) - dmg
	var killed: = float(z.hp) <= 0.0
	var hits: Array = w.hits
	hits.append({"zid": zid, "dmg": dmg, "by": by, "killed": killed})
	while hits.size() > MAX_HITS:
		hits.pop_front()
	if not killed:
		return
	w.zombies.erase(zid)
	w["kills"] = int(w.kills) + 1
	w["money"] = int(w.money) + KILL_REWARD
	if (w.loot as Dictionary).size() < MAX_LOOT:
		var lid: int = w._next_lid
		w["_next_lid"] = lid + 1
		w.loot[lid] = {"kind": LOOT_KINDS[lid % LOOT_KINDS.size()], "pos": z.pos}


func _nearest_zombie(w: Dictionary, from: Vector3, rng: float) -> int:
	var best: = -1
	var best_d: = rng
	for zid in w.zombies:
		var d: float = (w.zombies[zid].pos as Vector3).distance_to(from)
		if d <= best_d:
			best = zid
			best_d = d
	return best


func _player(w: Dictionary, slot: int) -> Dictionary:
	if not w.players.has(slot):
		var i: int = (w.players as Dictionary).size()
		w.players[slot] = {"pos": EnvSession.spawn_point(i), "rot_y": 0.0, 
				"hp": PLAYER_HP, "connected": true, 
			"fire_cd": 0.0, "throw_cd": 0.0, "items": {}, "downs": 0}
	return w.players[slot]


func _sync_players(w: Dictionary, members: Array) -> void :
	for slot in members:
		_player(w, int(slot))
	for slot in (w.players as Dictionary).keys():
		if not members.has(slot):
			w.players.erase(slot)


func _players_center(w: Dictionary) -> Vector3:
	if (w.players as Dictionary).is_empty():
		return Vector3.ZERO
	var c: = Vector3.ZERO
	for slot in w.players:
		c += w.players[slot].pos
	return c / float((w.players as Dictionary).size())
