class_name EnvMissions
extends RefCounted







const SITE_UNLOCK_REGION: = "village"
const SCENES: = {"hospital": "res://scenes/env/hospital.tscn", "factory": "res://scenes/env/factory.tscn", 
	"police": "res://scenes/env/police.tscn", "mall": "res://scenes/env/mall.tscn", 
	"bowling": "res://scenes/env/bowling.tscn", "aquarium": "res://scenes/env/aquarium.tscn"}
const PICKUP_RANGE: = 1.8
const DOOR_RANGE: = 3.5


const ENV_VERSION: = 2

const MAX_DEAD: = 64
const MAX_LOOTED: = 128


static func _env(run: Dictionary) -> Dictionary:
	if typeof(run.get("env", null)) != TYPE_DICTIONARY or not run.env.has("sites"):
		Expansions.ensure(run)
	return run.env


static func sites_open() -> bool:
	return Expansions.is_unlocked(SITE_UNLOCK_REGION)


static func has_key(run: Dictionary, site: String) -> bool:
	return _env(run).keys.has(site)



static func take_key(run: Dictionary, site: String) -> bool:
	if not sites_open() or not EnvLayout.KEYS.has(site) or has_key(run, site):
		return false
	_env(run).keys.append(site)
	return true


static func region_of(site: String) -> String:
	return EnvLayout.SITES[site].get("region", SITE_UNLOCK_REGION) if EnvLayout.SITES.has(site) else ""


static func can_enter(run: Dictionary, site: String) -> bool:
	if not SCENES.has(site) or not Expansions.is_unlocked(region_of(site)):
		return false
	return has_key(run, site) if EnvLayout.KEYS.has(site) else true



static func lock_reason(run: Dictionary, site: String) -> String:
	if not SCENES.has(site) or not Expansions.is_unlocked(region_of(site)):
		return "Behind the radiation"
	if EnvLayout.KEYS.has(site) and not has_key(run, site):
		var k: Dictionary = EnvLayout.KEYS[site]
		return "Locked. Mission: find the %s in %s" % [k.title, k.hint]
	return ""


static func mark_done(run: Dictionary, site: String) -> void :
	if not _env(run).done.has(site):
		_env(run).done.append(site)



static func briefing() -> Array:
	var out: = []
	for site in EnvLayout.KEYS:
		var k: Dictionary = EnvLayout.KEYS[site]
		out.append("%s: find the %s in %s" % [EnvLayout.SITES[site].title, k.title, k.hint])
	return out





static func migrate(env: Dictionary) -> void :
	var v: = int(env.get("v", 1)) if typeof(env.get("v", null)) in [TYPE_INT, TYPE_FLOAT] else 1
	if v < 2:

		var fresh: = {}
		for s in env.get("done", []):
			if typeof(s) == TYPE_STRING and SCENES.has(s):
				fresh[s] = {"dead": [], "looted": [], "visits": 1}
		env["sites"] = fresh
	env["v"] = ENV_VERSION
	env["sites"] = clean_sites(env.get("sites", {}))
	env["keys"] = (env["keys"] as Array).filter( func(k): return typeof(k) == TYPE_STRING and EnvLayout.KEYS.has(k))
	env["done"] = (env["done"] as Array).filter( func(k): return typeof(k) == TYPE_STRING and SCENES.has(k))

	var passes: Array = []
	for p in (env.get("passes", []) if typeof(env.get("passes", null)) == TYPE_ARRAY else []):
		if typeof(p) == TYPE_STRING and p != "" and p.length() < 32 and not passes.has(p) and passes.size() < MAX_PASSES:
			passes.append(p)
	env["passes"] = passes



static func clean_sites(raw: Variant) -> Dictionary:
	var out: = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for s in raw:
		if typeof(s) != TYPE_STRING or not SCENES.has(s) or typeof(raw[s]) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = raw[s]
		var dead: Array = []
		for i in (e.get("dead", []) if typeof(e.get("dead", null)) == TYPE_ARRAY else []):
			if typeof(i) in [TYPE_INT, TYPE_FLOAT] and int(i) >= 0 and int(i) < MAX_DEAD and not dead.has(int(i)):
				dead.append(int(i))
		var looted: Array = []
		for k in (e.get("looted", []) if typeof(e.get("looted", null)) == TYPE_ARRAY else []):
			if typeof(k) == TYPE_STRING and k.length() < 64 and not looted.has(k) and looted.size() < MAX_LOOTED:
				looted.append(k)
		var visits: int = maxi(0, int(e.get("visits", 0))) if typeof(e.get("visits", null)) in [TYPE_INT, TYPE_FLOAT] else 0
		out[s] = {"dead": dead, "looted": looted, "visits": visits}
	return out






static var door_pass: = {}
const MAX_PASSES: = 16


static func set_door_pass(door: String, pass_id: String) -> void :
	if EnvInterior.LOCKABLE.has(door):
		door_pass[door] = pass_id


static func has_pass(run: Dictionary, pass_id: String) -> bool:
	return (_env(run).get("passes", []) as Array).has(pass_id)


static func grant_pass(run: Dictionary, pass_id: String) -> bool:
	var env: = _env(run)
	if typeof(env.get("passes", null)) != TYPE_ARRAY:
		env["passes"] = []
	if pass_id == "" or env.passes.has(pass_id) or env.passes.size() >= MAX_PASSES:
		return false
	env.passes.append(pass_id)
	return true


static func door_locked(run: Dictionary, door: String) -> bool:
	var p: = str(door_pass.get(door, ""))
	return p != "" and not has_pass(run, p)


static func locked_doors(run: Dictionary, site: String) -> Array:
	return EnvInterior.LOCKABLE.keys().filter( func(id): return EnvInterior.LOCKABLE[id][0] == site and door_locked(run, id))



static func job_spots() -> Array:
	var out: = []
	for s in EnvInterior.WINGS:
		for room in EnvInterior.wing_rooms(s):
			out.append({"site": s, "room": room, "region": region_of(s), "pos": EnvInterior.job_spot(s, room)})
	return out


static func site_state(run: Dictionary, site: String) -> Dictionary:
	var sites: Dictionary = _env(run).sites
	if not sites.has(site):
		sites[site] = {"dead": [], "looted": [], "visits": 0}
	return sites[site]



static func record_kill(run: Dictionary, site: String, i: int) -> void :
	if not SCENES.has(site) or i < 0 or i >= MAX_DEAD:
		return
	var dead: Array = site_state(run, site).dead
	if not dead.has(i):
		dead.append(i)


static func is_dead(run: Dictionary, site: String, i: int) -> bool:
	return site_state(run, site).dead.has(i)


static func record_looted(run: Dictionary, site: String, key: String) -> void :
	var looted: Array = site_state(run, site).looted
	if not looted.has(key) and looted.size() < MAX_LOOTED:
		looted.append(key)


static func record_visit(run: Dictionary, site: String) -> void :
	var st: = site_state(run, site)
	st.visits = int(st.visits) + 1
