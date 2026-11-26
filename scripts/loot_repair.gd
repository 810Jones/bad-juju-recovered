class_name BaseRepair





const MAX_HP: = 100.0
const REPAIR_HP: = 25

const HIT_PER_SECOND: = 1.5
const HIT_RANGE: = 2.5

const COSTS: = [{"wood": 1, "nails": 1}, {"scrap": 2}]
const NEED_TEXT: = "Needs 1 wood and 1 nails, or 2 scrap"

const FALL_ORDER: = [1, 2, 0, 3]


static func hp(run: Dictionary) -> float:
	return float(run.get("barricade_hp", MAX_HP))



static func repair(run: Dictionary) -> String:
	if hp(run) >= MAX_HP:
		return "Barricade is already solid"
	for cost in COSTS:
		if cost.keys().all( func(id): return Carry.count(run, id) >= cost[id]):
			for id in cost:
				run.items[id] -= cost[id]
				if run.items[id] <= 0:
					run.items.erase(id)
			run.barricade_hp = minf(MAX_HP, hp(run) + REPAIR_HP)
			return ""
	return NEED_TEXT


static func pieces_standing(hit_points: float, count: int) -> int:
	return ceili(hit_points / MAX_HP * count)


static func wear(run: Dictionary, zombie_positions: Array, pieces: Array, delta: float) -> void :
	var hitting: = 0
	for zp: Vector3 in zombie_positions:
		for p: Node3D in pieces:
			if p.visible and Vector2(zp.x, zp.z).distance_to(Vector2(p.position.x, p.position.z)) <= HIT_RANGE:
				hitting += 1
				break
	if hitting > 0:
		run.barricade_hp = maxf(0.0, hp(run) - hitting * HIT_PER_SECOND * delta)


static func show_pieces(pieces: Array, hit_points: float) -> void :
	var fallen: = pieces.size() - pieces_standing(hit_points, pieces.size())
	for i in pieces.size():
		var down: = FALL_ORDER.slice(0, fallen).has(i) if pieces.size() == FALL_ORDER.size() else i < fallen
		var p: Node3D = pieces[i]
		p.visible = not down
		for body in p.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 0 if down else 1
