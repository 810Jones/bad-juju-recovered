class_name Roamers
extends RefCounted




const COUNT: = 25
const AGGRO: = 6.0

const PEST_AGGRO: = 12.0
const WANDER: = 8.0

const CLEAR: = 12.0
const SKIP: = ["base", "shop", "overview"]




static func pick_points(rng: RandomNumberGenerator, count: = COUNT) -> Array[Vector3]:
	var zones: Array = MapLayout.ZONES.keys().filter( func(n): return not SKIP.has(n))
	var out: Array[Vector3] = []
	var tries: = 0
	while out.size() < count and tries < count * 20:
		tries += 1
		var z: Dictionary = MapLayout.ZONES[zones[out.size() % zones.size()]]
		var a: = rng.randf() * TAU
		var r: = sqrt(rng.randf()) * float(z.radius)
		var p: Vector3 = z.center + Vector3(cos(a) * r, 0, sin(a) * r)
		if too_close(p):
			continue
		out.append(p)
	return out


static func too_close(p: Vector3) -> bool:
	for name in ["base", "shop"]:
		var z: Dictionary = MapLayout.ZONES[name]
		if Vector2(p.x, p.z).distance_to(Vector2(z.center.x, z.center.z)) < float(z.radius) + CLEAR:
			return true
	return false






static func tick(z, delta: float, pp: Vector3, nav_map: RID, lose_range: float) -> String:
	var dist: = Vector2(z.position.x, z.position.z).distance_to(Vector2(pp.x, pp.z))
	if z.has_meta("nest"):
		if dist < lose_range:
			return "chase"
		z.remove_meta("nest")
		if z.has_meta("goal"):
			z.remove_meta("goal")
	elif dist < float(z.get_meta("aggro", AGGRO)):
		z.set_meta("nest", true)
		return "notice"
	var home: Vector3 = z.get_meta("home", z.position)
	var wait: float = z.get_meta("wait", 0.0) - delta
	if wait > 0:
		z.set_meta("wait", wait)
		z.play("walk", 0.0)
		return "wander"
	if not z.has_meta("goal"):
		var a: = randf() * TAU
		z.set_meta("goal", home + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, WANDER))
	var goal: Vector3 = z.get_meta("goal")
	if Vector2(goal.x, goal.z).distance_to(Vector2(z.position.x, z.position.z)) < 1.0:
		z.remove_meta("goal")
		z.set_meta("wait", randf_range(1.5, 5.0))
		z.play("walk", 0.0)
		return "wander"
	z.steer(goal, delta, nav_map)
	z.play("walk", 0.45)
	return "wander"
