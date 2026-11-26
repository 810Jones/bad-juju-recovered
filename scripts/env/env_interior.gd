class_name EnvInterior
extends Node3D







const EXIT_RANGE: = 3.0
const CUT_H: = 1.1
const THICK: = 0.3

var site: = ""
var title: = ""
var stage: = Vector3.ZERO
var size: = Vector2(40, 30)
var height: = 5.0
var exit_local: = Vector3.ZERO
var zombie_count: = 12
var nav: NavigationRegion3D
var markers: Array[LootMarker] = []

var rooms: Array[Dictionary] = []
var _zombie_spots: Array[Vector3] = []
var _mats: = {}




const STAGES: = {"hospital": Vector3(3000, 0, 400), "factory": Vector3(3000, 0, -400), 
	"police": Vector3(3000, 0, 1200), "mall": Vector3(3000, 0, -1200), 
	"bowling": Vector3(3800, 0, 400), "aquarium": Vector3(3800, 0, -400)}
const SIZES: = {"hospital": Vector2(64, 44), "factory": Vector2(70, 46), 
	"police": Vector2(48, 34), "mall": Vector2(90, 56), "bowling": Vector2(56, 40), "aquarium": Vector2(70, 48)}






const WINGS: = {
	"hospital": {"depth": 12.0, "rooms": [["records", -22.0, -2.0, -13.0, "records", "desk"], 
		["dispensary", 6.0, 22.0, 11.5, "pharmacy", "cabinet"]]}, 
	"factory": {"depth": 12.0, "rooms": [["power_room", -23.0, -9.0, -13.0, "power", "toolbox"]]}, 
	"police": {"depth": 10.0, "rooms": [["secure_armory", -6.0, 6.0, 0.0, "armory", "gun_locker"]]}, 
	"mall": {"depth": 14.0, "rooms": [["management_office", -8.0, 8.0, 0.0, "office", "desk"]]}, 
	"bowling": {"depth": 12.0, "rooms": [["mechanic_shop", -7.0, 7.0, 0.0, "workshop", "toolbox"]]}, 
	"aquarium": {"depth": 14.0, "rooms": [["quarantine_lab", -8.0, 8.0, 0.0, "lab", "fridge"]]}, 
}

const LOCKABLE: = {"police_armory": ["police", "secure_armory"]}
const WING_DOOR: = 2.0
const DOOR_RANGE: = 2.2


var job_spots: = {}

var locked_doors: Array = []


func build() -> void :
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	nav.position = stage
	var nm: = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.1
	nm.cell_height = 0.25
	nm.agent_radius = 0.4
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.filter_baking_aabb = AABB(Vector3( - size.x / 2, -1.0, - size.y / 2), Vector3(size.x + wing_depth(site), 2.0, size.y))
	nav.navigation_mesh = nm
	add_child(nav)
	_layout()
	_build_wing()
	_exit_sign()
	set_meta("dressing", dressing)



func _layout() -> void :
	pass


func get_exit_point() -> Vector3:
	return stage + exit_local


func near_exit(pos: Vector3) -> bool:
	return pos.distance_to(get_exit_point()) < EXIT_RANGE


func zombie_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in _zombie_spots:
		out.append(stage + p)
	return out


func contains_pos(pos: Vector3) -> bool:
	var local: = pos - stage
	return local.x >= - size.x / 2 - 1.0 and local.x <= size.x / 2 + wing_depth(site) + 1.0 and absf(local.z) <= size.y / 2 + 1.0


func room_at(pos: Vector3) -> String:
	var local: = pos - stage
	for r in rooms:
		if (r.rect as Rect2).has_point(Vector2(local.x, local.z)):
			return r.name
	return ""


func room_names() -> Array:
	return rooms.map( func(r): return r.name)



static func site_at(pos: Vector3) -> String:
	for s in STAGES:
		var local: Vector3 = pos - STAGES[s]
		var b: = bounds(s).grow(1.0)
		if local.x >= b.position.x and local.x <= b.end.x and local.z >= b.position.y and local.z <= b.end.y:
			return s
	return ""




static func wing_depth(s: String) -> float:
	return float(WINGS[s].depth) if WINGS.has(s) else 0.0



static func bounds(s: String) -> Rect2:
	var sz: Vector2 = SIZES[s]
	return Rect2( - sz.x / 2, - sz.y / 2, sz.x + wing_depth(s), sz.y)


static func wing_rooms(s: String) -> Array:
	return (WINGS[s].rooms as Array).map( func(r): return r[0]) if WINGS.has(s) else []



static func job_spot(s: String, room: String) -> Vector3:
	if not WINGS.has(s):
		return Vector3.INF
	for r in WINGS[s].rooms:
		if r[0] == room:
			return STAGES[s] + Vector3(SIZES[s].x / 2 + wing_depth(s) / 2, 0, (float(r[1]) + float(r[2])) / 2)
	return Vector3.INF



func wing_gaps() -> Array:
	var out: = []
	if WINGS.has(site):
		for r in WINGS[site].rooms:
			out.append([float(r[3]), WING_DOOR])
	return out


func door_ids() -> Array:
	return LOCKABLE.keys().filter( func(id): return LOCKABLE[id][0] == site)


func is_door_locked(id: String) -> bool:
	return locked_doors.has(id) and door_ids().has(id)



func door_point(id: String) -> Vector3:
	if not door_ids().has(id):
		return Vector3.INF
	for r in WINGS[site].rooms:
		if r[0] == LOCKABLE[id][1]:
			return stage + Vector3(size.x / 2, 0, float(r[3]))
	return Vector3.INF



func door_near(p: Vector3) -> String:
	for id in door_ids():
		if Vector2(p.x, p.z).distance_to(Vector2(door_point(id).x, door_point(id).z)) < DOOR_RANGE:
			return id
	return ""


func _build_wing() -> void :
	if not WINGS.has(site):
		return
	var d: = wing_depth(site)
	var x0: = size.x / 2
	var floor_m: = _mat("wing_floor", Color("6f716a"), 0.85, 0.0, true)
	var wall_m: = _mat("wing_wall", Color("a8a79c"), 0.9, 0.0, true)
	for r in WINGS[site].rooms:
		var z0: float = r[1]
		var z1: float = r[2]
		var rect: = Rect2(x0, z0, d, z1 - z0)
		_room(r[0], rect, floor_m)
		_solid(Vector3(d + THICK, 0.2, z1 - z0 + THICK * 2), Vector3(x0 + (d + THICK) / 2, -0.1, (z0 + z1) / 2), floor_m)
		_wall(Vector2(x0, z0), Vector2(x0 + d, z0), wall_m)
		_wall(Vector2(x0, z1), Vector2(x0 + d, z1), wall_m)
		_wall(Vector2(x0 + d, z0), Vector2(x0 + d, z1), wall_m)
		var c: = rect.get_center()
		job_spots[r[0]] = Vector3(c.x, 0, c.y)
		_lamp(Vector3(c.x, height - 0.4, c.y), 1.1, maxf(d, z1 - z0) * 0.8)
		_container(r[5], Vector3(x0 + d - 0.9, 0, z0 + 1.4), - PI / 2)
		_wing_props(str(r[4]), rect)
		_sign(str(r[0]).replace("_", " ").to_upper(), Vector3(x0 - 0.25, 2.4, float(r[3])), - PI / 2, 32)
		var mk: = Marker3D.new()
		mk.name = "JobSpot_" + str(r[0])
		mk.position = stage + job_spots[r[0]]
		mk.add_to_group("env_job_spot")
		mk.set_meta("site", site)
		mk.set_meta("room", r[0])
		add_child(mk)
	for id in door_ids():
		_door_slot(id)



func _door_slot(id: String) -> void :
	var p: = door_point(id) - stage
	if not is_door_locked(id):
		return
	var steel: = _mat("door_steel", Color("4a4f55"), 0.4, 0.6)
	_solid(Vector3(THICK + 0.1, height, WING_DOOR), Vector3(p.x, height / 2, p.z), steel, 2.3)
	_box(Vector3(0.05, 0.3, 0.5), Vector3(p.x - 0.2, 1.3, p.z + 0.5), _glow("door_lock", Color("ff4a3a"), 1.5))



func _wing_props(kind: String, r: Rect2) -> void :
	var n: = Vector3(0, 0, r.position.y + 0.6)
	var s: = Vector3(0, 0, r.end.y - 0.6)
	var x: = r.position.x
	var dark: = Color("3a3a36")
	match kind:
		"records":
			for k in 4:
				_model("furniture/bookcaseClosedWide", Vector3(x + 2.0 + k * 2.2, 0, n.z), 0.0, 2.0, Vector3(2.0, 2.0, 0.5), Color("5a4a36"), false, Color(0.7, 0.65, 0.6))
			_model("furniture/desk", Vector3(x + 3.0, 0, s.z - 1.0), PI, 0.8, Vector3(1.6, 0.8, 0.8), Color("6a4a30"))
			for k in 3:
				_model("furniture/cardboardBoxClosed", Vector3(x + 7.0 + k * 0.8, 0, s.z - 0.4), 0.3 * k, 0.5, Vector3(0.6, 0.5, 0.6), Color("8a6a46"))
		"pharmacy":
			for k in 4:
				_model("furniture/kitchenCabinet", Vector3(x + 2.0 + k * 1.2, 0, n.z), 0.0, 0.95, Vector3(1.0, 0.95, 0.6), Color("d8d8d0"), false, Color(0.85, 0.85, 0.8))
			for k in 4:
				_model("furniture/cardboardBoxClosed", Vector3(x + 1.6 + k * 0.9, 0, s.z - 0.5), 0.4 * k, 0.5, Vector3(0.6, 0.5, 0.6), Color("8a6a46"))
		"power":
			_model("factory/machine", Vector3(x + r.size.x - 2.5, 0, n.z + 1.6), PI, 2.2, Vector3(2.4, 2.2, 2.0), dark)
			_model("factory/screen-panel-wide", Vector3(x + 2.5, 0, n.z + 0.2), 0.0, 1.8, Vector3(2.0, 1.8, 0.4), dark)
			_model("factory/lever-double", Vector3(x + 5.0, 0, n.z + 0.2), 0.0, 1.2, Vector3(0.6, 1.2, 0.4), dark)
			for k in 3:
				_model("survival/barrel", Vector3(x + 1.2 + k * 1.0, 0, s.z - 0.6), 0.5 * k, 1.0, Vector3(0.6, 1.0, 0.6), Color("5a4a3a"), false, Color(0.6, 0.5, 0.42))
		"armory":
			for k in 3:
				_model("survival/fence-fortified", Vector3(x + 2.0 + k * 2.6, 0, n.z + 0.4), 0.0, 2.2, Vector3(2.4, 2.2, 0.3), dark, false, Color(0.6, 0.6, 0.62))
			for k in 3:
				_model("furniture/cardboardBoxClosed", Vector3(x + 1.5 + k * 0.9, 0, s.z - 0.5), 0.2 * k, 0.5, Vector3(0.6, 0.5, 0.6), Color("4a5a3a"), false, Color(0.55, 0.65, 0.45))
		"office":
			_model("furniture/desk", Vector3(x + 3.5, 0, n.z + 1.2), 0.0, 0.8, Vector3(1.6, 0.8, 0.8), Color("6a4a30"))
			_model("furniture/chairDesk", Vector3(x + 3.5, 0, n.z + 2.2), PI, 1.0, Vector3(0.6, 1.0, 0.6), dark)
			_model("furniture/radio", Vector3(x + 2.8, 0.8, n.z + 1.2), 0.0, 0.3, Vector3(0.4, 0.3, 0.2), dark)
			for k in 2:
				_model("furniture/bookcaseClosedWide", Vector3(x + 8.0 + k * 2.2, 0, n.z), 0.0, 2.0, Vector3(2.0, 2.0, 0.5), Color("5a4a36"), false, Color(0.7, 0.65, 0.6))
		"workshop":
			_model("factory/box-large", Vector3(x + 2.0, 0, n.z + 0.8), 0.0, 1.2, Vector3(1.2, 1.2, 1.2), Color("6a5236"))
			_model("factory/lever-double", Vector3(x + 4.5, 0, n.z + 0.2), 0.0, 1.2, Vector3(0.6, 1.2, 0.4), dark)
			_model("furniture/desk", Vector3(x + 7.5, 0, s.z - 0.8), PI, 0.8, Vector3(1.6, 0.8, 0.8), Color("6a4a30"), false, Color(0.6, 0.6, 0.6))
			for k in 2:
				_model("survival/barrel", Vector3(x + 1.2 + k * 1.0, 0, s.z - 0.6), 0.5 * k, 1.0, Vector3(0.6, 1.0, 0.6), Color("5a4a3a"), false, Color(0.6, 0.5, 0.42))
		"lab":
			for k in 2:
				_model("furniture/bedSingle", Vector3(x + 2.5 + k * 3.0, 0, n.z + 1.1), 0.0, 0.6, Vector3(1.0, 0.6, 2.0), Color("d8d8d0"), false, Color(0.8, 0.85, 0.8))
			for k in 3:
				_model("furniture/kitchenCabinet", Vector3(x + 2.0 + k * 1.2, 0, s.z - 0.3), PI, 0.95, Vector3(1.0, 0.95, 0.6), Color("d8d8d0"))
			_model("station/computer-screen", Vector3(x + 9.0, 0, s.z - 0.5), PI, 1.2, Vector3(0.8, 1.2, 0.3), dark)




func _mat(key: String, c: Color, rough: = 0.85, metal: = 0.0, grime: = false) -> Material:
	if not _mats.has(key):
		_mats[key] = ShopInterior._grimy(c, rough, 2.0, hash(key) % 97) if grime else ShopInterior._mat(c, rough, metal)
	return _mats[key]


func _glow(key: String, c: Color, energy: = 2.0) -> Material:
	if not _mats.has(key):
		var m: = StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
		_mats[key] = m
	return _mats[key]


func _room(n: String, rect: Rect2, floor_mat: Material) -> void :
	rooms.append({"name": n, "rect": rect})
	_box(Vector3(rect.size.x, 0.04, rect.size.y), Vector3(rect.get_center().x, 0.02, rect.get_center().y), floor_mat)


func _box(s: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi: = ShopInterior._mesh_box(s, pos, m)
	nav.add_child(mi)
	return mi


func _cyl(r: float, h: float, pos: Vector3, m: Material, rot: = Vector3.ZERO, seg: = 12) -> MeshInstance3D:
	var cm: = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	var mi: = MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	nav.add_child(mi)
	return mi


func _collider(s: Vector3, pos: Vector3) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = s
	shape.shape = box
	body.add_child(shape)
	nav.add_child(body)



func _solid(s: Vector3, pos: Vector3, m: Material, visual_h: = -1.0) -> void :
	if visual_h > 0 and visual_h < s.y:
		_box(Vector3(s.x, visual_h, s.z), Vector3(pos.x, visual_h / 2, pos.z), m)
	else:
		_box(s, pos, m)
	_collider(s, pos)




func _wall(a: Vector2, b: Vector2, m: Material, gaps: Array = [], full: = false) -> void :
	var along_x: = absf(a.y - b.y) < 0.01
	var s0: = minf(a.x, b.x) if along_x else minf(a.y, b.y)
	var s1: = maxf(a.x, b.x) if along_x else maxf(a.y, b.y)
	var line: = a.y if along_x else a.x
	var cuts: = [s0]
	var sorted: = gaps.duplicate()
	sorted.sort_custom( func(p, q): return p[0] < q[0])
	for g in sorted:
		cuts.append(g[0] - g[1] / 2.0)
		cuts.append(g[0] + g[1] / 2.0)
	cuts.append(s1)
	var vis: = height if full else CUT_H
	for i in range(0, cuts.size(), 2):
		var c0: float = cuts[i]
		var c1: float = cuts[i + 1]
		if c1 - c0 < 0.05:
			continue
		var mid: = (c0 + c1) / 2.0
		var span: = c1 - c0
		var sz: = Vector3(span, height, THICK) if along_x else Vector3(THICK, height, span)
		var pos: = Vector3(mid, height / 2, line) if along_x else Vector3(line, height / 2, mid)
		_solid(sz, pos, m, vis)

	for g in sorted:
		for side in [-1, 1]:
			var at: float = g[0] + side * g[1] / 2.0
			var p: = Vector3(at, minf(vis, 2.2) / 2, line) if along_x else Vector3(line, minf(vis, 2.2) / 2, at)
			_box(Vector3(0.12, minf(vis, 2.2), THICK + 0.06), p, _mat("frame", Color("2a2622")))


func _container(theme: String, local: Vector3, rot: = 0.0) -> void :
	var at: Vector3 = stage + local
	var m: = EnvLootMarker.new()
	m.tier = "rare"
	m.theme = theme
	m.position = at
	add_child(m)
	m.set_theme(theme)
	var prop: = ContainerProps.build(theme)
	prop.position = at
	prop.rotation.y = rot
	prop.set_meta("full_scale", 1.0)
	add_child(prop)
	m.prop = prop
	markers.append(m)


func _lamp(local: Vector3, energy: = 1.2, reach: = 10.0, c: = Color("e8f0ff")) -> void :
	_box(Vector3(1.2, 0.08, 0.3), local, _glow("lamp_" + c.to_html(), c, 1.5))
	var light: = OmniLight3D.new()
	light.light_color = c
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	light.position = local + Vector3(0, -0.3, 0)
	nav.add_child(light)

	_lamps_made += 1
	if _lamps_made % 5 == 3:
		light.add_to_group("env_flicker")
		light.set_meta("energy", energy)


var _lamps_made: = 0

var dressing: = 0




func _model(key: String, local: Vector3, rot: float, size: float, fallback: Vector3, c: Color, by_len: = false, tint: = Color.WHITE) -> MeshInstance3D:
	var m: Mesh = EnvAssets.tinted(key, tint) if tint != Color.WHITE else EnvAssets.mesh(key)
	if m == null:
		m = EnvAssets.box(fallback, c)
	var a: = m.get_aabb()
	var s: = size / maxf(maxf(a.size.x, a.size.z) if by_len else a.size.y, 0.01)
	var mi: = MeshInstance3D.new()
	mi.mesh = m
	mi.transform = EnvDressing.stand(m, local, rot, s)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav.add_child(mi)
	dressing += 1
	return mi



func _exit_sign() -> void :
	var at: = exit_local + Vector3(0, minf(height - 0.6, 2.5), 1.2)
	_box(Vector3(0.9, 0.32, 0.08), at, _glow("exit", Color("39ff7a"), 2.2))
	_sign("EXIT", at + Vector3(0, 0, -0.06), PI, 40, Color("0d2a14"))
	var light: = OmniLight3D.new()
	light.light_color = Color("39ff7a")
	light.light_energy = 0.6
	light.omni_range = 4.0
	light.shadow_enabled = false
	light.position = at + Vector3(0, -0.3, -0.4)
	nav.add_child(light)
	dressing += 1


func _sign(text: String, local: Vector3, rot_y: = 0.0, px: = 64, c: = Color("d8cfb8")) -> void :
	var l: = Label3D.new()
	l.text = text
	l.pixel_size = 0.01
	l.font_size = px
	l.modulate = c
	l.outline_size = 8
	l.position = local
	l.rotation.y = rot_y
	nav.add_child(l)


func _spot(local: Vector3) -> void :
	_zombie_spots.append(local)







func _hall_plan(hall: String, c: float, north: Array, south: Array, entry: String, hall_floor: Material, 
		room_floor: Material, outer: Material, inner: Material) -> Dictionary:
	var hw: = size.x / 2
	var hd: = size.y / 2
	var out: = {}
	_room(hall, Rect2( - hw, - c, size.x, c * 2), hall_floor)
	out[hall] = Rect2( - hw, - c, size.x, c * 2)
	var north_gaps: = []
	var south_gaps: = []
	for si in 2:
		var is_north: = si == 0
		var x: = - hw
		for r in (north if is_north else south):
			var w: float = r[1]
			var rect: = Rect2(x, - hd, w, hd - c) if is_north else Rect2(x, c, w, hd - c)
			_room(r[0], rect, room_floor)
			out[r[0]] = rect
			(north_gaps if is_north else south_gaps).append([rect.get_center().x, 2.4])
			x += w
			if x < hw - 0.5:
				if is_north:
					_wall(Vector2(x, - hd), Vector2(x, - c), inner)
				else:
					_wall(Vector2(x, c), Vector2(x, hd), inner)
	_solid(Vector3(size.x + THICK * 2, 0.2, size.y + THICK * 2), Vector3(0, -0.1, 0), room_floor)
	var door_x: float = (out[entry] as Rect2).get_center().x
	_wall(Vector2( - hw, - hd), Vector2(hw, - hd), outer, [], true)
	_wall(Vector2( - hw, hd), Vector2(hw, hd), outer, [[door_x, 3.5]])
	_wall(Vector2( - hw, - hd), Vector2( - hw, hd), outer)
	_wall(Vector2(hw, - hd), Vector2(hw, hd), outer, wing_gaps())
	_wall(Vector2( - hw, - c), Vector2(hw, - c), inner, north_gaps)
	_wall(Vector2( - hw, c), Vector2(hw, c), inner, south_gaps)
	exit_local = Vector3(door_x, 0, hd - 1.5)

	_box(Vector3(3.5, 0.06, 0.08), Vector3(door_x, 2.6, hd), _mat("frame", Color("2a2622")))
	return out




func _back(r: Rect2, north: bool, t: float, inset: = 0.8) -> Vector3:
	var x: = lerpf(r.position.x + 1.2, r.end.x - 1.2, t)
	return Vector3(x, 0, r.position.y + inset if north else r.end.y - inset)


func _back_rot(north: bool) -> float:
	return 0.0 if north else PI




func _side(r: Rect2, north: bool, west: bool, t: float, inset: = 0.8) -> Vector3:
	var z: = lerpf(r.position.y + 1.2, r.end.y - 3.0, t) if north else lerpf(r.end.y - 1.2, r.position.y + 3.0, t)
	return Vector3(r.position.x + inset if west else r.end.x - inset, 0, z)


func _side_rot(west: bool) -> float:
	return PI / 2 if west else - PI / 2



func _plan_lamps(plan: Dictionary, hall: String, energy: = 1.2, c: = Color("e8f0ff")) -> void :
	for n in plan:
		var r: Rect2 = plan[n]
		if n == hall:
			var k: = int(r.size.x / 14.0)
			for i in k:
				_lamp(Vector3(r.position.x + (i + 0.5) * r.size.x / k, height - 0.4, r.get_center().y), energy, 12.0, c)
		else:
			_lamp(Vector3(r.get_center().x, height - 0.4, r.get_center().y), energy, maxf(r.size.x, r.size.y) * 0.8, c)



func _plan_spots(plan: Dictionary, hall: String, along_hall: int) -> void :
	var h: Rect2 = plan[hall]
	for n in plan:
		if n == hall:
			continue
		var r: Rect2 = plan[n]
		var north: = r.get_center().y < 0
		_spot(Vector3(r.get_center().x, 0, r.end.y - 2.0 if north else r.position.y + 2.0))
	for i in along_hall:
		var x: = h.position.x + (i + 0.5) * h.size.x / along_hall
		_spot(Vector3(x, 0, h.size.y * (0.25 if i % 2 == 0 else -0.25)))
