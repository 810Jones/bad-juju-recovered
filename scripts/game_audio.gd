class_name GameAudio
extends Node



const COUNTS: = {
	"pistol": 3, "distant_gun": 3, "reload": 1, "empty_click": 1, "zombie_groan": 6, "zombie_attack": 8, 
	"zombie_death": 7, "boss_roar": 3, "spit": 3, "splat": 1, "thunder": 1, "glass": 3, "barricade_hit": 3, 
	"barricade_break": 1, "creak": 2, "rummage": 2, "step": 6, "swing": 2, "melee_hit": 3, "ui_click": 1, 
	"shotgun": 2, "rifle": 3, "auto": 3, "explosion": 2, "ignite": 1, "store_door": 1, "cash": 1, "denied": 1, 
	"radio_static": 2, "mission_done": 1, "day_start": 1, "night_start": 1, "death_sting": 1, 
	"player_hurt": 4, "player_death": 1, "siren": 1, "eat": 2, "headshot": 2, "rare_find": 1, 

	"splash": 2, "swim": 2, "drown_gasp": 2, "breath": 2, "surface_gasp": 2, 
	"step_wood": 3, "step_water": 3, "step_tile": 3, "step_metal": 3, "step_mud": 3, 
	"revolver": 3, "hunting_rifle": 3, "region_unlock": 1, 

	"job_complete": 1, "elite_night": 1, "crawl": 2, "scream": 2, "breach": 2, 
}
const MUSIC: = ["music_day", "music_night", "music_shelter", "music_siege"]
const MUSIC_DB: = -12.0
const BEDS: = ["hospital", "factory", "mall", "swamp", "aquarium", "police"]
const BED_DB: = -16.0
const UNDER_DB: = -10.0
const SURFACES: = ["wood", "water", "tile", "metal", "mud"]
const SITE_SURFACE: = {
	"hospital": "tile", "factory": "metal", "mall": "tile", 
	"police": "tile", "bowling": "wood", "aquarium": "tile", 
}

var _streams: = {}
var _rain: AudioStreamPlayer
var _geiger: AudioStreamPlayer
var _heartbeat: AudioStreamPlayer
var _music: = {}
var _last_played: = {}
var _beds: = {}
var _underwater: AudioStreamPlayer
var _lp_effect: AudioEffectLowPassFilter
var _lp_index: = -1
var _game: Node
var _last_water: = "dry"
var _was_drowning: = false
var _breath_warn_t: = 0.2
const REQUIRED_W2: = ["job_complete", "elite_night", "crawl", "scream", "breach"]
var last_missing: = ""
var objective_panel: Control
var level_up_screen: Control
var title_card: Control


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in COUNTS:
		var arr: = []
		for i in COUNTS[k]:
			arr.append(load("res://assets/audio/%s_%d.ogg" % [k, i + 1]))
		_streams[k] = arr
	_rain = _loop_player("rain_loop", -80)
	_geiger = _loop_player_wav("geiger_loop", -80)
	_music.day = _loop_player("music_day", MUSIC_DB)
	_music.night = _loop_player("music_night", -80)
	_music.shelter = _loop_player("music_shelter", -80)
	_music.siege = _loop_player("music_siege", -80)
	_heartbeat = _loop_player("heartbeat", -80)
	_heartbeat.bus = "SFX"
	_underwater = _loop_player("underwater_loop", -80)
	_underwater.bus = "SFX"
	for bed in BEDS:
		_beds[bed] = _loop_player("amb_%s" % bed, -80)
		_beds[bed].bus = "Music"
	_ensure_underwater_filter()



static func paths() -> PackedStringArray:
	var out: = PackedStringArray()
	for k in COUNTS:
		for i in COUNTS[k]:
			out.append("res://assets/audio/%s_%d.ogg" % [k, i + 1])
	for sound in ["rain_loop", "fire_loop", "heartbeat", "underwater_loop"] + MUSIC:
		out.append("res://assets/audio/%s.ogg" % sound)
	for bed in BEDS:
		out.append("res://assets/audio/amb_%s.ogg" % bed)
	out.append("res://assets/audio/geiger_loop.wav")
	return out


func play(sound: String, at: Variant = null, db: = 0.0, pitch_var: = 0.08) -> void :
	var streams = _streams.get(sound, [])
	var present: bool = streams is Array and streams.size() > 0 and streams[0] != null
	if not present:

		if sound in REQUIRED_W2 or sound.begins_with("___missing_required"):
			last_missing = sound
			push_error("GameAudio: missing required cue '%s'" % sound)
		return
	last_missing = ""
	var p: Node
	if at == null:
		p = AudioStreamPlayer.new()
	else:
		var p3: = AudioStreamPlayer3D.new()
		p3.unit_size = 12.0
		p3.max_distance = 90.0
		p = p3
	p.stream = _streams[sound].pick_random()
	p.bus = "SFX"
	p.volume_db = db
	p.pitch_scale = 1.0 + randf_range( - pitch_var, pitch_var)
	add_child(p)
	if at != null:
		p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


static func required_exists(key: String) -> bool:
	if not COUNTS.has(key):
		return false
	for i in COUNTS[key]:
		var path: = "res://assets/audio/%s_%d.ogg" % [key, i + 1]
		if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
			return false
	return true


static func paths_for(key: String) -> PackedStringArray:
	var out: = PackedStringArray()
	for i in int(COUNTS.get(key, 0)):
		out.append("res://assets/audio/%s_%d.ogg" % [key, i + 1])
	return out


func play_required(sound: String, at: Variant = null, db: = 0.0, pitch_var: = 0.08) -> void :
	if not required_exists(sound):
		last_missing = sound
		push_error("GameAudio: missing required cue '%s'" % sound)
		return
	play(sound, at, db, pitch_var)



func play_throttled(sound: String, min_gap: float, db: = 0.0) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(sound, - INF) < min_gap:
		return
	_last_played[sound] = now
	play(sound, null, db)


static func music_context(night: bool, sheltered: bool, heavy: bool) -> String:
	if sheltered:
		return "shelter"
	if night and heavy:
		return "siege"
	return "night" if night else "day"


func set_music(night: bool, delta: float, sheltered: = false, heavy: = false) -> void :
	var context: = music_context(night, sheltered, heavy)
	for key in _music:
		_music[key].volume_db = move_toward(_music[key].volume_db, MUSIC_DB if key == context else -80.0, 20 * delta)


func set_health(fraction: float, delta: float) -> void :
	_heartbeat.volume_db = move_toward(_heartbeat.volume_db, -12.0 if fraction < 0.3 else -80.0, 35 * delta)


func add_fire(pos: Vector3, db: float) -> void :
	var p: = AudioStreamPlayer3D.new()
	p.stream = _looping("fire_loop")
	p.bus = "Music"
	p.unit_size = 5.0
	p.volume_db = db
	add_child(p)
	p.global_position = pos
	p.play(randf() * 2.0)




static func rain_db(level: float, indoors: bool) -> float:
	if level <= 0.02:
		return -80.0
	return lerpf(-26.0, -3.0, clampf(level, 0.0, 1.0)) - (14.0 if indoors else 0.0)


func set_ambience(level: float, delta: float, indoors: = false) -> void :
	_rain.volume_db = move_toward(_rain.volume_db, rain_db(level, indoors), 30 * delta)


func set_geiger(level: float, delta: float) -> void :
	var target: = -80.0 if level <= 0.02 else lerpf(-30.0, -4.0, level)
	_geiger.volume_db = move_toward(_geiger.volume_db, target, 40 * delta)
	_geiger.pitch_scale = 0.8 + level * 0.9


func _loop_player_wav(sound: String, db: float) -> AudioStreamPlayer:
	var st: AudioStreamWAV = load("res://assets/audio/%s.wav" % sound)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = st.data.size() / 2
	var p: = AudioStreamPlayer.new()
	p.stream = st
	p.bus = "SFX"
	p.volume_db = db
	p.autoplay = true
	add_child(p)
	p.play()
	return p


func _looping(sound: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % sound)
	s.loop = true
	return s


func _loop_player(sound: String, db: float) -> AudioStreamPlayer:
	var p: = AudioStreamPlayer.new()
	p.stream = _looping(sound)
	p.bus = "Music"
	p.volume_db = db
	add_child(p)
	p.play()
	return p





func setup_v102(game: Node) -> void :
	_game = game
	_ensure_underwater_filter()
	var env = game.get("env_world")
	if env:
		if not env.region_unlocked.is_connected(on_region_unlocked):
			env.region_unlocked.connect(on_region_unlocked)
		if not env.water_state_changed.is_connected(on_water_state):
			env.water_state_changed.connect(on_water_state)
	var ui = game.get("ui")
	if ui and ui.get("root"):
		if objective_panel == null:
			objective_panel = preload("res://scenes/ui/objective_panel.tscn").instantiate()
			ui.root.add_child(objective_panel)
		if level_up_screen == null:
			level_up_screen = preload("res://scenes/ui/level_up_screen.tscn").instantiate()
			ui.root.add_child(level_up_screen)
		if title_card == null:
			title_card = preload("res://scenes/ui/region_title_card.tscn").instantiate()
			ui.root.add_child(title_card)



func gun_sound(gun: String, fallback: String) -> String:
	if COUNTS.has(gun):
		return gun
	return fallback if COUNTS.has(fallback) else "pistol"



func footstep_key(game: Node, pos: Vector3) -> String:
	var surface: = surface_at(game, pos)
	var key: = "step_%s" % surface if surface != "" else "step"
	return key if COUNTS.has(key) else "step"



func surface_at(game: Node, pos: Vector3) -> String:
	var tagged: = _ray_surface(game, pos)
	if tagged in SURFACES:
		return tagged
	var depth: = 0.0
	var player = game.get("player") if game else null
	if player and player.get("motion"):
		depth = float(player.motion.water_depth)
	if depth >= 0.08:
		return "water"
	var weather = game.get("weather") if game else null
	var run = game.get("run") if game else null
	if weather and weather.get("mud") and run and typeof(run) == TYPE_DICTIONARY and not run.is_empty():
		if weather.mud.factor(pos, int(run.get("day", 1))) < 0.99:
			return "mud"
	var site: = ""
	var env = game.get("env_world") if game else null
	if env and env.inside():
		site = str(env.site_name)
	if site == "":
		site = EnvInterior.site_at(pos)
	if SITE_SURFACE.has(site):
		return SITE_SURFACE[site]
	if WarehouseInterior.contains(pos):
		return "metal"
	var world = game.get("world") if game else null
	if world and world.building_at(pos) != "":
		return "wood"
	return ""


func on_region_unlocked(region: String) -> void :
	play("region_unlock", null, -4, 0.0)
	var title: = region
	if Expansions.TITLES.has(region):
		title = String(Expansions.TITLES[region])
	if title_card and title_card.has_method("present"):
		title_card.present(region, title)


func on_water_state(state: String, in_water: bool, underwater: bool, _depth: float) -> void :
	_apply_water_transition(state, in_water, underwater)


func tick_v102(game: Node, delta: float) -> void :
	if game == null or str(game.get("mode")) != "play" or game.get("player") == null:
		set_underwater(false)
		_fade_beds("", delta)
		return
	_tick_water(game, delta)
	_fade_beds(_bed_for(game), delta)


func set_underwater(on: bool) -> void :
	_ensure_underwater_filter()
	if _lp_effect and _lp_index >= 0:
		var master: = AudioServer.get_bus_index("Master")
		if master >= 0:
			AudioServer.set_bus_effect_enabled(master, _lp_index, on)
	if _underwater:
		_underwater.volume_db = UNDER_DB if on else -80.0


func _tick_water(game: Node, delta: float) -> void :
	var player = game.player
	var under: = false
	var in_water: = false
	var breath: = EnvWater.BREATH_MAX
	var drowning: = false
	var state: = "dry"
	var env = game.get("env_world")
	if env:
		state = str(env.water_state)
		under = state == "under"
		in_water = state != "dry"
		if typeof(env.breath) == TYPE_DICTIONARY:
			breath = float(env.breath.get("breath", EnvWater.BREATH_MAX))
			drowning = bool(env.breath.get("drowning", false))
	elif player and player.get("motion"):
		under = player.motion.underwater()
		in_water = player.motion.water_depth > 0.08
		breath = float(player.motion.breath)
		drowning = player.motion.drowning()
		state = "under" if under else ("water" if in_water else "dry")
	if state != _last_water:
		_apply_water_transition(state, in_water, under)
	else:
		set_underwater(under)
	if under and breath > 0.0 and breath < 3.5:
		_breath_warn_t -= delta
		if _breath_warn_t <= 0.0:
			var urgency: = 1.0 - breath / 3.5
			play("breath", null, lerpf(-8.0, -2.0, urgency), 0.05)
			_breath_warn_t = lerpf(1.3, 0.55, urgency)
	else:
		_breath_warn_t = 0.2
	if drowning and not _was_drowning:
		play("drown_gasp", null, -2, 0.04)
	_was_drowning = drowning


func _apply_water_transition(state: String, in_water: bool, underwater: bool) -> void :
	var pos = null
	if _game and _game.get("player"):
		pos = _game.player.position
	if _last_water == "dry" and in_water:
		play("splash", pos, -6, 0.06)
	if _last_water == "under" and not underwater:
		play("surface_gasp", null, -4, 0.04)
	_last_water = state
	set_underwater(underwater)


func _bed_for(game: Node) -> String:
	var env = game.get("env_world")
	if env and env.inside():
		var site: = str(env.site_name)
		if _beds.has(site):
			return site
	var player = game.get("player")
	if player:
		var region: = Expansions.region_at(Vector2(player.position.x, player.position.z))
		if region == "swamp" and _beds.has("swamp"):
			return "swamp"
	return ""


func _fade_beds(active: String, delta: float) -> void :
	for key in _beds:
		var target: = BED_DB if key == active else -80.0
		_beds[key].volume_db = move_toward(_beds[key].volume_db, target, 18 * delta)


func _ray_surface(game: Node, pos: Vector3) -> String:
	if game == null or not game.is_inside_tree():
		return ""
	var world: World3D = game.get_world_3d()
	if world == null:
		return ""
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return ""
	var q: = PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.9, pos + Vector3.DOWN * 2.4)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return ""
	var n = hit.get("collider")
	while n is Node:
		if n.has_meta("surface"):
			var raw: = str(n.get_meta("surface")).to_lower()
			return raw if raw in SURFACES else ""
		for g in SURFACES:
			if n.is_in_group(g):
				return g
		if n is StaticBody3D or n is RigidBody3D:
			var mat = n.physics_material_override
			if mat:
				var pname: = str(mat.resource_name).to_lower()
				if pname == "":
					pname = str(mat.resource_path).get_file().to_lower()
				for g in SURFACES:
					if pname.find(g) >= 0:
						return g
		n = n.get_parent()
	return ""


func _ensure_underwater_filter() -> void :
	var master: = AudioServer.get_bus_index("Master")
	if master < 0:
		return
	if _lp_effect and _lp_index >= 0 and _lp_index < AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, _lp_index) == _lp_effect:
			return
	for i in AudioServer.get_bus_effect_count(master):
		var existing: = AudioServer.get_bus_effect(master, i)
		if existing is AudioEffectLowPassFilter and existing.get_meta("v102_audio_ui", false):
			_lp_effect = existing
			_lp_index = i
			AudioServer.set_bus_effect_enabled(master, i, false)
			return
	_lp_effect = AudioEffectLowPassFilter.new()
	_lp_effect.cutoff_hz = 700.0
	_lp_effect.resonance = 0.4
	_lp_effect.set_meta("v102_audio_ui", true)
	AudioServer.add_bus_effect(master, _lp_effect)
	_lp_index = AudioServer.get_bus_effect_count(master) - 1
	AudioServer.set_bus_effect_enabled(master, _lp_index, false)
