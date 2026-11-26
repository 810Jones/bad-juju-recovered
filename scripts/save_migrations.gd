class_name SaveMigrations
extends RefCounted




const RUN_VERSION: = 3


static func profile_version(d: Dictionary) -> int:
	return int(d.get("version", 0))


static func run_version(d: Dictionary) -> int:
	return int(d.get("v", 0))


static func is_newer_profile(d: Dictionary) -> bool:
	return not d.is_empty() and profile_version(d) > Profile.VERSION


static func is_newer_run(d: Dictionary) -> bool:
	return not d.is_empty() and run_version(d) > RUN_VERSION


static func is_run_document_usable(d: Dictionary) -> bool:
	return typeof(d.get("run")) == TYPE_DICTIONARY and d.run.has("phase")




static func migrate_profile(d: Dictionary) -> Dictionary:
	if d.is_empty() or is_newer_profile(d):
		return d
	var v: = profile_version(d)
	if v < 1:
		_profile_to_v1(d)
		v = 1
	if v < 2:
		_profile_to_v2(d)
		v = 2
	_profile_current_defaults(d)
	d["version"] = Profile.VERSION
	return d




static func migrate_run_document(d: Dictionary) -> Dictionary:
	if d.is_empty() or is_newer_run(d):
		return d
	if not is_run_document_usable(d):
		return d
	var body: Dictionary = d.run
	if run_version(d) < 2:
		_run_v1_to_v2(body)
	if run_version(d) < 3:
		_run_v2_to_v3(body)
	_run_current_defaults(body)
	d["v"] = RUN_VERSION
	d["run"] = body
	if not d.has("player") or typeof(d.player) != TYPE_ARRAY or d.player.size() < 2\
	or not _finite_num(d.player[0]) or not _finite_num(d.player[1]):
		d["player"] = [0.0, 0.0]
	d["player"] = [float(d.player[0]), float(d.player[1])]
	d["interrupted"] = d.get("interrupted", false) if typeof(d.get("interrupted", false)) == TYPE_BOOL else false

	if d.has("world") and not _finite_num(d.world):
		d["world"] = 1
	_world_shrink(d)
	_clamp_positions(d)
	return d



static func _finite_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(float(v)))



static func _num(v: Variant, default: float) -> float:
	return float(v) if _finite_num(v) else default



static func _int(v: Variant, default: int) -> int:
	if not _finite_num(v) or absf(float(v)) > 2147483647.0:
		return default
	return int(v)


static func _xz_ok(a: Variant) -> bool:
	return typeof(a) == TYPE_ARRAY and (a as Array).size() >= 2 and _finite_num(a[0]) and _finite_num(a[1])


static func _in_world(x: float, z: float) -> Array:
	var wr: Rect2 = Expansions.WORLD
	return [clampf(x, wr.position.x, wr.end.x), clampf(z, wr.position.y, wr.end.y)]




static func _clamp_positions(d: Dictionary) -> void :
	d["player"] = _in_world(float(d.player[0]), float(d.player[1]))
	var body: Dictionary = d.run
	if typeof(body.get("bag", null)) == TYPE_DICTIONARY and (body.bag.has("pos") or not body.bag.is_empty()):
		body.bag.pos = _in_world(float(body.bag.pos[0]), float(body.bag.pos[1])) if _xz_ok(body.bag.get("pos", null)) else d.player.duplicate()
	if typeof(body.get("mission", null)) == TYPE_DICTIONARY and body.mission.has("at"):
		if _xz_ok(body.mission.at):
			body.mission.at = _in_world(float(body.mission.at[0]), float(body.mission.at[1]))
		else:
			body.mission = {}




static func _world_shrink(d: Dictionary) -> void :
	if int(d.get("world", 1)) >= Expansions.WORLD_VERSION:
		return
	var p: = Expansions.shrink_point(Vector2(float(d.player[0]), float(d.player[1])))
	d["player"] = [p.x, p.y]
	var body: Dictionary = d.run
	if typeof(body.get("bag", null)) == TYPE_DICTIONARY and _xz_ok(body.bag.get("pos", null)):
		var b: = Expansions.shrink_point(Vector2(float(body.bag.pos[0]), float(body.bag.pos[1])))
		body.bag.pos = [b.x, b.y]
	if typeof(body.get("mission", null)) == TYPE_DICTIONARY and _xz_ok(body.mission.get("at", null)):
		var m: = Expansions.shrink_point(Vector2(float(body.mission.at[0]), float(body.mission.at[1])))
		body.mission.at = [m.x, m.y]

	if typeof(body.get("loot_searched", null)) == TYPE_DICTIONARY:
		var moved: = {}
		for k in body.loot_searched:
			moved[_shrink_key(str(k))] = body.loot_searched[k]
		body.loot_searched = moved
	if typeof(body.get("env", null)) == TYPE_DICTIONARY and typeof(body.env.get("sites", null)) == TYPE_DICTIONARY:
		for s in body.env.sites:
			var st = body.env.sites[s]
			if typeof(st) == TYPE_DICTIONARY and typeof(st.get("looted", null)) == TYPE_ARRAY:
				var keys: Array = []
				for k in st.looted:
					var nk: = _shrink_key(str(k))
					if not keys.has(nk):
						keys.append(nk)
				st.looted = keys
	d["world"] = Expansions.WORLD_VERSION




static func _shrink_key(k: String) -> String:
	var parts: = k.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return k
	var p: = Expansions.shrink_point(Vector2(int(parts[0]), int(parts[1])))
	return LootTable.key(Vector3(p.x, 0, p.y))


static func _profile_to_v1(d: Dictionary) -> void :
	if not d.has("version"):
		d["version"] = 1


static func _profile_to_v2(d: Dictionary) -> void :


	d["version"] = 2


static func _profile_current_defaults(d: Dictionary) -> void :
	var saved_settings = d.get("settings", {})
	var settings: = {
		"sfx": 0.8, "music": 0.6, "quality": "medium", "damage_numbers": false, 
		"reduced_flash": false, "left_handed": false, 
		"input_mode": "auto", "look_sensitivity": 1.0, "invert_y": false, 
		"fov": 50.0, "look_smoothing": 0.5, "input_prompt_done": false, 
	}
	if typeof(saved_settings) == TYPE_DICTIONARY:
		settings.merge(saved_settings, true)
	d["settings"] = settings
	d["look"] = Wardrobe.normalize(d.get("look"))
	if not d.has("owned") or typeof(d.owned) != TYPE_ARRAY:
		d["owned"] = []
	if not d.has("tips") or typeof(d.tips) != TYPE_ARRAY:
		d["tips"] = []
	if not d.has("earned") or typeof(d.earned) != TYPE_ARRAY:
		d["earned"] = []

	d["coins"] = maxi(0, _int(d.get("coins", 0), 0))
	d["xp"] = maxi(0, _int(d.get("xp", 0), 0))
	d["best_day"] = maxi(0, _int(d.get("best_day", 0), 0))
	d["best_nightmare_nights"] = maxi(0, _int(d.get("best_nightmare_nights", 0), 0))
	d["total_kills"] = maxi(0, _int(d.get("total_kills", 0), 0))
	d["tutorial_done"] = _bool(d.get("tutorial_done", false))
	d["shop_spent"] = maxi(0, _int(d.get("shop_spent", 0), 0))
	d["owner_stories"] = maxi(0, _int(d.get("owner_stories", 0), 0))
	d["owner_job_done"] = _bool(d.get("owner_job_done", false))
	d["warehouse_known"] = _bool(d.get("warehouse_known", false))
	d["fresh_starts"] = maxi(0, _int(d.get("fresh_starts", 0), 0))
	d["tampered"] = _bool(d.get("tampered", false))
	d["name"] = str(d.get("name", ""))
	d["player_id"] = str(d.get("player_id", ""))



static func _bool(v: Variant) -> bool:
	if typeof(v) == TYPE_BOOL:
		return v
	return _finite_num(v) and float(v) != 0.0


static func _run_v1_to_v2(run: Dictionary) -> void :

	LootTable.migrate_run(run)


static func _run_v2_to_v3(run: Dictionary) -> void :

	if not run.has("late_keys") or typeof(run.late_keys) != TYPE_ARRAY:
		run.late_keys = []
	if not run.has("level_rewards_granted") or typeof(run.level_rewards_granted) != TYPE_ARRAY:
		run.level_rewards_granted = []


static func _run_current_defaults(run: Dictionary) -> void :


	for k in ["bag", "mission"]:
		if run.has(k) and typeof(run[k]) != TYPE_DICTIONARY:
			run[k] = {}
	if run.has("missions") and typeof(run.missions) != TYPE_ARRAY:
		run.missions = []
	elif run.has("missions"):
		run.missions = (run.missions as Array).filter( func(m): return typeof(m) == TYPE_DICTIONARY)
	LootTable.migrate_run(run)
	LateLock.ensure_defaults(run)
	LevelRewards.ensure_defaults(run)
	for k in ["day", "ammo_clip", "ammo_reserve", "food", "medicine", "kills", "night_kills"]:
		run[k] = maxi(0, _int(run.get(k, 0), 0))
	run.day = maxi(1, _int(run.get("day", 1), 1))

	run.hp = maxf(_num(run.get("hp", 100.0), 100.0), 0.0)
	run.pistol_owned = _bool(run.get("pistol_owned", false))
	if not run.has("loot_searched") or typeof(run.loot_searched) != TYPE_DICTIONARY:
		run.loot_searched = {}
	if typeof(run.get("lvl")) == TYPE_DICTIONARY:
		for k in run.lvl:
			run.lvl[k] = maxi(0, _int(run.lvl[k], 0))
	else:
		run.lvl = {}
