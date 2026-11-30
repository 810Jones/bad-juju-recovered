class_name WeatherFx
extends Node3D




const DAY_SKY: = Color("8c8272")
const FLOOD_OFF: = 0.001
const LIGHTS: = {
	"day": {"sky": Color("83999b"), "sun": 1.1, "sun_color": Color("ffe5c5"), "ambient": 0.65, "ambient_color": Color("b7cdd7"), "flood": 0.0, "exposure": 0.95, "fire": 0.7}, 
	"dusk": {"sky": Color("303746"), "sun": 0.45, "sun_color": Color("ffae74"), "ambient": 0.55, "ambient_color": Color("a6c2d8"), "flood": 1.0, "exposure": 0.9, "fire": 2.8}, 
	"night": {"sky": Color("0a121c"), "sun": 0.13, "sun_color": Color("8fa6d8"), "ambient": 0.45, "ambient_color": Color("93abcb"), "flood": 2.8, "exposure": 0.85, "fire": 2.4}, 



	"sunset": {"sky": Color("b0603f"), "sun": 1.25, "sun_color": Color("ff8a3c"), "ambient": 0.42, "ambient_color": Color("b47a8c"), "flood": 0.0, "exposure": 0.95, "fire": 1.6}, 

	"deep_night": {"sky": Color("1f3a16"), "sun": 0.3, "sun_color": Color("a4b8e0"), "ambient": 0.17, "ambient_color": Color("4c6a4c"), "flood": 0.0, "exposure": 0.95, "fire": 0.0}, 
}

const MENU_SKY: = {
	"sunset": {"top": Color("3a1f55"), "horizon": Color("ff7a33"), "ground_h": Color("6a3326"), "ground_b": Color("0d0807"), "curve": 0.11}, 

	"deep_night": {"top": Color("0a1430"), "horizon": Color("2b4a2a"), "ground_h": Color("070b07"), "ground_b": Color("000000"), "curve": 0.14}, 
}
const MENU_SKY_FADE: = 2.2
const MENU_MOON_ELEV: = 24.0
var menu_rad: = 0.0
var _star_tex: ImageTexture
const MENU_SUN_ELEV: = 7.0

const COVER: = {
	"puddles": {"color_a": Color("354147"), "color_b": Color("29353b"), "edge_color": Color("3a3d36"), "edge_rough": 0.5, "rough": 0.1, "spec": 0.9, "reflect_sky": 0.22, "patch_scale": 9.0, "detail_scale": 3.0, "detail_mix": 0.04}, 
	"dust": {"color_a": Color("7b6c51"), "color_b": Color("675a43"), "edge_color": Color("5e5240"), "edge_rough": 1.0, "rough": 1.0, "spec": 0.15, "reflect_sky": 0.0, "patch_scale": 14.0, "detail_scale": 2.5, "detail_mix": 0.35}, 
	"leaves": {"color_a": Color("5f3b1d"), "color_b": Color("3e2c19"), "edge_color": Color("4a3420"), "edge_rough": 0.9, "rough": 0.9, "spec": 0.3, "reflect_sky": 0.0, "patch_scale": 7.0, "detail_scale": 0.55, "detail_mix": 0.75}, 
	"snow": {"color_a": Color("e4e9ee"), "color_b": Color("b9c3ce"), "edge_color": Color("8e9296"), "edge_rough": 0.6, "rough": 0.75, "spec": 0.4, "reflect_sky": 0.0, "patch_scale": 16.0, "detail_scale": 2.2, "detail_mix": 0.12}, 
}


const COVER_Y: = -0.03
const TREE_TINT: = Color("b4ab9a")

var game: Node3D
var env: Environment
var sun: DirectionalLight3D
var precip_fx: WeatherPrecip

var rain: GPUParticles3D

var precip: = {"kind": "", "level": 0.0, "stage": "", "storm": false, "wind": 0.0}
var _rain_level: = 0.0
var _snow_level: = 0.0
var _vis: = 1.0
var _fog_tint: = Color(0.55, 0.58, 0.62)
var _time: = 0.0

var _flash_t: = 9.0
var _thunder: Array[Dictionary] = []
var _sun_base: = 1.3
var exposure: = Exposure.new()
var lightning: WeatherLightning

var stun_t: = 0.0
var campfires: Array[Campfire] = []
var mud: WeatherMud
var _fires_run: Dictionary = {}
var _cold_warned_day: = -1
var _frostbite_warned: = false
var _ambient_base: = 0.7
var embers: CPUParticles3D
var cover: MeshInstance3D
var _cover_mat: ShaderMaterial
var _trees: Array[MeshInstance3D] = []
var _tree_mats: = {}
var _season_day: = -1
var _cover_kind: = ""
var _tree_season: = ""
var _menu_sky_mat: ProceduralSkyMaterial
var _menu_sky_tw: Tween


func build() -> void :
	var we: = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DAY_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8cbb0")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = DAY_SKY
	env.fog_density = 0.9
	env.fog_depth_begin = 30
	env.fog_depth_end = 75
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffd9a8")
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_normal_bias = 2.5
	sun.directional_shadow_max_distance = 80
	add_child(sun)
	sun.rotation_degrees = Vector3(-50, -35, 0)

	precip_fx = WeatherPrecip.new()
	add_child(precip_fx)
	precip_fx.build()
	rain = precip_fx.rain
	lightning = WeatherLightning.new()
	add_child(lightning)


func build_embers(at: Vector3) -> void :
	embers = CPUParticles3D.new()
	embers.amount = 40
	embers.lifetime = 2.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.35
	embers.direction = Vector3(0.15, 1, 0)
	embers.spread = 25
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 1.8
	embers.gravity = Vector3(0.3, 0.4, 0)
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.0
	var spark: = BoxMesh.new()
	spark.size = Vector3(0.05, 0.05, 0.05)
	embers.mesh = spark
	embers.material_override = game._unshaded(Color(1.0, 0.55, 0.15, 0.9))
	embers.position = at
	add_child(embers)




func set_menu_sky(kind: String) -> void :
	if not MENU_SKY.has(kind) or env == null:
		return
	if _menu_sky_mat == null:
		_menu_sky_mat = ProceduralSkyMaterial.new()
		_menu_sky_mat.sun_angle_max = 24.0
		_menu_sky_mat.sun_curve = 0.08
		_menu_sky_mat.energy_multiplier = 1.0
	var spec: Dictionary = MENU_SKY[kind]
	if _menu_sky_tw and _menu_sky_tw.is_valid():
		_menu_sky_tw.kill()
	if kind == "sunset":
		_menu_sky_mat.sky_top_color = spec.top
		_menu_sky_mat.sky_horizon_color = spec.horizon
		_menu_sky_mat.ground_horizon_color = spec.ground_h
		_menu_sky_mat.ground_bottom_color = spec.ground_b
		_menu_sky_mat.sky_curve = spec.curve
		var sk: = Sky.new()
		sk.sky_material = _menu_sky_mat
		env.sky = sk
		env.background_mode = Environment.BG_SKY
		env.fog_sky_affect = 0.15
		_menu_sky_mat.sun_angle_max = 24.0
		_menu_sky_mat.sky_cover = _stars()
		_menu_sky_mat.sky_cover_modulate = Color(1, 1, 1, 0)
		menu_rad = 0.0
		_aim_menu_sun()
	else:
		_menu_sky_tw = create_tween().set_parallel(true)
		_menu_sky_tw.tween_property(_menu_sky_mat, "sky_top_color", spec.top, MENU_SKY_FADE)
		_menu_sky_tw.tween_property(_menu_sky_mat, "sky_horizon_color", spec.horizon, MENU_SKY_FADE)
		_menu_sky_tw.tween_property(_menu_sky_mat, "ground_horizon_color", spec.ground_h, MENU_SKY_FADE)
		_menu_sky_tw.tween_property(_menu_sky_mat, "ground_bottom_color", spec.ground_b, MENU_SKY_FADE)


		_menu_sky_tw.tween_property(env, "fog_sky_affect", 0.3, MENU_SKY_FADE)
		_menu_sky_tw.tween_property(_menu_sky_mat, "sky_cover_modulate", Color(1, 1, 1, 1), MENU_SKY_FADE)
		_menu_sky_tw.tween_property(_menu_sky_mat, "sun_angle_max", 5.0, MENU_SKY_FADE)
		_menu_sky_tw.tween_property(self, "menu_rad", 1.0, MENU_SKY_FADE * 1.4)
		_menu_sky_tw.tween_property(sun, "quaternion", _menu_light_dir(MENU_MOON_ELEV, -0.85, 0.53).get_rotation_quaternion(), MENU_SKY_FADE)



func _stars() -> ImageTexture:
	if _star_tex:
		return _star_tex
	var w: = 1024
	var h: = 512
	var img: = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5150
	for i in 1500:
		var x: = rng.randi() % w
		var y: = int(pow(rng.randf(), 1.4) * h * 0.46)
		var b: = pow(rng.randf(), 3.0) * 0.85 + 0.15
		var c: = Color(0.8 + 0.2 * rng.randf(), 0.85, 1.0, b)
		img.set_pixel(x, y, c)
		if b > 0.75:
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixel((x + o.x + w) % w, clampi(y + o.y, 0, h - 1), Color(c.r, c.g, c.b, b * 0.35))
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex



func _menu_light_dir(elev_deg: float, fwd_k: float, right_k: float) -> Basis:
	var fwd: Vector3 = game.get("menu_fwd") if game.get("menu_fwd") is Vector3 else Vector3.FORWARD
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var flat: = (fwd * fwd_k + right * right_k).normalized()
	var e: = deg_to_rad(elev_deg)
	var d: = (flat * cos(e) + Vector3.DOWN * sin(e)).normalized()
	return Basis.looking_at(d, Vector3.UP)



func _aim_menu_sun() -> void :
	var fwd: Vector3 = game.get("menu_fwd") if game.get("menu_fwd") is Vector3 else Vector3.FORWARD
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var flat: = ( - fwd * 0.72 + right * 0.69).normalized()
	var e: = deg_to_rad(MENU_SUN_ELEV)
	var d: = (flat * cos(e) + Vector3.DOWN * sin(e)).normalized()
	sun.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), sun.global_position)


func _apply_forest_sky() -> void :
	var forest: Node = game.world.get_node_or_null("DeepForest") if game.world else null
	if forest == null or not forest.has_method("apply"):
		return
	var p: Vector3 = game.player.position
	var night := 0.0
	if game.cycle:
		night = 1.0 if str(game.cycle.phase) == "night" else 0.15
	forest.apply(env, sun, p.x, p.z, night)


func restore_flat_sky() -> void :
	if _menu_sky_tw and _menu_sky_tw.is_valid():
		_menu_sky_tw.kill()
	env.background_mode = Environment.BG_COLOR
	env.fog_sky_affect = 1.0
	menu_rad = 0.0
	sun.rotation_degrees = Vector3(-50, -35, 0)


func update(delta: float) -> void :
	if game.mode == "play" and game.player:
		_apply_forest_sky()
	elif game.mode != "menu" and env.background_mode == Environment.BG_SKY:
		restore_flat_sky()
	if game.mode == "play" and not game.run.is_empty():
		_sync_season()
		_sync_look()
	var k: = minf(1, delta * 1.5)
	var L: Dictionary = game.cycle.light_targets() if game.mode == "play" else LIGHTS[game.light_state]
	L = _overcast(L)
	_update_visibility(delta, L)
	_update_campfires(delta)
	_update_cold(delta)
	_update_lightning(delta)
	_update_precip(delta)
	if precip.storm and randf() < delta * 0.15 * precip.level:
		_strike_flash(randf_range(250.0, 3000.0))
	elif game.mode == "menu" and randf() < delta * 0.06:

		game._menu_lightning()
	if game.mode == "menu":
		game.gust_t -= delta
		embers.gravity = Vector3(2.6 if game.gust_t > 0 else 0.3, 0.4, 0.4 if game.gust_t > 0 else 0.0)

	env.background_color = env.background_color.lerp(L.sky.lerp(_fog_tint, 1.0 - _vis), k)
	env.fog_light_color = env.fog_light_color.lerp(L.sky.lerp(_fog_tint, clampf((1.0 - _vis) * 1.6, 0.0, 1.0)), k)
	_flash_t += delta
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i].t -= delta
		if _thunder[i].t <= 0.0:
			game.audio.play("thunder", null, _thunder[i].db, 0.1)
			_thunder.remove_at(i)

	var flash: = flash_level(_flash_t, game.ui.reduced_flash)
	_sun_base += (L.sun - _sun_base) * k
	sun.light_energy = _sun_base + 5.0 * flash

	var zl: = _zone_mod()
	if not zl.is_empty():
		sun.light_energy = _sun_base * float(zl.light) + 5.0 * flash
		sun.light_color = sun.light_color.lerp(Color(0.62, 0.7, 0.95), float(zl.night) * 0.8)
	env.background_color = env.background_color.lerp(Color(0.75, 0.8, 0.95), 0.6 * flash)
	sun.light_color = sun.light_color.lerp(L.sun_color, k)
	if game.mode == "play":
		sun.rotation_degrees = Vector3( - game.cycle.sun_elevation_deg(), -35, 0)
	_ambient_base += (L.ambient - _ambient_base) * k
	env.ambient_light_energy = _ambient_base * (lerpf(1.0, float(zl.light), 0.8) if not zl.is_empty() else 1.0) + 1.5 * flash
	env.ambient_light_color = env.ambient_light_color.lerp(L.ambient_color, k)
	if cover:
		cover.visible = game.mode == "play"
		mud.visible = cover.visible
		if cover.visible:
			var gc: = Season.ground_cover(game.run.day, game.cycle.phase, game.cycle.frac())
			_cover_mat.set_shader_parameter("coverage", gc.amount)
			_cover_mat.set_shader_parameter("sky", env.background_color)

			_cover_mat.set_shader_parameter("wet", 0.0 if gc.kind in ["snow", "puddles"] else precip_fx.wetness)
			precip_fx.set_cover_amount(gc.amount)
	if game.mode == "menu" and not (str(game.light_state) in ["sunset", "deep_night"] and game.get("menu_view_ready")):
		var gate: Vector3 = game.world.get_gate_point()
		game.flood.light_energy += (1.6 - game.flood.light_energy) * k
		game.flood.look_at_from_position(gate + Vector3(-3, 2.6, 0), gate + Vector3(1, 1.4, 0))
	else:
		game.flood.light_energy += (L.flood - game.flood.light_energy) * k
		game.flood.look_at_from_position(game.player.position + Vector3(0, 14, 2), game.player.position)


	game.flood.visible = game.flood.light_energy > FLOOD_OFF
	env.tonemap_exposure += (L.exposure - env.tonemap_exposure) * k
	if game.mode == "menu":
		sun.light_energy = maxf(sun.light_energy, 1.55)
		env.ambient_light_energy = maxf(env.ambient_light_energy, 1.05)
		env.tonemap_exposure = maxf(env.tonemap_exposure, 1.22)
		if game.get("menu_view_ready") and game.flood:
			var look: Vector3 = game.menu_look
			game.flood.light_energy = maxf(game.flood.light_energy, 1.35)
			game.flood.look_at_from_position(look + Vector3(-3.5, 5.5, 2.5), look + Vector3(0, 1.3, 0))
	game.world.update_fires(L.fire)


func visibility() -> float:
	return _vis






static func fog_range(vis: float) -> Vector2:
	var v: = vis * vis
	return Vector2(lerpf(8.5, 30.0, v), lerpf(16.0, 75.0, v))


static func minimap_range(vis: float) -> float:
	return Minimap.ZOMBIE_RANGE * lerpf(0.12, 1.0, clampf(vis, 0.0, 1.0))


func _update_visibility(delta: float, L: Dictionary) -> void :
	var target: = 1.0
	var tint: = Color(0.55, 0.58, 0.62)
	if game.mode == "play" and not game.run.is_empty():
		target = Season.visibility(game.run.day, game.cycle.phase, game.cycle.frac())
		var w: Dictionary = precip

		if game._is_night():
			match game.run.get("weather", ""):
				"fog":
					target = minf(target, 0.3)
				"storm":
					target = minf(target, 0.55)
		if w.kind == "snow":
			tint = Color(0.86, 0.89, 0.93)
		elif w.stage == "heat":
			tint = Color(0.82, 0.73, 0.56)
	_vis = lerpf(_vis, target, minf(1.0, delta * 0.3))


	var daylight: = clampf(L.sun / 1.3, 0.28, 1.0)
	_fog_tint = Color(tint.r * daylight, tint.g * daylight, tint.b * daylight)
	var r: = fog_range(_vis)
	if game.mode == "menu":
		r = Vector2(16.0, 70.0).lerp(Vector2(4.0, 46.0), menu_rad)

	var zm: = _zone_mod()
	if not zm.is_empty():
		r *= float(zm.fog)
		_fog_tint = _fog_tint.lerp((zm.tint as Color) * clampf(L.sun / 1.3, 0.35, 1.0), clampf((1.0 - float(zm.fog)) * 1.6, 0.0, 1.0))
	var k: = minf(1.0, delta * 1.5)
	env.fog_density = lerpf(0.9, 1.0, 1.0 - _vis)
	env.fog_depth_begin = lerpf(env.fog_depth_begin, r.x, k)
	env.fog_depth_end = lerpf(env.fog_depth_end, r.y, k)
	if game.ui and game.ui.minimap:
		game.ui.minimap.zombie_range = minimap_range(_vis)


func is_raining() -> bool:
	return precip.kind == "rain" and precip.level > 0.05


func _update_precip(delta: float) -> void :
	if game.mode != "play" or game.run.is_empty():
		precip = {"kind": "", "level": 0.0, "stage": "", "storm": false, "wind": 0.0}
	else:
		precip = Season.precip(game.run.day, game.cycle.phase, game.cycle.frac())

		if game._is_night() and game.run.get("weather", "") == "storm" and precip.kind != "rain":
			precip = {"kind": "rain", "level": 0.8, "stage": "thunderstorm", "storm": true, "wind": 0.4}
	var blend: = minf(1.0, delta * 0.4)
	_rain_level = lerpf(_rain_level, precip.level if precip.kind == "rain" else 0.0, blend)
	_snow_level = lerpf(_snow_level, precip.level if precip.kind == "snow" else 0.0, blend)
	_time += delta
	precip_fx.update(delta, _time, game.player.position, rain_sound_level(), _snow_level, precip.wind, _cover_kind, game.mode == "play")


func _update_cold(delta: float) -> void :
	if game.mode != "play" or game.run.is_empty():
		return
	var pos: Vector3 = game.player.position
	var day: int = game.run.day
	var cold: = Exposure.is_cold_night(day, game.cycle.phase)
	if cold and _cold_warned_day != day:
		_cold_warned_day = day
		game.ui.toast("A cold night. Stay near a fire or get indoors")
	var ctx: = {
		"cold": cold, 
		"blizzard": precip.stage == "blizzard", 
		"indoors": game.world.has_method("is_indoors") and game.world.is_indoors(pos), 
		"warmth": Exposure.warmth_of(game.run), 
		"near_fire": near_fire(pos), 
		"mult": Difficulty.hazard_mult(game.run), 
	}
	var hp: = exposure.step(delta, ctx)
	if exposure.frostbitten() and not _frostbite_warned:
		game.ui.toast("Frostbite. Get indoors or to a fire", Color(0.7, 0.85, 1.0))
	_frostbite_warned = exposure.frostbitten()
	if hp <= 0:
		return
	if not game.debug_god:
		game.run.hp -= hp
	game.ui.hurt_flash()
	if game.run.hp <= 0:
		game._die("cold")


func _update_lightning(delta: float) -> void :
	stun_t = maxf(0.0, stun_t - delta)
	var playing: bool = game.mode == "play" and not game.run.is_empty()
	var strike: = lightning.step(delta, playing and WeatherLightning.strikes_in(precip), game.player.position)
	if strike.is_empty():
		return
	lightning.show_strike(strike.point, game.ui.reduced_flash)
	_flash_t = 0.0
	var d: float = game.player.position.distance_to(strike.point)
	_thunder.append({"t": thunder_delay(d), "db": 2.0})
	if not strike.hit:
		return

	if not game.debug_god:
		game.run.hp -= WeatherLightning.damage(game.run)
	game.player.avatar.hurt()
	game.ui.hurt_flash()
	stun_t = WeatherLightning.STUN
	game.run.fire_cd = maxf(game.run.fire_cd, WeatherLightning.STUN)
	game.ui.toast("Struck by lightning", Color(0.8, 0.86, 1.0))
	print("lightning: hit player hp=%.0f" % game.run.hp)
	if game.run.hp <= 0:
		game._die("lightning")




func move_factor(pos: Vector3) -> float:
	if stun_t > 0.0:
		return 0.0
	if mud == null or game.run.is_empty():
		return 1.0
	return mud.factor(pos, game.run.day)


func near_fire(pos: Vector3) -> bool:
	for f in campfires:
		if f.warms(pos):
			return true
	return false



func _update_campfires(delta: float) -> void :
	if game.run.is_empty():
		return
	if not is_same(game.run, _fires_run):
		_fires_run = game.run
		for f in campfires:
			f.queue_free()
		campfires.clear()
		for c in game.run.get("campfires", []):
			_add_campfire(Vector3(c.x, 0, c.z), float(c.fuel))
	if game.mode != "play":
		return
	var season: = Season.season_at(game.run.day, game.cycle.phase, game.cycle.frac())
	for i in range(campfires.size() - 1, -1, -1):
		var f: Campfire = campfires[i]
		if not f.tick(delta, _rain_level, season):
			if f.position.distance_to(game.player.position) < 30.0:
				game.ui.toast("The rain put your fire out" if _rain_level > 0.1 else "Your fire burned out")
			f.queue_free()
			campfires.remove_at(i)
	game.run.campfires = campfires.map( func(f): return {"x": f.position.x, "z": f.position.z, "fuel": f.fuel})


func _add_campfire(at: Vector3, fuel: float) -> void :
	var f: = Campfire.new()
	f.position = at
	f.fuel = fuel
	add_child(f)
	campfires.append(f)




func interact_text() -> String:
	if game.mode != "play" or game.run.is_empty():
		return ""
	if not Season.season_at(game.run.day, game.cycle.phase, game.cycle.frac()) in ["fall", "winter"]:
		return ""
	if Carry.count(game.run, "wood") < Campfire.WOOD_COST or near_fire(game.player.position):
		return ""
	if game.world.has_method("is_indoors") and game.world.is_indoors(game.player.position):
		return ""
	return "Build a campfire"


func build_campfire() -> void :
	if interact_text() == "" or not Campfire.take_wood(game.run):
		return
	var ahead: Vector3 = game.player.global_basis.z * 1.2
	_add_campfire(game.player.position + Vector3(ahead.x, 0, ahead.z), Campfire.BURN_SECONDS)
	game.ui.toast("Campfire lit")
	game._update_hud()
	print("campfire: built at %s wood_left=%d" % [game.player.position, Carry.count(game.run, "wood")])


func rain_sound_level() -> float:
	var zm: = _zone_mod()
	return maxf(_rain_level, float(zm.rain)) if not zm.is_empty() and _snow_level < 0.05 else _rain_level




func _zone_mod() -> Dictionary:
	if game == null or str(game.mode) != "play" or not ("world" in game) or game.world == null:
		return {}
	var mz = game.world.get("map_zones")
	return mz.current if mz != null else {}




func _strike_flash(distance_m: float) -> void :
	_flash_t = 0.0
	_thunder.append({"t": thunder_delay(distance_m), "db": thunder_db(distance_m)})


static func thunder_delay(distance_m: float) -> float:
	return distance_m / 343.0


static func thunder_db(distance_m: float) -> float:
	return lerpf(0.0, -16.0, clampf((distance_m - 200.0) / 2800.0, 0.0, 1.0))



static func flash_level(t: float, reduced: = false) -> float:

	if reduced:
		return 0.0
	if t < 0.0 or t > 0.5:
		return 0.0
	return maxf(exp( - t * 18.0), 0.6 * exp( - absf(t - 0.22) * 25.0))



func _overcast(L: Dictionary) -> Dictionary:
	var level: = maxf(_rain_level, _snow_level)
	if level <= 0.01:
		return L
	var out: = L.duplicate()
	var g: = level * (0.6 if precip.storm else 0.45)
	var lum: float = L.sky.get_luminance()
	var grey: = Color(lum, lum * 1.03, lum * 1.08) * (0.8 if _rain_level > _snow_level else 1.12)
	out.sky = L.sky.lerp(grey, minf(1.0, g * 1.5))
	out.sun = L.sun * (1.0 - g)
	out.ambient_color = L.ambient_color.lerp(Color(0.75, 0.78, 0.82), g)
	return out




func _sync_season() -> void :
	var day: int = game.run.get("day", 1)
	if day == _season_day:
		return
	_season_day = day
	Season.apply(game.run)
	var season: String = game.run.season
	game.cycle.day_seconds = Season.day_seconds(season)
	game.cycle.sun_peak = Season.sun_peak(season)
	game.cycle.lights = Season.lights(season)
	if cover == null:
		_build_cover()
		_find_trees()
		precip_fx.set_cover(_cover_mat)
		precip_fx.bind_ground(game.world)
		mud = WeatherMud.new()
		add_child(mud)
	mud.show_for(day)
	_cover_kind = ""
	_tree_season = ""
	_sync_look()
	print("season: day=%d season=%s season_day=%d cover=%s trees=%d" % [day, season, Season.season_day(day), _cover_kind, _trees.size()])




func _sync_look() -> void :
	var day: int = game.run.day
	var phase: String = game.cycle.phase
	var frac: float = game.cycle.frac()
	var kind: String = Season.ground_cover(day, phase, frac).kind
	if kind != _cover_kind:
		_cover_kind = kind
		for key in COVER[kind]:
			_cover_mat.set_shader_parameter(key, COVER[kind][key])
	var trees: = Season.tree_season(day, phase, frac)
	if trees != _tree_season:
		_tree_season = trees
		var mat: = _tree_material(trees)
		for mi in _trees:
			mi.set_surface_override_material(0, mat)
	if Season.is_transition(day) or game.cycle.lights.is_empty():
		game.cycle.lights = Season.lights_at(day, phase, frac)


func _build_cover() -> void :
	cover = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(MapLayout.GROUND_SIZE, MapLayout.GROUND_SIZE)
	cover.mesh = pm
	cover.position.y = COVER_Y
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cover_mat = ShaderMaterial.new()
	_cover_mat.shader = load("res://assets/weather/ground_cover.gdshader")
	_cover_mat.set_shader_parameter("patches", _noise(0.018, 11))
	_cover_mat.set_shader_parameter("detail", _noise(0.09, 23))
	cover.material_override = _cover_mat
	add_child(cover)


func _noise(frequency: float, noise_seed: int) -> NoiseTexture2D:
	var n: = FastNoiseLite.new()
	n.frequency = frequency
	n.seed = noise_seed
	n.fractal_octaves = 3
	var t: = NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	return t



func _find_trees() -> void :
	for c in game.world.get_children():
		if c.scene_file_path.contains("/tree-"):
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				_trees.append(mi)


func _tree_material(season: String) -> Material:
	if _tree_mats.has(season) or _trees.is_empty():
		return _tree_mats.get(season)
	var m: StandardMaterial3D = _trees[0].get_active_material(0).duplicate()
	var img: Image = m.albedo_texture.get_image()
	if img.is_compressed():
		img.decompress()
	var leaves: = seasonal_leaves(img, season)
	leaves.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(leaves)
	m.albedo_color = TREE_TINT
	_tree_mats[season] = m
	return m





static func seasonal_leaves(src: Image, season: String) -> Image:
	var img: Image = src.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	for x in img.get_width():
		for y in img.get_height():
			var c: = img.get_pixel(x, y)

			if c.a == 0.0 or c.s < 0.3 or c.v < 0.35 or c.h > 0.16:
				continue
			var alpha: = c.a
			var roll: = posmod((x * 73856093) ^ (y * 19349663), 100)
			match season:
				"spring":
					c = Color.from_hsv(0.25, 0.42, c.v * 0.72) if roll >= 25 else Color(0, 0, 0, 0)
				"summer":
					c = Color.from_hsv(0.23, 0.42, c.v * 0.5)
				"fall":
					c = Color.from_hsv(c.h * (0.4 if roll < 35 else 1.0), c.s * 0.85, c.v * 0.75)
				"winter":
					if roll < 30:
						c = Color("e8edf2")
					elif roll < 45:
						c = Color("5e5446")
					else:
						c = Color(0, 0, 0, 0)
			if c.a > 0.0:
				c.a = alpha
			img.set_pixel(x, y, c)
	return img
