extends RefCounted












const LEVEL_NAMES: = {1: "Catacombs · Mossy tunnels", 2: "Catacombs · Bone maze", 3: "The Sanctum"}
const LEVEL_Y: = {0: 0.0, 1: -4.0, 2: -8.0, 3: -12.0}


const TIERS: = {
	1: {"count": [2, 3], "first": [["ammo", 8, 14, 0, "common"]], 
		"pool": [["ammo", 6, 12, 3, "common"], ["bandages", 1, 2, 2, "common"], ["food", 1, 1, 1, "common"], 
			["water", 1, 2, 1, "common"], ["nails", 1, 3, 1, "common"]]}, 
	2: {"count": [2, 3], "first": [["medicine", 1, 2, 0, "uncommon"], ["fuel", 1, 2, 0, "uncommon"]], 
		"pool": [["medicine", 1, 2, 3, "uncommon"], ["fuel", 1, 2, 3, "uncommon"], ["bandages", 1, 2, 1, "common"]]}, 
	3: {"count": [3, 3], "first": [], 
		"rare": [["hunting_rifle", 1, 1, 3, "rare"], ["shotgun", 1, 1, 3, "rare"], ["smg", 1, 1, 2, "rare"], 
			["rifle", 1, 1, 1, "elite"], ["scope", 1, 1, 2, "rare"], ["light", 1, 1, 2, "rare"], 
			["winter_coat", 1, 1, 1, "rare"], ["hazmat_suit", 1, 1, 2, "rare"]], 
		"pool": [["ammo", 12, 24, 3, "rare"], ["medicine", 1, 2, 2, "uncommon"], ["circuit_board", 1, 1, 1, "rare"]]}, 
}

const REFILL_DAYS: = {1: 1, 2: 1, 3: 2}

const RESPAWN_SEC: = {0: 360.0, 1: 360.0, 2: 360.0, 3: 720.0}

const BOSS_KIND: = "brute"
const BOSS_HP_MULT: = 3.0
const BOSS_DMG_MULT: = 1.5
const BOSS_PAY: = 150

const LEVEL_BAND: = 2.5



static func level_of(meta_level: Variant, groups: Array, local_y: float) -> int:
	if meta_level != null and typeof(meta_level) in [TYPE_INT, TYPE_FLOAT]:
		return clampi(int(meta_level), 0, 3)
	for k in [1, 2, 3]:
		if groups.has("level_%d" % k) or groups.has(StringName("level_%d" % k)) or groups.has("catacomb_l%d" % k) or groups.has(StringName("catacomb_l%d" % k)):
			return k
	return level_for_y(local_y)


static func level_for_y(local_y: float) -> int:
	if local_y < -10.0:
		return 3
	if local_y < -6.0:
		return 2
	if local_y < -2.0:
		return 1
	return 0



static func seed_for(key: String, day: int, level: int) -> int:
	return hash("%s|%d|%d" % [key, day, level]) & 2147483647


static func _pick(rng: RandomNumberGenerator, pool: Array) -> Array:
	var total: = 0
	for e in pool:
		total += int(e[3])
	var r: = rng.randi_range(1, maxi(total, 1))
	for e in pool:
		r -= int(e[3])
		if r <= 0:
			return e
	return pool[0]


static func _find(rng: RandomNumberGenerator, e: Array) -> Dictionary:
	var item: String = e[0]
	var kind: String = str((LootTable.ITEMS.get(item, {}) as Dictionary).get("kind", "material"))
	return {"item": item, "kind": kind, "amount": rng.randi_range(int(e[1]), int(e[2])), "rarity": str(e[4])}



static func roll(level: int, seed_value: int) -> Array:
	var t: Dictionary = TIERS.get(clampi(level, 1, 3))
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	for e in t.first:
		out.append(_find(rng, e))
	if t.has("rare"):
		out.append(_find(rng, _pick(rng, t.rare)))
	var count: = rng.randi_range(int(t.count[0]), int(t.count[1]))
	while out.size() < count:
		out.append(_find(rng, _pick(rng, t.pool)))
	return out


static func refill_days(level: int) -> int:
	return int(REFILL_DAYS.get(clampi(level, 1, 3), 1))


static func is_full(level: int, searched_day: int, day: int) -> bool:
	return searched_day < 0 or day - searched_day >= refill_days(level)





static func wave_plan(spots: Array, niches: Array, boss_at: Variant, low_path: bool, per: Array, cap: int) -> Dictionary:
	var by_level: = {0: [], 1: [], 2: [], 3: []}
	for sp in spots:
		var lv: = clampi(int(sp.level), 0, 3)
		by_level[lv].append(sp.pos)
	var out: = {}
	var total: = 0
	for lv in [3, 2, 1, 0]:
		var list: Array = []
		var want: int = int(per[mini(lv, per.size() - 1)])
		var src: Array = by_level[lv]
		var use_niche: bool = lv == 2 and not niches.is_empty()
		if use_niche:
			src = niches
		if lv == 3:
			var bpos: Variant = boss_at
			if bpos == null and not src.is_empty():
				bpos = src[0]
			if bpos != null and total < cap:
				list.append({"kind": BOSS_KIND, "pos": bpos, "niche": false, "boss": true})
				total += 1
			want -= 1
		if src.is_empty():
			out[lv] = list
			continue
		for i in maxi(want, 0):
			if total >= cap:
				break
			var idx: int = i + (1 if lv == 3 else 0)
			var base: Vector3 = src[idx % src.size()]
			var ring: int = idx / src.size()
			var a: float = 2.39996 * float(idx) + float(lv)
			var off: = Vector3(cos(a), 0.0, sin(a)) * (0.0 if ring == 0 else 1.1)
			var kind: = "walker"
			if lv >= 2 and i % 2 == 1:
				kind = "runner"
			list.append({"kind": kind, "pos": base + off, "niche": use_niche, "boss": false})
			total += 1
		out[lv] = list
	return out



static func respawn_due(level: int, cleared_at: float, now: float, someone_on_level: bool) -> bool:
	if cleared_at < 0.0 or someone_on_level:
		return false
	return now - cleared_at >= float(RESPAWN_SEC.get(level, 360.0))



static func on_boss_killed(state: Dictionary, day: int) -> Dictionary:
	var s: = state.duplicate(true)
	s["boss_kills"] = int(s.get("boss_kills", 0)) + 1
	if not bool(s.get("shortcut_open", false)):
		s["shortcut_open"] = true
		s["opened_day"] = day
	return s
