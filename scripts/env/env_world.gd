class_name EnvWorld
extends Node









signal water_state_changed(state: String, in_water: bool, underwater: bool, depth: float)
signal region_unlocked(region: String)

const HURT_EVERY: = 1.0

var game: Node
var gate: RadiationGate
var breath: = EnvWater.new_breath()
var diving: = false
var water_state: = "dry"
var site: EnvInterior
var site_name: = ""
var key_props: = {}
var hud: CanvasLayer
var _bar: ProgressBar
var _label: Label
var _hurt_t: = 0.0
var _busy: = false
var _loot_t: = 0.0

var _local_in: = false
var fx: EnvFx

var extras: EnvCamp


func setup(g: Node) -> void :
	game = g
	gate = g.world.get_node_or_null("RadiationGate")
	_build_hud()

	fx = EnvFx.new()
	add_child(fx)
	fx.setup(self)
	extras = EnvCamp.new()
	add_child(extras)
	extras.setup(g)
	# Village key props sit on house plots. Forest-only does not place them.
	if g.world and not bool(g.world.get_meta("forest_only", true)):
		for k in EnvLayout.KEYS:
			var prop: = _key_prop(k)
			prop.position = EnvLayout.key_position(k)
			g.world.add_child(prop)
			key_props[k] = prop




func on_run_ready() -> void :
	_drop_site()
	if game.run.is_empty():
		return
	Expansions.ensure(game.run)
	for r in _due_regions():
		Expansions.unlock(r)
	game.run.env.unlocked = Expansions.unlocked.duplicate()
	breath = EnvWater.new_breath()
	_sync()


func _sync() -> void :
	if gate and gate.needs_rebuild():
		gate.rebuild()
	_feed_minimap()
	for k in key_props:
		key_props[k].visible = EnvMissions.sites_open() and not game.run.is_empty() and not EnvMissions.has_key(game.run, k)



func set_dive(on: bool) -> void :
	diving = on



static var _edge_cache: Array = []
static var _edge_rev: = -1


static func edge_distance(p: Vector3) -> float:
	if _edge_rev != Expansions.revision or _edge_cache.is_empty():
		_edge_cache = RadiationGate.runs()
		_edge_rev = Expansions.revision
	var q: = Vector2(p.x, p.z)
	var best: = INF
	for s in _edge_cache:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, s[0], s[1]).distance_to(q))
	return best


func inside() -> bool:
	return site != null and _local_in


func outside_pos() -> Vector3:
	return EnvLayout.SITES[site_name].door if inside() else game.player.position


func move_factor(p: Vector3) -> float:
	return 1.0 if inside() else EnvWater.move_factor(p, diving)


func update(delta: float) -> void :
	if game.run.is_empty():
		return
	if typeof(game.run.get("env", null)) != TYPE_DICTIONARY:
		on_run_ready()
	_sync()
	if extras:
		extras.update(delta)
	if site and not _local_in:

		_loot_t -= delta
		if _loot_t <= 0.0:
			_loot_t = 0.5
			_note_looted()
		if guests_inside().is_empty() and not _busy:
			_note_looted()
		if guests_inside().is_empty() and not _busy:
			_drop_site()
			game._save_run()
	if inside():
		_loot_t -= delta
		if _loot_t <= 0.0:
			_loot_t = 0.5
			_note_looted()
		if not site.contains_pos(game.player.position):

			_local_in = false
			if guests_inside().is_empty():
				_drop_site()
			else:
				_inside_look(false)
		_set_water("dry", 0.0)
		EnvWater.tick_breath(breath, false, delta)
		_update_hud()
		return
	var p: Vector3 = game.player.position
	var st: = EnvWater.state_at(p, diving)
	_set_water(st, EnvWater.depth_at(p))
	var hurt: = EnvWater.tick_breath(breath, st == "under", delta)
	if hurt > 0.0 and not game.debug_god:
		game.run.hp -= hurt * Difficulty.hazard_mult(game.run)
		_hurt_t -= delta
		if _hurt_t <= 0.0:
			_hurt_t = HURT_EVERY
			game.ui.hurt_flash()
		if game.run.hp <= 0:
			game._die("drowned")
	_update_hud()


# Day-gated regions stay locked while the forest seal is up, so hospital/factory
# key hunts are not given before the village exists.
func _due_regions() -> Array:
	var due: Array = Expansions.due_for_day(int(game.run.get("day", 1)))
	if game.world and bool(game.world.get("forest_only")):
		return due.filter(func(r): return r == "forest")
	return due


func on_dawn() -> void :
	if game.run.is_empty():
		return
	Expansions.ensure(game.run)
	for r in _due_regions():
		if Expansions.unlock(r):

			if r == EnvMissions.SITE_UNLOCK_REGION:
				for line in EnvMissions.briefing():
					game.ui.toast(line)
			region_unlocked.emit(r)
			print("env: unlocked %s on day %d" % [r, game.run.day])
	game.run.env.unlocked = Expansions.unlocked.duplicate()
	_sync()


func interact_text() -> String:
	if _busy or game.mode != "play" or game.run.is_empty():
		return ""
	var p: Vector3 = game.player.position
	if inside():
		if site.near_exit(p):
			return "Leave the %s" % EnvLayout.short(site_name)
		var door: = site.door_near(p)
		if door != "" and site.is_door_locked(door):
			return "Try the %s door" % str(EnvInterior.LOCKABLE[door][1]).replace("_", " ")
		if _is_client():
			var m: = _full_marker_near(p)
			if m:
				return "Search the %s" % m.theme.replace("_", " ")
		return ""
	if extras and extras.interact_text(p) != "":
		return extras.interact_text(p)
	if EnvMissions.sites_open():
		for k in EnvLayout.KEYS:
			if not EnvMissions.has_key(game.run, k) and p.distance_to(EnvLayout.key_position(k)) < EnvMissions.PICKUP_RANGE:
				return "Take the %s" % EnvLayout.KEYS[k].title
	for s in EnvLayout.SITES:
		var door: Vector3 = EnvLayout.SITES[s].door
		if p.distance_to(door) < EnvMissions.DOOR_RANGE and Expansions.is_unlocked(EnvMissions.region_of(s)):
			var n: = EnvLayout.short(s)
			return "Enter the %s" % n if EnvMissions.can_enter(game.run, s) else "Try the %s door" % n
	return ""



func interact(text: String) -> bool:
	if text == "":
		return false
	if inside() and text == "Leave the %s" % EnvLayout.short(site_name):
		leave_site()
		return true
	if inside() and site.door_near(game.player.position) != "" and text.begins_with("Try the "):
		game.ui.toast("Locked. It needs a pass")
		return true
	if extras and extras.interact(text):
		return true
	for k in EnvLayout.KEYS:
		if text == "Take the %s" % EnvLayout.KEYS[k].title:
			if EnvMissions.take_key(game.run, k):
				game.ui.flash_banner("Found the %s" % EnvLayout.KEYS[k].title)
				game.ui.toast("The %s will open now." % EnvLayout.SITES[k].title)
				game._save_run()
				_sync()
			return true
	for s in EnvLayout.SITES:
		if text == "Enter the %s" % EnvLayout.short(s):
			enter_site(s)
			return true
		if text == "Try the %s door" % EnvLayout.short(s):
			game.ui.toast(EnvMissions.lock_reason(game.run, s))
			return true
	return false


const SITE_LOADING_MIN_MS: = 0


func enter_site(s: String) -> void :

	if game and game.world and bool(game.world.get_meta("forest_only", true)):
		return
	if game.mode != "play" or _local_in or _busy or not EnvMissions.can_enter(game.run, s):
		return
	if site and site_name != s:

		game.ui.toast("A friend is inside the %s" % EnvLayout.short(site_name))
		return
	for z in game.zombies:
		if not z.dead and not z.has_meta("env_site") and z.position.distance_to(game.player.position) < 12.0:
			game.ui.toast("Clear the zombies first")
			return
	_busy = true
	game.mode = "loading"
	game.shop_ui.set_prompt(false)
	game._show_loading()
	game.ui.set_loading_place(s)
	var shown_at: = Time.get_ticks_msec()
	if site == null:
		await _build_site(s)
	await game._fake_load("Opening the %s" % EnvLayout.short(s))

	while Time.get_ticks_msec() - shown_at < SITE_LOADING_MIN_MS:
		await get_tree().process_frame
	game.ui.clear_loading_place()
	if game.loading_zombie:
		game.loading_zombie.queue_free()
		game.loading_zombie = null
	_local_in = true
	_inside_look(true)
	game.player.position = site.get_exit_point()
	game.player.rotation = Vector3(0, PI, 0)
	game.mode = "play"
	game.ui.show_screen("play")
	game._frame_camera("play")
	game.camera.position = game.cam_pos
	game.cam_look = game.cam_target
	game._light_warehouse()
	game._update_hud()
	EnvMissions.record_visit(game.run, s)
	_busy = false





func _build_site(s: String) -> void :
	site = (load(EnvMissions.SCENES[s]) as PackedScene).instantiate()
	site_name = s
	site.locked_doors = EnvMissions.locked_doors(game.run, s)
	game.add_child(site)
	site.build()
	var baked: = [false]
	site.nav.bake_finished.connect( func(): baked[0] = true, CONNECT_ONE_SHOT)
	site.nav.bake_navigation_mesh(true)
	while not baked[0]:
		await get_tree().process_frame
	var nav_map: RID = game.get_world_3d().navigation_map
	var probe: = site.get_exit_point()
	for i in 60:
		if NavigationServer3D.map_get_closest_point(nav_map, probe).distance_to(probe) < 1.0:
			break
		await get_tree().physics_frame
	for m in site.markers:
		m.searched_day = int(game.run.loot_searched.get(LootTable.key(m.position), -1))
		m._refresh(game.run.day)
	for m in site.markers:
		if EnvMissions.site_state(game.run, s).looted.has(LootTable.key(m.position)):
			m.searched_day = maxi(m.searched_day, 0)
			m._refresh(game.run.day)

	var points: = site.zombie_points()
	var spawned: = 0
	for i in mini(site.zombie_count, points.size()):
		if EnvMissions.is_dead(game.run, s, i):
			continue
		var at: = NavigationServer3D.map_get_closest_point(nav_map, points[i])
		var z = game._spawn_at("runner" if i % 4 == 3 else "walker", at)
		z.set_meta("roam", true)
		z.set_meta("home", at)
		z.set_meta("env_site", s)
		z.set_meta("env_idx", i)
		spawned += 1
	EnvMissions.mark_done(game.run, s)
	print("env: entered %s zombies=%d dead_before=%d containers=%d" % [s, spawned, EnvMissions.site_state(game.run, s).dead.size(), site.markers.size()])


func leave_site() -> void :
	if game.mode != "play" or site == null or not _local_in or _busy:
		return
	_busy = true
	var door: Vector3 = EnvLayout.SITES[site_name].door
	var leaving_site: = site_name
	game.mode = "loading"
	game.shop_ui.set_prompt(false)
	_note_looted()
	_local_in = false
	if guests_inside().is_empty():
		_drop_site()
	else:
		_inside_look(false)
	game._show_loading()
	game.ui.set_loading_place(leaving_site, true)
	await game._fake_load("Heading back out")
	game.ui.clear_loading_place()
	if game.loading_zombie:
		game.loading_zombie.queue_free()
		game.loading_zombie = null
	game.player.position = door + Vector3(0, 0, 2.5)
	game.player.rotation = Vector3.ZERO
	game.mode = "play"
	game.ui.show_screen("play")
	game._frame_camera("play")
	game.camera.position = game.cam_pos
	game.cam_look = game.cam_target
	game._update_hud()
	game._save_run()
	_busy = false


func _drop_site() -> void :
	_local_in = false
	if site == null:
		return
	for i in range(game.zombies.size() - 1, -1, -1):
		if game.zombies[i].has_meta("env_site"):
			game.zombies[i].queue_free()
			game.zombies.remove_at(i)
	site.queue_free()
	site = null
	_inside_look(false)



func _inside_look(on: bool) -> void :
	if game.weather and game.weather.precip_fx:
		game.weather.precip_fx.visible = not on
	if game.env:
		game.env.fog_enabled = not on
	if game.camera and not on:
		game.camera.far = 3000



func _set_water(st: String, depth: float) -> void :
	var pl: Node = game.player
	pl.set_meta("in_water", st != "dry")
	pl.set_meta("underwater", st == "under")
	pl.set_meta("water_depth", depth)
	pl.set_meta("breath", float(breath.breath))
	if st != water_state:
		water_state = st
		water_state_changed.emit(st, st != "dry", st == "under", depth)


func _build_hud() -> void :
	hud = CanvasLayer.new()
	hud.layer = 6
	hud.name = "EnvHud"
	var box: = VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_left = -110
	box.offset_right = 110
	box.offset_top = 70
	_label = Label.new()
	_label.text = "BREATH"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.max_value = EnvWater.BREATH_MAX
	_bar.value = EnvWater.BREATH_MAX
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(220, 14)
	var fill: = StyleBoxFlat.new()
	fill.bg_color = Color("5ab4e6")
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
	hud.add_child(box)
	hud.visible = false
	add_child(hud)


func _update_hud() -> void :
	var b: float = breath.breath
	hud.visible = game.mode == "play" and (water_state == "under" or b < EnvWater.BREATH_MAX - 0.01)
	_bar.value = b
	_label.text = "DROWNING" if breath.drowning else "BREATH"
	_label.modulate = Color("ff6b5a") if breath.drowning else Color.WHITE


func _key_prop(k: String) -> Node3D:
	var root: = Node3D.new()
	root.name = "EnvKey_" + k
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = Vector3(0.22, 0.02, 0.14)
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color("f2c94c") if k == "factory" else Color("e8f0ff")
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 1.5
	bm.material = m
	mi.mesh = bm
	root.add_child(mi)
	var glow: = OmniLight3D.new()
	glow.light_color = m.albedo_color
	glow.light_energy = 1.2
	glow.omni_range = 2.5
	glow.position = Vector3(0, 0.4, 0)
	root.add_child(glow)
	return root



func on_zombie_killed(z: Node) -> void :
	if game.run.is_empty() or not z.has_meta("env_site") or not z.has_meta("env_idx"):
		return
	EnvMissions.record_kill(game.run, str(z.get_meta("env_site")), int(z.get_meta("env_idx")))


func _note_looted() -> void :
	if site == null or game.run.is_empty():
		return
	for m in site.markers:
		if m.searched_day >= 0:
			EnvMissions.record_looted(game.run, site_name, LootTable.key(m.position))




func pack_state() -> Dictionary:
	return EnvSync.pack(game.run)



func apply_state(st: Variant) -> void :
	for r in EnvSync.apply(game.run, st):

		region_unlocked.emit(r)
	if gate and gate.needs_rebuild():
		gate.rebuild()
	_feed_minimap()
	for k in key_props:
		key_props[k].visible = EnvMissions.sites_open() and not EnvMissions.has_key(game.run, k)
	client_follow()







func remote_interact(actor: Node3D) -> bool:
	if actor == null or game.run.is_empty():
		return false
	if site and site.contains_pos(actor.position):
		if site.near_exit(actor.position):
			actor.position = EnvLayout.SITES[site_name].door + Vector3(0, 0, 2.5)
			print("env: guest left %s" % site_name)
			if not _local_in and guests_inside().is_empty():
				_note_looted()
				_drop_site()
				game._save_run()
			return true
		var m: = _full_marker_near(actor.position)
		if m:
			_guest_search(m)
		return true
	if EnvMissions.sites_open():
		for k in EnvLayout.KEYS:
			if not EnvMissions.has_key(game.run, k) and actor.position.distance_to(EnvLayout.key_position(k)) < EnvMissions.PICKUP_RANGE:
				if EnvMissions.take_key(game.run, k):
					game.ui.toast("A friend found the %s" % EnvLayout.KEYS[k].title)
					game._save_run()
					_sync()
				return true
	for s in EnvLayout.SITES:
		if actor.position.distance_to(EnvLayout.SITES[s].door) < EnvMissions.DOOR_RANGE:
			if EnvMissions.can_enter(game.run, s):
				guest_enter(actor, s)
			return true
	return false



func guest_enter(actor: Node3D, s: String) -> void :
	if site and site_name != s:
		game.ui.toast("A friend wants the %s; finish the %s first" % [EnvLayout.short(s), EnvLayout.short(site_name)])
		return
	if site == null:
		if _busy:
			return
		_busy = true
		await _build_site(s)
		_busy = false
	if site == null or not is_instance_valid(actor):
		return
	actor.position = site.get_exit_point()
	actor.rotation = Vector3(0, PI, 0)
	EnvMissions.record_visit(game.run, s)
	print("env: guest entered %s" % s)



func guests_inside() -> Array:
	var out: = []
	if site == null:
		return out
	var avatars: Variant = game.get("coop_avatars")
	if typeof(avatars) != TYPE_DICTIONARY:
		return out
	for id in avatars:
		var a: Node3D = avatars[id]
		if a and is_instance_valid(a) and a.visible and site.contains_pos(a.position):
			out.append(a)
	return out


func _full_marker_near(p: Vector3) -> LootMarker:
	if site == null:
		return null
	for m in site.markers:
		if is_instance_valid(m) and m.position.distance_to(p) < 1.6 and m.is_full(int(game.run.day)):
			return m
	return null



func _guest_search(m: LootMarker) -> void :
	var lf: Node = game.get("loot")
	var day: = int(game.run.day)
	m.search_tier = LootTable.search_tier(m.tier, "", Difficulty.loot_tier_bonus(game.run))
	var rng: RandomNumberGenerator = lf.loot_rng if lf else RandomNumberGenerator.new()
	var finds: = LootTable.roll(m.search_tier, rng, {"pistol": game.run.get("pistol_owned", false), "melee": game.run.get("melee_owned", [])}, m.theme, day)
	m.set_searched(day)
	m.contents = []
	game.run.loot_searched[LootTable.key(m.position)] = day
	EnvMissions.record_looted(game.run, site_name, LootTable.key(m.position))
	if lf:
		for f in finds:
			lf._apply_find(f)
	game.ui.toast("A friend searched a %s: %d found" % [m.theme.replace("_", " "), finds.size()])
	print("env: guest searched %s in %s finds=%d" % [m.theme, site_name, finds.size()])





func client_follow() -> void :
	if not _is_client() or game.player == null:
		return
	var s: = EnvInterior.site_at(game.player.position)
	if s == "" or not EnvMissions.SCENES.has(s):
		if site:
			_drop_site()
		return
	if site and site_name != s:
		_drop_site()
	if site == null:
		site = (load(EnvMissions.SCENES[s]) as PackedScene).instantiate()
		site_name = s
		site.locked_doors = EnvMissions.locked_doors(game.run, s)
		game.add_child(site)
		site.build()
		for m in site.markers:

			m.remove_from_group("loot")
		_local_in = true
		_inside_look(true)
		print("env: client sees %s" % s)
	var looted: Array = EnvMissions.site_state(game.run, s).looted
	for m in site.markers:
		var was: = m.searched_day
		m.searched_day = 0 if looted.has(LootTable.key(m.position)) else -1
		if was != m.searched_day:
			m._refresh(int(game.run.day))



var force_client: = false


func _is_client() -> bool:
	return force_client or (game.coop != null and game.coop.role == CoopSession.Role.CLIENT)



func _feed_minimap() -> void :
	var ui: Variant = game.get("ui")
	if ui and ui.get("minimap") and "env_run" in ui.minimap and not is_same(ui.minimap.env_run, game.run):
		ui.minimap.env_run = game.run
