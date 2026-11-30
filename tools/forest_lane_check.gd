extends SceneTree
# Headless placement check: tree counts, walk lane, east fill, camp/grove/school/barren.
# Usage: godot --headless --path . --script tools/forest_lane_check.gd

const Z := preload("res://scripts/map/zones_v1.gd")
const FOREST := Rect2(-370, -145, 250, 185)
const SAFE := Rect2(-260, -200, 240, 260)
const EAST_X := -236.0
const SPAWN := Vector2(-340, -70)
const CAMP := Vector2(-250, -70)
const SCHOOL := Vector2(-322, 22)

func _init() -> void:
	var world: World = World.new()
	world.forest_only = true
	world.set_meta("forest_only", true)
	var pts: Array[Vector3] = EnvNature.forest_points(world)
	var dead: Array[Vector3] = Z.dead_tree_points(func(x: float, z: float) -> bool:
		return EnvExtras.clear_of(x, z) and not EnvNature._near_road(x, z, 3.0) \
			and Vector2(x, z).distance_to(SPAWN) > EnvExtras.COT_CLEAR + 2.0)
	var loot: Array = EnvForestLoot.spots(world, pts)

	print("TREE_COUNT ", pts.size())
	print("DEAD_COUNT ", dead.size())
	print("LOOT_COUNT ", loot.size())

	var east := 0
	var west := 0
	var in_safe_hole := 0
	var near_camp := 0
	var in_camp30 := 0
	var in_grove22 := 0
	var in_school12 := 0
	var barren_leafy := 0
	var min_lane := 999.0
	var lane_hits := 0
	var lane_samples := 0
	var east_samples_empty := 0
	var east_samples := 0

	var keep: Array = EnvNature._keepouts()
	var ez := -142.0
	while ez < 37.0:
		var ex := EAST_X + 4.0
		while ex < FOREST.end.x - 3.0:
			if not EnvNature._forest_ok(world, keep, ex, ez):
				ex += 16.0
				continue
			east_samples += 1
			var nearest := 999.0
			for p in pts:
				var d: float = Vector2(p.x, p.z).distance_to(Vector2(ex, ez))
				if d < nearest:
					nearest = d
			if nearest > 12.0:
				east_samples_empty += 1
			ex += 16.0
		ez += 16.0

	var lane: PackedVector2Array = EnvNature.lane_points()
	for i in lane.size():
		var q: Vector2 = lane[i]
		if q.distance_to(CAMP) < Z.MENU_CLEAR or q.distance_to(SPAWN) < EnvNature.SPAWN_CLEAR:
			continue
		lane_samples += 1
		var nearest := 999.0
		for p in pts:
			var d: float = Vector2(p.x, p.z).distance_to(q)
			if d < nearest:
				nearest = d
		if nearest < min_lane:
			min_lane = nearest
		if nearest < EnvNature.LANE_HALF:
			lane_hits += 1

	for p in pts:
		if p.x >= EAST_X:
			east += 1
		else:
			west += 1
		var q := Vector2(p.x, p.z)
		if SAFE.has_point(q) and p.x >= EAST_X:
			in_safe_hole += 1
		if q.distance_to(CAMP) < 40.0:
			near_camp += 1
		if q.distance_to(CAMP) < Z.MENU_CLEAR:
			in_camp30 += 1
		if q.distance_to(SPAWN) < EnvNature.SPAWN_CLEAR:
			in_grove22 += 1
		if q.distance_to(SCHOOL) < EnvNature.SCHOOL_CLEAR:
			in_school12 += 1
		var w: Dictionary = Z.weights(Vector3(p.x, 0, p.z))
		if float(w.barren) > 0.5:
			barren_leafy += 1

	var dead_in_lane := 0
	for p in dead:
		if EnvNature.on_walk_lane(p.x, p.z):
			dead_in_lane += 1

	var loot_in_lane := 0
	for s in loot:
		var lp: Vector3 = s.pos
		if EnvNature.on_walk_lane(lp.x, lp.z):
			loot_in_lane += 1

	print("WEST ", west, " EAST ", east, " SAFE_EAST ", in_safe_hole)
	print("CAMP30 ", in_camp30, " CAMP40 ", near_camp, " GROVE22 ", in_grove22, " SCHOOL12 ", in_school12)
	print("BARREN_LEAFY ", barren_leafy, " DEAD ", dead.size(), " DEAD_IN_LANE ", dead_in_lane, " LOOT_IN_LANE ", loot_in_lane)
	print("LANE_SAMPLES ", lane_samples, " LANE_HITS(<", EnvNature.LANE_HALF, ") ", lane_hits, " LANE_MIN ", snappedf(min_lane, 0.01))
	print("EAST_SAMPLES ", east_samples, " EAST_EMPTY(>12m) ", east_samples_empty)
	world.free()
	quit()
