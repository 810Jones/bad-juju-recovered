class_name RadMachine
extends Node3D






const BRANCHES: = ["radius", "health", "defense", "fuel"]
const BRANCH_NAMES: = {"radius": "Radius", "health": "Armor", "defense": "Defense", "fuel": "Fuel tank"}
const MAX_LEVEL: = 6



const COSTS: = [
	{}, 
	{"coins": 150}, 
	{"coins": 600}, 
	{"coins": 1500, "items": {"scrap": 6}}, 
	{"coins": 3500, "items": {"scrap": 8, "circuit_board": 2}}, 
	{"coins": 8000, "items": {"circuit_board": 3, "coil": 1}}, 
	{"locked": "Premium"}, 
]
const BASE_RADIUS: = 11.0
const RADIUS_STEP: = 3.5
const BASE_HP: = 300.0
const HP_STEP: = 150.0
const BASE_TANK: = 100.0
const TANK_STEP: = 50.0

const BURN_PER_SEC: = 0.8
const BURN_CUT_PER_LEVEL: = 0.12

const LEAK_PER_DMG: = 0.12
const CAN_FUEL: = 45.0
const REPAIR_HP: = 90.0
const USE_RANGE: = 3.4


const SMOKE_HP_PER_SEC: = 1.2
const SMOKE_FIRST_NIGHT: = 0.6

const SMOKE_START: = 230.0
const SMOKE_ARRIVE: = 45.0
const SMOKE_CLEAR: = 35.0

const SWARM_FROM_DAY: = 5
const HUNTER_SHARE: = 0.55

var game: Node
var core_mat: StandardMaterial3D
var bubble: MeshInstance3D
var bubble_mat: ShaderMaterial
var ring: MeshInstance3D
var smoke: MeshInstance3D
var smoke_mat: ShaderMaterial

const SMOKE_ALPHA: = 0.85
var bolt_ons: Node3D
var hud: Label
var panel: PanelContainer
var rows: = {}
var in_smoke: = false
var smoke_r: = SMOKE_START
var _owed: = 0.0
var _zap_cd: = 0.0
var _low_warned: = false
var _dusk_warned: = false
var _down_warned: = false


static func ensure(run: Dictionary) -> void :
	if run.has("machine"):
		var lv: Dictionary = run.machine.get("lv", {})
		for b in BRANCHES:
			lv[b] = int(lv.get(b, 0))
		run.machine.lv = lv
		return


	run.machine = {"hp": BASE_HP, "fuel": BASE_TANK, "built": false, "lv": {"radius": 0, "health": 0, "defense": 0, "fuel": 0}}


static func is_built(run: Dictionary) -> bool:
	var m: Variant = run.get("machine", {})
	return typeof(m) != TYPE_DICTIONARY or bool(m.get("built", true))


func built() -> bool:
	return game != null and not game.run.is_empty() and is_built(game.run)



func _offer_build() -> bool:
	return not built() and StoryState.step(game.run) == "build_generator"


func setup(g: Node) -> void :
	game = g
	_build_body()
	_build_bubble()
	_build_smoke()
	_build_hud()
	_build_panel()




func lv(branch: String) -> int:
	return int(game.run.machine.lv.get(branch, 0))


func radius() -> float:
	return BASE_RADIUS + RADIUS_STEP * lv("radius")


func max_hp() -> float:
	return BASE_HP + HP_STEP * lv("health")


func tank() -> float:
	return BASE_TANK + TANK_STEP * lv("fuel")


func burn() -> float:
	return BURN_PER_SEC * (1.0 - BURN_CUT_PER_LEVEL * lv("fuel"))



static func fuel_left(run: Dictionary) -> float:
	return float(run.get("machine", {}).get("fuel", 0.0)) if typeof(run.get("machine", null)) == TYPE_DICTIONARY else 0.0


static func burn_per_sec(run: Dictionary) -> float:
	var lv: = 0
	if typeof(run.get("machine", null)) == TYPE_DICTIONARY:
		lv = int(run.machine.get("lv", {}).get("fuel", 0)) if typeof(run.machine.get("lv", null)) == TYPE_DICTIONARY else 0
	return BURN_PER_SEC * (1.0 - BURN_CUT_PER_LEVEL * lv)


static func fuel_seconds(run: Dictionary) -> float:
	var rate: = burn_per_sec(run)
	if rate <= 0.0:
		return 99999.0
	return fuel_left(run) / rate


static func tank_lasts_night(run: Dictionary) -> bool:
	return fuel_seconds(run) + 0.001 >= DayNightCycle.NIGHT_SECONDS


func running() -> bool:
	if not built():
		return false
	return float(game.run.machine.hp) > 0.0 and float(game.run.machine.fuel) > 0.0



func safe_radius() -> float:
	return radius() if running() else 0.0




func step(delta: float) -> void :
	var m: Dictionary = game.run.machine
	visible = built()
	if not visible:

		smoke.visible = false
		in_smoke = false
		_owed = 0.0
		hud.visible = false
		return
	var night: bool = game.cycle.phase == "night"
	var frac: float = game.cycle.frac()
	_update_smoke(night, delta)
	if night:
		m.fuel = maxf(0.0, float(m.fuel) - burn() * delta)
		if float(m.fuel) <= 0.0 and not _down_warned:
			_down_warned = true
			game.ui.flash_banner("Machine out of fuel")
			game.audio.play("siren", position, -2, 0.0)
		elif float(m.fuel) > 0.0 and float(m.fuel) < tank() * 0.25 and not _low_warned:
			_low_warned = true
			game.ui.toast("Machine fuel low. Refuel it with a fuel can.", Color("ffb347"))
		if lv("defense") > 0 and running():
			_zap(delta)
	else:
		_low_warned = false
		_down_warned = false
		if frac > 0.85 and not _dusk_warned:
			_dusk_warned = true
			game.ui.flash_banner("Radiation at nightfall")
			game.ui.toast("Smoke rolls in after dark. Get back inside the machine's bubble.", Color("9be86b"))
		elif frac < 0.5:
			_dusk_warned = false
	_hurt_player(night, delta)
	_update_look(delta)
	_update_hud(night)


func _update_smoke(night: bool, delta: float) -> void :
	var t: float = game.cycle.t
	var inner: = maxf(safe_radius(), 0.5)
	if night:
		var k: = clampf(t / SMOKE_ARRIVE, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 2.0)
		smoke_r = lerpf(SMOKE_START, inner, k)

		if k >= 1.0:
			smoke_r = move_toward(smoke_r, inner, 30.0 * delta)
		smoke.visible = true
		smoke_mat.set_shader_parameter("strength", SMOKE_ALPHA)
	elif t < SMOKE_CLEAR:

		var k: = clampf(t / SMOKE_CLEAR, 0.0, 1.0)
		smoke_r = lerpf(radius(), SMOKE_START, k * k)
		smoke.visible = true
		smoke_mat.set_shader_parameter("strength", SMOKE_ALPHA * (1.0 - k))
	else:
		smoke_r = SMOKE_START
		smoke.visible = false
	smoke.scale = Vector3(smoke_r, 1.0, smoke_r)


func _hurt_player(night: bool, delta: float) -> void :
	var at: Vector3 = game._outside_pos()
	var d: = Vector2(at.x - position.x, at.z - position.z).length()
	in_smoke = night and d > smoke_r - 0.3
	if not in_smoke or game.debug_god:
		_owed = 0.0
		return
	var rate: = SMOKE_FIRST_NIGHT if int(game.run.day) <= 1 else SMOKE_HP_PER_SEC
	_owed += rate * Difficulty.hazard_mult(game.run) * delta
	if _owed >= 1.0:
		var whole: = floorf(_owed)
		_owed -= whole
		game.run.hp -= whole
		game.ui.hurt_flash()
		if game.run.hp <= 0:
			game._die("radiation")



func _zap(delta: float) -> void :
	_zap_cd -= delta
	if _zap_cd > 0:
		return
	var best: Zombie = null
	var best_d: = radius() + 2.0
	for z in game.zombies:
		if z.dead or z.has_meta("warehouse"):
			continue
		var d: float = z.position.distance_to(position)
		if d < best_d:
			best = z
			best_d = d
	if best == null:
		_zap_cd = 0.3
		return
	_zap_cd = maxf(0.6, 2.6 - 0.35 * lv("defense"))
	var top: = position + Vector3(0, 2.3, 0)
	game._spawn_tracer(top, best.impact_point())
	game._damage_zombie(best, 3 + 3 * lv("defense"), best.impact_point())
	game.audio.play("barricade_hit", position, -8, 0.2)



func damage(amount: float) -> void :
	var m: Dictionary = game.run.machine
	if float(m.hp) <= 0.0:
		return
	m.hp = maxf(0.0, float(m.hp) - amount)
	m.fuel = maxf(0.0, float(m.fuel) - amount * LEAK_PER_DMG)
	game.audio.play("barricade_hit", position + Vector3.UP, -2, 0.1)
	if float(m.hp) <= 0.0:
		game.ui.flash_banner("Machine wrecked")
		game.ui.toast("Repair it with scrap before the smoke takes you.", Color("ff6b5a"))
		game.audio.play("barricade_break", position, 0)



func assign(z: Zombie) -> void :
	if randf() < HUNTER_SHARE:
		z.set_meta("hunt_machine", true)


func hunting(z: Zombie) -> bool:
	if not built():
		return false
	return z.has_meta("hunt_machine") and float(game.run.machine.hp) > 0.0




func spawn_point(nav_map: RID) -> Vector3:
	var a: float
	if int(game.run.day) < SWARM_FROM_DAY:
		a = (0.0 if randf() < 0.6 else - PI * 0.5) + randf_range(-0.25, 0.25)
	else:
		a = randf() * TAU
	var d: = radius() + 22.0 + randf() * 12.0
	var p: = position + Vector3(cos(a) * d, 0, sin(a) * d)
	p = NavigationServer3D.map_get_closest_point(nav_map, p)
	p.y = 0
	return p




func near(p: Vector3) -> bool:
	if not built() and not _offer_build():
		return false
	return Vector2(p.x - position.x, p.z - position.z).length() < USE_RANGE


func interact_text() -> String:
	var m: Dictionary = game.run.machine
	if not built():
		return "Build the generator" if _offer_build() else ""
	if float(m.hp) < max_hp() and Carry.count(game.run, "scrap") > 0 and (game.cycle.phase == "night" or float(m.hp) <= 0.0):
		return "Repair machine (1 scrap)"
	if float(m.fuel) < tank() - 1.0 and Carry.count(game.run, "fuel") > 0:
		return "Refuel machine (1 can)"
	return "Machine upgrades"


func interact() -> void :
	var m: Dictionary = game.run.machine
	match interact_text():
		"Build the generator":
			m.built = true
			m.hp = max_hp()
			m.fuel = tank()
			visible = true
			game.audio.play("rummage", position, -2)
			game.ui.flash_banner("Generator running")
			StoryState.complete_step(game.run, "build_generator")
		"":
			return
		"Repair machine (1 scrap)":
			_take("scrap", 1)
			m.hp = minf(max_hp(), float(m.hp) + REPAIR_HP)
			game.audio.play("rummage", position, -2)
			game.ui.toast("Machine %d%%" % roundi(100.0 * float(m.hp) / max_hp()))
		"Refuel machine (1 can)":
			_take("fuel", 1)
			m.fuel = minf(tank(), float(m.fuel) + CAN_FUEL)
			_down_warned = false
			_low_warned = false
			game.audio.play("rummage", position, -2)
			game.ui.toast("Fuel %d%%" % roundi(100.0 * float(m.fuel) / tank()))
		_:
			open_panel()
	game._save_run()


func _take(id: String, n: int) -> void :
	game.run.items[id] = int(game.run.items.get(id, 0)) - n
	if game.run.items[id] <= 0:
		game.run.items.erase(id)





func blocker(branch: String) -> String:
	var next: = lv(branch) + 1
	if next > MAX_LEVEL:
		return "Maxed"

	for b in BRANCHES:
		if b != branch and lv(b) < next - 2:
			return "Needs %s level %d" % [BRANCH_NAMES[b], next - 2]
	var cost: Dictionary = COSTS[next]
	if cost.has("locked"):
		return cost.locked
	if game.profile.coins < int(cost.get("coins", 0)):
		return "Need $%d" % int(cost.coins)
	var items: Dictionary = cost.get("items", {})
	for id in items:
		if Carry.count(game.run, id) < int(items[id]):
			return "Need %d %s" % [int(items[id]), LootTable.ITEMS[id].name.to_lower()]
	return ""


func cost_text(branch: String) -> String:
	var next: = lv(branch) + 1
	if next > MAX_LEVEL:
		return "Maxed"
	var cost: Dictionary = COSTS[next]
	if cost.has("locked"):
		return cost.locked
	var s: = "$%d" % int(cost.coins)
	var items: Dictionary = cost.get("items", {})
	for id in items:
		s += " + %d %s" % [int(items[id]), LootTable.ITEMS[id].name.to_lower()]
	return s


func effect_text(branch: String) -> String:
	match branch:
		"radius":
			return "Safe bubble %d m" % roundi(radius())
		"health":
			return "Machine health %d" % roundi(max_hp())
		"defense":
			return "No zaps yet" if lv("defense") == 0 else "Zaps for %d every %.1f s" % [3 + 3 * lv("defense"), maxf(0.6, 2.6 - 0.35 * lv("defense"))]
		"fuel":
			return "Tank %d, burns %.2f/s" % [roundi(tank()), burn()]
	return ""


func buy(branch: String) -> void :
	if blocker(branch) != "":
		return
	var cost: Dictionary = COSTS[lv(branch) + 1]
	game.profile.coins -= int(cost.get("coins", 0))
	var items: Dictionary = cost.get("items", {})
	for id in items:
		_take(id, int(items[id]))
	var m: Dictionary = game.run.machine
	var was_hp: = max_hp()
	var was_tank: = tank()
	m.lv[branch] = lv(branch) + 1

	m.hp = float(m.hp) + (max_hp() - was_hp)
	m.fuel = float(m.fuel) + (tank() - was_tank)
	game.audio.play("cash", null, -4, 0.02)
	game.ui.flash_banner("%s level %d" % [BRANCH_NAMES[branch], lv(branch)])
	game.profile.save()
	game._save_run()
	_rebuild_bolt_ons()
	_refresh_panel()


func open_panel() -> void :
	_refresh_panel()
	panel.visible = true


func close_panel() -> void :
	panel.visible = false


func panel_open() -> bool:
	return panel != null and panel.visible




func _mat(c: Color, rough: = 0.9, metal: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot: = Vector3.ZERO) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b: = BoxMesh.new()
	b.size = size
	return b


func _cyl(r: float, h: float, sides: = 12) -> CylinderMesh:
	var c: = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	return c




func _build_body() -> void :
	var rust: = _mat(Color("6b4a32"), 0.95, 0.2)
	var steel: = _mat(Color("7d827a"), 0.7, 0.5)
	var dark: = _mat(Color("2b2a27"), 0.9, 0.3)
	var wood: = _mat(Color("7a6040"), 1.0)
	var paint: = _mat(Color("b8862f"), 0.8, 0.2)
	_part(self, _box(Vector3(2.6, 0.18, 1.8)), wood, Vector3(0, 0.09, 0))
	_part(self, _box(Vector3(2.2, 1.1, 1.3)), rust, Vector3(0, 0.75, 0))
	_part(self, _box(Vector3(2.24, 0.08, 1.34)), paint, Vector3(0, 1.0, 0))
	for x in [-0.75, 0.75]:
		_part(self, _cyl(0.32, 1.25), steel, Vector3(x, 0.8, -0.95))
	_part(self, _box(Vector3(0.9, 0.7, 0.06)), dark, Vector3(0.55, 0.8, 0.68))
	for i in 5:
		_part(self, _box(Vector3(0.8, 0.04, 0.03)), steel, Vector3(0.55, 0.55 + i * 0.12, 0.72))
	_part(self, _cyl(0.09, 1.4), dark, Vector3(-0.85, 1.9, 0.35))
	_part(self, _cyl(0.06, 1.6), steel, Vector3(-0.2, 1.35, -0.55), Vector3(0, 0, PI / 2))
	core_mat = _glow(Color("6dff8a"), 2.2)

	var cage: = _mat(Color("3a3d38"), 0.6, 0.6)
	for i in 4:
		var a: = TAU * i / 4.0 + PI / 4.0
		_part(self, _cyl(0.035, 0.95, 6), cage, Vector3(cos(a) * 0.42, 1.72, sin(a) * 0.42))
	for y in [1.27, 2.17]:
		var hoop: = TorusMesh.new()
		hoop.inner_radius = 0.38
		hoop.outer_radius = 0.46
		_part(self, hoop, cage, Vector3(0, y, 0))
	var core: = SphereMesh.new()
	core.radius = 0.33
	core.height = 0.66
	_part(self, core, core_mat, Vector3(0, 1.72, 0))
	var light: = OmniLight3D.new()
	light.light_color = Color("7dff9a")
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.position = Vector3(0, 2.0, 0)
	add_child(light)
	bolt_ons = Node3D.new()
	add_child(bolt_ons)
	_rebuild_bolt_ons()




func _rebuild_bolt_ons() -> void :
	if bolt_ons == null or game == null or game.run.is_empty():
		return
	for c in bolt_ons.get_children():
		c.queue_free()
	var plate: = _mat(Color("5d6158"), 0.6, 0.6)
	for i in lv("health"):
		_part(bolt_ons, _box(Vector3(0.7, 0.5, 0.05)), plate, Vector3(-0.7 + (i % 3) * 0.7, 0.55 + (i / 3) * 0.5, -0.7))
	var mast: = _mat(Color("9a9e95"), 0.5, 0.7)
	for i in lv("radius"):
		_part(bolt_ons, _cyl(0.025, 1.0 + 0.3 * i, 6), mast, Vector3(0.9 - i * 0.12, 1.6 + 0.15 * i, -0.4))
	var drum: = _mat(Color("a33a2a"), 0.8, 0.3)
	for i in lv("fuel"):
		_part(bolt_ons, _cyl(0.28, 0.85), drum, Vector3(1.55, 0.43, -0.6 + i * 0.6))
	var prong: = _glow(Color("8ae0ff"), 1.5)
	for i in lv("defense"):
		var a: = TAU * i / maxf(1, lv("defense"))
		_part(bolt_ons, _cyl(0.03, 0.6, 6), prong, Vector3(cos(a) * 0.45, 2.35, sin(a) * 0.45))


func _build_bubble() -> void :

	bubble_mat = ShaderMaterial.new()
	bubble_mat.shader = load("res://assets/weather/rad_bubble.gdshader")
	var dome: = SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	dome.is_hemisphere = true
	dome.radial_segments = 40
	dome.rings = 12
	bubble = _part(self, dome, bubble_mat, Vector3.ZERO)
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: = TorusMesh.new()
	torus.inner_radius = 0.985
	torus.outer_radius = 1.0
	torus.rings = 64
	ring = _part(self, torus, _glow(Color("4f9a5a"), 0.25), Vector3(0, 0.05, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF




func _build_smoke() -> void :

	smoke_mat = ShaderMaterial.new()
	smoke_mat.shader = load("res://assets/weather/rad_smoke.gdshader")
	var noise: = NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.generate_mipmaps = true
	var fn: = FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	noise.noise = fn
	smoke_mat.set_shader_parameter("noise_tex", noise)
	var wall: = CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 9.0
	wall.radial_segments = 96
	wall.cap_top = false
	wall.cap_bottom = false
	smoke = MeshInstance3D.new()
	smoke.mesh = wall
	smoke.material_override = smoke_mat
	smoke.position = Vector3(0, 4.5, 0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visible = false
	add_child(smoke)


func _update_look(delta: float) -> void :
	var r: = safe_radius()
	var night: bool = game.cycle.phase == "night"
	var target: = r if r > 0.0 else 0.01
	var cur: = bubble.scale.x
	var s: = lerpf(cur, target, minf(1.0, delta * 3.0))
	bubble.scale = Vector3(s, s, s)
	ring.scale = Vector3(s, 1.0, s)
	bubble.visible = s > 0.3
	ring.visible = s > 0.3
	bubble_mat.set_shader_parameter("strength", 0.35 if night else 0.18)
	smoke_mat.set_shader_parameter("night", 1.0 if night else 0.4)
	var pulse: = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
	if running():
		core_mat.emission_energy_multiplier = 1.6 + 1.2 * pulse
		core_mat.emission = Color("6dff8a")
	else:
		core_mat.emission_energy_multiplier = 0.4 * pulse
		core_mat.emission = Color("ff5a3c")




func _build_hud() -> void :
	hud = game.ui._label("", 17, Color("d9ffd9"))
	hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud.grow_horizontal = Control.GROW_DIRECTION_BOTH

	hud.offset_top = 128
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_constant_override("outline_size", 6)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	game.ui.root.add_child(hud)


func _update_hud(night: bool) -> void :
	var wanted: bool = game.mode == "play" and (night or game.cycle.frac() > 0.85)
	hud.visible = wanted
	if not wanted:
		return
	var m: Dictionary = game.run.machine
	var fuel: = roundi(100.0 * float(m.fuel) / tank())
	var hp: = roundi(100.0 * float(m.hp) / max_hp())
	var state: = "MACHINE DOWN" if not running() else "Machine"
	var line: = "%s  ·  fuel %d%%  ·  health %d%%" % [state, fuel, hp]
	if in_smoke:
		line += "\nIn the smoke: get inside the bubble"
	elif not night:
		line = "Smoke at nightfall  ·  " + line
	hud.text = line
	hud.add_theme_color_override("font_color", Color("ff8a6a") if in_smoke or not running() else Color("d9ffd9"))


func _build_panel() -> void :
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", game.ui._box(Color(0.06, 0.07, 0.06, 0.94), Color("6dff8a"), 12, 18))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(520, 0)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title: Label = game.ui._label("Radiation machine", 26, Color("e6ad62"))
	v.add_child(title)
	var sub: Label = game.ui._label("Each branch can only run two levels ahead of the others.", 14, Color("a59a8a"))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	for b in BRANCHES:
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var info: = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var heading: Label = game.ui._label("", 19, Color("f1eadc"))
		var effect: Label = game.ui._label("", 14, Color("a8d8a8"))
		info.add_child(heading)
		info.add_child(effect)
		row.add_child(info)
		var btn: = Button.new()
		btn.custom_minimum_size = Vector2(190, 52)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(buy.bind(b))
		row.add_child(btn)
		v.add_child(row)
		rows[b] = {"name": heading, "effect": effect, "btn": btn}
	var close: = Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(close_panel)
	v.add_child(close)
	panel.visible = false
	game.ui.root.add_child(panel)


func _refresh_panel() -> void :
	for b in BRANCHES:
		var r: Dictionary = rows[b]
		(r.name as Label).text = "%s  ·  level %d/%d" % [BRANCH_NAMES[b], lv(b), MAX_LEVEL]
		(r.effect as Label).text = effect_text(b)
		var why: = blocker(b)
		var btn: Button = r.btn
		btn.disabled = why != ""
		btn.text = ("Upgrade  " + cost_text(b)) if why == "" else why
