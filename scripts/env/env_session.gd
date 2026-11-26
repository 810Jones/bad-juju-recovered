class_name EnvSession
extends RefCounted







const RESPAWN_HP: = 100.0


static func fresh() -> Dictionary:
	return {"v": EnvMissions.ENV_VERSION, "unlocked": ["forest"], "keys": [], "done": [], "sites": {}}



static func spawn_point(i: int) -> Vector3:
	return MapLayout.ZONES["base"].center + Vector3(1.5 * float(i % 8), 0.0, 2.0)



static func on_day(env: Dictionary, day: int) -> Array:
	var out: = []
	var list: Array = env.unlocked
	for name in Expansions.ORDER.slice(list.size()):
		if int(Expansions.UNLOCK_DAY.get(name, 0)) > day:
			break
		list.append(name)
		out.append(name)
	return out


static func is_unlocked(env: Dictionary, region: String) -> bool:
	return (env.unlocked as Array).has(region)


static func is_safe(env: Dictionary, p: Vector3) -> bool:
	var q: = Vector2(p.x, p.z)
	if MapLayout.SAFE_RECT.has_point(q):
		return true
	var r: = Expansions.region_at(q)
	return r != "" and is_unlocked(env, r)



static func radiation_dps(env: Dictionary, p: Vector3) -> float:
	if is_safe(env, p) or World.in_store_lot(p):
		return 0.0
	return float(World.DEAD_ZONE_DAMAGE)



static func tick(env: Dictionary, players: Dictionary, delta: float) -> int:
	var downs: = 0
	var i: = 0
	for slot in players:
		var p: Dictionary = players[slot]
		var dps: = radiation_dps(env, p.get("pos", Vector3.ZERO))
		p["rad"] = dps > 0.0
		if dps > 0.0:
			p["hp"] = float(p.get("hp", RESPAWN_HP)) - dps * delta
			if float(p.hp) <= 0.0:
				p["hp"] = RESPAWN_HP
				p["pos"] = spawn_point(i)
				p["downs"] = int(p.get("downs", 0)) + 1
				downs += 1
		i += 1
	return downs


static func can_enter(env: Dictionary, site: String) -> bool:
	if not EnvMissions.SCENES.has(site) or not is_unlocked(env, EnvMissions.region_of(site)):
		return false
	return (env.keys as Array).has(site) if EnvLayout.KEYS.has(site) else true




static func interact(env: Dictionary, p: Vector3) -> String:
	if is_unlocked(env, EnvMissions.SITE_UNLOCK_REGION):
		for k in EnvLayout.KEYS:
			if not (env.keys as Array).has(k) and p.distance_to(EnvLayout.key_position(k)) < EnvMissions.PICKUP_RANGE:
				(env.keys as Array).append(k)
				return "key:" + k
	for s in EnvLayout.SITES:
		if p.distance_to(EnvLayout.SITES[s].door) < EnvMissions.DOOR_RANGE and can_enter(env, s):
			if not (env.done as Array).has(s):
				(env.done as Array).append(s)
			var sites: Dictionary = env.sites
			if not sites.has(s):
				sites[s] = {"dead": [], "looted": [], "visits": 0}
			sites[s]["visits"] = int(sites[s].get("visits", 0)) + 1
			return "site:" + s
	return ""



static func pack(env: Dictionary) -> Dictionary:
	return {"v": int(env.get("v", EnvMissions.ENV_VERSION)), "unlocked": (env.unlocked as Array).duplicate(), 
		"keys": (env.keys as Array).duplicate(), "done": (env.done as Array).duplicate(), "sites": (env.sites as Dictionary).duplicate(true)}
