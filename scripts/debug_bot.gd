class_name DebugBot
extends Node
# Headless autoplayer for measured runs (--bot). Every THINK seconds it picks
# one target (kite, death bag, machine, shop, mission, radio, loot, camp),
# paths there on the navmesh, logs to user://<save>_bot.txt and quits at
# --bot-target cash, death, or the day/second limit. A measured run must
# start from an untouched new game (START_COINS, no debug flags).






const THINK: = 0.25

var g: Node
var days: = 99999
var dir: = Vector2.ZERO
var target = null
var target_name: = ""
var path: = PackedVector3Array()
var path_i: = 0
var path_t: = 0.0
var think_t: = 0.0
var status_t: = 0.0
var stuck_t: = 0.0
var stuck_from: = Vector3.ZERO
var detour_t: = 0.0
var detour: = Vector2.ZERO
var blacklist: = {}
var log_file: FileAccess
var stats: = {"deaths": 0, "stalls": 0, "missions_done": 0, "missions_failed": 0, "shop_visits": 0, "bought": [], "loot_opened": 0, "defenses_built": 0}
var day_start_coins: = 0
var last_day: = -1
var shop_step: = 0.0
var accounting = preload("res://scripts/run_accounting.gd").new()
var daily = preload("res://scripts/run_accounting.gd").new()
var summaries: Array = []
var milestones: Array = []
var simulated: = 0.0
var started: = 0
var initial_cash: = 0
var finished: = false
var next_mark: = 100000
const Policy = preload("res://scripts/bot_policy.gd")
const KEEP_MATERIALS: = ["fuel", "scrap", "wood", "circuit_board", "coil"]
var shop_cooldown: = 0.0


var store_trip: = false
var build_cooldown: = 0.0
var ammo_preparation: = ""
# Follow-camera probe: arm = eye distance from the head pivot.
var cam_stats: = {"frames": 0, "hit_frames": 0, "min_live": INF, "min_target": INF, "under_min": 0, "snaps": 0, "sum_live": 0.0, "hit_sum_live": 0.0}
var _cam_last_live: = -1.0
var _cam_log_t: = 0.0


func setup(main: Node, max_days: int, daily_grant: = 0) -> void :
	g = main
	days = max_days
	log_file = FileAccess.open("user://%s_bot.txt" % g.debug_save, FileAccess.WRITE)
	if log_file == null:
		push_error("Cannot open bot log: %s" % FileAccess.get_open_error())
		g.get_tree().quit(1)
		return
	started = Time.get_ticks_msec()
	initial_cash = g.profile.coins
	g.loot.loot_rng.seed = g.debug_seed
	g.weather.lightning.rng.seed = g.debug_seed
	note("start coins=%d difficulty=%s" % [g.profile.coins, g.run.get("difficulty", "?")])
	note("CONFIG seed=%d speed=%s grant=%d god=%s target=%d" % [g.debug_seed, Engine.time_scale, daily_grant, g.debug_god, g.debug_bot_target])
	if initial_cash != Profile.START_COINS or daily_grant != 0 or g.debug_god or g.debug_cash >= 0 or g.debug_give != "" or g.debug_day > 0 or g.debug_teleport != "" or g.debug_fight:
		push_error("Measured bot runs require a fresh profile and unmodified gameplay")
		finished = true
		g.get_tree().quit(1)


func note(text: String) -> void :
	var line: = "BOT d%d %s t=%.0f $%d hp=%.0f hunger=%.0f | %s" % [g.run.get("day", 0), g.cycle.phase, g.cycle.t, g.profile.coins, g.run.get("hp", 0), g.run.get("hunger", 0), text]
	print(line)
	if log_file:
		log_file.store_line(line)
		log_file.flush()



func tick(delta: float) -> void :
	if finished:
		return
	if g.run.is_empty():
		return
	simulated += delta
	shop_cooldown = maxf(0, shop_cooldown - delta)
	build_cooldown = maxf(0, build_cooldown - delta)
	while g.profile.coins >= next_mark:
		milestones.append({"cash": next_mark, "day": g.run.day, "phase": g.cycle.phase, "seconds": simulated})
		note("MILESTONE %s" % JSON.stringify(milestones.back()))
		next_mark += 100000
	if g.profile.coins >= g.debug_bot_target or g.mode == "dead" or (g.debug_bot_seconds > 0 and simulated >= g.debug_bot_seconds):
		_finish()
		return
	if g.mode == "shop":
		_shop(delta)
		return
	if g.mode != "play":
		dir = Vector2.ZERO
		return
	_cam_probe(delta)
	if g.run.day != last_day:
		if last_day >= 0:
			note("DAY SUMMARY day %d earned $%d" % [last_day, g.profile.coins - day_start_coins])
			_day_summary(last_day)
		if g.run.day > days:
			_finish()
			return
		last_day = g.run.day
		blacklist.clear()
		day_start_coins = g.profile.coins
	status_t -= delta
	if status_t <= 0:
		status_t = 60.0
		note("status target=%s kills=%d mission=%s guns=%s ammo=%d food=%d med=%d" % [target_name, g.run.get("kills", 0), 
			Missions.title(g.run.mission) if not g.run.mission.is_empty() else "-", ShopStock.owned_guns(g.run), 
			g._reserve() + g._clip() if not ShopStock.owned_guns(g.run).is_empty() else 0, g.run.food, g.run.medicine])
	_survive()
	_fight()
	if build_cooldown <= 0 and Policy.can_build(g.run, g.cycle.phase):
		build_cooldown = 30.0
		var before: int = g.run.get("defenses", []).size()
		g._build_defense()
		if g.run.get("defenses", []).size() > before:
			stats.defenses_built += 1
			note("built stakes")
	if is_instance_valid(g.loot.open_loot):
		var marker: LootMarker = g.loot.open_loot
		if not blacklist.has(marker.get_instance_id()) and marker.tier != "pile":
			stats.loot_opened += 1
			for i in range(marker.contents.size() - 1, -1, -1):
				if is_instance_valid(g.loot.open_loot) and Policy.want_find(g.run, marker.contents[i]):
					g.loot._take_loot(i)
		blacklist[marker.get_instance_id()] = true
		g.loot._close_loot()
	think_t -= delta
	if think_t <= 0:
		think_t = THINK
		_manage_inventory()
		_choose_target()
	_steer(delta)


func _survive() -> void :
	if g.run.hunger < 65 and (g.run.food > 0 or Carry.count(g.run, "water") > 0):
		g.loot._eat()
		note("ate")
	if g.run.hp < g._max_hp() - 42 and (g.run.medicine > 0 or Carry.count(g.run, "bandages") > 0):
		g.loot._use_medicine()
		note("used medicine")




func _machine_job(night: bool) -> String:

	if g.get("machine") == null or not g.run.has("machine"):
		return ""
	var m: Dictionary = g.run.machine
	var late: bool = night or g.cycle.t > g.cycle.length() - 60
	if night and float(m.hp) < g.machine.max_hp() * 0.6 and Carry.count(g.run, "scrap") > 0:
		return "repair"
	if late and float(m.fuel) < g.machine.tank() * 0.5 and Carry.count(g.run, "fuel") > 0:
		return "refuel"
	return ""


func _tend_machine(night: bool) -> void :
	if g.get("machine") == null:
		return
	var job: = _machine_job(night)
	var text: String = g.machine.interact_text()
	if (job == "repair" and text.begins_with("Repair")) or (job == "refuel" and text.begins_with("Refuel")):
		g.machine.interact()
		note("machine %s: fuel %d hp %d" % [job, roundi(float(g.run.machine.fuel)), roundi(float(g.run.machine.hp))])




func _upgrade_machine() -> void :
	if g.get("machine") == null:
		return
	var best: = ""
	var best_cost: = INF
	for b in RadMachine.BRANCHES:
		if g.machine.blocker(b) != "":
			continue
		var cost: = float(RadMachine.COSTS[g.machine.lv(b) + 1].get("coins", 0))
		if cost < best_cost:
			best = b
			best_cost = cost
	if best != "" and g.profile.coins >= best_cost * 2.0 + 500.0:
		var before: int = g.profile.coins
		g.machine.buy(best)
		record("machine", g.profile.coins - before)
		note("machine upgrade %s -> %d" % [best, g.machine.lv(best)])


func _has_ammo() -> bool:
	return not ShopStock.owned_guns(g.run).is_empty() and (g._clip() + g._reserve()) > 0


func _fight() -> void :
	var z: Zombie = g._nearest_zombie()
	var d: = INF if z == null else z.position.distance_to(g.player.position)
	if not ShopStock.owned_guns(g.run).is_empty() and Policy.should_reload(g._clip(), g._clip_size(), g._reserve(), g.run.reloading, z != null):
		if g.run.weapon != "pistol":
			g._select_weapon("pistol")
		g._start_reload()
	if z == null:
		return
	var want: = "pistol" if _has_ammo() else "melee"
	if g.run.weapon != want:
		g._select_weapon(want)
	if want == "melee" and d > 3.0 * maxf(1.0, z.t.height * 0.9) - 0.25:
		return
	if g.run.fire_cd <= 0:
		g._fire_nearest()


func _choose_target() -> void :
	var run: Dictionary = g.run
	var night: bool = g.cycle.phase == "night"
	var p: Vector3 = g.player.position
	var z: Zombie = g._nearest_zombie()
	var armed: = _has_ammo()
	if night and run.get("mission", {}).get("type", "") == "hold":
		var crowd: = 0
		var boss_near: = false
		for enemy: Zombie in g.zombies:
			if not enemy.dead and enemy.position.distance_to(p) < 14:
				crowd += 1
				boss_near = boss_near or enemy.type == "boss"
		if Policy.abandon_hold(float(run.hp) / g._max_hp(), armed, crowd, boss_near):
			g._open_board()
			g.mission_ui.abandon_pressed.emit()
			note("abandoned hold to escape an unsafe crowd")

	if store_trip or World.in_dead_zone(p):
		_store_route(p)
		return

	var danger: = INF
	for enemy: Zombie in g.zombies:
		if enemy.dead:
			continue
		var margin: float = enemy.position.distance_to(p) - Policy.safe_distance(enemy.type, enemy.t.height, armed)
		if margin < danger:
			danger = margin
			z = enemy
	if z and danger < 0:
		var away: = (p - z.position).normalized()
		var destination: = p + away * 5.0
		if not run.mission.is_empty() and run.mission.type == "hold" and run.mission.get("held", 0.0) > 0:
			var center: Vector3 = MapLayout.ZONES[run.mission.zone].center
			destination = center + (destination - center).limit_length(Missions.HOLD_RADIUS - 2)
			if destination.distance_to(p) < 1.5:
				var tangent: = Vector3( - away.z, 0, away.x)
				destination = center + (p + tangent * 5 - center).limit_length(Missions.HOLD_RADIUS - 2)
		elif night and g.get("machine") != null and g.run.has("machine") and g.machine.running() and p.distance_to(g.machine.position) < g.machine.safe_radius() + 4.0:

			var hub: Vector3 = g.machine.position
			var room: float = maxf(1.5, g.machine.safe_radius() - 1.5)
			destination = hub + (destination - hub).limit_length(room)
			if destination.distance_to(p) < 1.5:
				var side: = Vector3( - away.z, 0, away.x)
				destination = hub + (p + side * 5 - hub).limit_length(room)
		_set_target(destination, "kite")
		return
	if z and not armed and z.position.distance_to(p) < 3.0 * maxf(1.0, z.t.height * 0.9) - 0.25:
		_set_target(p, "melee spacing")
		return
	if not run.bag.is_empty() and not (night and _gassed(Vector3(run.bag.pos[0], 0, run.bag.pos[1]))):
		_set_target(Vector3(run.bag.pos[0], 0, run.bag.pos[1]), "death bag")
		return
	if _machine_job(night) != "":
		_set_target(g.machine.position, "machine")
		if g.machine.near(p):
			_tend_machine(night)
		return
	if not night and g.get("machine") != null and g.run.has("machine") and g.machine.near(p):
		_upgrade_machine()
	if _prepare_ammo_for_shop():
		return
	if g.world.has_shop() and shop_cooldown <= 0 and (ammo_preparation == "return" or Policy.needs_shop(g.profile, run)) and Policy.can_shop(run, g.cycle.phase, g.cycle.t, g.cycle.length(), g.world.get_shop_point()):
		if World.in_dead_zone(g.world.get_shop_point()):
			if g.cycle.t + _store_eta(p) > g.cycle.length() - 20.0:
				shop_cooldown = 60.0
				note("store trip put off: too late to reach the store before dark")
				return
			store_trip = true
			note("store trip: hp %d, road costs about %d each way" % [roundi(float(run.hp)), roundi(Policy.store_road_cost(run))])
			_store_route(p)
			return
		_set_target(g.world.get_shop_point(), "shop")
		if p.distance_to(g.world.get_shop_point()) < 4.5:
			if g.run.reloading > 0:
				_set_target(p, "reload before store")
				return
			if g._interact_text() == "Enter store":
				g._interact()
			elif _near_zombie(12.0):
				pass
		return
	if not run.mission.is_empty():
		var m: Dictionary = run.mission
		var c: Vector3 = MapLayout.ZONES[m.zone].center
		if m.type == "clear":
			var nearest = null
			var distance: = INF
			for enemy in g.mission_nest:
				if is_instance_valid(enemy) and not enemy.dead and enemy.position.distance_to(p) < distance:
					nearest = enemy
					distance = enemy.position.distance_to(p)
			_set_target(nearest.position if nearest else c, "mission clear")
			return
		if night or g.cycle.t > g.cycle.length() - 120:
			_set_target(Policy.hold_position(p, c) if night else c, "mission " + m.type)
			return
	if not run.radio_found and run.day >= 3 and is_instance_valid(g.radio_node):
		_set_target(g.radio_node.position, "radio")
		if p.distance_to(g.radio_node.position) < 2.2 and g._interact_text() == "Pick up the radio":
			g._interact()
			note("picked up the radio")
		return
	if run.radio_found and run.mission.is_empty() and not run.missions.is_empty():
		var pick: = -1
		for i in run.missions.size():
			var offer: Dictionary = run.missions[i]
			if offer.type == "hold" and not Policy.hold_ready(run, g._max_hp()):
				continue
			if _inside(MapLayout.ZONES[offer.zone].center) and (pick < 0 or offer.type == "clear"):
				pick = i
		if pick >= 0:
			g._open_board()
			g._on_accept_mission(pick)
			note("accepted %s" % Missions.title(run.mission))
			return
	if night:
		_set_target(g.world.get_spawn_point(), "camp")
		return
	var best = null
	var best_d: = INF
	for m: LootMarker in g.loot._loot_markers():
		if m.tier == "pile" or not m.is_full(run.day) or blacklist.has(m.get_instance_id()):
			continue

		if not _inside(m.position) or MapLayout.area_at(m.position) == "radiation":
			continue
		var reachable: = NavigationServer3D.map_get_closest_point(g.get_world_3d().navigation_map, m.position)
		if reachable.distance_to(m.position) > 1.35:
			continue
		var dd: = m.position.distance_to(p)
		if run.food + Carry.count(run, "water") < 2 and m.theme == "fridge":
			dd *= 0.35
		if dd < best_d:
			best_d = dd
			best = m
	if best:
		_set_target(NavigationServer3D.map_get_closest_point(g.get_world_3d().navigation_map, best.position), "loot")
		return
	_set_target(g.world.get_spawn_point(), "camp (nothing to do)")




func _store_route(p: Vector3) -> void :
	var shop_pt: Vector3 = g.world.get_shop_point()
	if store_trip and g.cycle.phase == "day":
		var leg: = shop_pt
		if not World.in_dead_zone(p) and p.distance_to(MapLayout.ROAD_MOUTH) > 3.0:
			leg = MapLayout.ROAD_MOUTH
		elif not World.in_store_lot(p):
			leg = _road_hop(p, 1.0)
		_set_target(leg, "shop")
		if p.distance_to(shop_pt) < 4.5 and g.run.reloading <= 0 and g._interact_text() == "Enter store":
			g._interact()
		return
	store_trip = false
	if World.on_store_road(p) or World.in_store_lot(p):
		_set_target(_road_hop(p, -1.0), "back to the ring")
	else:
		var road: Rect2 = MapLayout.STORE_ROAD
		_set_target(Vector3(clampf(p.x, MapLayout.ROAD_MOUTH.x, road.end.x), 0, road.get_center().y), "to the store road")




func _road_hop(p: Vector3, dir: float) -> Vector3:
	var road: Rect2 = MapLayout.STORE_ROAD
	var x: = clampf(p.x + dir * 15.0, MapLayout.ROAD_MOUTH.x, road.end.x + 5.0)
	return Vector3(x, 0, road.get_center().y)




func _store_eta(p: Vector3) -> float:
	var shop_pt: Vector3 = g.world.get_shop_point()
	return (p.distance_to(MapLayout.ROAD_MOUTH) + MapLayout.ROAD_MOUTH.distance_to(shop_pt)) / Player.SPEED * 1.25



func _cam_probe(delta: float) -> void:
	if g.camera == null or g.has_meta("forest_cam") or not g.is_inside_tree():
		_cam_last_live = -1.0
		return
	var pivot: Vector3 = g.player.position + Vector3(0, EnvCamClamp.PIVOT_HEIGHT, 0)
	var want: Vector3 = g.player.position + Platform.orbit_offset(g.cam_offset, g.cam_yaw, g.cam_pitch)
	var live: = (g.camera.global_position as Vector3).distance_to(pivot)
	var tgt: = (g.cam_pos as Vector3).distance_to(pivot)
	var q: = PhysicsRayQueryParameters3D.create(pivot, want, EnvCamClamp.MASK, EnvCamClamp.exclude_actor(g.player))
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
	var hit_dist: = pivot.distance_to(hit.position) if not hit.is_empty() else -1.0
	cam_stats.frames += 1
	cam_stats.sum_live += live
	cam_stats.min_live = minf(cam_stats.min_live, live)
	cam_stats.min_target = minf(cam_stats.min_target, tgt)
	var flag: = ""
	if live < EnvCamClamp.MIN_DIST - 0.05 or tgt < EnvCamClamp.MIN_DIST - 0.05:
		cam_stats.under_min += 1
		flag = "UNDER_MIN"
	if _cam_last_live >= 0.0 and absf(live - _cam_last_live) > 1.0:
		cam_stats.snaps += 1
		flag += " SNAP %.2f->%.2f" % [_cam_last_live, live]
	_cam_last_live = live
	if hit_dist >= 0.0:
		cam_stats.hit_frames += 1
		cam_stats.hit_sum_live += live
	_cam_log_t -= delta
	if flag != "" or (hit_dist >= 0.0 and _cam_log_t <= 0.0):
		_cam_log_t = 2.0
		note("CAM live=%.2f target=%.2f want=%.2f hit_dist=%.2f speed=%.1f %s" % [live, tgt, want.distance_to(pivot), hit_dist, g.player.velocity.length() if "velocity" in g.player else 0.0, flag])


# True when the night gas front (zones_v1 night_gas) burns at p right now.
func _gassed(p: Vector3) -> bool:
	var mz = g.world.map_zones
	return mz != null and preload("res://scripts/map/night_gas.gd").amount(p, mz.night_r, mz.safe_extra) > 0.0


func _inside(p: Vector3) -> bool:
	return MapLayout.SAFE_RECT.has_point(Vector2(p.x, p.z))


func _near_zombie(r: float) -> bool:
	for z in g.zombies:
		if not z.dead and z.position.distance_to(g.player.position) < r:
			return true
	return false


func _set_target(pos: Vector3, name: String) -> void :
	if name != target_name:
		note("target -> %s %s" % [name, pos])
		stuck_t = 0.0
		stuck_from = g.player.position
	if target == null or name != target_name or (target as Vector3).distance_to(pos) > 2.0:
		path_t = 0.0
	target = pos
	target_name = name


func _steer(delta: float) -> void :
	dir = Vector2.ZERO
	if target == null:
		return
	var p: Vector3 = g.player.position
	var t: Vector3 = target
	if Vector2(p.x - t.x, p.z - t.z).length() < (0.12 if target_name == "loot" else 0.45):
		return
	if detour_t > 0:
		detour_t -= delta
		dir = detour
		return
	path_t -= delta
	if path_t <= 0:
		path_t = 1.0
		path = NavigationServer3D.map_get_path(g.get_world_3d().navigation_map, p, t, true)
		path_i = 0
	while path_i < path.size() and Vector2(path[path_i].x - p.x, path[path_i].z - p.z).length() < 0.15:
		path_i += 1
	var aim: = t if path_i >= path.size() else path[path_i]
	dir = Vector2(aim.x - p.x, aim.z - p.z).normalized()

	if float(g.run.hp) <= World.RADIATION_DAMAGE * 3:
		dir = _skirt_pockets(p, dir, t)

	stuck_t += delta
	if stuck_t > 8.0:
		if p.distance_to(stuck_from) < 1.5 and (target_name != "camp" or p.distance_to(t) > 6.0):
			stats.stalls += 1
			note("STALL heading to %s at %s (path %d points) blocked by %s" % [target_name, p, path.size(), _blocker(p, dir)])
			# Trunks / rocks are not cut into the navmesh, so the path runs straight
			# through them: sidestep perpendicular, alternating sides.
			detour = Vector2(-dir.y, dir.x) * (1.0 if stats.stalls % 2 == 0 else -1.0) if dir != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
			detour_t = 1.5
			if target_name == "loot":
				for m: LootMarker in g.loot._loot_markers():
					if m.position.distance_to(t) < 2.0:
						blacklist[m.get_instance_id()] = true
		stuck_t = 0.0
		stuck_from = p


func _blocker(p: Vector3, d: Vector2) -> String:
	var from: = p + Vector3(0, 0.9, 0)
	var q: = PhysicsRayQueryParameters3D.create(from, from + Vector3(d.x, 0, d.y) * 2.0, 0xFFFFFFFF, EnvCamClamp.exclude_actor(g.player))
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return "nothing"
	var c: Object = hit.collider
	return "%s at %s" % [(c as Node).get_path() if c is Node else str(c), hit.position]


func _skirt_pockets(p: Vector3, d: Vector2, t: Vector3) -> Vector2:
	var here: = Vector2(p.x, p.z)
	for pocket in MapLayout.POCKETS:
		var c: = Vector2(pocket.center.x, pocket.center.z)
		var r: float = pocket.radius + 1.5
		if Vector2(t.x, t.z).distance_to(c) < r or (here + d * 2.0).distance_to(c) >= r:
			continue
		var out: = (here - c).normalized()
		var side: = Vector2( - out.y, out.x)
		if side.dot(d) < 0:
			side = - side
		return (side + out * 0.3).normalized()
	return d




func _prepare_ammo_for_shop() -> bool:
	if ammo_preparation == "":
		return false
	if not g.world.has_shop() or not Policy.can_shop(g.run, g.cycle.phase, g.cycle.t, g.cycle.length(), g.world.get_shop_point()) or g._nearest_zombie() != null:
		ammo_preparation = ""
		return false
	if ammo_preparation == "return":
		return false
	if g.run.reloading > 0:
		_set_target(g.player.position, "reload before restocking")
		return true
	if Policy.should_reload(g._clip(), g._clip_size(), g._reserve(), g.run.reloading, false):
		if g.run.weapon != "pistol":
			g._select_weapon("pistol")
		g._start_reload()
		_set_target(g.player.position, "reload before restocking")
		return true
	ammo_preparation = "return"
	shop_cooldown = 0.0
	return false

func _shop(delta: float) -> void :
	ammo_preparation = ""
	shop_step -= delta
	if shop_step > 0:
		return
	shop_step = 0.35
	var pick: = Policy.purchase(g.profile, g.run)
	if pick != "":
		g._on_buy(pick)
		stats.bought.append(pick)
		note("SHOP action %s" % pick)
		return
	stats.shop_visits += 1
	store_trip = false
	shop_cooldown = 30.0 if Policy.needs_shop(g.profile, g.run) else 120.0
	if not ShopStock.owned_guns(g.run).is_empty() and g._clip() < g._clip_size() and g._reserve() > 0:
		ammo_preparation = "reload"
		shop_cooldown = 0.0
	note("SHOP leaving")
	g._leave_shop()


func _manage_inventory() -> void :
	var outfit: Dictionary = Policy.clothing_loadout(g.run)

	for slot in g.run.get("worn", {}).keys():
		if outfit.get(slot, "") != g.run.worn[slot]:
			g.loot._change_clothes("off:" + slot)
			g.loot._close_loot()
	for slot in outfit:
		var id: String = outfit[slot]
		if g.run.get("worn", {}).get(slot, "") != id and Carry.count(g.run, id) > 0:
			g.loot._change_clothes("wear:" + id)
			g.loot._close_loot()
	var owned: = ShopStock.owned_guns(g.run)
	var best: = ""
	for gun in ["rifle", "smg", "shotgun", "hunting_rifle", "revolver", "pistol"]:
		if owned.has(gun):
			best = gun
			break

	if best != "" and g._gun() != best:
		for i in owned.size() + 1:
			g._select_weapon("pistol")
			if g._gun() == best:
				break
	var drop: = ""
	for id in g.run.melee_owned:
		if id != g.run.melee:
			drop = id
	if Carry.weight(g.run) > 25:
		for id in g.run.items:


			if id in KEEP_MATERIALS and Carry.count(g.run, id) <= 3:
				continue
			if LootTable.ITEMS[id].kind in ["material", "clothing"] or (id == "water" and Carry.count(g.run, id) > 3):
				drop = id
	for id in g.run.items:
		if Clothing.PIECES.has(id):

			drop = id
	var excess: String = Policy.excess_supply(g.run)
	if excess != "":
		drop = excess

	if best != "" and ShopStock.GUNS[best].ammo != "pistol" and g.run.ammo_reserve > 0:
		drop = "ammo"
	if best != "":
		for type in g.run.ammo:
			if type != ShopStock.GUNS[best].ammo and g.run.ammo[type] > 0:
				drop = "ammo_" + type

	for gun in owned:
		if gun != best:
			drop = gun
	if drop != "":
		g.loot._show_bag()
		var index: int = g.loot.bag_keys.find(drop)
		if index >= 0:
			g.loot._drop_item(index)
		g.loot._close_loot()

func _finish() -> void :
	if finished:
		return
	finished = true
	dir = Vector2.ZERO
	if g.mode == "shop":


		note("FINISH leaving store before snapshot")
		await g._leave_shop()
	if last_day == int(g.run.day):
		_day_summary(last_day)
	g._save_run()
	var report: = {"stats": stats, "days": summaries, "milestones": milestones, "totals": accounting.summary(), 
		"cash": g.profile.coins, "initial_cash": initial_cash, "day": g.run.day, "phase": g.cycle.phase, 
		"seconds": simulated, "wall_seconds": (Time.get_ticks_msec() - started) / 1000.0, 
		"target_reached": g.profile.coins >= g.debug_bot_target, "seed": g.debug_seed, "difficulty": g.run.difficulty}
	if not Profile.write_atomic("user://%s_bot.json" % g.debug_save, JSON.stringify(report, "\t"), false):
		g.get_tree().quit(1)
		return
	note("CAMSTATS %s" % JSON.stringify(cam_stats))
	note("FINISHED %s" % [stats])
	note("RESULT %s" % JSON.stringify(report))
	g.get_tree().quit()


func record(source: String, amount: int) -> void :
	accounting.record(source, amount)
	daily.record(source, amount)


func _day_summary(day: int) -> void :
	var row: Dictionary = daily.summary()
	row.day = day
	row.cash = g.profile.coins
	row.deaths_total = stats.deaths
	row.stalls_total = stats.stalls
	summaries.append(row)
	note("ACCOUNTING %s" % JSON.stringify(row))
	daily = preload("res://scripts/run_accounting.gd").new()
