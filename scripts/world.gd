class_name World
extends Node3D
# Builds the town, navmesh, and lights, and warms shaders a slice at a time.

signal radiation_entered(body: Node3D)
signal radiation_exited(body: Node3D)

const RADIATION_DAMAGE: = 8
const RADIATION_TICK: = 2.0


const DEAD_ZONE_DAMAGE: = 10

const STORE_ROAD_DAMAGE: = 0.8
const NAV_GROUP: = "nav_source"

var forest_only: = true
var swamp_open: = false

const _BEYOND_FOREST: = {
	"Paving the roads": true, "Fencing the camp": true, "Raising the town": true, 
	"Building the suburbs": true, "Wrecking the crossroads": true, "Poisoning the ground": true, 
	"Stocking the shop": true, "Boarding up the warehouse": true, "Planting dead trees": true, 
	"Raising the village": true, "Flooding the swamp": true, "Raising the far town": true, 
	"Dressing the streets": true, "Clearing the paths": true, 
}

const NAV_HOLE_LAYER: = 1 << 9

const NAV_HOLE_MARGIN: = 1.0
const NAV_APRON: = 2.0
const NAV_LINK_STEP: = 3.0

const HIDE_CHANCE: = 0.45


var FRAME_BUDGET_USEC: = 12000


const WARM_FAR: = 3000.0
const WARM_STEP_SLOW: = 1.05
const WARM_STEP_FAST: = 1.2
const WARM_LIGHT_RANGES: = [0.01, 0.3, 0.6, 1.0]
const WARM_LIGHT_BATCH_MAX: = 8


const WARM_MENU_FAR: = 40.0
const WARM_MENU_BUDGET_MSEC: = 8000

var fires: Array = []
var barricade_pieces: Array = []
var haze_walls: Array = []
var menu_breach: Array = []
var nav_region: NavigationRegion3D
var instance_count: = 0
var bake_ms: = 0
var buildings: Array[Building] = []

var building_nav: Array[NavigationRegion3D] = []

var village_nav: Array[NavigationRegion3D] = []
var _placed: Array[Dictionary] = []

var gas_emitters: Array[GPUParticles3D] = []
var _gas_mesh: QuadMesh
var _radiation_mat: StandardMaterial3D

var _weathered: = {}
var _faded: = {}
var _slice_start: = 0




func build_async(on_step: Callable) -> void :
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, 0.1)
	var steps: = [
		["Laying the ground", _build_nav_region], ["Laying the ground", _build_ground], ["Paving the roads", _build_roads], 
		["Fencing the camp", _build_base], ["Raising the town", _build_streets], ["Raising the town", _build_buildings.bind("streets")], 
		["Building the suburbs", _paint_textures], ["Building the suburbs", _build_suburb.bind("suburb_a")], 
		["Building the suburbs", _build_suburb.bind("suburb_b")], ["Wrecking the crossroads", _build_crossroads], 
		["Poisoning the ground", _build_radiation], ["Poisoning the ground", _build_pockets], ["Stocking the shop", _build_shop], ["Boarding up the warehouse", _build_warehouse], 
		["Planting dead trees", _build_woods], 

		["Growing the deep forest", _build_env.bind("forest")], ["Raising the village", _build_env_homes], 
		["Raising the village", _build_env.bind("village")], ["Flooding the swamp", _build_env.bind("swamp")], 
		["Raising the far town", _build_env.bind("landmarks")], 
		["Dressing the streets", _build_env.bind("dressing")], 
		["Clearing the paths", _build_env.bind("extras")], 
		["Shaping the wild lands", _build_map_zones], 
		["Sealing the edges", _build_env_gate], 
	]
	var build_t: = Time.get_ticks_msec()
	for i in steps.size():
		var label: String = steps[i][0]
		if forest_only and _BEYOND_FOREST.has(label) and not (label == "Flooding the swamp" and swamp_open):
			continue
		on_step.call(label, float(i) / (steps.size() + 1))
		await get_tree().process_frame
		_slice_start = Time.get_ticks_usec()
		var step_t: = Time.get_ticks_msec()
		await steps[i][1].call()

		print("load: step %d %s %d ms" % [i, steps[i][1].get_method(), Time.get_ticks_msec() - step_t])
	if forest_only:
		_seal_forest(not swamp_open)
	on_step.call("Mapping the paths", float(steps.size()) / (steps.size() + 1))
	preload("res://scripts/world_wayfinding.gd").build(self)


	for i in 3:
		await get_tree().physics_frame
	await get_tree().process_frame
	var t: = Time.get_ticks_msec()
	nav_region.bake_navigation_mesh(true)
	await nav_region.bake_finished



	var pending: = [building_nav.size() + village_nav.size()]
	for region in building_nav + village_nav:
		region.bake_finished.connect( func(): pending[0] -= 1, CONNECT_ONE_SHOT)
		region.bake_navigation_mesh(true)
	while pending[0] > 0:
		await get_tree().process_frame
	bake_ms = Time.get_ticks_msec() - t



	var waited: = 0
	while not (_building_nav_ready() and _village_nav_ready()) and waited < 300:
		await get_tree().physics_frame
		waited += 1
	_link_building_nav()
	waited = 0
	while not _building_links_ready() and waited < 300:
		await get_tree().physics_frame
		waited += 1
	print("load: navmesh bake %d ms, world total %d ms" % [bake_ms, Time.get_ticks_msec() - build_t])


	await get_tree().process_frame
	on_step.call("Ready", 1.0)


func _breathe() -> void :
	if Time.get_ticks_usec() - _slice_start > FRAME_BUDGET_USEC:
		await get_tree().process_frame
		_slice_start = Time.get_ticks_usec()






func warm_pipelines(view: Transform3D, fov: float, like: Viewport, look: Environment, max_far: float = WARM_FAR, nearby_lights_only: bool = false, budget_msec: int = 0) -> void :
	var started: = Time.get_ticks_msec()
	var sv: = SubViewport.new()
	sv.size = like.get_visible_rect().size
	sv.msaa_3d = like.msaa_3d
	sv.screen_space_aa = like.screen_space_aa
	sv.use_taa = like.use_taa
	sv.use_debanding = like.use_debanding
	sv.scaling_3d_mode = like.scaling_3d_mode
	sv.scaling_3d_scale = like.scaling_3d_scale
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam: = Camera3D.new()
	cam.transform = view
	cam.fov = fov
	cam.environment = look
	sv.add_child(cam)
	add_child(sv)


	var hid: Array[Light3D] = []
	var lights: Array[Light3D] = []
	var full: = {}
	for l in find_children("*", "OmniLight3D", true, false) + find_children("*", "SpotLight3D", true, false):
		full[l] = l.omni_range if l is OmniLight3D else l.spot_range
		if l.visible:
			l.visible = false
			hid.append(l)
	hid.sort_custom( func(a, b): return a.global_position.distance_squared_to(view.origin) < b.global_position.distance_squared_to(view.origin))
	lights = hid
	if nearby_lights_only:
		var near: Array[Light3D] = []
		for l in hid:
			if l.global_position.distance_to(view.origin) <= max_far + float(full[l]):
				near.append(l)
		lights = near
	var compiled: = _pipeline_compiles()
	var far: = 0.5
	while true:
		if budget_msec > 0 and Time.get_ticks_msec() - started >= budget_msec:
			await get_tree().process_frame
			started = Time.get_ticks_msec()
		cam.far = minf(far, max_far)
		await get_tree().process_frame
		var now: = _pipeline_compiles()
		if cam.far >= max_far:
			break
		far *= WARM_STEP_SLOW if now > compiled else WARM_STEP_FAST
		compiled = now



	for frac in WARM_LIGHT_RANGES:
		if budget_msec > 0 and Time.get_ticks_msec() - started >= budget_msec:
			await get_tree().process_frame
			started = Time.get_ticks_msec()
		var batch: = 1
		var i: = 0
		while i < lights.size():
			if budget_msec > 0 and Time.get_ticks_msec() - started >= budget_msec:
				await get_tree().process_frame
				started = Time.get_ticks_msec()
			for l in lights.slice(i, i + batch):
				if l is OmniLight3D:
					l.omni_range = full[l] * frac
				else:
					l.spot_range = full[l] * frac
				l.visible = true
			i += batch
			await get_tree().process_frame
			var now: = _pipeline_compiles()
			batch = 1 if now > compiled else mini(batch * 2, WARM_LIGHT_BATCH_MAX)
			compiled = now


	for l in hid:
		if l is OmniLight3D:
			l.omni_range = full[l]
		else:
			l.spot_range = full[l]
		l.visible = true
	sv.queue_free()




func warm_pipelines_deferred(view: Transform3D, fov: float, like: Viewport, look: Environment) -> void :
	if like == null:
		return
	var sv: = SubViewport.new()
	sv.size = like.get_visible_rect().size
	sv.msaa_3d = like.msaa_3d
	sv.screen_space_aa = like.screen_space_aa
	sv.use_taa = like.use_taa
	sv.use_debanding = like.use_debanding
	sv.scaling_3d_mode = like.scaling_3d_mode
	sv.scaling_3d_scale = like.scaling_3d_scale
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam: = Camera3D.new()
	cam.transform = view
	cam.fov = fov
	cam.environment = look
	sv.add_child(cam)
	add_child(sv)
	var compiled: = _pipeline_compiles()
	var far: = WARM_MENU_FAR
	var started: = Time.get_ticks_msec()
	while far < WARM_FAR:
		far = minf(far * WARM_STEP_FAST, WARM_FAR)
		cam.far = far
		await get_tree().process_frame
		var now: = _pipeline_compiles()
		if now > compiled:
			far = minf(far, cam.far)
		compiled = now
	sv.queue_free()
	print("load: deferred shader warm-up %d ms" % [Time.get_ticks_msec() - started])


func _pipeline_compiles() -> float:
	return Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)


func _paint_textures() -> void :
	await BuildingMaterials.paint_all_async(get_tree())

	for name in BuildingMaterials.SPECS.keys() + BuildingMaterials.FLAT.keys():
		BuildingMaterials.get_mat(name)
		await _breathe()


func get_spawn_point() -> Vector3:
	var marker: Node3D = get_node_or_null("SpawnMarker")
	if marker:
		return marker.global_position
	return Omj.MENU_CAMP


# Forest-only builds no shop, so there is no ShopMarker; the fallback point
# below is only a parking spot for old co-op code, not a door.
func has_shop() -> bool:
	return get_node_or_null("ShopMarker") != null

func get_shop_point() -> Vector3:
	var marker: Node3D = get_node_or_null("ShopMarker")
	if marker:
		return marker.global_position
	return Omj.MENU_CAMP + Vector3(40, 0, 0)


func get_warehouse_point() -> Vector3:
	var marker: Node3D = get_node_or_null("WarehouseMarker")
	if marker:
		return marker.global_position
	return Omj.MENU_CAMP + Vector3(-40, 0, 20)


func get_gate_point() -> Vector3:
	return MapLayout.ZONES["base"]["center"] + Vector3(34, 0, 0)



func set_menu_breach(on: bool) -> void :
	for n in menu_breach:
		n.visible = on


func get_zone(name: String) -> Dictionary:
	return MapLayout.ZONES.get(name, MapLayout.ZONES["base"])






func is_indoors(pos: Vector3) -> bool:

	return building_at(pos) != "" or WarehouseInterior.contains(pos) or EnvInterior.site_at(pos) != ""



func building_at(pos: Vector3) -> String:
	for e in _layout():
		if Building.plan_room_at(e.plan, e.transform, pos) != "":
			return e.id
	return ""




func get_hiding_spots(day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _layout():
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("%s:%d" % [e.id, day])
		for h in e.plan.get("hiders", []):
			if rng.randf() < HIDE_CHANCE:
				out.append({"pos": e.transform * Vector3(h[0], Building.FLOOR_TOP, h[1]), "rot_y": rng.randf() * TAU, "building": e.id, "room": h[2]})
	return out





func get_container_slots() -> Array[Dictionary]:
	if forest_only or bool(get_meta("forest_only", false)):
		return []
	var slots: Array[Dictionary] = []
	for zone in MapLayout.LOOT:
		var c: Vector3 = MapLayout.ZONES[zone]["center"]
		for l in MapLayout.LOOT[zone]:
			slots.append({"pos": Vector3(c.x + l[0], 0, c.z + l[1]), "rot_y": 0.0, "theme": "shelf", "building": zone, "room": "outdoors"})
	for p in MapLayout.pocket_loot():
		slots.append({"pos": p, "rot_y": 0.0, "theme": "shelf", "building": "pocket", "room": "outdoors"})
	for e in _layout():
		slots.append_array(Building.plan_slots(e.plan, e.id, e.transform, e.rot_y))
	return slots



func _layout() -> Array[Dictionary]:
	if _placed.is_empty():
		for zone in MapLayout.BUILDINGS:
			var c: = MapLayout.zone_center(zone)
			var i: = 0
			for b in MapLayout.BUILDINGS[zone]:
				var rot: = float(b[3])
				_placed.append({"id": "%s_%s_%d" % [zone, b[0], i], "zone": zone, "plan": BuildingPlans.PLANS[b[0]], 
					"transform": Transform3D(Basis(Vector3.UP, rot), Vector3(c.x + b[1], 0, c.z + b[2])), "rot_y": rot})
				i += 1

		_placed.append_array(EnvLayout.village_entries())
	return _placed


func building_rect(zone: String, b: Array) -> Rect2:
	return MapLayout.building_rect(zone, b)



func clear_of_buildings(x: float, z: float) -> bool:
	for r in MapLayout.building_rects():
		if r.grow(2.5).has_point(Vector2(x, z)):
			return false
	return true









func _add_building_nav(house: Building, village: = false) -> void :
	var area: = _footprint_rect(house)
	var hole: = StaticBody3D.new()
	hole.name = house.name + "NavHole"
	hole.collision_layer = NAV_HOLE_LAYER
	hole.collision_mask = 0
	hole.add_to_group(NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	var carved: = area.grow(NAV_HOLE_MARGIN)
	box.size = Vector3(carved.size.x, 21.0, carved.size.y)
	shape.shape = box
	shape.position = Vector3(carved.get_center().x, 9.5, carved.get_center().y)
	hole.add_child(shape)
	add_child(hole)

	var nm: = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nm.geometry_source_group_name = NAV_GROUP

	nm.geometry_collision_mask = 1
	nm.cell_size = 0.1
	nm.cell_height = 0.25
	nm.agent_radius = 0.4
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	var apron: = area.grow(NAV_APRON)
	nm.filter_baking_aabb = AABB(Vector3(apron.position.x, -1.0, apron.position.y), Vector3(apron.size.x, 5.0, apron.size.y))
	var region: = NavigationRegion3D.new()
	region.name = house.name + "Nav"
	region.navigation_mesh = nm
	add_child(region)
	if village:
		village_nav.append(region)
	else:
		building_nav.append(region)



func _footprint_rect(house: Building) -> Rect2:
	var fp: = house.footprint()
	var first: = house.transform * Vector3(fp.position.x, 0, fp.position.y)
	var area: = Rect2(Vector2(first.x, first.z), Vector2.ZERO)
	for k in [Vector2(fp.end.x, fp.position.y), Vector2(fp.position.x, fp.end.y), fp.end]:
		var w: = house.transform * Vector3(k.x, 0, k.y)
		area = area.expand(Vector2(w.x, w.z))
	return area


func _building_nav_ready() -> bool:
	for i in buildings.size():
		var house: Building = buildings[i]
		if house.rooms.is_empty():
			return false
		var room: Dictionary = house.rooms[0]
		var c: Vector2 = room.rect.get_center()
		var at: = house.transform * Vector3(c.x, 0, c.y)
		var closest: = NavigationServer3D.region_get_closest_point(building_nav[i].get_rid(), at)


		if closest == Vector3.ZERO or house.room_at(closest) == "":
			return false
	return true



func _village_nav_ready() -> bool:
	for i in village_homes.size():
		var house: Building = village_homes[i]
		if house.rooms.is_empty():
			return false
		var c: Vector2 = house.rooms[0].rect.get_center()
		var at: = house.transform * Vector3(c.x, 0, c.y)
		var closest: = NavigationServer3D.region_get_closest_point(village_nav[i].get_rid(), at)
		if closest == Vector3.ZERO or house.room_at(closest) == "":
			return false
	return true


func _building_links_ready() -> bool:
	if buildings.is_empty():
		return true
	var house: Building = buildings[0]
	if house.rooms.is_empty() or house.doorways.is_empty():
		return false
	var front: Dictionary = house.doorways[0]
	for d in house.doorways:
		if d.get("exterior", false):
			front = d
			break
	var p: Vector2 = front.pos
	var n: Vector2 = front.get("normal", Vector2(0, 1))
	var a: = house.transform * Vector3(p.x + n.x * 6.0, 0, p.y + n.y * 6.0)
	var b: = house.transform * Vector3(p.x - n.x * 6.0, 0, p.y - n.y * 6.0)
	var start: = a if house.room_at(a) == "" else b
	var c: Vector2 = house.rooms[0].rect.get_center()
	var goal: = house.transform * Vector3(c.x, 0, c.y)
	var map: = get_world_3d().navigation_map
	var path: = NavigationServer3D.map_get_path(map, start, goal, true)
	return path.size() > 1 and house.room_at(path[path.size() - 1]) != ""





func _link_building_nav() -> void :
	for i in buildings.size():
		_link_house_nav(buildings[i], building_nav[i])
	for i in village_homes.size():
		_link_house_nav(village_homes[i], village_nav[i])


func _link_house_nav(house: Building, region: NavigationRegion3D) -> void :
	var town: = nav_region.get_rid()
	var fine: = region.get_rid()
	var ring: = _footprint_rect(house).grow(NAV_HOLE_MARGIN + 1.2)
	var corners: = [ring.position, Vector2(ring.end.x, ring.position.y), ring.end, Vector2(ring.position.x, ring.end.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var n: = maxi(1, int(a.distance_to(b) / NAV_LINK_STEP))
		for k in n:
			var q2: = a.lerp(b, (k + 0.5) / n)
			var q: = Vector3(q2.x, 0, q2.y)
			var outer: = NavigationServer3D.region_get_closest_point(town, q)
			var inner: = NavigationServer3D.region_get_closest_point(fine, q)
			if Vector2(outer.x, outer.z).distance_to(Vector2(inner.x, inner.z)) > 1.6:
				continue
			var link: = NavigationLink3D.new()
			link.bidirectional = true
			link.start_position = outer
			link.end_position = inner
			add_child(link)


func _build_buildings(zone: String) -> void :
	for e in _layout():
		if e.zone != zone:
			continue
		var house: = Building.new()
		house.id = e.id
		house.name = house.id.to_pascal_case()
		house.plan = e.plan
		house.transform = e.transform
		house.breathe = _breathe
		await house.build()
		await house.bake_meshes()
		house.breathe = Callable()
		add_child(house)
		buildings.append(house)
		_add_building_nav(house)
		await _breathe()


func update_fires(energy: float) -> void :
	for f in fires:
		var flicker: = 0.75 + randf() * 0.5
		f.light.light_energy = energy * flicker * f.size
		for m in f.flames:
			m.scale.y = 0.7 + randf() * 0.6
			m.position.y = f.base + 0.4 * f.size * m.scale.y




func place(name: String, x: float, z: float, rot_y: float, s: float, solid: = false) -> Node3D:
	var o: Node3D = EnvProps.make(name)
	o.position = Vector3(x, 0, z)
	o.rotation.y = rot_y
	o.scale = Vector3.ONE * s
	var amount: = 0.3
	if name.begins_with("cars/"):
		amount = 0.6
	elif name.begins_with("suburb/"):
		amount = 0.7
	await _weather(o, amount)
	add_child(o)
	instance_count += 1
	if solid:
		_add_collider(o)
	return o



func _add_collider(o: Node3D) -> void :
	var aabb: = AABB()
	var first: = true
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		var local: AABB = mi.transform * mi.get_aabb()
		aabb = local if first else aabb.merge(local)
		first = false
	if first:
		return
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = aabb.size
	shape.shape = box
	shape.position = aabb.get_center()
	body.add_child(shape)
	o.add_child(body)


func _weather(o: Node, amount: float) -> void :
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				mi.set_surface_override_material(i, await _weathered_material(m, amount))


func _weathered_material(m: StandardMaterial3D, amount: float) -> StandardMaterial3D:
	var key: = "%d:%s" % [m.get_instance_id(), amount]
	if _weathered.has(key):
		return _weathered[key]
	var w: StandardMaterial3D = m.duplicate()
	var c: = w.albedo_color

	var a: = maxf(amount, 0.85) if c.s > 0.3 else amount
	c = c.lerp(Color("5a5044"), a)
	var k: = 1.0 - a * 0.45
	w.albedo_color = Color(c.r * k, c.g * k, c.b * k, 1.0)

	if w.albedo_texture and amount >= 0.5:
		w.albedo_texture = await _faded_texture(w.albedo_texture)
		w.albedo_color = w.albedo_color.lerp(Color("b0a590"), 0.5)
	_weathered[key] = w
	return w


func _faded_texture(tex: Texture2D) -> Texture2D:
	var key: = tex.get_instance_id()
	if _faded.has(key):
		return _faded[key]
	var img: Image = tex.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = img.get_data()
	for i in range(0, data.size(), 4):
		var grey: float = data[i] * 0.3 + data[i + 1] * 0.59 + data[i + 2] * 0.11
		data[i] = clampi(int(lerpf(data[i], grey * 1.02, 0.75)), 0, 255)
		data[i + 1] = clampi(int(lerpf(data[i + 1], grey * 0.95, 0.75)), 0, 255)
		data[i + 2] = clampi(int(lerpf(data[i + 2], grey * 0.85, 0.75)), 0, 255)
		if i % 16384 == 0:
			await _breathe()
	img.set_data(img.get_width(), img.get_height(), img.has_mipmaps(), Image.FORMAT_RGBA8, data)
	var t: = ImageTexture.create_from_image(img)
	_faded[key] = t
	return t


func _dead_tree(x: float, z: float) -> void :
	if not clear_of_buildings(x, z):
		return

	var large: = randf() < 0.5
	var tree: Node3D = await place("urban/tree-large" if large else "urban/tree-small", x, z, randf() * 6, 3)
	var bark: StandardMaterial3D = Cc0Surfaces.copy("mossy_bark" if large else "moss")
	bark.uv1_triplanar = true
	bark.uv1_world_triplanar = true
	bark.uv1_scale = Vector3.ONE / 1.2
	for mi in tree.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = bark


func _add_fire(x: float, y: float, z: float, size: float) -> void :
	var light: = OmniLight3D.new()
	light.light_color = Color("ff7a2a")
	light.omni_range = 14
	light.position = Vector3(x, y + 1.2, z)
	add_child(light)
	var flames: = []
	for i in 4:
		var f: = MeshInstance3D.new()
		var cone: = CylinderMesh.new()
		cone.top_radius = 0
		cone.bottom_radius = 0.25 * size
		cone.height = 0.9 * size
		cone.radial_segments = 6
		f.mesh = cone
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 0.7, 0.28, 0.85) if i % 2 else Color(1, 0.35, 0.12, 0.85)
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = Vector3(x + (randf() - 0.5) * 0.6 * size, y + 0.4 * size, z + (randf() - 0.5) * 0.6 * size)
		add_child(f)
		flames.append(f)
	fires.append({"light": light, "flames": flames, "base": y, "size": size})


func _add_loot(x: float, z: float, tier: String) -> void :
	var prop: = "urban/detail-dumpster-open" if randf() < 0.4 else "cars/box"
	var s: = 3.0 if prop.begins_with("urban/") else 1.6
	var node: Node3D = await place(prop, x, z, randf() * TAU, s)
	node.set_meta("full_scale", s)
	var m: = LootMarker.new()
	m.tier = tier
	m.prop = node
	m.position = Vector3(x, 0, z)
	add_child(m)


func _marker(name: String, pos: Vector3, group: String) -> void :
	var m: = Marker3D.new()
	m.name = name
	m.position = pos
	m.add_to_group(group)
	add_child(m)




func _noise_image(size: int, base: Color, specks: Array) -> Image:
	var img: = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(base)
	for i in size * 12:
		var c: Color = specks[i % specks.size()]
		var x: = randi() % size
		var y: = randi() % size
		var w: = 2 + randi() % 3
		var a: = 0.15 + randf() * 0.25
		for dx in w:
			for dy in w:
				img.set_pixel((x + dx) % size, (y + dy) % size, img.get_pixel((x + dx) % size, (y + dy) % size).lerp(c, a))
		await _breathe()
	return img


func _build_nav_region() -> void :
	nav_region = NavigationRegion3D.new()
	var nm: = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nm.geometry_source_group_name = NAV_GROUP
	nm.cell_size = 1.0
	nm.cell_height = 0.5
	nm.agent_radius = 0.6
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5

	var half: = MapLayout.GROUND_SIZE / 2 + 10
	nm.filter_baking_aabb = AABB(Vector3( - half, -2.0, - half), Vector3(half * 2, 8.0, half * 2))
	nav_region.navigation_mesh = nm
	add_child(nav_region)


func _build_ground() -> void :

	var ground: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(MapLayout.GROUND_SIZE, MapLayout.GROUND_SIZE)
	ground.mesh = pm
	var gm: StandardMaterial3D = null
	if ResourceLoader.exists(Cc0Surfaces.PATHS["forest_ground"]):
		gm = Cc0Surfaces.copy("forest_ground")
		gm.uv1_triplanar = true
		gm.uv1_world_triplanar = true
		gm.uv1_scale = Vector3.ONE / 8.0
		gm.texture_repeat = true
	if gm == null:
		gm = ThemePBR.ground_mat()
	if gm == null:
		var earth: = Color("4c514b")


		var specks: = [Color("42473f"), Color("565b51"), Color("605e4d"), Color("393e39")].map( func(c): return c.lerp(earth, 0.55))
		var dirt: Image = await _noise_image(256, earth, specks)
		dirt.generate_mipmaps()
		gm = StandardMaterial3D.new()
		gm.albedo_texture = ImageTexture.create_from_image(dirt)
		gm.uv1_scale = Vector3(MapLayout.GROUND_SIZE / 5.4, MapLayout.GROUND_SIZE / 5.4, 1)
		gm.texture_repeat = true
		gm.roughness = 0.94
	ground.material_override = gm
	ground.position.y = -0.05
	add_child(ground)

	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(MapLayout.GROUND_SIZE, 0.1, MapLayout.GROUND_SIZE)
	shape.shape = box
	body.add_child(shape)
	body.position.y = -0.1
	add_child(body)


func _build_roads() -> void :
	var mat: StandardMaterial3D = ThemePBR.road_mat(12.0)
	var pad_mat: StandardMaterial3D = ThemePBR.road_pad_mat()
	if mat == null:
		var asphalt: Image = await _noise_image(512, Color("3b3a37"), [Color("2c2b29"), Color("4a4845"), Color("34322f")])
		mat = StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(asphalt)
		mat.texture_repeat = true
		pad_mat = mat
	var nodes: = {}
	for seg in MapLayout.ROADS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var d: = b - a
		var road: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = Vector2(d.length(), MapLayout.ROAD_WIDTH)
		road.mesh = pm
		var m: StandardMaterial3D = ThemePBR.road_mat(d.length()) if pad_mat != mat else mat.duplicate()
		if m == null:
			m = mat.duplicate()
		m.uv1_scale = Vector3(d.length() / 12.0, 1, 1)
		road.material_override = m
		var mid: = (a + b) * 0.5
		road.position = Vector3(mid.x, 0.01, mid.y)
		road.rotation.y = atan2( - d.y, d.x)
		add_child(road)
		nodes[a] = true
		nodes[b] = true

	for n in nodes:
		var pad: = MeshInstance3D.new()
		var cm: = CylinderMesh.new()
		cm.top_radius = MapLayout.ROAD_WIDTH * 0.5
		cm.bottom_radius = cm.top_radius
		cm.height = 0.02
		cm.radial_segments = 16
		pad.mesh = cm
		pad.material_override = pad_mat
		pad.position = Vector3(n.x, 0.011, n.y)
		add_child(pad)




func _build_base() -> void :
	var c: Vector3 = MapLayout.ZONES["base"]["center"]
	await place("urban/truck-grey-cargo", c.x - 22, c.z - 6, PI / 2, 3, true)
	await place("urban/truck-green", c.x - 22, c.z + 10, PI / 2 + 0.2, 3, true)
	await place("urban/detail-dumpster-open", c.x - 10, c.z - 18, 0.4, 3, true)
	await place("urban/detail-dumpster-closed", c.x - 14, c.z + 18, -0.3, 3, true)
	await place("urban/pallet", c.x - 12, c.z - 8, 0.2, 3)
	await place("urban/detail-light-single", c.x - 6, c.z - 14, 0, 3)
	await place("urban/detail-light-single", c.x - 6, c.z + 14, PI, 3)

	for i in range(-30, 31, 6):
		await place("urban/wall-fence", c.x + i, c.z - 32, 0, 3, true)
		await place("urban/wall-fence", c.x + i, c.z + 32, 0, 3, true)
		await place("urban/wall-fence", c.x - 32, c.z + i, PI / 2, 3, true)
		if absi(i) > 9:
			await place("urban/wall-fence", c.x + 32, c.z + i, PI / 2, 3, true)
		await _breathe()

	var types: = ["urban/detail-barrier-strong-type-a", "urban/detail-barrier-type-a"]
	var k: = 0

	for z in [-10, -6, 6, 10]:
		barricade_pieces.append( await place(types[k % 2], c.x + 34, c.z + z, PI / 2 + (randf() - 0.5) * 0.15, 3, true))
		k += 1
		await _breathe()
	_build_menu_wall(c)
	for n in menu_breach + barricade_pieces:
		n.set_meta("rest_t", n.transform)
	set_menu_breach(false)
	_add_fire(c.x - 4, 0, c.z, 0.9)
	_marker("SpawnMarker", c + Vector3(0, 0, 0), "spawn")
	ThemePBR.place_camp_dressing(self, c)



func restore_menu_wall() -> void :
	for n in menu_breach:
		if n.get_meta("board", false):
			n.transform = n.get_meta("rest_t")
			n.set_meta("wear", 0.0)
			var m: StandardMaterial3D = n.material_override
			if n.has_meta("base_color"):
				m.albedo_color = n.get_meta("base_color")




const WINDOW_W: = 4.4
const WINDOW_H: = 2.5
const WINDOW_SILL: = 0.3
const MENU_WALL_X: = 34.6
const MENU_WALL_THICK: = 0.6



func menu_aperture() -> Dictionary:
	var c: Vector3 = MapLayout.ZONES["base"]["center"]
	return {"x": c.x + MENU_WALL_X + MENU_WALL_THICK * 0.5, "z0": c.z - WINDOW_W * 0.5, "z1": c.z + WINDOW_W * 0.5, 
		"y0": WINDOW_SILL, "y1": WINDOW_SILL + WINDOW_H}


func _build_menu_wall(c: Vector3) -> void :
	var x: = c.x + MENU_WALL_X
	var wall_mat: = StandardMaterial3D.new()
	wall_mat.albedo_color = Color("2a2320")
	wall_mat.roughness = 1.0
	var frame_mat: = StandardMaterial3D.new()
	frame_mat.albedo_color = Color("1c1512")
	frame_mat.roughness = 1.0
	var top_h: = 4.2 - WINDOW_SILL - WINDOW_H
	for spec in [[Vector3(MENU_WALL_THICK, 4.2, 10.0), Vector3(x, 2.1, c.z - WINDOW_W * 0.5 - 5.0)], 
			[Vector3(MENU_WALL_THICK, 4.2, 10.0), Vector3(x, 2.1, c.z + WINDOW_W * 0.5 + 5.0)], 
			[Vector3(MENU_WALL_THICK, 0.3, 10.0 * 2 + WINDOW_W), Vector3(x, 0.15, c.z)], 
			[Vector3(MENU_WALL_THICK, top_h, WINDOW_W), Vector3(x, WINDOW_SILL + WINDOW_H + top_h * 0.5, c.z)], 
			[Vector3(MENU_WALL_THICK, WINDOW_SILL, WINDOW_W), Vector3(x, WINDOW_SILL * 0.5, c.z)]]:
		var slab: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = spec[0]
		slab.mesh = bm
		slab.material_override = wall_mat
		slab.position = spec[1]
		add_child(slab)
		menu_breach.append(slab)
	for spec in [[Vector3(0.7, WINDOW_H + 0.3, 0.16), Vector3(x, WINDOW_SILL + WINDOW_H * 0.5, c.z - WINDOW_W * 0.5)], 
			[Vector3(0.7, WINDOW_H + 0.3, 0.16), Vector3(x, WINDOW_SILL + WINDOW_H * 0.5, c.z + WINDOW_W * 0.5)], 
			[Vector3(0.7, 0.16, WINDOW_W + 0.3), Vector3(x, WINDOW_SILL + WINDOW_H, c.z)], 
			[Vector3(0.7, 0.16, WINDOW_W + 0.3), Vector3(x, WINDOW_SILL, c.z)]]:
		var bar: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = spec[0]
		bar.mesh = bm
		bar.material_override = frame_mat
		bar.position = spec[1]
		add_child(bar)
		menu_breach.append(bar)
	var woods: = [Color("7a5a3a"), Color("6b4d2f"), Color("8a6a45"), Color("5e4328")]
	var n: = 5
	for i in n:
		var board: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.1, 0.16, WINDOW_W + 0.5)
		board.mesh = bm

		var m: = BuildingMaterials.get_mat("wood_dark").duplicate() as StandardMaterial3D
		m.albedo_color = woods[i % woods.size()].lightened(0.3)
		m.roughness = 0.95
		board.material_override = m
		var y: = WINDOW_SILL + 0.22 + i * (WINDOW_H - 0.44) / (n - 1)
		board.position = Vector3(x - 0.42 - (i % 2) * 0.09, y, c.z + (randf() - 0.5) * 0.12)
		board.rotation.x = (randf() - 0.5) * 0.05
		board.set_meta("board", true)
		board.set_meta("order", i)
		add_child(board)
		menu_breach.append(board)


func _build_streets() -> void :
	var i: = 0
	for lot in MapLayout.STREET_LOTS:
		var a: Vector2 = lot.from
		var b: Vector2 = lot.to
		var n: = int(a.distance_to(b) / lot.step)
		for k in n + 1:
			var p: = a.lerp(b, float(k) / maxf(n, 1))

			if not MapLayout.street_lot_open(p) or randf() < 0.06:
				continue
			var model: String = MapLayout.TOWN_MODELS[(i * 7 + k * 3) % MapLayout.TOWN_MODELS.size()]
			await place("town/" + model, p.x, p.y, lot.rot + (randf() - 0.5) * 0.06, MapLayout.HOUSE_SCALE, true)
			await _breathe()
		i += 1


func _build_suburb(zone: String) -> void :
	var c: Vector3 = MapLayout.ZONES[zone]["center"]
	await _build_buildings(zone)
	for i in 4:
		await _dead_tree(c.x + (randf() - 0.5) * 100, c.z + (randf() - 0.5) * 100)
		await _breathe()
	for w in MapLayout.WRECKS[zone]:
		await place(w[0], c.x + w[1], c.z + w[2], w[3], 1.6, true)
		await _breathe()
	for f in MapLayout.FIRES.get(zone, []):
		_add_fire(c.x + f[0], 1.1, c.z + f[1], f[2])
	for l in MapLayout.LOOT[zone]:
		await _add_loot(c.x + l[0], c.z + l[1], "common")
		await _breathe()
	await _build_debris(c, 12)


func _build_crossroads() -> void :
	var c: Vector3 = MapLayout.ZONES["crossroads"]["center"]
	for w in MapLayout.WRECKS["crossroads"]:
		await place(w[0], c.x + w[1], c.z + w[2], w[3], 1.6, true)
		await _breathe()
	for i in 4:
		await place("urban/detail-barrier-type-a", c.x + (randf() - 0.5) * 40, c.z + (randf() - 0.5) * 40, randf() * TAU, 3, true)
		await _breathe()
	( await place("urban/detail-light-traffic", c.x + 12, c.z + 14, 0, 3)).rotation.z = 0.25
	await place("urban/wall-broken-type-a", c.x - 28, c.z - 20, 0.3, 3, true)
	await place("urban/wall-broken-type-b", c.x + 26, c.z + 22, -0.2, 3, true)
	for f in MapLayout.FIRES["crossroads"]:
		_add_fire(c.x + f[0], 1.1, c.z + f[1], f[2])
	for l in MapLayout.LOOT["crossroads"]:
		await _add_loot(c.x + l[0], c.z + l[1], "common")
		await _breathe()
	await _build_debris(c, 12)


func _build_radiation() -> void :
	var z: Dictionary = MapLayout.ZONES["radiation"]
	var c: Vector3 = z["center"]
	var r: float = z["radius"]
	_radiation_disc(c, r)
	for h in MapLayout.RUINS:
		var house: Node3D = await place("town/" + h[0], c.x + h[1], c.z + h[2], h[3], MapLayout.HOUSE_SCALE, true)
		house.rotation.x = (randf() - 0.5) * 0.4
		house.rotation.z = (randf() - 0.5) * 0.4
		house.position.y = -1.0
		await _breathe()
	for i in 8:
		var a: = randf() * TAU
		var d: = 20 + randf() * (r - 30)
		var barrel: Node3D = await place("urban/detail-dumpster-closed", c.x + cos(a) * d, c.z + sin(a) * d, randf() * TAU, 2.2)
		var glow: = OmniLight3D.new()
		glow.light_color = Color("39ff5a")
		glow.light_energy = 1.4
		glow.omni_range = 9
		glow.position = Vector3(0, 1.4, 0)
		barrel.add_child(glow)
		await _breathe()
	for l in MapLayout.LOOT["radiation"]:
		await _add_loot(c.x + l[0], c.z + l[1], "rare")
		await _breathe()
	await _build_debris(c, 10)
	_radiation_area(c, r)




func _build_pockets() -> void :
	for p in MapLayout.POCKETS:
		var c: Vector3 = p.center
		var r: float = p.radius
		_radiation_disc(c, r)
		_gas(c, r * 0.8, 48)
		for l in p.loot:
			await _add_loot(c.x + l[0], c.z + l[1], "rare")
			await _breathe()
		_radiation_area(c, r)



func _radiation_disc(c: Vector3, r: float) -> void :
	var patch: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 32
	patch.mesh = cm
	if _radiation_mat == null:
		_radiation_mat = StandardMaterial3D.new()
		_radiation_mat.albedo_color = Color("2f3a22")
		_radiation_mat.emission_enabled = true
		_radiation_mat.emission = Color("2c7a34")
		_radiation_mat.emission_energy_multiplier = 0.12
	patch.material_override = _radiation_mat
	patch.position = c + Vector3(0, 0.005, 0)
	add_child(patch)



func _radiation_area(c: Vector3, r: float) -> void :
	var area: = Area3D.new()
	area.name = "RadiationArea"
	area.collision_layer = 0
	area.collision_mask = 4
	area.add_to_group("radiation")
	var shape: = CollisionShape3D.new()
	var cyl: = CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 10
	shape.shape = cyl
	area.add_child(shape)
	area.position = c + Vector3(0, 5, 0)
	area.body_entered.connect( func(b): radiation_entered.emit(b))
	area.body_exited.connect( func(b): radiation_exited.emit(b))
	add_child(area)




func _gas(c: Vector3, radius: float, amount: int) -> GPUParticles3D:
	if _gas_mesh == null:
		var quad: = QuadMesh.new()
		quad.size = Vector2(1.6, 1.6)
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _gas_puff()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = m
		_gas_mesh = quad
	var gas: = GPUParticles3D.new()
	gas.name = "Gas"
	gas.amount = amount
	gas.lifetime = 2.8
	gas.preprocess = 2.8
	gas.randomness = 0.6
	gas.draw_pass_1 = _gas_mesh
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0, 0.25, 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.3

	var ramp: = Gradient.new()
	ramp.set_color(0, Color(0.4, 1.0, 0.45, 0.0))
	ramp.set_color(1, Color(0.3, 0.9, 0.35, 0.0))
	ramp.add_point(0.25, Color(0.45, 1.0, 0.5, 0.4))
	ramp.add_point(0.7, Color(0.4, 0.95, 0.45, 0.28))
	var tex: = GradientTexture1D.new()
	tex.gradient = ramp
	pm.color_ramp = tex
	gas.process_material = pm
	gas.visibility_aabb = AABB(Vector3( - radius - 3, -1, - radius - 3), Vector3(radius * 2 + 6, 6, radius * 2 + 6))
	gas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	gas.position = c + Vector3(0, 0.9, 0)
	add_child(gas)
	gas_emitters.append(gas)
	return gas



func _gas_puff() -> ImageTexture:
	var n: = 32
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d: = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n / 2.0, n / 2.0)) / (n / 2.0)
			var a: = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _build_shop() -> void :
	var c: Vector3 = MapLayout.ZONES["shop"]["center"]
	await place("urban/truck-grey-cargo", c.x + 6, c.z - 8, 0.0, 3, true)
	await place("urban/truck-green", c.x + 6, c.z + 8, PI, 3, true)
	await place("urban/pallet", c.x - 6, c.z - 10, 0.0, 3)
	await place("urban/pallet", c.x - 6, c.z + 10, 0.0, 3)
	await place("cars/box", c.x - 6, c.z + 12, 0.3, 1.6)
	_build_gun_store(c)
	await place("urban/detail-light-single", c.x - 10, c.z - 10, 0, 3)
	await place("urban/detail-light-single", c.x - 10, c.z + 10, 0, 3)
	for i in 3:
		var bulb: = OmniLight3D.new()
		bulb.light_color = Color("ffd27a")
		bulb.light_energy = 1.2
		bulb.omni_range = 10
		bulb.position = c + Vector3(-4 + i * 4, 3.2, 0)
		add_child(bulb)
	for i in range(-16, 17, 6):
		await place("urban/wall-fence", c.x + i, c.z - 20, 0, 3, true)
		await place("urban/wall-fence", c.x + i, c.z + 20, 0, 3, true)
	_marker("ShopMarker", c + Vector3(-8, 0, 0), "shop")





func _build_warehouse() -> void :
	var rect: Rect2 = MapLayout.WAREHOUSE_RECT
	var shell: = Node3D.new()
	shell.name = "Warehouse"
	shell.position = Vector3(rect.get_center().x, 0, rect.get_center().y)
	add_child(shell)
	var sheet: = StandardMaterial3D.new()
	sheet.albedo_color = Color("4f5759")
	sheet.roughness = 0.7
	sheet.metallic = 0.4
	var trim: = StandardMaterial3D.new()
	trim.albedo_color = Color("1e1f1f")
	var rust: = StandardMaterial3D.new()
	rust.albedo_color = Color("6b3f22")
	rust.roughness = 0.85
	var h: = 7.0
	var front: = - rect.size.x / 2
	var door_z: = MapLayout.WAREHOUSE.z - shell.position.z
	var parts: = [
		[Vector3(rect.size.x, h, rect.size.y), Vector3(0, h / 2, 0), sheet], 
		[Vector3(rect.size.x + 0.4, 0.3, rect.size.y + 0.4), Vector3(0, h + 0.15, 0), trim], 
		[Vector3(rect.size.x + 0.1, 0.8, rect.size.y + 0.1), Vector3(0, 0.4, 0), rust], 
		[Vector3(0.14, 3.8, 4.4), Vector3(front - 0.05, 1.9, door_z), trim], 
		[Vector3(0.1, 3.5, 4.0), Vector3(front - 0.1, 1.75, door_z), rust], 
		[Vector3(1.0, 0.12, 5.0), Vector3(front - 0.5, 4.1, door_z), trim]]
	for i in 6:
		parts.append([Vector3(0.12, 0.05, 4.0), Vector3(front - 0.16, 0.4 + i * 0.55, door_z), trim])
	for e in parts:
		var mi: = MeshInstance3D.new()
		var b: = BoxMesh.new()
		b.size = e[0]
		mi.mesh = b
		mi.position = e[1]
		mi.material_override = e[2]
		shell.add_child(mi)
	_add_collider(shell)
	var bulb: = OmniLight3D.new()
	bulb.light_color = Color("ffd27a")
	bulb.light_energy = 1.4
	bulb.omni_range = 9.0
	bulb.position = Vector3(front - 1.2, 3.8, door_z)
	shell.add_child(bulb)
	_marker("WarehouseMarker", MapLayout.WAREHOUSE, "warehouse")



func _build_gun_store(c: Vector3) -> void :
	var store: = Node3D.new()
	store.name = "GunStore"
	store.position = c + Vector3(0, 0, 0)
	add_child(store)
	var brick: = StandardMaterial3D.new()
	brick.albedo_color = Color("6a3b2a")
	brick.roughness = 0.95
	var trim: = StandardMaterial3D.new()
	trim.albedo_color = Color("1e1c1a")
	var glow: = StandardMaterial3D.new()
	glow.albedo_color = Color("ffcf8a")
	glow.emission_enabled = true
	glow.emission = Color("ffb35a")
	glow.emission_energy_multiplier = 1.4
	var front: = -5.0
	for e in [
			[Vector3(10, 4.2, 8), Vector3(0, 2.1, 0), brick], 
			[Vector3(10.4, 0.3, 8.4), Vector3(0, 4.35, 0), trim], 
			[Vector3(0.12, 2.4, 1.6), Vector3(front - 0.02, 1.2, 0), trim], 
			[Vector3(0.1, 1.4, 2.2), Vector3(front - 0.02, 1.7, -2.4), glow], 
			[Vector3(0.1, 1.4, 2.2), Vector3(front - 0.02, 1.7, 2.4), glow], 
			[Vector3(1.2, 0.12, 3.0), Vector3(front - 0.6, 2.7, 0), trim]]:
		var mi: = MeshInstance3D.new()
		var b: = BoxMesh.new()
		b.size = e[0]
		mi.mesh = b
		mi.position = e[1]
		mi.material_override = e[2]
		store.add_child(mi)
	_add_collider(store)
	var sign: = Label3D.new()
	sign.text = "Gun store"
	sign.font_size = 160
	sign.pixel_size = 0.006
	sign.modulate = Color("ff4a3a")
	sign.shaded = false
	sign.position = Vector3(front - 0.1, 3.4, 0)
	sign.rotation.y = - PI / 2
	store.add_child(sign)
	var neon: = OmniLight3D.new()
	neon.light_color = Color("ff5a3a")
	neon.light_energy = 2.0
	neon.omni_range = 8.0
	neon.position = Vector3(front - 1.5, 3.0, 0)
	store.add_child(neon)


func _build_woods() -> void :
	var safe: Rect2 = MapLayout.SAFE_RECT
	var t: = safe.position.x
	while t <= safe.end.x:
		await _dead_tree(t + (randf() - 0.5) * 12, safe.position.y - 14 + (randf() - 0.5) * 10)
		await _dead_tree(t + (randf() - 0.5) * 12, safe.end.y + 14 + (randf() - 0.5) * 10)
		t += MapLayout.WOODS_STEP
		await _breathe()
	t = safe.position.y
	while t <= safe.end.y:
		await _dead_tree(safe.position.x - 14 + (randf() - 0.5) * 10, t + (randf() - 0.5) * 12)
		await _dead_tree(safe.end.x + 14 + (randf() - 0.5) * 10, t + (randf() - 0.5) * 12)
		t += MapLayout.WOODS_STEP
		await _breathe()





var gate: RadiationGate


func _build_env_gate() -> void :
	gate = RadiationGate.new()
	gate.name = "RadiationGate"
	add_child(gate)
	gate.setup(self)
	gate.rebuild()
	await _breathe()





var village_homes: Array[Building] = []


func _build_env_homes() -> void :
	for e in _layout():
		if e.zone != "village":
			continue
		var house: = Building.new()
		house.id = e.id
		house.name = house.id.to_pascal_case()
		house.plan = e.plan
		house.transform = e.transform
		house.breathe = _breathe
		await house.build()
		await house.bake_meshes()
		house.breathe = Callable()
		add_child(house)
		village_homes.append(house)
		_add_building_nav(house, true)
		await _breathe()





var map_zones: Node3D = null


func _build_map_zones() -> void :
	var zones_script: GDScript = load("res://scripts/map/zones_v1_node.gd")
	map_zones = zones_script.build(self, preload("res://scripts/map/zones_v1.gd").low_quality())
	add_child(map_zones)

	map_zones.cut_ground_hole(self)
	ScoutDressing.place(self)
	await _breathe()



func _seal_forest(close_south: bool) -> void:
	if get_node_or_null("ForestSeal") != null:
		return
	var root: = Node3D.new()
	root.name = "ForestSeal"
	add_child(root)
	var r: Rect2 = Expansions.REGIONS["forest"]
	_seal_span(root, "West", Vector3(r.position.x, 2.0, r.get_center().y), Vector3(1.2, 4.0, r.size.y + 2.0))
	_seal_span(root, "East", Vector3(r.end.x, 2.0, r.get_center().y), Vector3(1.2, 4.0, r.size.y + 2.0))
	_seal_span(root, "North", Vector3(r.get_center().x, 2.0, r.position.y), Vector3(r.size.x + 2.0, 4.0, 1.2))
	_seal_south(root, r, close_south)


func _seal_south(root: Node3D, r: Rect2, closed: bool) -> void:
	if closed:
		_seal_span(root, "South", Vector3(r.get_center().x, 2.0, r.end.y), Vector3(r.size.x + 2.0, 4.0, 1.2))
		return
	var gap := 16.0
	# Opening lines up with the ruined school so the gate stays reachable once the swamp unlocks.
	var mid_x: float = -322.0
	var left_w := (mid_x - gap * 0.5) - r.position.x
	var right_w := r.end.x - (mid_x + gap * 0.5)
	_seal_span(root, "SouthWest", Vector3(r.position.x + left_w * 0.5, 2.0, r.end.y), Vector3(left_w, 4.0, 1.2))
	_seal_span(root, "SouthEast", Vector3(r.end.x - right_w * 0.5, 2.0, r.end.y), Vector3(right_w, 4.0, 1.2))


func _seal_span(root: Node3D, span_name: String, at: Vector3, size: Vector3) -> void:
	var body: = StaticBody3D.new()
	body.name = span_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)


func open_beyond_forest() -> void:

	# Forest-only: never load the town, village, or swamp from a school gate.
	return
	if get_node_or_null("Swamp") != null and swamp_open:
		var south: = get_node_or_null("ForestSeal/South")
		if south:
			south.queue_free()
		return
	swamp_open = true
	set_meta("forest_only", false)
	if not Expansions.unlocked.has("swamp"):
		Expansions.unlocked.append("swamp")
		Expansions.revision += 1
	var south_wall: = get_node_or_null("ForestSeal/South")
	if south_wall:
		south_wall.queue_free()
		_seal_south(get_node("ForestSeal"), Expansions.REGIONS["forest"], false)
	await get_tree().process_frame
	if get_node_or_null("Swamp") == null:
		await _build_env("swamp")
	ScoutDressing.add_swamp(self)


func _build_env(part: String) -> void :
	var node: Node3D
	match part:
		"forest":
			node = EnvNature.build_forest(self)
		"village":
			node = EnvNature.build_village(self)
		"swamp":
			node = EnvNature.build_swamp(self)
		"landmarks":
			node = EnvLandmarks.build(self)
		"dressing":
			node = EnvDressing.build(self)
		"extras":
			node = EnvExtras.build(self)
	add_child(node)
	await _breathe()



static func in_dead_zone(p: Vector3) -> bool:
	return not Expansions.is_safe(p)


static func in_store_lot(p: Vector3) -> bool:
	var c: Vector3 = MapLayout.ZONES["shop"].center
	return Vector2(p.x - c.x, p.z - c.z).length() <= MapLayout.STORE_LOT_RADIUS


static func on_store_road(p: Vector3) -> bool:
	var q: = Vector2(p.x, p.z)
	return in_dead_zone(p) and (MapLayout.STORE_ROAD.has_point(q) or MapLayout.STORE_JUNCTION.has_point(q))




static func dead_zone_damage(p: Vector3) -> float:
	if not in_dead_zone(p) or in_store_lot(p):
		return 0.0
	if on_store_road(p):
		return STORE_ROAD_DAMAGE
	return float(DEAD_ZONE_DAMAGE)




func dead_zone_depth(p: Vector3) -> float:
	return Expansions.depth(p)


func _build_debris(c: Vector3, n: int) -> void :
	var debris: = ["cars/debris-tire", "cars/debris-door", "cars/debris-bumper", "cars/cone", "cars/box", "urban/detail-bricks-type-a", "urban/planks"]
	for i in n:
		var name: String = debris[i % debris.size()]
		var s: = 1.6 if name.begins_with("cars/") else 3.0
		var x: = c.x + (randf() - 0.5) * 60
		var z: = c.z + (randf() - 0.5) * 60
		if not clear_of_buildings(x, z):
			continue
		var o: Node3D = await place(name, x, z, randf() * TAU, s)
		if name == "cars/cone" and randf() < 0.5:
			o.rotation.z = PI / 2
		await _breathe()
