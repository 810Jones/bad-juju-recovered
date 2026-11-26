class_name Creatures
extends RefCounted











const CRAWLER_EVERY: = 8
const SCREAMER_EVERY: = 10
const CRAWL_HP_SHARE: = 0.3
const CRAWL_SPEED: = 0.5
const CRAWL_HITBOX: = 0.45
const SCREAM_RADIUS: = 18.0
const SCREAM_NIGHT_TRIGGER: = 10.0
const SCREAM_COOLDOWN: = 20.0
const BREACH_AFTER: = 25.0
const BREACH_DOOR_IN: = 1.3
const BREACH_WINDOW_X: = 3.0


const CUE_SCREAM: = "scream"
const CUE_CRAWL: = "crawl"
const CUE_BREACH: = "breach"


static func _host(main: Node) -> bool:
	return main.coop == null or main.coop.role != CoopSession.Role.CLIENT



static func roll(zombie_type: String, r: int) -> String:
	if zombie_type != "walker":
		return ""
	if r % CRAWLER_EVERY == 0:
		return "crawler"
	if r % SCREAMER_EVERY == 1:
		return "screamer"
	return ""


static func apply_roll(z: Zombie, kind: String) -> void :
	match kind:
		"crawler":
			z.make_crawler()
		"screamer":
			z.make_screamer()



static func tick(main: Node, delta: float) -> void :
	if not _host(main) or main.mode != "play":
		return
	var tests: bool = main.get("coop_test") == true or main.get("coop_gun_test") == true
	for z in main.zombies:
		if not is_instance_valid(z) or z.dead:
			continue
		if not z.has_meta("cr_roll"):
			z.set_meta("cr_roll", true)
			if not tests:
				apply_roll(z, roll(z.type, randi()))
		if z.crawler and not z.has_meta("crawl_cued"):
			z.set_meta("crawl_cued", true)
			if main.get("audio") != null:
				main.audio.play(CUE_CRAWL, z.position + Vector3.UP, 0.0, 0.05)
		if z.screamer:
			screamer_tick(main, z, delta)
	breach_tick(main, delta)




static func screamer_tick(main: Node, z: Zombie, delta: float) -> int:
	var cd: = float(z.get_meta("scream_cd", 0.0)) - delta
	z.set_meta("scream_cd", cd)
	if cd > 0.0:
		return 0
	var prey: Variant = main._prey_player(z.position)
	if prey == null:
		return 0
	var pp: Vector3 = (prey as Node3D).position
	var night: bool = main.cycle != null and main.cycle.phase == "night"
	var trigger: float = SCREAM_NIGHT_TRIGGER if night else float(z.get_meta("aggro", Roamers.AGGRO))
	if Vector2(z.position.x, z.position.z).distance_to(Vector2(pp.x, pp.z)) > trigger:
		return 0
	z.set_meta("scream_cd", SCREAM_COOLDOWN)
	return scream(main, z)




static func scream(main: Node, z: Zombie) -> int:
	z.scream()
	if main.get("audio") != null:
		main.audio.play(CUE_SCREAM, z.position + Vector3.UP, 4.0, 0.05)
	if z.has_meta("roam"):
		z.set_meta("nest", true)
	var pulled: = 0
	for o in main.zombies:
		if o == z or not is_instance_valid(o) or o.dead or o.type in ["rat", "bird"]:
			continue
		if o.position.distance_to(z.position) > SCREAM_RADIUS:
			continue
		if o.has_meta("roam") and not o.has_meta("nest"):
			o.set_meta("nest", true)
			if o.has_meta("goal"):
				o.remove_meta("goal")
			pulled += 1
		elif o.has_meta("hunt_machine"):
			o.remove_meta("hunt_machine")
			pulled += 1
	return pulled





static func _open_site(main: Node) -> Variant:
	var ew: Variant = main.get("env_world")
	if ew == null or ew.site == null or not is_instance_valid(ew.site):
		return null
	if not bool(ew.get("_local_in")) and ew.guests_inside().is_empty():
		return null
	return ew.site


static func door_point(site: Node3D) -> Vector3:
	return site.get_exit_point() + Vector3(0, 0, BREACH_DOOR_IN)


static func breach_tick(main: Node, delta: float) -> Variant:
	var site: Variant = _open_site(main)
	if site == null:
		return null
	var s: Node3D = site
	var n: = int(s.get_meta("breach_n", 0))
	if n >= 2:
		return null
	var t: = float(s.get_meta("breach_t", 0.0)) + delta
	s.set_meta("breach_t", t)
	if t < BREACH_AFTER * (n + 1):
		return null
	return breach(main, s, n == 1)





static func breach(main: Node, site: Node3D, window: = false) -> Zombie:
	site.set_meta("breach_n", int(site.get_meta("breach_n", 0)) + 1)
	var at: = door_point(site) + (Vector3(BREACH_WINDOW_X, 0, 0) if window else Vector3.ZERO)
	if main.is_inside_tree():
		var nav_map: RID = main.get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
			nav_map = RID()
		if nav_map.is_valid():
			var snapped: = NavigationServer3D.map_get_closest_point(nav_map, at)
			if snapped.distance_to(at) < 3.0:
				at = snapped
	var z: Zombie = main._spawn_at("walker", at)
	z.set_meta("cr_roll", true)
	z.set_meta("roam", true)
	z.set_meta("home", at)
	z.set_meta("nest", true)
	z.set_meta("breach", true)
	var ew: Variant = main.get("env_world")
	z.set_meta("env_site", str(ew.site_name) if ew != null else "")
	z.rotation.y = PI
	if window:
		z.climb_in()
	else:
		z.breach()
	if main.get("audio") != null:
		main.audio.play(CUE_BREACH, at + Vector3.UP, 2.0, 0.05)
	print("breach: walker through the %s %s at %s" % [z.get_meta("env_site"), "window" if window else "door", at])
	return z
