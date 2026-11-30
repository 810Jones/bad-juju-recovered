extends Node3D


signal player_downed(who, cause)
signal player_revived(who, by_whom)
signal player_downed_expired(who, cause)

var run_path: = "user://run.json"
var run_save_locked: = false
const Progression = preload("res://scripts/progression.gd")
const AttackRules = preload("res://scripts/attack_rules.gd")
const SurvivalGuide = preload("res://scripts/survival_guide.gd")
const FieldDefenses = preload("res://scripts/field_defenses.gd")
const DeployableCover = preload("res://scripts/deployable_cover.gd")
const LoopTuning = preload("res://scripts/loop_tuning.gd")
const DownedRules = preload("res://scripts/downed_rules.gd")
var defenses: Node3D
var cover_field: DeployableCover
var _armory_pass_node: Node3D
var workbench: WorkbenchStation
var _shop_open_category: = ""

var _shop_return: Variant = null
var machine: RadMachine

const MACHINE_AT_BASE: = Vector3(-3, 0, -5)
const MELEE: = {

	"bat": {"name": "Bat", "dmg": 2, "cd": 0.7, "cost": 0, "hours": 0}, 

	"crowbar": {"name": "Crowbar", "dmg": 2, "cd": 0.6, "cost": 1, "hours": 0}, 
	"kitchen_knife": {"name": "Kitchen knife", "dmg": 2, "cd": 0.5, "cost": 1, "hours": 0}, 
	"hockey_stick": {"name": "Hockey stick", "dmg": 2, "cd": 0.55, "cost": 1, "hours": 0}, 
	"shovel": {"name": "Shovel", "dmg": 3, "cd": 0.8, "cost": 2, "hours": 1}, 
	"spiked_bat": {"name": "Spiked bat", "dmg": 3, "cd": 0.65, "cost": 3, "hours": 1}, 
	"machete": {"name": "Machete", "dmg": 4, "cd": 0.6, "cost": 5, "hours": 2}, 
	"axe": {"name": "Axe", "dmg": 5, "cd": 0.7, "cost": 7, "hours": 2}, 
	"sledgehammer": {"name": "Sledgehammer", "dmg": 6, "cd": 0.8, "cost": 10, "hours": 3, "knockback": 2.0}, 
}
const ZOMBIE_SKINS: = {}


const HUNGER_PER_SECOND: = 100.0 / (2.0 * (DayNightCycle.DAY_SECONDS + DayNightCycle.NIGHT_SECONDS))

const OWNER_IMPATIENT_SECONDS: = 40.0
const STARVE_HP_PER_SECOND: = 0.2

var profile: = Profile.new()
var world: World
# Town geometry, the player body, and defenses stay unbuilt until a run starts so the menu can show first.
var _campaign_ready: = false
var _campaign_building: = false
# Loads, the town build, and the shader warm-up. Gameplay waits on this.
var _town_ready: = false
var _town_running: = false
var loot: LootFlow
var hiders: HidingZombies
var cycle: DayNightCycle
var spawner: NightSpawner

var _revives: Dictionary = {}

var _coop_self_downed: = false
var ui: GameUI
var camera: Camera3D
var sun: DirectionalLight3D
var flood: SpotLight3D
var muzzle: OmniLight3D
var env: Environment
var weather: WeatherFx
var player: Player
var coop: CoopSession

var voice: Node
var voice_ui: Control
var coop_avatars: Dictionary = {}
var coop_cmd: = ""
var screen_recorder: Node
var coop_join_ip: = "127.0.0.1"
var coop_port: = CoopSession.DEFAULT_PORT
var coop_join_password: = ""
var coop_password_file: = ""
var coop_bind_lan: = false
var coop_bind_explicit: = ""
var coop_max_peers: = 0

var coop_ws_port: = 0

var coop_ws_bind: = ""

var coop_ws_url: = ""

var coop_join_flag: = false
var coop_port_flag: = false
var coop_dev_menu: = false

var _menu_pending: = ""
var coop_test: = false
var coop_gun_test: = false
var _coop_gun_phase: = ""
var _coop_gun_t: = 0.0
var _coop_gun_host_weapon: = ""
var _coop_gun_hp_before: = -1
var _coop_gun_dmg: = 0
var _coop_gun_zid: = 0
var coop_zombie_seq: = 1
var _solo_profile_path: = ""
var _solo_run_path: = ""
var _coop_paths_active: = false
var _coop_idle_fps_applied: = false
var _coop_saved_max_fps: = 0
var _coop_bw_log_acc: = 0.0
var coop_combat_updates: = 0
var zombie_updates: = 0
var hider_updates: = 0
var _tick_log_stamp_msec: = 0
var _tick_log_frames: = 0
var _tick_log_phys0: = 0
var _coop_test_phase: = ""
var _coop_test_t: = 0.0
var _coop_test_left: = false
var _coop_test_rejoined: = false
var _coop_test_saved_token: = ""
var _coop_test_client_id: = 0
var _coop_test_log: = {}
var _coop_test_menu_clicked: = false
var _coop_test_hit_id: = 0
var _coop_test_hp_before: = 0
var _coop_test_hp_dmg: = 7
var _coop_test_hp_after: = 0
var _coop_test_hp_seen: = -1
var _coop_test_hit_ok: = false
var _coop_test_wave_before: = 0
var _coop_test_wave_after: = 0
var _act_origin: Player = null
var _coop_frame_delta: = 0.016
var skins: = {}
var aim_target: Zombie = null
var rad_tick: = 0.0
var warned_edge: = false

var mode: = "loading"

const CREATE_DRAG_PAUSE: = 2.0
var create_drag_pause: = 0.0
var run: = {}
var zombies: Array[Zombie] = []
var move_target = null
var light_state: = "day"
var save_timer: = 0.0
var cam_pos: = Vector3.ZERO
var cam_target: = Vector3.ZERO
var cam_look: = Vector3.ZERO
var effects: Array = []
var muzzle_t: = 0.0
var _shot_tracer_points: Array[Vector3] = []
var _shot_tracer_skeleton: Skeleton3D




var auto: = ""
var shot_path: = ""
var shot_after: = 3.0
var shot_phase: = "day"
var shot_out: = ""
var debug_intro_auto: = ""
var debug_intro_step: = 3.0
var debug_wake: = false
var shots: Array = []
var elapsed: = 0.0
var debug_day: = 0
var debug_weather: = ""
var debug_zone: = "base"
var debug_teleport: = ""
var debug_god: = false
var debug_pause_at: = -1.0
var debug_clicks: Array = []
var debug_drags: Array = []
var debug_fight: = false
var fight_timer: = 0.0
var debug_walk: = Vector2.ZERO

var cam_offset: = Platform.cam_offset_for({})
var _cam_arg: = false
var cam_yaw: = 0.0
var cam_pitch: = 0.0
var debug_walk_t: = 0.0
var debug_eat_at: = -1.0
var debug_face: = ""
var sweep: Array = []
var sweep_t: = 0.0
var embers: CPUParticles3D
var gust_t: = 0.0
var barricade_shake: = 0.0
var menu_cam_kick: = 0.0

var play_cam_kick: = 0.0
var player_moving: = false
var menu_runner: Zombie
var menu_runner_state: = "wait"
var menu_runner_t: = 10.0
var menu_swing_t: = -1.0
var menu_step: = 0
var menu_stand_x: = 0.0


const MENU_COMBO: = [["kick", 0.86, 0.94], ["attack", 0.0, 0.0], ["headbutt", 1.0, 0.62], ["transition", -1.0, 0.6]]

const MENU_RUNNER_SCALE: = Vector3(1.85, 1.42, 1.85)
const MenuZombies: = preload("res://scripts/menu_zombies.gd")
const MENU_COMBO_SPEED: = 1.15

const MENU_CAM_BACK: = 2.35


const MENU_FOREST_EYE_H: = 1.45
const MENU_FOREST_DISTS: = [26.0, 22.0, 18.0]
const MENU_FOREST_LANE: = 1.7
const MENU_FOREST_RUN_FROM: = 9.0
const MENU_FOREST_STAND: = 2.9


const MENU_FOREST_HITS: = 1
const MENU_HIT_STOP: = 0.13
const MENU_HIT_STOP_SCALE: = 0.04
const MENU_SHAKE_AMP: = 0.15


const MENU_PUSH_SECONDS: = 4.6
const MENU_PUSH_MAX: = 34.0
const MENU_PUSH_LEFT: = 0.75
const MENU_PUSH_TURN: = 6.0
const MENU_SUNSET_HOLD: = 1.3
var menu_shake: = 0.0
var menu_kick_done: = false
var menu_push_t: = -1.0
var menu_push_dist: = 0.0
var menu_deep: = false
var menu_ravens: Node3D

var create_in_run: = false
var _create_return: Array = []
var menu_forest: = true
var menu_eye: = Vector3.ZERO
var menu_look: = Vector3.ZERO
var menu_fwd: = Vector3.FORWARD
var menu_right: = Vector3.RIGHT
var menu_view_ready: = false
var menu_glass_hits: = 0
var menu_cull: = MenuCull.new()
var loading_zombie: Zombie
var record_path: = ""
var recorder: AudioEffectRecord
var audio: GameAudio
var services: Services
var menu_sfx_timer: = 2.0
var step_timer: = 0.0
var rain: GPUParticles3D
var shop_interior: ShopInterior
var shop_ui: ShopUI
var debug_shop: = false

var warehouse: WarehouseInterior
var env_world: EnvWorld
var debug_warehouse: = false

var debug_warehouse_leave: = -1.0

var debug_give: = ""

var debug_barricade: = -1.0
var debug_cash: = -1
var debug_bot_days: = -1
var debug_save: = "debug"
var debug_bot_grant: = 0
var debug_seed: = 1337
var debug_bot_seconds: = 0.0
var debug_bot_target: = 1000000
var debug_tour: = ""
var debug_site_tour: = ""
var bot: DebugBot
var debug_spent: = -1
var owner_idle: = 0.0
var owner_voice: AudioStreamPlayer
var owner_queue: Array = []
var snaps: Array = []
var radio_node: Radio
var bag_node: Node3D
var mission_ui: MissionUI
var mission_nest: Array = []
var mission_ring: MeshInstance3D
var mission_rng: = RandomNumberGenerator.new()
var hold_spawn_t: = 0.0
var debug_difficulty: = ""
var debug_radio_found: = false
var debug_mission: = ""
var debug_near_radio: = false
var debug_radio_spot: = -1
var debug_at_mission: = false
var debug_at_bag: = false
var respawn_grace: = 0.0
var _ai_frame: = 0


func _ready() -> void :
	randomize()
	_parse_args()
	_parse_coop_args()

	get_viewport().gui_disable_input = debug_bot_days > 0 or debug_tour != ""
	var save_paths: = preload("res://scripts/debug_saves.gd").resolve(dev_args())
	profile.path = save_paths.profile
	run_path = save_paths.run
	if save_paths.isolated:
		debug_save = save_paths.name
	if debug_bot_days > 0 and auto == "":
		auto = "play"
	profile.load_profile()
	preload("res://scripts/settings_file.gd").load_into(profile.settings)
	if debug_cash >= 0:
		profile.coins = debug_cash
	if debug_spent >= 0:
		profile.shop_spent = debug_spent
	for k in ZOMBIE_SKINS:
		skins[k] = load(ZOMBIE_SKINS[k])
	_build_world()
	loot = LootFlow.new()
	loot.game = self
	add_child(loot)
	var perf: = PerfLog.new()
	perf.game = self
	add_child(perf)
	hiders = HidingZombies.new()
	hiders.game = self
	ui = GameUI.new()
	add_child(ui)
	_connect_ui()
	# The demo site only serves the web build. Quick join uses the relay named in CoopSession.
	ui.set_join_endpoint(coop_ws_url if coop_ws_url != "" else CoopSession.LIVE_WSS_URL, "")
	coop = CoopSession.new()
	add_child(coop)
	coop.pack_state = Callable(self, "_coop_pack_state")
	coop.apply_remote_input = Callable(self, "_coop_apply_remote_input")
	coop.apply_remote_action = Callable(self, "_coop_apply_remote_action")

	if coop_cmd != "server":
		screen_recorder = preload("res://scripts/screen_recorder.gd").new()
		add_child(screen_recorder)
		var rec_ui: Control = preload("res://scripts/screenrec_ui.gd").new()
		rec_ui.recorder = screen_recorder
		ui.add_child(rec_ui)
		for k in ui.screenrec_buttons:
			(ui.screenrec_buttons[k] as CheckButton).set_pressed_no_signal(screen_recorder.enabled if k == "enabled" else screen_recorder.mic_enabled)
		ui.screenrec_setting_changed.connect(_on_screenrec_setting)
	coop.snapshot_received.connect(_coop_apply_snapshot)
	coop.welcome_received.connect(_coop_on_welcome)
	coop.peer_joined.connect(_coop_on_peer_joined)
	coop.peer_left.connect(_coop_on_peer_left)
	coop.status_changed.connect( func(t): if ui: ui.set_coop_status(t))
	coop.join_failed.connect(_coop_on_join_failed)
	coop.chat_received.connect(_on_chat_received)
	ui.chat_submitted.connect(_on_chat_submitted)
	voice = preload("res://scripts/voice.gd").new()
	voice.session = coop
	voice.chat_open_check = Callable(self, "_voice_is_chat_open")
	add_child(voice)
	voice.reset_for_join()
	voice_ui = preload("res://scripts/voice_ui.gd").new()
	voice_ui.voice = voice
	ui.add_child(voice_ui)

	coop.session_reply.connect(_on_session_reply)
	ui.session_request.connect( func(m): coop.send_session_request(m))




	coop.scope_changed.connect( func(id, home): if coop_avatars.has(id) and is_instance_valid(coop_avatars[id]): coop_avatars[id].visible = home)
	coop.friends_view_received.connect(_on_friends_view_received)
	# One boot sequence: Bad Juju holds while the forest loads, then one bar, then the menu.
	# On web the HTML shell owns the title clock; do not hand off on the first frame.
	_boot_started_msec = Time.get_ticks_msec()
	if ui:
		ui.show_boot_title()

	if debug_tour != "" and DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await _take_shot("%s/%s-loading.png" % [shot_out, debug_tour], false)


	# Forest menu only. The town build waits until Campaign, continue, or a co-op match.
	world = World.new()
	add_child(world)
	get_viewport().size_changed.connect(_on_resize)
	_apply_settings()
	services = Services.new()
	add_child(services)
	if save_paths.isolated:
		services.is_android = false
	services.setup(profile, run_path)
	services.status_changed.connect(_on_services_status)
	audio = GameAudio.new()
	add_child(audio)
	ui.audio = audio
	shop_ui = ShopUI.new()
	ui.root.add_child(shop_ui)
	shop_ui.setup(ui)
	shop_ui.enter_pressed.connect(_interact)
	ui.loot_take.connect( func(i): loot._drop_item(i) if loot.bag_open else loot._take_loot(i))
	ui.loot_take_all.connect(loot._take_all_loot)
	ui.loot_close.connect(loot._close_loot)
	ui.bag_pressed.connect( func(): loot._close_loot() if loot.bag_open else loot._show_bag())
	mission_ui = MissionUI.new()
	ui.root.add_child(mission_ui)
	mission_ui.setup(ui)
	mission_ui.accept_pressed.connect(_on_accept_mission)
	mission_ui.abandon_pressed.connect( func(): mission_ui.close();_end_mission(false, "Job abandoned"))
	mission_ui.closed.connect(mission_ui.close)
	shop_ui.leave_pressed.connect(_leave_shop)
	shop_ui.buy_pressed.connect(_on_buy)
	shop_ui.craft_pressed.connect(_craft_from_bench)
	shop_ui.job_answered.connect(_on_owner_job)
	shop_ui.item_selected.connect( func(id): if shop_interior: shop_interior.show_item(id))
	ui.throw_pressed.connect(_throw)
	weather.build_embers(Vector3(0, -80, 0))
	embers = weather.embers
	# Forest loads under the Bad Juju title. The bar appears after the 5s hold.
	if ui:
		ui.show_boot_title()
	await _prepare_town()
	await _finish_boot_overlay()
	_on_resize()
	_enter_menu()
	camera.position = cam_pos
	cam_look = cam_target
	camera.look_at(cam_look)
	if record_path != "":
		recorder = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, recorder)
		recorder.set_recording_active(true)
	if auto == "" and _has_save() and resumes_on_launch(Profile.read_with_backup(run_path)) and _load_run():
		_pause()
	match auto:
		"create":
			_enter_create()
			if debug_face != "":
				player.rotation.y = float(debug_face)
		"difficulty":
			ui.show_screen("difficulty")
		"settings":
			ui.open_settings("menu")
		"continue":
			_on_load_game()
		"confirm":
			_on_new_game()
		"play":
			_on_start()
			if debug_wake:
				env.fog_enabled = true
				camera.far = 3000
				_maybe_wake_intro()
			if debug_day > 0:
				run.day = debug_day
			if debug_teleport.contains(","):
				var xz: = debug_teleport.split(",")
				player.position = Vector3(float(xz[0]), 0, float(xz[1]))
			elif debug_teleport != "":
				player.position = world.get_zone(debug_teleport)["center"]
			if shot_phase == "night":
				cycle.start_night()
				_on_nightfall()
		"map":
			_enter_map()
	if run.size() > 0 and auto == "continue" and debug_at_bag and not run.bag.is_empty():
		player.position = Vector3(run.bag.pos[0] + 1.0, 0, run.bag.pos[1])
	if run.size() > 0 and auto == "play":
		for entry in debug_give.split(",", false):
			var id: = entry.get_slice(":", 0)
			if LootTable.ITEMS.has(id):
				Carry.add_item(run, id, int(entry.get_slice(":", 1)))
			else:
				push_error("--give: unknown item '%s'" % id)
		if debug_barricade >= 0:
			run.barricade_hp = debug_barricade
			BaseRepair.show_pieces(world.barricade_pieces, debug_barricade)
		_update_hud()
		if debug_radio_spot >= 0:
			run.radio_spot = [Radio.SPOTS[debug_radio_spot].x, Radio.SPOTS[debug_radio_spot].z]

		_place_radio()
		if debug_radio_found:
			run.radio_found = true
			run.missions = Missions.generate(run.day, mission_rng, Difficulty.reward_mult(run), _unlocked_regions())
			_place_radio()
		if debug_mission != "":
			for i in run.missions.size():
				if run.missions[i].type == debug_mission:
					_on_accept_mission(i)
					break
		if debug_at_mission and not run.mission.is_empty():
			player.position = MapLayout.ZONES[run.mission.zone].center + Vector3(8, 0, 0)
		if debug_near_radio and radio_node:
			player.position = radio_node.position + Vector3(1.5, 0, 0)
	if debug_shop:
		_enter_shop()
	if debug_warehouse:
		await _enter_warehouse()
		if debug_warehouse_leave >= 0:
			await get_tree().create_timer(debug_warehouse_leave).timeout
			_leave_warehouse()
	if debug_tour != "" and debug_bot_days <= 0:
		var tour = preload("res://scripts/debug_visual_tour.gd").new()
		await tour.run(self, debug_tour)
	if debug_site_tour != "" and run.size() > 0 and mode == "play":
		_debug_site_tour(debug_site_tour.split(",", false))
	_coop_boot()





# True when this launch never sits on the menu: dedicated server, host, debug play, or a crashed run.
func _boot_needs_campaign() -> bool:
	if auto != "" or coop_cmd == "server" or coop_cmd == "host":
		return true
	if debug_tour != "" or debug_bot_days > 0 or debug_shop or debug_warehouse or debug_site_tour != "":
		return true
	if auto == "" and _has_save() and resumes_on_launch(Profile.read_with_backup(run_path)):
		return true
	return false


# Town, player, defenses, and the shader warm-up. Safe to call more than once; the menu calls this on start.
func _ensure_campaign() -> void :
	if _campaign_ready:
		return
	if _campaign_building:
		while _campaign_building:
			await get_tree().process_frame
		return
	_campaign_building = true
	seed(1337)
	world.forest_only = true
	world.swamp_open = false
	world.set_meta("forest_only", true)
	await world.build_async( func(_step, frac):
		if ui:
			ui.set_loading("", 0.35 + frac * 0.45)
		_boot_set_progress(0.35 + frac * 0.45)
	)
	if not world.forest_only:
		ContainerPlacer.place(world)
	env_world = EnvWorld.new()
	add_child(env_world)
	env_world.setup(self)
	await get_tree().physics_frame
	preload("res://scripts/env/td3_dressing.gd").build(world, preload("res://scripts/map/zones_v1.gd").low_quality())
	defenses = FieldDefenses.new()
	defenses.game = self
	add_child(defenses)
	cover_field = DeployableCover.new()
	cover_field.game = self
	add_child(cover_field)
	# The generator and the workbench are not in the world. The forest camp is a fire pit.
	machine = null
	workbench = null
	KeyProps.dress(env_world)
	if debug_bot_days > 0 or debug_tour != "":
		seed(debug_seed)
	else:
		randomize()
	cycle = DayNightCycle.new()
	cycle.lights = WeatherFx.LIGHTS
	cycle.nightfall.connect(_on_nightfall)
	cycle.dawn.connect(_on_dawn)
	add_child(cycle)
	if mode == "menu":
		cycle.running = false
	spawner = NightSpawner.new()
	spawner.pacing_event.connect(_on_loop_pacing)
	add_child(spawner)
	player = Player.new()
	add_child(player)
	player.setup()
	player.add_to_group("player")
	player.apply_look(profile.look)
	if mode == "menu":
		player.visible = false
	await get_tree().process_frame
	world.radiation_entered.connect( func(b): if b == player: player.in_radiation = true)
	world.radiation_exited.connect( func(b): if b == player: player.in_radiation = false)
	audio.setup_v102(self)
	if world.fires.size() > 0:
		for f in world.fires:
			audio.add_fire(f.light.position, -2.0 if f.size > 1 else -8.0)
		embers.position = world.fires[0].light.position + Vector3(0, -0.9, 0)
	_campaign_ready = true
	_campaign_building = false


# Threaded town files, then the build, then a full shader warm-up. The loading screen hides after this.
func _prepare_town() -> void:
	if _town_ready:
		return
	if _town_running:
		while not _town_ready:
			await get_tree().process_frame
		return
	_town_running = true
	await get_tree().process_frame
	if ui:
		ui.set_loading("", 0.02)
	_boot_set_progress(0.02)
	var paths: PackedStringArray = _town_paths()
	for path in paths:
		ResourceLoader.load_threaded_request(path)
	var total: = maxi(paths.size(), 1)
	var done: = 0
	while done < paths.size():
		done = 0
		var i: = 0
		for path in paths:
			var st: = ResourceLoader.load_threaded_get_status(path)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				done += 1
			i += 1
			if i % 40 == 0:
				await get_tree().process_frame
		if ui:
			ui.set_loading("", 0.02 + 0.3 * float(done) / float(total))
		await get_tree().process_frame
	if not _campaign_ready:
		await _ensure_campaign()
	# Proof boots skip the menu zombies so the play shot is not stuck spawning them.
	if OS.get_environment("BJ_PROOF") != "1" or OS.get_environment("BJ_MENU_SHOT") == "1":
		_menu_spawn()
	if ui:
		ui.set_loading("", 0.86)
	await _warm_menu_pipelines()
	# Compile the play-camera forest now so Campaign does not need a second loading screen.
	await _warm_play_forest()
	_town_ready = true
	_town_running = false
	if ui:
		ui.set_loading("", 1.0)


func _town_paths() -> PackedStringArray:
	var out: = PackedStringArray()
	# Forest boot only. Town, village, swamp, and CC0 building packs stay on disk.
	for root in ["res://assets/env/polyhaven", "res://assets/chars"]:
		_collect_res(root, out)
	for extra in [
		"res://assets/anim/player.res",
		"res://assets/anim/zombie.res",
		"res://assets/anim/boss.res",
		"res://assets/ui/splash.png",
	]:
		if ResourceLoader.exists(extra):
			out.append(extra)
	for path in GameAudio.paths():
		if ResourceLoader.exists(path):
			out.append(path)
	return out


func _collect_res(dir: String, out: PackedStringArray) -> void:
	var da: = DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var name: = da.get_next()
	while name != "":
		if not name.begins_with("."):
			var path: = dir.path_join(name)
			if da.current_is_dir():
				_collect_res(path, out)
			else:
				var ext: = name.get_extension().to_lower()
				if ext in ["glb", "gltf", "png", "jpg", "jpeg", "ogg", "wav", "res", "tres", "tscn", "hdr", "webp"]:
					out.append(path)
		name = da.get_next()
	da.list_dir_end()


# Play-camera forest pipelines, spread over frames. Safe to call more than once.
func _warm_play_forest() -> void:
	if bool(get_meta("play_forest_warmed", false)):
		return
	if world == null or camera == null or env == null or player == null:
		return
	set_meta("play_forest_warmed", true)
	var p: Vector3 = player.position
	_frame_camera("play")
	var eye: Vector3 = cam_pos
	var look: Vector3 = cam_target
	if eye.distance_squared_to(look) < 0.0001:
		eye = p + Vector3(6.0, 4.5, 7.0)
		look = p + Vector3(0, 1.4, 0)
	var t0: = Time.get_ticks_msec()
	var dir: Vector3 = look - eye
	var play_view: = Transform3D(Basis.looking_at(dir), eye)
	# Nearby play orbit first, then a wider view so mid/far tree LODs compile too.
	await world.warm_pipelines(play_view, camera.fov, get_viewport(), env, 160.0, true, 8)
	var wide_eye: = p + Vector3(24, 26, 34)
	var wide_look: = p + Vector3(-45, 2, -30)
	var wide_view: = Transform3D(Basis.looking_at(wide_look - wide_eye), wide_eye)
	await world.warm_pipelines(wide_view, camera.fov, get_viewport(), env, 220.0, true, 8)
	print("load: play forest warm-up %d ms" % (Time.get_ticks_msec() - t0))


# Full pipeline warm-up. Runs on the menu and always finishes; gameplay waits for it.
func _warm_menu_pipelines() -> void:
	if OS.get_environment("BJ_PROOF") == "1":
		return
	if world == null or camera == null or env == null:
		return
	var warm_from: Vector3 = menu_eye if menu_view_ready else camera.global_position
	var warm_to: Vector3 = menu_look if menu_view_ready else cam_target
	var dir: Vector3 = warm_to - warm_from
	if dir.length_squared() < 0.0001:
		dir = - camera.global_basis.z
	var warm_view: = Transform3D(Basis.looking_at(dir), warm_from)
	var menu_env: Environment = env.duplicate()
	menu_env.fog_enabled = true
	var warm_t: = Time.get_ticks_msec()
	await world.warm_pipelines(warm_view, camera.fov, get_viewport(), menu_env, World.WARM_MENU_FAR, false, 12)
	print("load: shader warm-up %d ms, ready at %d ms" % [Time.get_ticks_msec() - warm_t, Time.get_ticks_msec()])


func _debug_site_tour(sites: PackedStringArray) -> void :
	Expansions.reset(Expansions.ORDER.duplicate())
	var env: Dictionary = EnvMissions._env(run)
	await get_tree().create_timer(6.0).timeout
	for s in sites:
		if env_world == null or not EnvLayout.SITES.has(s) or mode != "play":
			continue
		if EnvLayout.KEYS.has(s) and not EnvMissions.has_key(run, s):
			if typeof(env.keys) == TYPE_ARRAY:
				env.keys.append(s)
			else:
				env.keys[s] = true
		player.position = EnvLayout.SITES[s].door + Vector3(0, 0, 1.5)
		print("SITE_TOUR enter %s" % s)
		env_world.enter_site(s)
		await get_tree().create_timer(8.0).timeout
		print("SITE_TOUR inside %s %s" % [s, env_world.inside()])
		env_world.leave_site()
		await get_tree().create_timer(6.0).timeout
	print("SITE_TOUR done")



const LOAD_STAGE: = Vector3(0, 0, 3000)


func _show_loading() -> void :
	loading_zombie = Zombie.new()
	add_child(loading_zombie)
	loading_zombie.init_zombie("walker", 1, skins)
	loading_zombie.position = LOAD_STAGE
	loading_zombie.rotation.y = 0.35


	loading_zombie.visible = false
	env.background_color = Color.BLACK
	env.fog_enabled = false
	camera.far = 60
	sun.light_energy = 0.9

	if weather and weather.has_method("restore_flat_sky"):
		weather.restore_flat_sky()
	sun.light_color = Color("ffae74")
	env.ambient_light_energy = 0.55
	env.ambient_light_color = Color("a6c2d8")
	env.tonemap_exposure = 0.9
	cam_pos = LOAD_STAGE + Vector3(0.0, 1.1, 8.5)
	cam_target = LOAD_STAGE + Vector3(0.0, 0.95, 0)
	camera.position = cam_pos
	cam_look = cam_target
	camera.look_at(cam_look)
	ui.clear_loading_place()
	ui.show_screen("loading")



func _place_loading_bar() -> void :
	if loading_zombie == null or camera == null or ui == null or not ui.has_method("place_loading_under"):
		return
	var feet: = loading_zombie.global_position
	if camera.is_position_behind(feet):
		return
	ui.place_loading_under(camera.unproject_position(feet))


func _hide_loading() -> void :
	if loading_zombie:
		loading_zombie.queue_free()
		loading_zombie = null
	if ui:
		ui.hide_boot()
	env.fog_enabled = true
	camera.far = 3000
	if shot_path != "" and OS.get_environment("BJ_FOREST_FRAME") == "" and OS.get_environment("BJ_WAKE_SHOT") == "" and OS.get_environment("BJ_LB_SAMPLE") == "" and OS.get_environment("BJ_CHAR_SHOT") == "":
		get_tree().create_timer(shot_after, true).timeout.connect( func():
			if OS.get_environment("BJ_CREDITS_SHOT") == "1" and ui:
				ui.open_settings("menu")
				if ui.settings_show_tab.is_valid():
					ui.settings_show_tab.call("Credits")
				get_tree().create_timer(0.4, true).timeout.connect( func(): _take_shot(shot_path, true))
			else:
				_take_shot(shot_path, true)
		)
	if menu_shots_dir != "":
		_menu_shot_reel()


var menu_shots_dir: = ""




func _menu_shot_reel() -> void :
	var d: = menu_shots_dir
	var seq: = [[6.0, "01_menu_walkers"], [3.5, "02_after_kick"], [3.0, "03_zombie_down"]]
	for s in seq:
		await get_tree().create_timer(float(s[0]), true, false, false).timeout
		await _take_shot("%s/%s.png" % [d, s[1]], false)
	_on_new_game()
	for s in [[1.0, "04_campaign_sunset_hold"], [1.5, "05_campaign_dusk"], [1.6, "06_campaign_night"], [2.5, "07_difficulty_night"], [2.0, "08_ravens_haze"]]:
		await get_tree().create_timer(float(s[0]), true, false, false).timeout
		await _take_shot("%s/%s.png" % [d, s[1]], false)
	if ui and ui.has_method("_set_difficulty"):
		for k in ["hard", "nightmare"]:
			ui._set_difficulty(k)
			await get_tree().create_timer(0.4, true, false, false).timeout
			await _take_shot("%s/09_difficulty_%s.png" % [d, k], false)
	get_tree().quit()





const MENU_LOAD_SECONDS: = 0.8
const MENU_LOAD_STEPS: = 6

var _boot_started_msec: = 0


func _start_from_menu() -> void :
	if create_in_run:
		_finish_create_in_run()
		return
	await _go_play(_on_start)


func _start_from_difficulty() -> void :
	if mode == "loading":
		return
	await _go_play(_on_start)


func _load_game_from_menu() -> void :
	await _go_play(_on_load_game)


func _via_loading(step: String, then: Callable) -> void :
	# Kept for any leftover callers. Campaign start uses _go_play, with no second loading screen.
	await _go_play(then)


func _go_play(then: Callable) -> void :
	if not _town_ready:
		if ui:
			ui.show_boot_bar()
		await _prepare_town()
		if ui:
			ui.hide_boot()
	then.call()
	if mode == "play" and not run.is_empty():
		# Play-forest warm already ran during the boot title+bar. If a short
		# hitch remains, wait without putting a full loading screen back up.
		await _warm_play_forest()
		if not _maybe_wake_intro():
			ui.show_screen("play")
			_update_hud()


const SETTLE_MIN_MS: = 700
const SETTLE_MAX_MS: = 25000
const SETTLE_CALM_FRAMES: = 12
const SETTLE_CALM_MS: = 70


func _settle_after_load() -> void :
	var t0: = Time.get_ticks_msec()
	var last: = t0
	var calm: = 0
	while Time.get_ticks_msec() - t0 < SETTLE_MAX_MS:
		await get_tree().process_frame
		var now: = Time.get_ticks_msec()
		calm = calm + 1 if now - last < SETTLE_CALM_MS else 0
		last = now
		ui.set_loading("", clampf(0.6 + 0.4 * float(now - t0) / 5000.0, 0.6, 0.97))
		if calm >= SETTLE_CALM_FRAMES and now - t0 >= SETTLE_MIN_MS:
			break
	ui.set_loading("", 1.0)
	print("load settle: %d ms" % (Time.get_ticks_msec() - t0))



func _maybe_wake_intro() -> bool:
	if run.is_empty() or mode != "play" or (coop != null and coop.is_networked()):
		return false
	var story: = StoryDirector.of(self)
	if not story.wake_pending:

		if not StoryState.has_watch(run):
			mode = "intro"
			move_target = null
			ui.show_screen("intro")
			_start_omj_intro(true)
			return true
		return false
	story.wake_pending = false
	mode = "intro"
	move_target = null
	ui.show_screen("intro")
	if OS.get_environment("BJ_WAKE_SHOT") == "1" and shot_path != "":
		get_tree().create_timer(2.6).timeout.connect(func(): _take_shot(shot_path, true))
	var wi: = WakeIntro.new()
	wi.main = self
	wi.finished.connect(_end_wake_intro)
	add_child(wi)
	return true


func _end_wake_intro() -> void :
	if mode != "intro":
		return


	if not run.is_empty() and not StoryState.has_watch(run):
		_start_omj_intro(false)
		return
	_end_omj_intro()


func _start_omj_intro(resumed: bool) -> void :
	var oi: = OmjIntro.new()
	oi.main = self
	oi.skip_pan = resumed
	oi.finished.connect(_end_omj_intro)
	add_child(oi)
	if debug_intro_auto != "":
		_dev_drive_intro(oi)



func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var found := _find_skeleton(c)
		if found:
			return found
	return null


func _on_watch_given() -> void :
	_attach_wrist_watch()
	ui.show_screen("play")
	_update_hud()
	_save_run()


func _attach_wrist_watch() -> void :
	if player == null:
		return
	var sk := _find_skeleton(player)
	if sk == null or sk.get_node_or_null("WristWatch") != null:
		return
	var bone := "RightHand"
	if sk.find_bone(bone) < 0:
		for candidate in ["mixamorig:RightHand", "mixamorig_RightHand"]:
			if sk.find_bone(candidate) >= 0:
				bone = candidate
				break
	var att := BoneAttachment3D.new()
	att.name = "WristWatch"
	att.bone_name = bone
	sk.add_child(att)
	var watch := Node3D.new()
	var case_mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.021
	cm.height = 0.01
	case_mi.mesh = cm
	case_mi.rotation_degrees = Vector3(90, 0, 0)
	watch.add_child(case_mi)
	watch.position = Vector3(0.0, 0.06, 0.02)
	watch.scale = Vector3(0.55, 0.55, 0.55)
	att.add_child(watch)



func _dev_drive_intro(oi: OmjIntro) -> void :
	var steps: = 0
	while is_instance_valid(oi) and steps < 12:
		await get_tree().create_timer(debug_intro_step).timeout
		if not is_instance_valid(oi):
			return
		oi.dev_advance(debug_intro_auto)
		steps += 1


func _end_omj_intro() -> void :
	if mode != "intro":
		return
	mode = "play"
	if debug_intro_auto != "" and shot_out != "":
		get_tree().create_timer(6.0).timeout.connect( func(): _take_shot("%s/intro_play_hud.png" % shot_out, true))
	player.visible = true
	ui.show_screen("play")
	_frame_camera("play")
	_update_hud()
	# Later forest beats start only after the eyes-open wake and the Q&A.
	ForestStory.begin_after_opening(self)


const BOOT_TITLE_MS: = 5000
const BOOT_BAR_FLASH_MS: = 1200


func _web_loader_handoff() -> void :
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.bjGameReady) { window.bjGameReady(); }", true)


func _boot_set_progress(frac: float) -> void :
	if ui:
		ui.set_loading("", frac)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.bjSetProgress) { window.bjSetProgress(%s); }" % snapped(frac, 0.01), true)


func _finish_boot_overlay() -> void :
	if OS.has_feature("web"):
		_boot_set_progress(1.0)
		_web_loader_handoff()
		if ui:
			ui.hide_boot()
		return
	var held: = Time.get_ticks_msec() - _boot_started_msec
	if held < BOOT_TITLE_MS:
		await get_tree().create_timer(float(BOOT_TITLE_MS - held) / 1000.0).timeout
	if ui:
		ui.show_boot_bar()
		ui.set_loading("", 1.0)
	await get_tree().create_timer(float(BOOT_BAR_FLASH_MS) / 1000.0).timeout
	if ui:
		ui.hide_boot()


func _update_loading(delta: float) -> void :
	if loading_zombie == null:
		return
	loading_zombie.play("walk", 0.8)
	loading_zombie.update_visuals(delta)


func _build_world() -> void :
	weather = WeatherFx.new()
	weather.game = self
	add_child(weather)
	weather.build()
	env = weather.env
	sun = weather.sun
	rain = weather.rain


	flood = SpotLight3D.new()
	flood.light_color = Color("d6deff")
	flood.light_energy = 0
	flood.spot_range = 45
	flood.spot_angle = 55
	add_child(flood)

	muzzle = OmniLight3D.new()
	muzzle.light_color = Color("ffc36b")
	muzzle.omni_range = 8
	muzzle.light_energy = 0
	add_child(muzzle)

	camera = Camera3D.new()
	camera.fov = float(Platform.merge_look_settings(profile.settings).fov) if profile else Platform.FOV_DEFAULT
	camera.far = 3000
	add_child(camera)
	camera.make_current()


func _connect_ui() -> void :
	ui.start_pressed.connect(_start_from_menu)
	ui.look_step.connect(_on_look_step)
	ui.name_changed.connect( func(t): profile.player_name = t;profile.save())
	ui.new_run_pressed.connect( func(): player.avatar.revive();_enter_menu())
	ui.weapon_pressed.connect(_select_weapon)
	ui.reload_pressed.connect(_start_reload)
	ui.fire_pressed.connect(_fire_nearest)
	ui.defense_pressed.connect(_build_defense)

	ui.interact_pressed.connect(_interact)
	ui.chat_pressed.connect(_on_touch_chat)
	ui.craft_pressed.connect(_on_touch_craft)
	ui.ping_pressed.connect(_on_touch_ping)
	ui.jump_pressed.connect(_on_touch_jump)
	ui.crouch_pressed.connect(_on_touch_crouch)
	ui.emote_pressed.connect(_on_touch_emote)
	ui.emote_chosen.connect(_on_touch_emote_chosen)
	ui.sprint_pressed.connect(_on_touch_sprint)
	ui.radio_pressed.connect( func(): _open_board())
	ui.eat_pressed.connect(_coop_eat)
	ui.medicine_pressed.connect(_coop_use_medicine)
	ui.new_game_pressed.connect(_on_new_game)
	ui.load_game_pressed.connect(_load_game_from_menu)
	ui.confirm_new_pressed.connect(_on_confirm_new)
	ui.restore_backup_pressed.connect(_on_restore_backup_pressed)
	ui.difficulty_chosen.connect(_start_from_difficulty)
	ui.back_to_menu_pressed.connect(_enter_menu)
	ui.settings_pressed.connect(_on_settings_pressed)
	ui.resume_pressed.connect(_resume)
	ui.quit_to_menu_pressed.connect(_quit_to_menu)
	ui.setting_changed.connect(_on_setting)
	if ui.has_signal("input_mode_chosen"):
		ui.input_mode_chosen.connect(_on_input_mode_chosen)
	ui.google_pressed.connect(_on_google)
	ui.host_loopback_pressed.connect(_on_host_loopback)
	ui.host_lan_pressed.connect(_on_host_lan)
	ui.join_coop_pressed.connect(_on_join_coop)
	ui.quick_join_pressed.connect(_on_quick_join)
	ui.private_create_pressed.connect(_on_private_create)
	ui.private_join_pressed.connect(_on_private_join)
	ui.private_play_pressed.connect(_on_private_play)
	ui.dev_menu = coop_dev_menu
	ui.kick_player.connect(_on_mod_kick)
	ui.ban_player.connect(_on_mod_ban)
	ui.vote_kick_player.connect(_on_mod_vote_kick)
	ui.vote_cast.connect(_on_mod_vote_cast)
	ui.add_friend_by_code_pressed.connect(_on_add_friend_by_code)
	ui.add_friend_from_list_pressed.connect(_on_add_friend_from_list)
	ui.favorite_requested.connect(_on_favorite_requested)




static func dev_args() -> PackedStringArray:
	return OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()


func _parse_args() -> void :
	for a in dev_args():
		if a.begins_with("--auto="):
			auto = a.substr(7)
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--intro-auto="):
			debug_intro_auto = a.substr(13)
		elif a.begins_with("--intro-step="):
			debug_intro_step = float(a.substr(13))
		elif a == "--wake":
			debug_wake = true
		elif a.begins_with("--menu-shots="):
			menu_shots_dir = a.substr(13)
		elif a.begins_with("--after="):
			shot_after = float(a.substr(8))
		elif a.begins_with("--out="):
			shot_out = a.substr(6)
		elif a.begins_with("--shots="):
			for entry in a.substr(8).split(","):
				var p: = entry.split(":")
				shots.append({"name": p[0], "day": int(p[1]), "phase": p[2], "t": float(p[3])})
		elif a.begins_with("--phase="):
			shot_phase = a.substr(8)
		elif a.begins_with("--speed="):
			Engine.time_scale = float(a.substr(8))
		elif a.begins_with("--teleport="):
			debug_teleport = a.substr(11)
		elif a.begins_with("--record="):
			record_path = a.substr(9)
		elif a.begins_with("--weather="):
			debug_weather = a.substr(10)
		elif a.begins_with("--day="):
			debug_day = int(a.substr(6))
		elif a.begins_with("--zone="):
			debug_zone = a.substr(7)
		elif a.begins_with("--drag="):

			var d: = a.substr(7).split(",")
			debug_drags.append({"pos": Vector2(float(d[0]), float(d[1])), "dx": float(d[2]), "t": float(d[3])})
		elif a.begins_with("--click="):


			var c: = a.substr(8).split(",")
			debug_clicks.append({"pos": Vector2(float(c[0]), float(c[1])), "t": float(c[2]), "hold": float(c[3]) if c.size() > 3 else 0.0})
		elif a.begins_with("--pause-at="):
			debug_pause_at = float(a.substr(11))
		elif a == "--god":
			debug_god = true
		elif a.begins_with("--sweep="):
			for field in a.substr(8).split(","):
				for i in Wardrobe.COUNTS[field]:
					sweep.append([field, i])
		elif a.begins_with("--face="):
			debug_face = a.substr(7)
		elif a.begins_with("--eat-at="):
			debug_eat_at = float(a.substr(9))
		elif a.begins_with("--walk="):

			var w: = a.substr(7).split(",")
			debug_walk = Vector2(float(w[0]), float(w[1]))
			debug_walk_t = float(w[2])
		elif a.begins_with("--difficulty="):
			debug_difficulty = a.substr(13)
		elif a == "--radio-found":
			debug_radio_found = true
		elif a.begins_with("--mission="):
			debug_mission = a.substr(10)
		elif a == "--near-radio":
			debug_near_radio = true
		elif a == "--at-bag":
			debug_at_bag = true
		elif a == "--at-mission":
			debug_at_mission = true
		elif a.begins_with("--radio-spot="):
			debug_radio_spot = int(a.substr(13))
		elif a == "--shop":
			debug_shop = true
		elif a == "--warehouse":
			debug_warehouse = true
		elif a.begins_with("--warehouse-leave="):
			debug_warehouse_leave = float(a.substr(18))
		elif a.begins_with("--give="):
			debug_give = a.substr(7)
		elif a.begins_with("--barricade="):
			debug_barricade = float(a.substr(12))
		elif a.begins_with("--save="):
			debug_save = a.substr(7)
		elif a == "--bot":
			debug_bot_days = maxi(debug_bot_days, 99999)
		elif a.begins_with("--bot-grant="):
			debug_bot_grant = int(a.substr(12))
		elif a.begins_with("--seed="):
			debug_seed = int(a.substr(7))
		elif a.begins_with("--tour="):
			debug_tour = a.substr(7)
		elif a.begins_with("--site-tour="):
			debug_site_tour = a.substr(12)
		elif a.begins_with("--bot-seconds="):
			debug_bot_seconds = float(a.substr(14))
		elif a.begins_with("--bot-target="):
			debug_bot_target = int(a.substr(13))
		elif a.begins_with("--bot-days="):
			debug_bot_days = int(a.substr(11))
		elif a.begins_with("--cash="):
			debug_cash = int(a.substr(7))
		elif a.begins_with("--spent="):
			debug_spent = int(a.substr(8))
		elif a.begins_with("--snaps="):

			for entry in a.substr(8).split(","):
				snaps.append({"name": entry.get_slice(":", 0), "t": float(entry.get_slice(":", 1))})
		elif a == "--fight":
			debug_fight = true
		elif a.begins_with("--cam="):
			var c: = a.substr(6).split(",")
			cam_offset = Vector3(float(c[0]), float(c[1]), float(c[2]))
			_cam_arg = true


func _on_resize() -> void :
	if player:
		_frame_camera(mode if mode in ["menu", "create"] else "play")




func _new_run() -> void :
	run = {
		"day": 1, "hp": _max_hp(), "hunger": 100.0, 
		"ammo_clip": 0, "ammo_reserve": 0, "items": {"wood": 1, "scrap": 1, "fuel": 2}, "food": 1, "medicine": 0, "loot_searched": {}, 
		"lvl": {"pistol_dmg": 0, "clip": 0, "barricade": 0}, 
		"melee": "bat", "melee_owned": ["bat"], "pistol_owned": false, 
		"gun": "pistol", "guns": [], "clips": {}, "ammo": {}, "grenades": 0, "molotovs": 0, "smoke_bombs": 0, "armor": 0.0, 
		"attachments": {}, "covers": [], "late_keys": [], "level_rewards_granted": [], 
		"upgrades": {}, "difficulty": debug_difficulty if debug_difficulty != "" else ui.difficulty, 
		"radio_found": false, "missions": [], "mission": {}, "bag": {}, 
		"weather": "", "phase": "day", "phase_t": 0.0, 
		"weapon": "melee", "reloading": 0.0, "fire_cd": 0.0, "kills": 0, "night_kills": 0, 
	}
	RadMachine.ensure(run)
	LateLock.ensure_defaults(run)
	LevelRewards.ensure_defaults(run)
	profile.start_fresh()
	if debug_cash >= 0:
		profile.coins = debug_cash


	if profile.meta_pistol_unlocked():
		run.guns = ["pistol"]
		run.pistol_owned = true
		run.gun = "pistol"
		run.weapon = "pistol"
		run.clips["pistol"] = int(ShopStock.gun_stat(run, "pistol", "clip"))
		run.ammo_clip = int(run.clips.pistol)
	profile.save()
	_delete_save()



func _gun() -> String:
	var st: = _combat_run()
	var g: String = str(st.get("gun", "pistol"))
	var owned: Array = ShopStock.owned_guns(st)
	return g if owned.has(g) or owned.is_empty() else owned[0]


func _clip_size() -> int:
	var st: = _combat_run()
	var g: = _gun()
	var base: = int(ShopStock.gun_stat(st, g, "clip"))
	var lvl: Dictionary = st.get("lvl", {}) if typeof(st.get("lvl", null)) == TYPE_DICTIONARY else {}
	return base + (int(lvl.get("clip", 0)) * 4 if g == "pistol" else 0)


func _gun_dmg() -> int:
	return maxi(1, roundi(ShopStock.gun_stat(run, _gun(), "dmg")))


func _clip() -> int:
	var st: = _combat_run()
	return int(st.get("ammo_clip", 0)) if _gun() == "pistol" else int(st.get("clips", {}).get(_gun(), 0))


func _set_clip(n: int) -> void :
	var st: = _combat_run()
	if _gun() == "pistol":
		st["ammo_clip"] = n
	else:
		var clips: Dictionary = st.get("clips", {})
		clips[_gun()] = n
		st["clips"] = clips


func _reserve() -> int:
	var kind: String = ShopStock.GUNS[_gun()].ammo
	var st: = _combat_run()
	return int(st.get("ammo_reserve", 0)) if kind == "pistol" else int(st.get("ammo", {}).get(kind, 0))


func _set_reserve(n: int) -> void :
	var kind: String = ShopStock.GUNS[_gun()].ammo
	var st: = _combat_run()
	if kind == "pistol":
		st["ammo_reserve"] = n
	else:
		var ammo: Dictionary = st.get("ammo", {})
		ammo[kind] = n
		st["ammo"] = ammo


func _combat_melee_id() -> String:
	var st: = _combat_run()
	var melee_id: = str(st.get("melee", ""))
	if melee_id == "" and not run.is_empty():
		melee_id = str(run.get("melee", "bat"))
	return melee_id if MELEE.has(melee_id) else "bat"


func _melee_dmg() -> int:
	return int(MELEE[_combat_melee_id()].dmg)


func _frame_camera(which: String) -> void :
	if which != "menu" and world and bool(world.get_meta("menu_logs_hidden", false)):
		for n in world.find_children("LogSeat*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = true
		world.set_meta("menu_logs_hidden", false)
	var p: = player.position if player else Vector3.ZERO
	if which == "menu" and menu_forest and _menu_forest_view():
		var drift_f: = Vector3(0, sin(elapsed * 0.09) * 0.03, 0) + menu_right * cos(elapsed * 0.11) * 0.05
		drift_f -= menu_fwd * 0.06 * menu_cam_kick * menu_cam_kick
		drift_f += Vector3(0, 0.03, 0) * menu_cam_kick * menu_cam_kick

		var pf: = _menu_push_frac()
		var push: = (menu_fwd - menu_right * MENU_PUSH_LEFT).normalized() * menu_push_dist * pf
		var shake: = Vector3.ZERO
		var aim: = Vector3.ZERO
		if menu_shake > 0.001:
			var amp: = MENU_SHAKE_AMP * menu_shake * menu_shake * (0.35 if ui and ui.reduced_flash else 1.0)
			shake = (menu_right * sin(elapsed * 83.0) + Vector3.UP * cos(elapsed * 71.0) * 0.8 + menu_fwd * sin(elapsed * 59.0) * 0.4) * amp
			aim = (menu_right * cos(elapsed * 97.0) + Vector3.UP * sin(elapsed * 89.0)) * amp * 2.2
		cam_pos = menu_eye + drift_f + push + shake
		cam_target = menu_look + drift_f + push + shake + aim - menu_right * MENU_PUSH_TURN * pf
	elif which == "menu":

		var gate: = world.get_gate_point()
		var mid: = gate + Vector3(0, World.WINDOW_SILL + World.WINDOW_H * 0.5, 0)
		var eye: = gate + Vector3(0, 1.45, 0)
		var drift: = Vector3(0, sin(elapsed * 0.09) * 0.03, cos(elapsed * 0.11) * 0.05)

		drift += Vector3(-0.05, 0.03, 0.04) * menu_cam_kick * menu_cam_kick
		cam_pos = Vector3(mid.x - MENU_CAM_BACK, eye.y, mid.z) + drift
		cam_target = Vector3(mid.x + 1, eye.y, mid.z) + drift
	elif which == "create":


		var cvs: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
		var pose: Array = CreateFraming.create_camera(p, CreateFraming.is_portrait(cvs))
		cam_pos = pose[0]
		cam_target = pose[1]
	else:
		# Forest story cutscene writes forest_cam as [eye, look] and owns the camera.
		if has_meta("forest_cam"):
			var story_pose: Array = get_meta("forest_cam")
			cam_pos = story_pose[0]
			cam_target = story_pose[1]
		else:
			cam_pos = p + Platform.orbit_offset(cam_offset, cam_yaw, cam_pitch)
			var look: = Vector3(2, 0, -0.5)
			var vs: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
			if vs.y > vs.x:

				look = Vector3(0.35, 0, -0.1)
			cam_target = p + Platform.orbit_offset(look, cam_yaw, cam_pitch)
			# Follow eye: orbit behind the back, then shorten for trees/solids.
			# The arm keeps a minimum length so it cannot collapse into the body.
			cam_pos = _camera_clear(p + Vector3(0, EnvCamClamp.PIVOT_HEIGHT, 0), cam_pos)
			if play_cam_kick > 0.0 and not ui.reduced_flash:
				var k: = play_cam_kick * play_cam_kick * 0.12
				var jolt: = Vector3(sin(elapsed * 91.0), cos(elapsed * 77.0), sin(elapsed * 63.0)) * k
				cam_pos += jolt
				cam_target += jolt * 0.5



func _menu_cam_box() -> AABB:
	var gate: = world.get_gate_point()
	var lo: = Vector3(gate.x - MENU_CAM_BACK - 0.05, gate.y + 1.45 - 0.03, gate.z - 0.05)
	var hi: = Vector3(gate.x - MENU_CAM_BACK, gate.y + 1.45 + 0.06, gate.z + 0.09)
	return AABB(lo, hi - lo).grow(0.1)



func _update_menu_cull() -> void :
	var want: = false
	var box: = AABB()
	if mode == "menu" and world and world.menu_breach.size() > 0 and world.menu_breach[0].visible:
		box = _menu_cam_box()
		want = box.has_point(camera.position)
	if want == menu_cull.active:
		return
	if want:
		menu_cull.apply(world, world.menu_aperture(), box)
	else:
		menu_cull.restore()


func _max_hp() -> float:
	return Profile.max_hp_for(profile.level())


func _update_hud() -> void :
	_update_moderation_ui()
	if run.is_empty():
		return
	run.is_night = cycle.phase == "night"
	ItemModels.set_run(run)
	if player and player.avatar and player.avatar.weapon:
		ItemModels.sync_weapon_light(player.avatar.weapon, run.is_night)
	WornVisuals.set_run(run, player)
	WornVisuals.refresh(player)
	ui.update_hud({
		"title": Season.title(run.day, cycle.phase), 
		"stage": Progression.headline(run), 
		"hint": _forest_or_guide_hint(), 
		"radio_found": run.get("radio_found", false) and not world.forest_only, "jobs_open": Missions.available(run.day), 
		"clock": "%d:%02d to %s" % [int(cycle.length() - cycle.t) / 60, int(cycle.length() - cycle.t) % 60, "dawn" if cycle.phase == "night" else "night"], 
		"hp": run.hp, "max_hp": _max_hp(), "hunger": run.hunger, "money": profile.coins, 
		"day": run.day, "clip": _clip(), "reserve": _reserve(), "reloading_flag": 1 if run.reloading > 0 else 0, 
		"weight": Carry.weight(run), "weight_limit": Carry.LIMIT, 
		"level": profile.level(), "xp": profile.xp - Profile.xp_to_reach(profile.level()), 
		"xp_next": Profile.xp_to_reach(profile.level() + 1) - Profile.xp_to_reach(profile.level()), "food": LootFlow.edible_count(run), 
		"medicine": run.medicine + Carry.count(run, "bandages"), 
		"ammo_text": "Reloading" if run.reloading > 0 else "%d/%d · %d" % [_clip(), _clip_size(), _reserve()], 
		"weapon": run.weapon, "pistol_owned": not ShopStock.owned_guns(run).is_empty(), 
		"gun_name": ShopStock.GUNS[_gun()].name, "grenades": run.grenades, "molotovs": run.molotovs, "smoke_bombs": int(run.get("smoke_bombs", 0)), "armor": run.armor, 
		"melee_name": MELEE[run.melee].name, 
		"goal_text": Progression.goal_text(profile.coins), 
	})
	HudLive.sync(self)
	ui.minimap.player_pos = _outside_pos()
	ui.minimap.player_yaw = player.rotation.y
	var zs: PackedVector3Array = []
	for z in zombies:
		if not z.dead and not z.has_meta("warehouse") and not z.has_meta("env_site"):
			zs.append(z.position)
	ui.minimap.zombie_positions = zs
	ui.minimap.queue_redraw()




func _enter_create() -> void :
	mode = "create"
	player.visible = true
	world.set_menu_breach(false)
	player.apply_look(profile.look)
	player.position = world.get_spawn_point()
	player.rotation = Vector3(0, 0.5, 0)
	_clear_zombies()
	light_state = "day"
	ui.render_create(profile)
	ui.show_screen("create")
	_frame_camera("create")



	camera.position = cam_pos
	cam_look = cam_target
	camera.look_at(cam_look)




func _on_story_step(s: String) -> void :
	if s == "go_to_camp" or mode != "play" or run.is_empty() or bool(run.get("look_chosen", false)):
		return
	if coop != null and coop.is_networked():
		return
	_enter_create_in_run.call_deferred()


func _enter_create_in_run() -> void :
	if mode != "play" or run.is_empty():
		return
	create_in_run = true
	_create_return = [player.position, player.rotation]
	if cycle:
		cycle.running = false
	mode = "create"
	player.visible = true
	move_target = null
	ui.render_create(profile)
	ui.show_screen("create")
	_frame_camera("create")
	camera.position = cam_pos
	cam_look = cam_target
	camera.look_at(cam_look)


func _finish_create_in_run() -> void :
	create_in_run = false
	run["look_chosen"] = true
	player.apply_look(profile.look)
	if _create_return.size() == 2:
		player.position = _create_return[0]
		player.rotation = _create_return[1]
	_create_return = []
	mode = "play"
	if cycle:
		cycle.running = true
	ui.show_screen("play")
	_frame_camera("play")
	_save_run()
	_update_hud()


func _on_look_step(field: String, dir: int) -> void :
	profile.look = Wardrobe.step(profile.look, field, dir)
	profile.save()
	player.apply_look(profile.look)
	ui.render_create(profile)



func _run_sweep(delta: float) -> void :
	if sweep.is_empty():
		return
	sweep_t -= delta
	if sweep_t > 0:
		return
	sweep_t = 1.2
	var s: Array = sweep.pop_front()
	profile.look[s[0]] = s[1]
	player.apply_look(profile.look)
	ui.render_create(profile)
	await get_tree().process_frame
	await get_tree().process_frame
	_take_shot("%s/look-%s-%d.png" % [shot_out, s[0], s[1]], sweep.is_empty())


func _woods_spawn() -> Vector3:
	return Omj.MENU_CAMP


func _in_forest(p: Vector3) -> bool:
	return Expansions.REGIONS["forest"].has_point(Vector2(p.x, p.z))


func _saved_school_passed() -> bool:
	if not FileAccess.file_exists(run_path) and not FileAccess.file_exists(run_path + ".bak"):
		return false
	var d: Variant = Profile.read_with_backup(run_path)
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var saved: Variant = d.get("run", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return false
	return bool(saved.get("school_passed", false))


func on_school_passed() -> void:
	if run.is_empty() or bool(run.get("school_passed", false)):
		return
	run["school_passed"] = true
	_save_run()


func _on_start() -> void :
	player.apply_look(profile.look)
	_new_run()
	player.position = _woods_spawn()
	player.position.y = 0.0
	if StoryState.has_watch(run):
		_attach_wrist_watch()
	player.rotation = Vector3(0, - PI / 4, 0)
	cycle.start_day()

	cycle.t = DayNightCycle.DAY_SECONDS * 0.1
	_enter_play()




func _enter_play() -> void :
	_drop_warehouse()
	mode = "play"
	player.visible = true
	world.set_menu_breach(false)
	_clear_zombies()
	loot._restore_loot_state()
	cycle.running = true
	ui.show_screen("play")
	_frame_camera("play")
	_ensure_mission_fields()
	_place_run_props()
	defenses.rebuild()
	if cover_field:
		cover_field.rebuild()

	RadMachine.ensure(run)
	if env_world:
		env_world.on_run_ready()
	if machine:
		machine._rebuild_bolt_ons()
	_spawn_roamers()
	preload("res://scripts/map/forest_path.gd").ensure_play(self)
	preload("res://scripts/map/tree_colliders.gd").ensure(self)
	var story: = StoryDirector.of(self)
	if not story.step_changed.is_connected(_on_story_step):
		story.step_changed.connect(_on_story_step)
	story.on_run_ready()
	# Forest story v1: wake, pistol choice, generator, radio parts, tower repair.
	ForestStory.attach(self)
	_update_hud()



func _spawn_roamers() -> void :
	if cycle.phase != "day":
		return
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash([debug_seed if debug_bot_days > 0 else randi(), run.day])
	var nav_map: = get_world_3d().navigation_map
	var points: = Roamers.pick_points(rng)
	if env_world:
		points = EnvExtras.mix_roamers(points, rng)
	for i in points.size():
		var at: = NavigationServer3D.map_get_closest_point(nav_map, points[i])
		var z: = _spawn_at("runner" if i % 5 == 4 else "walker", at)
		z.set_meta("roam", true)
		z.set_meta("home", at)
	print("roamers: %d out on day %d" % [points.size(), run.day])


func _on_nightfall() -> void :
	audio.play("night_start", null, -4, 0.0)
	audio.play("siren", null, -3, 0.0)
	run.weather = Season.night_weather(run.day)
	if debug_weather != "":
		run.weather = debug_weather
	run.night_kills = 0
	for z in zombies:
		if not z.dead and z.has_meta("roam") and not z.has_meta("warehouse") and not z.has_meta("env_site"):
			z.kill()
	spawner.begin(run.day, _outside_pos(), run.weather, get_world_3d().navigation_map, _loop_seated_count())
	ui.toast("Night %d · %s" % [run.day, NightSpawner.forecast(run.day)])
	if spawner.elites_left > 0 and audio:
		audio.play("elite_night", null, -2, 0.0)
	print("night: day=%d anchor=%s weather=%s queued=%d" % [run.day, player.position, run.weather, spawner.queue.size()])
	_update_hud()


func _on_dawn() -> void :
	audio.play("day_start", null, -6, 0.0)
	var freed: = 0
	for z in zombies:
		if not z.dead and not z.has_meta("warehouse") and not z.has_meta("env_site"):
			z.kill()
			freed += 1
	spawner.queue.clear()
	var nights: int = run.day
	services.achieve("first_night")
	for n in [5, 10, 25, 50]:
		if nights >= n:
			services.achieve("nights_%d" % n)
	if nights % 10 == 0:
		services.achieve("first_boss")
	if run.weather == "fog":
		services.achieve("fog_night")
	services.submit_nights(nights)
	services.survived_night(run, nights)
	run.day += 1
	Season.apply(run)
	if env_world:
		env_world.on_dawn()
	run.weather = ""
	profile.tutorial_done = true
	profile.best_day = maxi(profile.best_day, run.day)
	profile.save()
	_save_run()
	services.upload()
	ui.flash_banner("Day %d" % run.day)
	_mission_dawn()
	loot._restore_loot_state()
	_spawn_roamers()
	print("dawn: freed=%d day=%d kills=%d" % [freed, run.day, run.night_kills])
	_update_hud()



func _edge_proximity() -> float:

	return clampf(1.0 - EnvWorld.edge_distance(player.position) / 30.0, 0.0, 1.0)


func _update_survival(delta: float) -> void :
	if debug_god:
		run.hp = _max_hp()
		run.hunger = 100.0
	if debug_fight and _is_night():
		fight_timer -= delta
		if fight_timer <= 0 and run.reloading <= 0:
			fight_timer = 0.5
			for z in zombies:
				if not z.dead and z.position.distance_to(player.position) < 14:
					run.fire_cd = 0
					_attack(z, z.impact_point())
					break
	run.hunger = maxf(0, run.hunger - delta * HUNGER_PER_SECOND)
	if run.hunger <= 0:
		run.hp -= delta * STARVE_HP_PER_SECOND * Difficulty.hazard_mult(run)
		if run.hp <= 0:
			_die("starved")
			return
	if run.hp < _max_hp():
		run.hp = minf(float(_max_hp()), run.hp + delta * Difficulty.fed_regen(run.hunger))

	var sheltered: = warehouse != null or (env_world != null and env_world.inside())
	var burn: = 0.0 if sheltered else World.dead_zone_damage(player.position)
	player.in_dead_zone = burn > 0
	var depth: = 0.0 if sheltered else world.dead_zone_depth(player.position)

	if burn < World.DEAD_ZONE_DAMAGE:
		depth = minf(depth, 0.25 if burn > 0 else 0.0)
	var near: = clampf((depth * 45.0 + 30.0) / 30.0, 0.0, 1.0) if depth > 0 else (0.0 if sheltered else _edge_proximity())

	var smoke: = 0.7 if machine and machine.in_smoke else 0.0
	audio.set_geiger(maxf(maxf(near, depth), smoke), delta)
	ui.set_radiation_tint(maxf(near * 0.35 + depth * 0.5, smoke * 0.45))
	if depth > 0 and not warned_edge:
		warned_edge = true
		ui.flash_banner("Store road: the radiation burns slowly. Keep moving" if burn < World.DEAD_ZONE_DAMAGE else "Lethal radiation. Turn back")
	elif depth == 0 and near < 0.2:
		warned_edge = false

	if not sheltered and world != null and world.map_zones != null:
		world.map_zones.tick_gas(self, delta)
	if player.in_dead_zone:


		if not debug_god:
			run.hp -= delta * burn * Difficulty.hazard_mult(run)
		rad_tick -= delta
		if rad_tick <= 0:
			rad_tick = 1.0
			ui.hurt_flash()
		if run.hp <= 0:
			_die("radiation")
	elif player.in_radiation:

		rad_tick -= delta
		if rad_tick <= 0:
			rad_tick = World.RADIATION_TICK
			if not debug_god:
				run.hp -= World.RADIATION_DAMAGE
			ui.hurt_flash()
			if run.hp <= 0:
				_die("radiation")
	else:
		rad_tick = 0.0


func _spawn_zombie(type: String) -> void :
	var z: = Zombie.new()
	add_child(z)
	z.init_zombie(type, run.day, skins)
	z.hp = Difficulty.zombie_hp(z.hp, run)
	if spawner and spawner.take_elite(type):
		z.hp = NightSpawner.elite_hp(type, run.day, run)
		z.set_meta("elite", true)
		z.set_meta("elite_pay", NightSpawner.elite_pay(type, run.day))
		if z.body and z.body.has_method("set_tint"):
			z.body.set_tint(Color(1.15, 0.85, 0.35))
	z.position = spawner.pick_point(_outside_pos())

	if machine and cycle.phase == "night" and type != "boss":
		machine.assign(z)
		if z.has_meta("hunt_machine"):
			z.position = machine.spawn_point(get_world_3d().navigation_map)
	if type == "boss":
		audio.play("boss_roar", null, 2, 0.03)
	zombies.append(z)


func _update_zombies(delta: float) -> void :
	if create_in_run:
		return
	zombie_updates += 1
	var night: bool = mode == "play" and cycle.phase == "night"

	if mode == "play" and world != null and world.map_zones != null:
		world.map_zones.tick_guards(self)
	_ai_frame += 1
	if night:
		var live: = 0
		for z2 in zombies:
			if not z2.dead and not z2.has_meta("warehouse"):
				live += 1
				if live >= LoopTuning.LIVE_ZOMBIE_CAP:
					break
		var type: = "" if live >= LoopTuning.LIVE_ZOMBIE_CAP else spawner.poll(delta, _outside_pos(), cycle.t)
		if type != "":
			_spawn_zombie(type)
	var pp: = _prey_position()
	var pp_world: = pp
	var nav_map: = get_world_3d().navigation_map
	if mode == "menu":
		_menu_runner_tick(delta)
	for i in range(zombies.size() - 1, -1, -1):
		var z: = zombies[i]
		pp = _prey_player(z.position).position if z.has_meta("env_site") else pp_world
		if z.update_visuals(delta):
			z.queue_free()
			zombies.remove_at(i)
			continue
		if not z.dead:
			var groan: float = z.get_meta("groan", 1.0 + randf() * 6.0) - delta
			if groan <= 0:
				audio.play("zombie_groan", z.position + Vector3.UP, -14.0 if mode == "menu" else -4.0, 0.15)
				groan = 4.0 + randf() * 8.0
			z.set_meta("groan", groan)
		if mode == "menu" and not z.dead:
			if z.has_meta("assault"):
				continue
			if z.has_meta("bg_dir"):
				_menu_bg(z, delta)
			continue


		if mode == "play" and not z.dead and absf(pp.y - z.position.y) > 2.5 and not (night and machine and machine.hunting(z)):
			continue

		if not night and mode == "play" and not z.dead and z.has_meta("roam"):
			var state: = Roamers.tick(z, delta, pp, nav_map, NEST_WAKE_RANGE)
			if state == "notice":
				audio.play("zombie_groan", z.position + Vector3.UP, 2.0, 0.1)
			if state != "chase":
				continue

		if z.dead or ( not night and not (z.has_meta("nest") and mode == "play" and z.position.distance_to(pp) < NEST_WAKE_RANGE)):
			continue

		var target: = world.get_gate_point() if warehouse and not z.has_meta("warehouse") else pp

		var on_machine: bool = night and machine and machine.hunting(z) and z.position.distance_to(pp) > 5.0
		if on_machine:
			target = machine.position
		if z.type == "spitter":
			_update_spitter(z, delta, target, nav_map)
			continue
		var reach: = AttackRules.reach(z.type, z.t.height)
		if z.windup_t > 0:

			if z.stagger <= 0:
				z.windup_t -= delta
			if z.windup_t <= 0:
				z.attack_ring.visible = false
				z.attack_cd = 1.4
				audio.play("zombie_attack", z.position, 0)
				if on_machine:
					if z.position.distance_to(machine.position) < reach + 1.6:
						machine.damage(z.t.player_dmg * 1.5)
				elif AttackRules.connects(z.position, pp, reach) and not debug_god:
					var victim: = _prey_player(z.position)
					_hurt_player(victim, Difficulty.zombie_dmg(z.t.player_dmg * _fog_mult(), run))
					if victim == player:
						ui.hurt_flash()
						if run.hp <= 0:
							_die(_attack_cause())
							return
			continue
		var pursuit: = target
		if z.type == "runner" and z.position.distance_to(target) > 6:
			var toward: = target - z.position
			pursuit += Vector3( - toward.z, 0, toward.x).normalized() * (3 if z.get_instance_id() % 2 == 0 else -3)
		var far_ai: = z.position.distance_squared_to(pp) > 324.0
		if far_ai and (i + _ai_frame) % 3 != 0:
			z.play("walk", z.t.speed / 1.1)
			continue
		var dist: = z.steer(pursuit, delta, nav_map)

		if dist > (reach + 1.3 if on_machine else reach):
			z.play("walk", z.t.speed / 1.1)
			z.attack_cd = minf(z.attack_cd, 0.4)
		else:
			z.play("walk", 0.0)
			z.attack_cd -= delta
			if z.attack_cd <= 0:
				z.warn_attack(reach, AttackRules.windup(z.type))


func _clear_zombies() -> void :
	for z in zombies:
		if z:
			z.queue_free()
	zombies.clear()
	if spawner:
		spawner.queue.clear()



const ENV_DEATHS: = ["starved", "radiation", "cold", "lightning", "drowned"]


func _die(cause: String) -> void :
	if _is_downed(player) or mode == "dead":
		return
	if cause in ENV_DEATHS:
		_finish_death(cause)
		return

	if _loop_seated_count() <= 1:
		_finish_death(cause)
		return
	_enter_downed(player, cause)


func _finish_death(cause: String) -> void :
	run["downed"] = false
	run["downed_left"] = 0.0
	audio.play("player_death", null, 0, 0.02)
	audio.play("death_sting", null, -2, 0.0)
	print("died: cause=%s day=%d phase=%s t=%.0f" % [cause, run.day, cycle.phase, cycle.t])
	if bot:
		bot.stats.deaths += 1
		bot.note("DIED cause=%s at %s" % [cause, player.position])
	if not Difficulty.one_life(run):
		_respawn(cause)
		return
	mode = "dead"
	cycle.running = false
	if not shots.is_empty():
		shots.clear()
		_take_shot("%s/play-died.png" % shot_out, true)
	elif shot_path != "":
		_take_shot(shot_path, true)
	_delete_save()
	_record_run_score()
	services.submit_nights(run.day - 1)
	profile.best_day = maxi(profile.best_day, run.day)
	profile.save()
	var who: = profile.player_name if profile.player_name != "" else "You"
	var what: String
	match cause:
		"starved":
			what = "%s starved on day %d." % [who, run.day]
		"radiation":
			what = "%s died of radiation on day %d." % [who, run.day]
		"drowned":
			what = "%s drowned in the swamp on day %d." % [who, run.day]
		"cold":
			what = "%s froze to death on day %d." % [who, run.day]
		"lightning":
			what = "%s was struck by lightning on day %d." % [who, run.day]
		"day":
			what = "%s was killed on day %d." % [who, run.day]
		_:
			what = "%s fell on night %d." % [who, run.day]
	ui.show_game_over("%s %d zombie%s killed. Best run: day %d." % [what, run.kills, "" if run.kills == 1 else "s", profile.best_day])
	services.upload()
	ui.show_screen("dead")

	player.avatar.die()
	_update_hud()


func _loop_seated_count() -> int:
	if coop == null:
		return 1
	var n: = 0
	for id in coop.players:
		if bool(coop.players[id].get("connected", false)):
			n += 1
	return maxi(1, n)


func _on_loop_pacing(name: String) -> void :
	if ui == null:
		return
	if name == "breather":
		ui.flash_banner(LoopTuning.BREATHER_BANNER)
	elif name == "cleanup":
		ui.flash_banner(LoopTuning.CLEANUP_BANNER)


func _is_downed(who: Player) -> bool:
	if who == null:
		return false
	if who == player:
		return bool(run.get("downed", false))
	return bool(who.get_meta("downed", false))


func _enter_downed(who: Player, cause: String) -> void :

	if who == null:
		return
	if who == player:
		if bool(run.get("downed", false)):
			return
		run.hp = 0.0
		run["downed"] = true
		run["downed_cause"] = cause
		run["downed_left"] = LoopTuning.DOWNED_SECONDS
		move_target = null
	else:
		if bool(who.get_meta("downed", false)):
			return
		who.set_meta("coop_hp", 0.0)
		who.set_meta("downed", true)
		who.set_meta("downed_cause", cause)
		who.set_meta("downed_left", LoopTuning.DOWNED_SECONDS)
		who.set_meta("coop_dead", false)
		who.visible = true
		var slot: = _slot_for_avatar(who)
		if coop and slot != 0 and coop.players.has(slot):
			coop.players[slot]["downed"] = true
			coop.players[slot]["dead"] = false
	player_downed.emit(who, cause)
	if ui:
		if who == player:
			ui.flash_banner("You're down. A teammate can revive you.")
			ui.toast("Downed. %ds to be revived." % int(LoopTuning.DOWNED_SECONDS))
		else:
			ui.toast("Teammate down. Get close and revive them.")


func _tick_downed(delta: float) -> void :
	if run.is_empty() or mode != "play":
		return
	if bool(run.get("downed", false)):
		run["downed_left"] = float(run.get("downed_left", 0.0)) - delta
		if float(run["downed_left"]) <= 0.0:
			_expire_downed(player)
	if coop_avatars:
		for id in coop_avatars:
			var other: Player = coop_avatars[id]
			if other and is_instance_valid(other) and bool(other.get_meta("downed", false)):
				other.set_meta("downed_left", float(other.get_meta("downed_left", 0.0)) - delta)
				if float(other.get_meta("downed_left", 0.0)) <= 0.0:
					_expire_downed(other)
	if not _revives.is_empty():
		_tick_revive(delta)


func _expire_downed(who: Player) -> void :

	var cause: = "night"
	if who == player:
		cause = str(run.get("downed_cause", "night"))
		run["downed"] = false
		run["downed_left"] = 0.0
	else:
		cause = str(who.get_meta("downed_cause", "night"))
		who.set_meta("downed", false)
		who.set_meta("downed_left", 0.0)
	player_downed_expired.emit(who, cause)
	if who == player:
		_finish_death(cause)
	else:
		who.set_meta("coop_dead", true)
		who.visible = false
		var slot: = _slot_for_avatar(who)
		if coop and slot != 0 and coop.players.has(slot):
			coop.players[slot]["dead"] = true
			coop.players[slot]["downed"] = false


func _nearest_downed(from: Player) -> Player:
	if from == null:
		return null
	var best: Player = null
	var best_d: = LoopTuning.REVIVE_RANGE
	var candidates: Array = []
	if from != player and _is_downed(player):
		candidates.append(player)
	for id in coop_avatars:
		var other: Player = coop_avatars[id]
		if other and is_instance_valid(other) and other != from and _is_downed(other):
			candidates.append(other)
	for other in candidates:
		var d: = from.position.distance_to(other.position)
		if d <= best_d:
			best_d = d
			best = other
	return best


func _revive_helper_state(_who: Player) -> Dictionary:
	return {
		"medicine": int(run.get("medicine", 0)), 
		"coins": profile.coins, 
		"downed": false, 
	}


func _write_revive_helper(state: Dictionary) -> void :
	run.medicine = int(state.medicine)
	profile.coins = int(state.coins)


func _target_state(who: Player) -> Dictionary:
	if who == player:
		return {"hp": run.hp, "downed": bool(run.get("downed", false)), "downed_until": 0.0, "medicine": 0, "coins": 0}
	return {"hp": float(who.get_meta("coop_hp", 0.0)), "downed": bool(who.get_meta("downed", false)), "downed_until": 0.0, "medicine": 0, "coins": 0}


func _apply_revived_target(who: Player, state: Dictionary) -> void :
	if who == player:
		run.hp = float(state.hp)
		run["downed"] = false
		run["downed_left"] = 0.0
		run["downed_cause"] = ""
	else:
		who.set_meta("coop_hp", float(state.hp))
		who.set_meta("downed", false)
		who.set_meta("downed_left", 0.0)
		who.set_meta("coop_dead", false)
		who.visible = true
		var slot: = _slot_for_avatar(who)
		if coop and slot != 0 and coop.players.has(slot):
			coop.players[slot]["dead"] = false
			coop.players[slot]["downed"] = false


func _begin_revive(reviver: Player) -> void :
	if reviver == null:
		return
	if reviver == player and bool(run.get("downed", false)):
		return
	if reviver != player and _is_downed(reviver):
		return
	var target: = _nearest_downed(reviver)
	if target == null:
		return
	var helper: = _revive_helper_state(reviver)
	var tgt: = _target_state(target)
	var reason: String = DownedRules.can_revive(helper, tgt, reviver.position, target.position)
	if reason != "":
		if ui:
			ui.toast(reason)
		return
	var key: = target.get_instance_id()
	if _revives.has(key):
		return

	for k in _revives.keys():
		if _revives[k].by == reviver:
			_end_revive(k)
	_revives[key] = {"who": target, "by": reviver, "t": 0.0}
	target.set_meta("revive_progress", 0.0)
	if ui:
		ui.toast("Reviving...")


func _end_revive(key: int) -> void :
	var r: Dictionary = _revives.get(key, {})
	_revives.erase(key)
	var who = r.get("who", null)
	if who != null and is_instance_valid(who):
		who.set_meta("revive_progress", 0.0)


func _tick_revive(delta: float) -> void :
	for key in _revives.keys():
		var r: Dictionary = _revives[key]
		var who = r.who
		var by = r.by
		if who == null or not is_instance_valid(who) or not _is_downed(who) or by == null or not is_instance_valid(by) or _is_downed(by):
			_end_revive(key)
			continue
		if by.position.distance_to(who.position) > LoopTuning.REVIVE_RANGE:
			_end_revive(key)
			if ui:
				ui.toast("Revive cancelled")
			continue
		r.t = float(r.t) + delta
		who.set_meta("revive_progress", clampf(float(r.t) / LoopTuning.REVIVE_SECONDS, 0.0, 1.0))
		if float(r.t) >= LoopTuning.REVIVE_SECONDS:
			_end_revive(key)
			_finish_revive(by, who)


func _finish_revive(reviver: Player, target: Player) -> void :

	var helper: = _revive_helper_state(reviver)
	var tgt: = _target_state(target)
	var reason: String = DownedRules.can_revive(helper, tgt, reviver.position, target.position)
	if reason != "":
		if ui:
			ui.toast(reason)
		return
	var paid: Array = DownedRules.revive(helper, tgt, 0.0)
	_write_revive_helper(paid[0])
	_apply_revived_target(target, paid[1])
	player_revived.emit(target, reviver)
	if ui:
		ui.flash_banner("Revived")
		ui.toast("Teammate is back up.")
	_update_hud()
	_save_run()




func is_chat_open() -> bool:
	return coop != null and coop.is_chat_open()


func _open_chat() -> void :
	if coop == null or not coop.is_networked() or mode != "play":
		return
	if get_tree().paused:
		return
	coop.set_chat_open(true)
	if ui:
		ui.open_chat()
		ui.refresh_chat(coop.chat_history)


func _close_chat() -> void :
	if coop:
		coop.set_chat_open(false)
	if ui:
		ui.close_chat()


func _on_chat_submitted(text: String) -> void :
	if not is_chat_open():
		return
	var trimmed: = text.strip_edges()
	if trimmed == "":
		_close_chat()
		return
	if coop:
		coop.send_chat(text)
	if ui and ui.chat_edit:
		ui.chat_edit.text = ""


func _on_chat_received(_sender: String, _text: String) -> void :
	if ui and coop:
		ui.refresh_chat(coop.chat_history)


func _input(event: InputEvent) -> void :
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE and is_chat_open():
		_close_chat()
		get_viewport().set_input_as_handled()


func _update_moderation_ui() -> void :
	if ui == null:
		return
	if coop == null or not ("role" in coop) or coop.role == CoopSession.Role.SOLO:
		ui.update_moderation({})
		return
	var rows: Array = []
	var source: Dictionary = coop.players
	if source.is_empty() and not coop.last_snapshot.is_empty():
		var roster: Variant = coop.last_snapshot.get("roster", {})
		if typeof(roster) == TYPE_DICTIONARY:
			source = roster
	for id in source:
		var rec: Dictionary = source[id]
		if not rec.get("connected", true):
			continue
		rows.append({
			"public_id": str(rec.get("public_id", "")), 
			"name": str(rec.get("name", "Player")), 
			"is_owner": bool(rec.get("is_owner", false)) or (int(id) == 1 and coop.role == CoopSession.Role.HOST), 
		})
	var vote: Dictionary = {}
	if coop.is_authority() and coop.moderation != null and coop.moderation.has_method("vote_snapshot"):
		var snap: Variant = coop.moderation.vote_snapshot()
		if typeof(snap) == TYPE_DICTIONARY:
			vote = snap
	elif not coop.last_snapshot.is_empty():
		var raw: Variant = coop.last_snapshot.get("vote", {})
		if typeof(raw) == TYPE_DICTIONARY:
			vote = raw
	if vote.has("target") and not vote.has("name"):
		for row in rows:
			if str(row.get("public_id", "")) == str(vote.get("target", "")):
				vote["name"] = row.get("name", "")
				break
	var self_id: = str(coop.public_id)
	var is_owner: = false
	if coop.has_method("is_session_owner"):
		is_owner = coop.is_session_owner(self_id)
	elif coop.role == CoopSession.Role.HOST:
		is_owner = true
	ui.update_moderation({
		"owner": is_owner, 
		"self_id": self_id, 
		"players": rows, 
		"vote": vote, 
	})


func _on_mod_kick(public_id: String) -> void :
	if coop == null:
		return
	if coop.is_authority() and coop.moderation != null:
		var pid: = ""
		if coop.has_method("player_id_for_public_id"):
			pid = str(coop.call("player_id_for_public_id", public_id))
		if pid != "":
			coop.moderation.kick(pid)
	elif coop.has_method("send_mod"):
		coop.send_mod("kick", {"public_id": public_id})


func _on_mod_ban(public_id: String) -> void :
	if coop == null:
		return
	if coop.is_authority() and coop.moderation != null:
		var pid: = ""
		if coop.has_method("player_id_for_public_id"):
			pid = str(coop.call("player_id_for_public_id", public_id))
		if pid != "":
			coop.moderation.ban(pid, "banned by owner")
	elif coop.has_method("send_mod"):
		coop.send_mod("ban", {"public_id": public_id, "reason": "banned by owner"})


func _on_mod_vote_kick(public_id: String) -> void :
	if coop == null:
		return
	if coop.is_authority() and coop.moderation != null:
		var pid: = ""
		if coop.has_method("player_id_for_public_id"):
			pid = str(coop.call("player_id_for_public_id", public_id))
		if pid != "":
			coop.moderation.start_vote(pid, str(coop.player_id))
	elif coop.has_method("send_mod"):
		coop.send_mod("start_vote", {"target": public_id})


func _on_mod_vote_cast(yes: bool) -> void :
	if coop == null:
		return
	if coop.is_authority() and coop.moderation != null:
		coop.moderation.cast_vote(str(coop.player_id), yes)
	elif coop.has_method("send_mod"):
		coop.send_mod("vote", {"yes": yes})



func _unhandled_input(event: InputEvent) -> void :
	if debug_bot_days > 0 or debug_tour != "":
		return


	if is_chat_open():
		return
	if event is InputEventKey:
		Platform.keyboard_seen = true
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and mode == "play" and coop and coop.is_networked() and not get_tree().paused:
			if is_chat_open():
				return
			_open_chat()
			get_viewport().set_input_as_handled()
			return
		if is_chat_open():
			return
		if event.keycode == KEY_F9 and StoryDirector.of(self).toggle_debug_menu():
			return
		match event.keycode:
			KEY_1:
				_select_weapon("pistol")
			KEY_2:
				_select_weapon("melee")
			KEY_R:
				_start_reload()
			KEY_SPACE:
				_fire_nearest()
			KEY_F:
				_coop_eat()
			KEY_G:
				_coop_use_medicine()
			KEY_Q:
				_throw("grenade")
			KEY_X:
				_throw("molotov")
			KEY_V:
				_throw("smoke_bomb")
			KEY_E:
				_interact()
			KEY_B:
				_build_defense()
			KEY_J:
				if run.get("radio_found", false) and not world.forest_only:
					_open_board()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_chat_open():
			return
		_fire_nearest()
	elif mode == "create" and _is_preview_drag(event):
		if event.position.x < get_viewport().get_visible_rect().size.x * 0.6:
			var sens: = float(_look_settings().get("look_sensitivity", 1.0))
			player.rotation.y += event.relative.x * Platform.LOOK_PIXEL_SCALE * sens
			create_drag_pause = CREATE_DRAG_PAUSE
	elif _is_look_drag(event):
		_apply_look_relative(event.relative.x, event.relative.y)
		get_viewport().set_input_as_handled()




func _is_preview_drag(event: InputEvent) -> bool:
	if event is InputEventScreenDrag:
		return true

	if event is InputEventMouseMotion and not Platform.wants_touch(profile.settings if profile else {}):
		return (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	return false


func _look_settings() -> Dictionary:
	return Platform.merge_look_settings(profile.settings if profile else {})


func _is_look_drag(event: InputEvent) -> bool:
	if mode != "play" or (get_tree() and get_tree().paused):
		return false
	var s: = _look_settings()
	if event is InputEventScreenDrag:
		if not Platform.wants_touch(s):
			return false
		var mid: = get_viewport().get_visible_rect().size.x * 0.5
		var left: = bool(s.get("left_handed", false))
		return event.position.x < mid if left else event.position.x > mid
	if event is InputEventMouseMotion and not Platform.wants_touch(s):
		return (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	return false


func _camera_clear(from: Vector3, to: Vector3) -> Vector3:
	# World solids on layer 1 (tree trunks, rocks) can shorten the follow arm.
	# Ferns and grass have no colliders, so they should not eat the camera.
	# The player's own hull is excluded. Length never drops below MIN_DIST.
	if not is_inside_tree() or get_world_3d() == null:
		return to
	var space: = get_world_3d().direct_space_state
	return EnvCamClamp.clamp_pos(space, to, cam_look, EnvCamClamp.exclude_actor(player), from)


func _apply_look_relative(dx: float, dy: float) -> void :
	if absf(dx) < 0.75 and absf(dy) < 0.75:
		return
	var s: = _look_settings()
	var next: = Platform.apply_look_delta(cam_yaw, cam_pitch, dx, dy, float(s.look_sensitivity), bool(s.invert_y))
	cam_yaw = next.x
	cam_pitch = next.y


func _is_night() -> bool:
	return mode == "play" and cycle.phase == "night"


func _actor() -> Player:
	if _act_origin and is_instance_valid(_act_origin):
		return _act_origin
	return player


func _slot_for_avatar(who: Player) -> int:
	if who == null or who == player:
		return 1 if coop != null and coop.role == CoopSession.Role.HOST else 0
	if coop == null:
		return 0
	for id in coop_avatars:
		if coop_avatars[id] == who:
			return int(id)
	return 0


func _actor_hunger() -> float:

	if _act_origin != null and _act_origin != player:
		return 100.0
	if run.is_empty():
		return 100.0
	return float(run.get("hunger", 100.0))


func _combat_run() -> Dictionary:
	if coop != null and _act_origin != null and _act_origin != player:
		var slot: = _slot_for_avatar(_act_origin)
		if slot != 0:
			return coop.ensure_combat(slot)
	return run


func _coop_actor_dead(who: Player) -> bool:
	if who == null:
		return true
	if who == player:
		return mode == "dead" or float(run.get("hp", 1.0)) <= 0.0
	return bool(who.get_meta("coop_dead", false)) or float(who.get_meta("coop_hp", 100.0)) <= 0.0


func _coop_at_shop_for(who: Player) -> bool:
	if who == null or world == null:
		return false
	if who.get_meta("in_shop", false):
		return true
	return world.has_shop() and CoopSession.at_shop_door(who.position, world.get_shop_point(), SHOP_DOOR_RANGE)


func _nearest_zombie() -> Zombie:
	var assist: = bool(profile.settings.get("aim_assist", false)) if profile else false
	var best: Zombie = null
	var best_d: = Player.AIM_RANGE * (1.2 if assist else 1.0)
	var who: = _actor()
	var from: = who.position
	var fwd: = Vector3(sin(who.rotation.y), 0, cos(who.rotation.y))
	for z in zombies:
		if z.dead:
			continue
		if assist:
			var to: = z.position - from
			to.y = 0
			if to.length() > 1.5 and to.normalized().dot(fwd) < 0.2:
				continue
		var d: = z.position.distance_to(from)
		if d < best_d:
			best_d = d
			best = z
	return best



func _fire_nearest() -> void :
	if is_chat_open():
		return
	if _act_origin == null and mode != "play":
		return
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("fire")
		return
	var z: = _nearest_zombie()
	if z:
		_attack(z, z.impact_point())
	elif str(_combat_run().get("weapon", "melee")) == "pistol" and not ShopStock.owned_guns(run).is_empty():
		var who: = _actor()
		var ahead: = who.position + Vector3(sin(who.rotation.y), 0, cos(who.rotation.y)) * 12
		_fire_at(null, ahead + Vector3(0, 1.2, 0))


func _face(p: Vector3) -> void :
	_actor().face(p)


func _attack(z: Zombie, point: Vector3) -> void :
	if z.dead:
		return
	var st: = _combat_run()
	var weapon: = str(st.get("weapon", "melee"))
	if weapon == "melee" or weapon == "":
		if float(st.get("fire_cd", 0.0)) > 0.0:
			return
		var melee_id: = _combat_melee_id()
		var w: Dictionary = MELEE[melee_id]
		st["fire_cd"] = w.cd
		_face(z.position)
		audio.play("swing", null, -6)

		var who: = _actor()
		var hit_in: float = who.avatar.swing(melee_id in ["axe", "sledgehammer"], w.cd)
		get_tree().create_timer(hit_in).timeout.connect(_melee_land.bind(z, w, who, melee_id))
		return
	_fire_at(z, point)





func _melee_land(zv: Variant, w: Dictionary, whov: Variant = null, melee_id: String = "") -> void :
	if mode != "play" or not is_instance_valid(zv) or not (zv is Zombie):
		return
	var z: Zombie = zv
	if z.dead:
		return
	var who: Player = whov if is_instance_valid(whov) and whov is Player else _actor()
	if who == null:
		return
	var d: = z.position - who.position
	d.y = 0
	if d.length() > 3.0 * maxf(1.0, z.t.height * 0.9):
		return
	var point: = z.impact_point()
	audio.play("melee_hit", point, 0)
	var dmg: = int(w.dmg) if w.has("dmg") else _melee_dmg()
	_damage_zombie(z, dmg, point)
	if z.dead:
		return
	if melee_id == "" or not MELEE.has(melee_id):
		melee_id = _combat_melee_id()
	z.stagger = maxf(z.stagger, AttackRules.stagger_time(melee_id, z.type))
	if w.has("knockback") and z.type != "boss":
		z.position = _safe_push(z.position, d.normalized() * w.knockback)




func _safe_push(from: Vector3, push: Vector3) -> Vector3:
	var to: = from + push
	var space: = get_world_3d().direct_space_state
	var q: = PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.8, to + Vector3.UP * 0.8, 1)
	var hit: = space.intersect_ray(q)
	if not hit.is_empty():
		var back: Vector3 = hit.position - push.normalized() * 0.45
		to = Vector3(back.x, from.y, back.z)
		if (to - from).dot(push) <= 0.0:
			return from
	var nav: = get_world_3d().navigation_map
	var on_mesh: = NavigationServer3D.map_get_closest_point(nav, to)
	if on_mesh != Vector3.ZERO or to.length() < 0.01:
		to = Vector3(on_mesh.x, from.y, on_mesh.z)
	return to



func _headshot(z: Zombie, dmg: int) -> void :
	var head: = z.to_global(Vector3(0, float(z.t.get("height", 1.8)) * 0.92, 0))
	if profile.settings.damage_numbers:
		var label: = DamageNumbers.spawn(self, dmg, head)
		label.text = "%d!" % dmg
		label.modulate = Color("ffd23c")
		label.font_size = 128
	audio.play("headshot", head, 0, 0.08)
	play_cam_kick = maxf(play_cam_kick, 0.6)
	_damage_zombie(z, dmg, head, 1, true)


func _fire_at(z: Zombie, point: Vector3) -> void :
	var st: = _combat_run()
	if float(st.get("reloading", 0.0)) > 0.0 or float(st.get("fire_cd", 0.0)) > 0.0:
		return
	if _clip() <= 0:
		if _reserve() <= 0:
			audio.play("empty_click", null, -4)
		_start_reload()
		return
	_set_clip(_clip() - 1)
	var spec: Dictionary = ShopStock.GUNS[_gun()]
	audio.play(audio.gun_sound(_gun(), spec.sound), null, -3 + (3 if spec.pellets > 1 else 0), 0.08 if _gun() != "hunting_rifle" else 0.02)
	st["fire_cd"] = spec.cd
	_actor().avatar.fire()
	_face(point)

	var shaky: bool = _actor_hunger() < 25 and randf() < 0.3
	if z and not shaky:
		_queue_shot_tracer(point)
		var dist: = _actor().position.distance_to(z.position)
		var hits: = ShopStock.pellets_hit(dist, spec.pellets, run)
		if spec.pellets == 1 and randf() < AttackRules.headshot_chance(_gun(), dist, player_moving):
			_headshot(z, _gun_dmg() * AttackRules.HEADSHOT_MULT)
		else:
			_damage_zombie(z, _gun_dmg() * hits, point, hits)
		if spec.pellets > 1:
			_pellet_splash(z, point, spec)
	else:
		_queue_shot_tracer(point + Vector3((randf() - 0.5) * 1.5, randf() * 0.8, (randf() - 0.5) * 1.5))
		if shaky and z:
			ui.toast("Your hands are shaking")
	if _clip() == 0:
		_start_reload()
	_update_hud()




func _damage_zombie(z: Zombie, dmg: int, point: Vector3, hits: = 1, quiet: = false) -> void :
	z.hp -= dmg
	if profile.settings.damage_numbers and not quiet:
		DamageNumbers.spawn_hits(self, dmg / hits, hits, point)
	z.take_hit()
	_spawn_blood(point)
	if z.hp <= 0:
		audio.play("zombie_death", z.position + Vector3.UP, 0)
		play_cam_kick = maxf(play_cam_kick, 0.35)
		z.kill()
		run.kills += 1
		run.night_kills += 1
		var reward: = int(z.get_meta("elite_pay", Progression.kill_pay(z.type, run.day)))
		profile.coins += reward
		if bot:
			bot.record("kills", reward)
		loot._maybe_drop_loot(z.position, z.type == "boss")
		if z.has_meta("warehouse") and not z.t.get("pest", false):
			run.warehouse_dead = int(run.get("warehouse_dead", 0)) + 1
		if env_world and z.has_meta("env_site"):
			env_world.on_zombie_killed(z)
		profile.total_kills += 1
		if profile.add_xp(kill_xp(z.type, run)):
			_on_level_up()
		if profile.total_kills >= 100:
			services.achieve("kills_100")
		if profile.total_kills >= 1000:
			services.achieve("kills_1000")



static func kill_xp(type: String, run_state: Dictionary) -> int:
	return Difficulty.reward(Profile.KILL_XP.get(type, 5), run_state)


func _on_level_up() -> void :
	run.hp = _max_hp()
	var granted: = LevelRewards.grant(run, profile.level())
	var payload: = LevelRewards.payload(profile.level(), granted)

	if audio and audio.level_up_screen and audio.level_up_screen.has_method("present"):
		audio.level_up_screen.present(payload)
	elif ui.has_method("show_level_up"):
		ui.show_level_up(payload)
	else:
		ui.flash_banner("Level %d. Max health %d" % [profile.level(), int(_max_hp())])
	audio.play("ui_click", null, -3)


func _start_reload() -> void :
	var st: = _combat_run()
	if (_act_origin == null and mode != "play") or float(st.get("reloading", 0.0)) > 0.0 or _clip() >= _clip_size():
		return
	if _reserve() <= 0:
		if _act_origin == null or _act_origin == player:
			ui.toast("Out of ammo. Switch to melee")
		return
	st["reloading"] = ShopStock.gun_stat(st, _gun(), "reload")
	var who: = _actor()
	if who and who.avatar:
		who.avatar.reload(float(st["reloading"]))
	audio.play("reload", null, -4, 0.03)
	if _act_origin == null or _act_origin == player:
		_update_hud()



func _select_weapon(w: String) -> void :
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("swap", {"w": w})
		return
	if w != "melee" and not ShopStock.GUNS.has(w):
		return
	if _act_origin != null and _act_origin != player:
		var st: = _combat_run()
		if w == "melee":
			st["weapon"] = "melee"
			return
		if not ShopStock.owned_guns(st).has(w):
			return
		st["weapon"] = "pistol"
		st["gun"] = w
		return
	if _act_origin == null and mode != "play":
		return
	var guns: = ShopStock.owned_guns(run)
	if w == "melee":

		var owned: Array = run.melee_owned
		if run.weapon == "melee" and owned.size() > 1:
			run.melee = owned[(owned.find(run.melee) + 1) % owned.size()]
		run.weapon = w
	elif not guns.is_empty():
		if not guns.has(_gun()):
			run.gun = guns[0]
		elif run.weapon == "pistol" and guns.size() > 1:
			run.gun = guns[(guns.find(_gun()) + 1) % guns.size()]
			run.reloading = 0.0
		run.weapon = w
	_update_hud()


func _update_player(delta: float) -> void :
	if player == null:
		return
	player.model.rotation.x *= pow(0.001, delta)
	if run.is_empty() or mode != "play":
		move_target = null
		if mode != "dead":
			player.play("idle")
		return
	if bool(run.get("downed", false)):
		move_target = null
		return
	run.fire_cd -= delta
	if run.fire_cd <= 0 and _fire_held():
		_fire_nearest()
	if run.reloading > 0:
		run.reloading -= delta
		if run.reloading <= 0:
			var n: = mini(_clip_size() - _clip(), _reserve())
			_set_clip(_clip() + n)
			_set_reserve(_reserve() - n)
	var dir: = ui.joystick.value
	if debug_walk_t > 0:
		debug_walk_t -= delta
		dir = debug_walk
	if is_chat_open():
		dir = Vector2.ZERO
	elif dir.length() < 0.05:
		dir = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), 
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		var stick: = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if stick.length() >= 0.2:
			dir = stick

	if mode == "play" and not is_chat_open() and (get_tree() == null or not get_tree().paused):
		var look_stick: = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if look_stick.length() >= 0.15:
			_apply_look_relative(look_stick.x * 800.0 * delta, look_stick.y * 800.0 * delta)

	var fwd: = - camera.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right: = Vector3( - fwd.z, 0, fwd.x)
	var world_dir: = right * dir.x - fwd * dir.y
	if bot:
		world_dir = Vector3(bot.dir.x, 0, bot.dir.y)
	player.speed_mult = Carry.speed_factor(Carry.weight(run)) * weather.move_factor(player.position) * (env_world.move_factor(player.position) if env_world else 1.0)
	if coop != null and coop.is_networked() and coop.role == CoopSession.Role.HOST:
		coop.set_local_input(Vector2(world_dir.x, world_dir.z), _fire_held())
	var moving: = player.move(Vector2(world_dir.x, world_dir.z), delta)
	player_moving = moving
	play_cam_kick = maxf(0.0, play_cam_kick - delta * 6.0)
	if moving:
		loot._update_loot()
	aim_target = _nearest_zombie()
	var has_gun: = not ShopStock.owned_guns(run).is_empty()
	# Declining Agent Jones's pistol leaves the hands empty.
	var hold_kind: String = "melee" if run.weapon == "melee" else ("gun" if has_gun else "")
	var hold_id: String = str(run.melee) if run.weapon == "melee" else _gun()
	if bool(ForestStory.ensure(run).get("fists", false)):
		hold_kind = ""
		hold_id = ""
	player.avatar.hold(hold_kind, hold_id, 
		aim_target != null or run.fire_cd > -1.5, ItemModels.gear_sig(run.get("attachments", {})))
	AnimHooks.drive_local(self, moving, delta)
	if moving:
		player.play("run", 1.5)
		step_timer -= delta
		if step_timer <= 0:
			if player.motion.in_deep_water():
				audio.play("swim", player.position, -8, 0.08)
				step_timer = 0.55
			else:
				audio.play(audio.footstep_key(self, player.position), player.position, -10, 0.08)
				step_timer = 0.33
	else:
		if aim_target:
			player.face(aim_target.position)
		player.play("idle")




func _unshaded(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m



func _queue_shot_tracer(point: Vector3) -> void :
	_shot_tracer_points.append(point)
	if _shot_tracer_points.size() > 1:
		return
	_shot_tracer_skeleton = player.avatar.body.skeleton
	_shot_tracer_skeleton.skeleton_updated.connect(_show_shot_tracers, CONNECT_ONE_SHOT)

	get_tree().process_frame.connect(_show_shot_tracers, CONNECT_ONE_SHOT)


func _show_shot_tracers() -> void :
	if is_instance_valid(_shot_tracer_skeleton) and _shot_tracer_skeleton.skeleton_updated.is_connected(_show_shot_tracers):
		_shot_tracer_skeleton.skeleton_updated.disconnect(_show_shot_tracers)
	_shot_tracer_skeleton = null
	if get_tree().process_frame.is_connected(_show_shot_tracers):
		get_tree().process_frame.disconnect(_show_shot_tracers)
	var points: = _shot_tracer_points
	_shot_tracer_points = []
	if points.is_empty() or not is_instance_valid(player) or not is_instance_valid(player.avatar):
		return
	var gun: = player.avatar.muzzle_position()
	muzzle.global_position = gun
	muzzle_t = 0.05
	for point in points:
		_spawn_tracer(gun, point)


func _spawn_tracer(from: Vector3, to: Vector3) -> void :
	var m: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = Vector3(0.03, 0.03, from.distance_to(to))
	m.mesh = box
	m.material_override = _unshaded(Color(1, 0.88, 0.54, 0.9))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.look_at_from_position((from + to) / 2, to)
	effects.append({"node": m, "life": 0.07})


func _spawn_blood(p: Vector3) -> void :
	var mat: = _unshaded(Color("7a0f0f"))
	var box: = BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.08)
	for i in 7:
		var m: = MeshInstance3D.new()
		m.mesh = box
		m.material_override = mat
		m.position = p
		add_child(m)
		effects.append({"node": m, "life": 0.6, "vel": Vector3((randf() - 0.3) * 3, randf() * 3, (randf() - 0.5) * 3)})


func _update_effects(delta: float) -> void :
	for i in range(effects.size() - 1, -1, -1):
		var e: Dictionary = effects[i]
		e.life -= delta
		if e.has("spit"):
			e.t = minf(1.0, e.t + delta / 0.9)
			e.node.position = e.from.lerp(e.to, e.t) + Vector3.UP * sin(e.t * PI) * 2.0
			if e.life <= 0 and _is_night():
				audio.play("splat", e.to, -2)
				if AttackRules.connects(player.position, e.to, 2.0):
					_spit_land()
		if e.has("vel"):
			e.vel.y -= 9 * delta
			e.node.position += e.vel * delta
			if e.node.position.y < 0.03:
				e.node.position.y = 0.03
				e.vel = Vector3.ZERO
		if e.life <= 0:
			e.node.queue_free()
			effects.remove_at(i)
	muzzle_t -= delta
	muzzle.light_energy = 3.0 if muzzle_t > 0 and not ui.reduced_flash else 0.0


	muzzle.visible = muzzle_t > 0 and not ui.reduced_flash




func _enter_map() -> void :
	mode = "map"
	light_state = "day"
	ui.visible = false
	env.fog_enabled = false
	var zone: Dictionary = world.get_zone(debug_zone)
	var c: Vector3 = zone["center"]
	var r: float = zone["radius"]
	cam_pos = c + Vector3(0, r * 1.3, r * 1.1)
	cam_target = c
	camera.position = cam_pos
	cam_look = cam_target
	_print_map_stats()


func _print_map_stats() -> void :

	var nav_map: = get_world_3d().navigation_map
	var region: = world.nav_region.get_rid()
	var start_it: = NavigationServer3D.region_get_iteration_id(region)
	var waited: = 0
	while NavigationServer3D.region_get_iteration_id(region) == start_it and waited < 300:
		await get_tree().process_frame
		waited += 1
	await get_tree().physics_frame
	await get_tree().physics_frame
	var path: = NavigationServer3D.map_get_path(nav_map, world.get_spawn_point(), world.get_shop_point(), true)
	var length: = 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	print("map: instances=%d polygons=%d bake_ms=%d sync_frames=%d path_points=%d path_length=%.0f" % [
		world.instance_count, world.nav_region.navigation_mesh.get_polygon_count(), world.bake_ms, 
		waited, path.size(), length])
	await get_tree().create_timer(maxf(shot_after - 1.0, 0.5)).timeout
	print("map: fps=%d" % Engine.get_frames_per_second())





func _maybe_log_coop_bandwidth() -> void :
	if not OS.has_environment("BADJUJU_MEASURE_BW"):
		return
	_coop_bw_log_acc += _coop_frame_delta
	if _coop_bw_log_acc < 1.0:
		return
	_coop_bw_log_acc = 0.0
	print("coop: bw bytes=%d packets=%d seated=%d" % [coop.outbound_bytes, coop.outbound_packets, coop.connected_count()])


func _maybe_log_coop_tick() -> void :

	if not OS.has_environment("BADJUJU_MEASURE_TICK"):
		return
	if coop == null or coop.role != CoopSession.Role.DEDICATED:
		return
	var now: = Time.get_ticks_msec()
	if _tick_log_stamp_msec == 0:
		_tick_log_stamp_msec = now
		_tick_log_phys0 = Engine.get_physics_frames()
		_tick_log_frames = 0
		return
	_tick_log_frames += 1
	var wall: = (now - _tick_log_stamp_msec) / 1000.0
	if wall < 1.0:
		return
	var phys: = Engine.get_physics_frames() - _tick_log_phys0
	print("coop: tick idle=%d max_fps=%d process_hz=%.2f physics_hz=%.2f seated=%d frames=%d physics_frames=%d wall=%.3f" % [
		1 if coop.idle_tick else 0, 
		Engine.max_fps, 
		_tick_log_frames / wall, 
		phys / wall, 
		coop.connected_count(), 
		_tick_log_frames, 
		phys, 
		wall, 
	])
	_tick_log_stamp_msec = now
	_tick_log_phys0 = Engine.get_physics_frames()
	_tick_log_frames = 0


func _apply_coop_idle_tick() -> void :
	if coop == null or coop.role != CoopSession.Role.DEDICATED:
		_restore_coop_idle_fps()
		return
	if coop.idle_tick:
		if not _coop_idle_fps_applied:
			_coop_saved_max_fps = Engine.max_fps
			Engine.max_fps = maxi(1, int(coop.idle_tick_hz))
			_coop_idle_fps_applied = true
	else:
		_restore_coop_idle_fps()


func _restore_coop_idle_fps() -> void :
	if _coop_idle_fps_applied:
		Engine.max_fps = _coop_saved_max_fps
		_coop_idle_fps_applied = false


func _process(delta: float) -> void :
	if profile and not bool(profile.settings.get("camera_shake", true)):
		menu_shake = 0.0
		play_cam_kick = 0.0
	if ui and bool(profile.settings.get("show_fps", false)) if profile else false:
		ui.set_fps(Engine.get_frames_per_second())
	elif ui:
		ui.set_fps(-1)
	if _menu_cut_live and mode != "menu":
		_menu_cut_live = false
		_menu_swamp_clear(false)
		_menu_path_cut(false)
	if ui:
		ui.tick_chat(delta)
	_coop_frame_delta = delta
	_apply_coop_idle_tick()
	_maybe_log_coop_tick()
	_update_menu_cull()
	if mode == "loading":
		_update_loading(delta)
		_place_loading_bar()
		if loading_zombie and not run.is_empty():

			elapsed += delta
			_check_snaps()
		return
	if mode == "intro":

		weather.update(delta)
		elapsed += delta
		_check_snaps()
		return
	if bot:
		bot.tick(delta)
	elif debug_bot_days > 0 and mode == "play" and not run.is_empty():
		bot = DebugBot.new()
		add_child(bot)
		bot.setup(self, debug_bot_days, debug_bot_grant)

	if mode == "loading":
		return
	var coop_client: = coop != null and coop.role == CoopSession.Role.CLIENT
	if coop_client:
		_coop_client_input(delta)
		coop.receive_network(delta)
	elif coop != null and coop.is_authority():
		coop.receive_network(delta)
		coop.tick_session_worlds(delta)
	if mode == "shop":
		shop_interior.update(delta, ui.reduced_flash)
		_update_owner(delta)
		audio.set_music(false, delta, true)
		audio.set_health(1.0, delta)
	else:
		weather.update(delta)
		if warehouse:
			_light_warehouse()
		elif env_world and env_world.inside():
			_light_warehouse()
		if env_world and mode == "play" and not coop_client:
			env_world.update(delta)
		if coop_client:
			pass
		elif coop != null and coop.role == CoopSession.Role.DEDICATED:
			if not coop.idle_tick:
				_tick_coop_combat(delta)
				_update_zombies(delta)
				hider_updates += 1
				hiders.update(delta)
		else:
			_update_player(delta)
			if coop != null and coop.is_authority():
				_tick_coop_combat(delta)
			_update_zombies(delta)
			hider_updates += 1
			hiders.update(delta)
		_update_effects(delta)
		_update_ambience(delta)
	var hint: = _interact_text()
	shop_ui.set_prompt(hint != "" and not mission_ui.is_open(), hint)
	if mode == "play" and not run.is_empty():
		AnimHooks.tick_world(self, delta)
	if mode == "play" and not run.is_empty() and not coop_client:
		_update_run_props(delta)
		loot._update_barricade(delta)
		defenses.step(delta)
		if cover_field:
			cover_field.step(delta)
		if machine:
			machine.step(delta)
	if mode == "play":
		if not coop_client:
			_update_survival(delta)
			_tick_downed(delta)
		_update_hud()
		_frame_camera("play")
		if not coop_client:
			save_timer -= delta
			if save_timer <= 0:
				save_timer = 5.0
				_save_run()
		if debug_pause_at >= 0 and cycle.t >= debug_pause_at:
			debug_pause_at = -1.0
			_pause()
		if debug_eat_at >= 0 and cycle.t >= debug_eat_at:
			debug_eat_at = -1.0
			loot._eat()
			print("eat: food=%d hunger=%.0f" % [run.food, run.hunger])
	elif mode == "menu":
		if menu_push_t >= 0.0 and not menu_deep:
			menu_push_t += delta
		menu_shake *= pow(0.004, delta)
		_frame_camera("menu")
		_shake_barricade(delta)
		if menu_shake > 0.001 or (menu_push_t >= 0.0 and not menu_deep):

			camera.position = cam_pos
			cam_look = cam_target
	elif mode == "create":
		if create_drag_pause > 0:
			create_drag_pause -= delta
		else:
			player.rotation.y += delta * 0.35
		_run_sweep(delta)
	var follow: = Platform.camera_lerp_rate(float(profile.settings.get("look_smoothing", Platform.SMOOTH_DEFAULT)) if profile else Platform.SMOOTH_DEFAULT)
	# Lerp the live eye to the (already cleared) target. Do not re-clamp the
	# live camera here: that used to teleport the arm to 0 against a trunk
	# and snap it back to full length the moment the player stepped off.
	# Cap the step so a long (hitch / time-scaled) frame eases instead of jumping.
	camera.position = camera.position.lerp(cam_pos, minf(0.5, delta * follow))
	if mode == "play" and player and not has_meta("forest_cam"):
		# The lerp chord can cut inside MIN_DIST when the target swings around a
		# trunk; push the live eye radially back out (no jump to the target).
		var arm: Vector3 = camera.position - (player.position + Vector3(0, EnvCamClamp.PIVOT_HEIGHT, 0))
		if arm.length() > 0.001 and arm.length() < EnvCamClamp.MIN_DIST:
			camera.position += arm.normalized() * (EnvCamClamp.MIN_DIST - arm.length())
	cam_look = cam_look.lerp(cam_target, minf(1, delta * follow))
	camera.look_at(cam_look)
	elapsed += delta
	for c in debug_clicks.duplicate():
		if elapsed >= c.t:
			debug_clicks.erase(c)
			for pressed in [true, false]:
				if not pressed and c.hold > 0:
					get_tree().create_timer(c.hold).timeout.connect(_debug_release.bind(c.pos))
					break
				var ev: = InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = pressed
				ev.position = c.pos
				ev.global_position = c.pos
				Input.parse_input_event(ev)
			print("click: %s at t=%.1f screen=%s" % [c.pos, elapsed, ui.current])
	for d in debug_drags.duplicate():
		if elapsed >= d.t:
			debug_drags.erase(d)
			var ev: = InputEventMouseMotion.new()
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT
			ev.position = d.pos
			ev.global_position = d.pos
			ev.relative = Vector2(d.dx, 0)
			Input.parse_input_event(ev)
			print("drag: %s by %.0f at t=%.1f facing=%.2f" % [d.pos, d.dx, elapsed, player.rotation.y])
	if coop != null and coop.is_authority():
		var gone: = coop.cleanup_departed()
		for id in gone:
			_free_coop_avatar(id)
		coop.send_snapshots(delta)
		_maybe_log_coop_bandwidth()
	_coop_test_tick(delta)
	_coop_gun_test_tick(delta)
	_check_snaps()
	if not shots.is_empty() and not run.is_empty():
		var s: Dictionary = shots[0]
		if run.day == s.day and cycle.phase == s.phase and cycle.t >= s.t:
			shots.pop_front()
			_take_shot("%s/play-%s.png" % [shot_out, s.name], shots.is_empty() and debug_bot_days <= 0)




func _maybe_prompt_input_mode() -> void :
	if profile == null or ui == null:
		return
	var s: = _look_settings()
	if bool(s.get("input_prompt_done", false)):
		return
	if Platform.auto_input_mode() != Platform.INPUT_TOUCH:
		return
	if ui.has_method("show_input_choice"):
		ui.show_input_choice()


func _on_touch_chat() -> void :

	if coop and coop.is_networked() and mode == "play":
		_open_chat()
	elif ui:
		ui.open_chat()


func _on_touch_craft() -> void :
	if mode != "play":
		return
	if _interact_text() == "Upgrade at the workbench":
		_interact()
		return
	if ui:
		ui.toast("Get to the workbench to craft")


func _on_touch_ping() -> void :
	var d: = AnimHooks.driver(self)
	if d:
		Ping.local_ping(self, d)
		return
	if ui:
		ui.toast("Ping")


func _on_touch_jump() -> void :
	var d: = AnimHooks.driver(self)
	if d:
		d.jump()
	elif player and player.motion:
		player.motion.request_jump()


func _on_touch_crouch() -> void :
	if player and player.motion:
		player.motion.toggle_crouch()


func _on_touch_emote() -> void :

	pass


func _on_touch_emote_chosen(id: int) -> void :
	var d: = AnimHooks.driver(self)
	if d:
		d._on_emote(id)
	elif player and player.motion:
		player.motion.start_emote(id)


func _on_touch_sprint() -> void :
	var d: = AnimHooks.driver(self)
	if d:
		d.touch_sprint = not d.touch_sprint


func _on_input_mode_chosen(mode: String) -> void :
	profile.settings = Platform.merge_look_settings(profile.settings)
	if mode == Platform.INPUT_TOUCH or mode == Platform.INPUT_KBM:
		profile.settings["input_mode"] = mode
	profile.settings["input_prompt_done"] = true
	profile.save()
	_apply_settings()
	if ui:
		ui.render_settings(profile.settings, services.status_text() if services else "")
		if ui.has_method("hide_input_choice"):
			ui.hide_input_choice()


func _enter_menu() -> void :
	if create_in_run:
		_finish_create_in_run()
		return
	if ui:
		ui.close_chat()
	if coop:
		coop.set_chat_open(false)
	if coop != null and coop.is_networked() and not coop_test:
		coop.stop()
		_clear_coop_avatars()
		_restore_solo_saves()
	_drop_warehouse()
	mode = "menu"
	if cycle:
		cycle.running = false
	light_state = "sunset"
	menu_push_t = -1.0
	menu_push_dist = 0.0
	menu_deep = false
	menu_kick_done = false
	menu_shake = 0.0
	_menu_reset_deep()
	run = {}
	_clear_zombies()

	if player:
		player.visible = false
		if world:
			player.position = world.get_spawn_point()
	if world:
		_menu_spawn()
	if weather and weather.has_method("set_menu_sky"):
		weather.set_menu_sky("sunset")
	if ui:
		ui.visible = true
		if profile and services:
			ui.render_menu(_saved_day(), profile.best_day, int(profile.best_nightmare_nights))
			ui.render_settings(profile.settings, services.status_text())
		ui.show_screen("menu")
		_maybe_prompt_input_mode()
		if OS.get_environment("BJ_LB_SAMPLE") == "1" and shot_path != "":
			ui.show_menu_screen("leaderboard")
			get_tree().create_timer(2.4).timeout.connect(func(): _take_shot(shot_path, true))
	if world:
		_frame_camera("menu")



func _menu_spawn() -> void :
	_clear_zombies()
	if menu_forest and _menu_forest_view():
		_menu_forest_spawn()
		return
	world.restore_menu_wall()
	world.set_menu_breach(true)
	_patch_boards()
	var gate: = world.get_gate_point()
	menu_runner = null
	menu_runner_state = "wait"
	menu_runner_t = 1.0

	for i in 2:
		var h: = Zombie.new()
		add_child(h)
		h.init_zombie("walker", 3, skins)
		h.scale = Vector3(1.85, 1.65, 1.85)
		var side: = -1.0 if i == 0 else 1.0
		var depth: = randf_range(7.0, 10.0) if i == 0 else randf_range(14.0, 18.0)
		h.position = gate + Vector3(depth, 0, side * randf_range(7.0, 11.0))
		h.set_meta("bg_dir", 1.0 if randf() < 0.5 else -1.0)
		h.set_meta("bg_heading", randf_range(-0.45, 0.45) + side * 0.2)
		h.set_meta("bg_speed", randf_range(0.28, 0.5))
		h.set_meta("bg_pace", randf_range(0.85, 1.15))
		h.set_meta("bg_phase", randf())
		zombies.append(h)




func _menu_runner_tick(delta: float) -> void :
	if menu_forest and menu_view_ready:
		_menu_forest_runner_tick(delta)
		return
	var gate: = world.get_gate_point()
	var z: = menu_runner
	match menu_runner_state:
		"wait":
			menu_runner_t -= delta
			if menu_runner_t <= 0:
				z = Zombie.new()
				add_child(z)
				z.init_zombie("runner", 3, skins, "zombie_runner_lean")
				z.scale = MENU_RUNNER_SCALE
				z.position = gate + Vector3(18.0, 0, 0)
				z.rotation.y = - PI / 2
				z.set_meta("assault", true)
				zombies.append(z)
				menu_runner = z
				menu_runner_state = "sprint"
				_menu_lightning()
				audio.play("zombie_attack", z.position + Vector3.UP, 0, 0.1)
		"sprint":
			z.position.x -= 5.0 * delta
			z.play("run", 1.0)
			if z.position.x - gate.x <= 1.05:
				menu_runner_state = "slam"
				menu_stand_x = z.position.x
				menu_swing_t = -1.0
				menu_step = 0
				menu_runner_t = randf_range(6.0, 9.0)
				z.attack_cd = 0.0
		"slam":


			if menu_swing_t >= 0:
				menu_swing_t -= delta
				if menu_swing_t < 0:
					_menu_hit(z, MENU_COMBO[(menu_step - 1) % MENU_COMBO.size()][0])
			if menu_step == 0 or z.body.is_done():
				var step: Array = MENU_COMBO[menu_step % MENU_COMBO.size()]
				menu_step += 1
				if step[0] == "kick" and menu_step > 1:
					_menu_lightning()
					_patch_boards()
				z.play_once(step[0], MENU_COMBO_SPEED)
				menu_swing_t = _attack_hit_time(z) if step[0] == "attack" else float(step[1])
				menu_swing_t /= MENU_COMBO_SPEED
				var reach: float = _attack_reach(z) if step[0] == "attack" else float(step[2])
				menu_stand_x = _board_face_x() + reach * MENU_RUNNER_SCALE.z

			z.position.x = move_toward(z.position.x, menu_stand_x, 1.5 * delta)


func _board_face_x() -> float:
	var face: = - INF
	for n in _menu_boards():
		face = maxf(face, (n.get_meta("rest_t") as Transform3D).origin.x + 0.05)
	return face


func _attack_reach(z: Zombie) -> float:
	return 0.78 if z.body.anim.get_animation("attack").length < 3.0 else 0.68



func _attack_hit_time(z: Zombie) -> float:
	return 1.05 if z.body.anim.get_animation("attack").length < 3.0 else 1.45




func _menu_hit(z: Zombie, move: String) -> void :
	barricade_shake = 1.0
	menu_cam_kick = 1.0
	var boards: = _menu_boards()
	var hit_z: = z.position.z + randf_range(-0.3, 0.3)
	for n in boards:
		if not n.has_meta("fall_vel"):
			_splinter(n, 3, hit_z)
	audio.play("barricade_hit", z.position)
	audio.play("barricade_break", z.position, -6, 0.1)
	if move == "attack":
		_drop_board(boards[0], hit_z)
	elif move == "headbutt":
		_drop_board(boards[boards.size() - 1], hit_z)


func _drop_board(n: MeshInstance3D, hit_z: float) -> void :
	if n.has_meta("fall_vel"):
		return
	n.set_meta("fall_vel", Vector3(-0.7, 0.8, 0))
	_splinter(n, 14, hit_z)
	audio.play("barricade_break", n.position, 0, 0.05)


func _menu_lightning() -> void :
	if light_state == "deep_night":
		return
	if not ui.reduced_flash:
		sun.light_energy = 2.2
		env.background_color = Color("6a6f80")
	audio.play("thunder", null, -8, 0.15)
	gust_t = 1.6


func _menu_bg(z: Zombie, delta: float) -> void :
	if z.has_meta("bg_axis"):
		_menu_forest_bg(z, delta)
		return
	var gate: = world.get_gate_point()
	var dir: float = z.get_meta("bg_dir")
	var heading: = float(z.get_meta("bg_heading", 0.0))
	var step: = Vector3(sin(heading), 0, cos(heading)) * dir * float(z.get_meta("bg_speed")) * delta
	z.position += step
	if absf(z.position.z - gate.z) > 14.0 or absf(z.position.x - gate.x) > 22.0:
		dir = - signf(z.position.z - gate.z) if absf(z.position.z - gate.z) > 14.0 else dir
		z.set_meta("bg_dir", dir)
	var face: = Vector3(sin(heading), 0, cos(heading)) * dir
	z.rotation.y = atan2(face.x, face.z)
	z.play("walk", 0.5 * float(z.get_meta("bg_pace", 1.0)))
	if not bool(z.get_meta("bg_sought", false)) and z.body and z.body.animating and z.body.anim.is_playing():
		var clip: = z.body.anim.get_animation(z.body.current_anim)
		if clip and clip.length > 0.0:
			z.body.anim.seek(fposmod(float(z.get_meta("bg_phase", 0.0)), 1.0) * clip.length, true)
		z.set_meta("bg_sought", true)


func _menu_boards() -> Array:
	var boards: = world.menu_breach.filter( func(b): return b.get_meta("board", false))
	boards.sort_custom( func(a, b): return a.get_meta("order") > b.get_meta("order"))
	return boards


func _splinter(n: MeshInstance3D, count: int, hit_z: float) -> void :
	for i in count:
		var chip: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.02 + randf() * 0.025, 0.025 + randf() * 0.035, 0.08 + randf() * 0.22)
		chip.mesh = bm
		chip.material_override = n.material_override
		chip.position = Vector3(n.position.x - 0.1, n.position.y + (randf() - 0.5) * 0.25, hit_z + (randf() - 0.5) * 0.4)
		chip.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		add_child(chip)
		effects.append({"node": chip, "life": 0.9, "vel": Vector3(-1.8 - randf() * 2.2, 0.8 + randf() * 2.5, (randf() - 0.5) * 3.0)})


func _patch_boards() -> void :
	for n in _menu_boards():
		n.transform = n.get_meta("rest_t")
		n.remove_meta("fall_vel")



func _shake_barricade(delta: float) -> void :
	barricade_shake = maxf(0, barricade_shake - delta * 6.0)
	var k: = barricade_shake * barricade_shake
	menu_cam_kick = maxf(0, menu_cam_kick - delta * 5.0)
	var i: = 0
	for n in _menu_boards():
		var rest_t: Transform3D = n.get_meta("rest_t")
		if n.has_meta("fall_vel"):
			var v: Vector3 = n.get_meta("fall_vel")

			if n.position.y > 0.06:
				v.y -= 9.0 * delta
				n.position += v * delta
				n.rotation.x = minf(n.rotation.x + 1.2 * delta, rest_t.basis.get_euler().x + 0.35)
				n.rotation.z = minf(n.rotation.z + 2.5 * delta, PI / 2)
			else:
				n.position.y = 0.06
				n.rotation = Vector3(0, 0, PI / 2)
				v = Vector3.ZERO
			n.set_meta("fall_vel", v)
			continue
		var side: = 1.0 if i % 2 == 0 else -1.0
		n.rotation = rest_t.basis.get_euler() + Vector3(0.07 * k * side, 0, 0.03 * k * side)
		n.position = rest_t.origin + Vector3(-0.16 * k, 0.02 * k * side, 0)
		i += 1


func _on_new_game() -> void :
	if _has_save():
		ui.show_screen("confirm_new")
		return
	_push_into_forest()





func _push_into_forest() -> void :
	if mode != "menu" or not (menu_forest and menu_view_ready) or menu_push_t >= 0.0:
		ui.show_screen("difficulty")
		return
	if ui.has_method("hide_menu_for_push"):
		ui.hide_menu_for_push()
	if ui.menu_backdrop and ui.menu_backdrop.has_method("clear_crack"):
		ui.menu_backdrop.clear_crack()
	if menu_runner and is_instance_valid(menu_runner):
		zombies.erase(menu_runner)
		menu_runner.queue_free()
	menu_runner = null
	menu_runner_state = "wait"
	menu_kick_done = true
	menu_shake = 0.0
	menu_cam_kick = 0.0
	menu_push_dist = MENU_PUSH_MAX
	menu_push_t = 0.0
	_menu_path_cut(true)

	get_tree().create_timer(MENU_SUNSET_HOLD).timeout.connect(_menu_fall_night)
	await get_tree().create_timer(MENU_PUSH_SECONDS).timeout
	if mode != "menu":
		return
	menu_push_t = MENU_PUSH_SECONDS
	menu_deep = true
	ui.show_screen("difficulty")


func _menu_reset_deep() -> void :
	_menu_swamp_clear(false)
	_menu_path_cut(false)
	if menu_ravens and is_instance_valid(menu_ravens):
		menu_ravens.queue_free()
	menu_ravens = null
	var thick: = world.get_node_or_null("MenuThickForestRoot") if world else null
	if thick:
		for n in ["MenuThickForest/ThickBushes", "MenuThickForest/ThickFerns", "MenuThickForest/MenuShrubs"]:
			var u: = thick.get_node_or_null(n) as Node3D
			if u:
				u.show()



func _menu_fall_night() -> void :
	if mode != "menu" or menu_push_t < 0.0:
		return
	light_state = "deep_night"
	_menu_swamp_clear(true)
	if weather and weather.has_method("set_menu_sky"):
		weather.set_menu_sky("deep_night")
	var thick: = world.get_node_or_null("MenuThickForestRoot") if world else null
	if thick:
		for n in ["MenuThickForest/ThickBushes", "MenuThickForest/ThickFerns", "MenuThickForest/MenuShrubs"]:
			var u: = thick.get_node_or_null(n) as Node3D
			if u:
				var tw: = create_tween()
				tw.tween_interval(1.0)
				tw.tween_callback(u.hide)
	if menu_ravens == null or not is_instance_valid(menu_ravens):
		menu_ravens = preload("res://scripts/menu/menu_ravens.gd").new()
		add_child(menu_ravens)
		menu_ravens.setup(Vector3(menu_eye.x, 0, menu_eye.z), (menu_fwd - menu_right * MENU_PUSH_LEFT).normalized(), menu_right)
	if audio and audio.has_method("has_sound") and audio.has_sound("raven"):
		audio.play("raven", null, -6, 0.1)



func _menu_swamp_clear(hide_them: bool) -> void :
	if world == null or not menu_view_ready:
		return
	var MF: = preload("res://scripts/menu/menu_forest.gd")
	var sc: Vector3 = MF.swamp_centre(menu_eye, menu_fwd, menu_right)
	var ce: Vector3 = Vector3(menu_eye.x, 0, menu_eye.z) + MF.pan_dir(menu_fwd, menu_right) * MENU_PUSH_MAX
	var ce2: = Vector2(ce.x, ce.z)
	var vd: Vector3 = MF.view_dir(menu_fwd, menu_right)
	var vd2: = Vector2(vd.x, vd.z)
	for rim in world.find_children("SwampMoonRim", "OmniLight3D", true, false):
		(rim as Light3D).visible = hide_them
	for n in world.find_children("Tree*", "MultiMeshInstance3D", true, false):
		var mmi: = n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.get_parent() is Node3D and String(mmi.get_parent().name).begins_with("Menu"):
			continue
		var bb: = mmi.global_transform * mmi.multimesh.get_aabb()
		if bb.size.x > 90.0 or bb.size.z > 90.0:
			continue
		var c: = bb.get_center()
		var far_card: = String(mmi.name).begins_with("TreeImpostors") and MF.in_swamp_cone(Vector2(c.x, c.z), ce2, vd2, 320.0)
		if Vector2(c.x - sc.x, c.z - sc.z).length() < 50.0 or MF.in_swamp_cone(Vector2(c.x, c.z), ce2, vd2, 84.0) or far_card:
			if hide_them and mmi.visible:
				mmi.visible = false
				mmi.set_meta("menu_swamp_hidden", true)
				_menu_cut_live = true
			elif not hide_them and mmi.has_meta("menu_swamp_hidden"):
				mmi.visible = true
				mmi.remove_meta("menu_swamp_hidden")


var _menu_cut_live: = false


# Collapse world trees / bushes whose footprint reaches within 5 m of the pan lens path (mid-pan trunk block, leaves in the lens).
func _menu_path_cut(cut: bool) -> void :
	if world == null or not menu_view_ready:
		return
	var MF: = preload("res://scripts/menu/menu_forest.gd")
	var e2: = Vector2(menu_eye.x, menu_eye.z)
	var pd: Vector3 = MF.pan_dir(menu_fwd, menu_right)
	var pd2: = Vector2(pd.x, pd.z)
	var ce2: = e2 + pd2 * MENU_PUSH_MAX
	var vd: Vector3 = MF.view_dir(menu_fwd, menu_right)
	var vd2: = Vector2(vd.x, vd.z)
	for n in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi: = n as MultiMeshInstance3D
		var mm: = mmi.multimesh
		if mm == null:
			continue
		if not cut:
			if mmi.has_meta("menu_path_cut"):
				var saved: Dictionary = mmi.get_meta("menu_path_cut")
				for i in saved:
					mm.set_instance_transform(int(i), saved[i])
				mmi.remove_meta("menu_path_cut")
			continue
		var nm: = String(mmi.name)
		var is_tree: = nm.begins_with("Tree")
		var par: = mmi.get_parent()
		var bushy: = nm.begins_with("Thick") or (par != null and String(par.name) == "MenuShrubs")
		if not (is_tree or bushy) or mm.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var rad: = 3.2 if is_tree else 0.9
		var saved: = {}
		var gx: = mmi.global_transform
		for i in mm.instance_count:
			var xf: = mm.get_instance_transform(i)
			var o: = gx * xf.origin
			if MF.clear_of_path(Vector2(o.x, o.z), rad, e2, ce2, vd2, pd2):
				continue
			saved[i] = xf
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), xf.origin))
		if not saved.is_empty():
			mmi.set_meta("menu_path_cut", saved)
			_menu_cut_live = true


func _menu_push_frac() -> float:
	if menu_deep:
		return 1.0
	if menu_push_t < 0.0:
		return 0.0
	var x: = clampf(menu_push_t / MENU_PUSH_SECONDS, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _on_load_game() -> void :
	if _has_save() and _load_run():
		return
	_enter_create()


func _saved_day() -> int:
	var d: = Profile.read_with_backup(run_path)
	if typeof(d.get("run")) != TYPE_DICTIONARY:
		return 0
	return int(d.run.get("day", 0))




func _on_setting(key: String, value: Variant) -> void :
	profile.settings[key] = value
	if key == "difficulty":
		ui.difficulty = str(value)
		if not run.is_empty():
			run.difficulty = str(value)
			_save_run()
			ui.toast("Difficulty is now %s" % str(value).capitalize())
	profile.save()
	preload("res://scripts/settings_file.gd").save_from(profile.settings)
	_apply_settings()
	ui.render_settings(profile.settings, services.status_text())


func _apply_settings() -> void :
	var s: Dictionary = Platform.merge_look_settings(profile.settings)
	profile.settings = s
	ui.apply_options(s)
	if s.has("difficulty"):
		ui.difficulty = str(s.difficulty)
	if voice_ui and voice_ui.has_method("set_touch_controls"):
		voice_ui.set_touch_controls(Platform.wants_touch(s))
	if camera:
		camera.fov = float(s.fov)
	if not _cam_arg:
		cam_offset = Platform.cam_offset_for(s)
	_set_bus_volume("Master", float(s.get("master", 1.0)))
	_set_bus_volume("SFX", s.sfx)
	_set_bus_volume("Music", s.music)
	var voice_bus: = AudioServer.get_bus_index("Voice")
	if voice_bus >= 0:
		AudioServer.set_bus_volume_db(voice_bus, linear_to_db(maxf(float(s.get("voice", 1.0)), 0.0001)))
	var q: String = s.quality
	var shadows_on: = bool(s.get("shadows", true)) and q != "low"
	sun.shadow_enabled = shadows_on
	sun.directional_shadow_max_distance = {"low": 36.0, "medium": 70.0, "high": 110.0}[q]
	var vp: = get_viewport()
	vp.msaa_3d = {"low": Viewport.MSAA_DISABLED, "medium": Viewport.MSAA_2X, "high": Viewport.MSAA_4X}[q]
	var scale: = float(s.get("resolution_scale", 1.0)) * (0.75 if q == "low" else 1.0)
	vp.scaling_3d_scale = clampf(scale, 0.5, 1.0)
	RenderingServer.directional_shadow_atlas_set_size(4096 if q == "high" else (1024 if q == "low" else 2048), true)
	env.ssao_enabled = q == "high"
	if mode == "play" and camera:
		camera.far = float(s.get("view_distance", 3000.0))
	Engine.max_fps = int(s.get("fps_cap", 0))
	var mobile: = OS.has_feature("web") or OS.has_feature("mobile")
	Engine.physics_ticks_per_second = 30 if q == "low" else (45 if mobile else 60)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(s.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)
	var master_bus: = AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_mute(master_bus, bool(s.get("audio_mute", false)))
	if voice:
		voice.mic_gain = clampf(float(s.get("mic_volume", 1.0)), 0.0, 1.0)
		voice.mute_others = bool(s.get("mute_others", false))
		if voice.has_method("set_mode"):
			voice.set_mode(0 if bool(s.get("voice_ptt", true)) else 1)
		if voice.has_method("set_self_mute"):
			voice.set_self_mute(bool(s.get("mute_self", true)))


func _place_cover() -> void :
	_place_cover_for(_actor() if _actor() else player)


func _place_cover_for(who: Player) -> void :
	if mode != "play" or run.is_empty() or who == null:
		return

	var at: = EnvCamp.snap_cover(run, BenchHost.cover_at(who), world.get_spawn_point())
	var reason: = BenchHost.place_cover(run, who, at)
	if reason != "":
		ui.toast(reason)
		return
	if cover_field:
		cover_field.rebuild()
	_save_run()
	_update_hud()


func _build_defense() -> void :
	if mode != "play" or not FieldDefenses.ENABLED:
		return
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("build")
		return
	var who: = _actor()
	var direction: = Vector3(sin(who.rotation.y), 0, cos(who.rotation.y))
	var at: = EnvCamp.snap_defense(run, who.position + direction * 2.5)
	var ray: = PhysicsRayQueryParameters3D.create(who.position + Vector3.UP, at + Vector3.UP, 1)
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		ui.toast("Place stakes on clear ground")
		return
	var reason: = FieldDefenses.place(run, at)
	if reason != "":
		ui.toast(reason)
		return
	defenses.rebuild()
	if cover_field:
		cover_field.rebuild()
	audio.play("barricade_hit", at, -5)
	ui.toast("Stakes placed. Lead zombies through them")
	_save_run()


func _set_bus_volume(bus: String, v: float) -> void :
	var idx: = AudioServer.get_bus_index(bus)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus)
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))




func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_PAUSED and mode == "play" and not get_tree().paused:
		_pause()
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:

		print("quit: %s" % ("window close requested" if what == NOTIFICATION_WM_CLOSE_REQUEST else "app paused"))
		_save_run(what == NOTIFICATION_APPLICATION_PAUSED)
		if services:
			services.upload()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()



func _on_back() -> void :
	if ui == null or mode == "loading":
		return
	if is_chat_open():
		_close_chat()
		return
	if mission_ui and mission_ui.is_open():
		mission_ui.close()
		return
	if machine and machine.panel_open():
		machine.close_panel()
		return
	match ui.current:
		"play":
			_pause()
		"settings":
			if get_tree().paused:
				_resume()
			else:
				_enter_menu()
		"legal":
			ui.show_screen("settings")
		"dead":
			player.avatar.revive()
			_enter_menu()
		"create", "confirm_new":
			_enter_menu()
		"menu":
			pass
		"shop":
			_leave_shop()


func _on_settings_pressed() -> void :
	if mode == "intro" and not run.is_empty() and not ui.loading_hold:
		_save_run()
		get_tree().paused = true
		for n in get_children():
			if n is OmjIntro:
				n.set_hidden(true)
		ui.open_settings("play")
	elif mode == "play":
		_pause()
	else:
		ui.open_settings("menu")


func _pause() -> void :
	if mode != "play":
		return
	_save_run()
	get_tree().paused = true
	ui.open_settings("play")
	_refresh_friends_ui()


func _resume() -> void :
	get_tree().paused = false
	for n in get_children():
		if n is OmjIntro:
			n.set_hidden(false)

	ui.show_screen("intro" if mode == "intro" and not StoryState.has_watch(run) else "play")


func _quit_to_menu() -> void :
	_record_run_score()
	_save_run()
	get_tree().paused = false
	_enter_menu()


func _record_run_score() -> void:
	# Nights survived is how many nights were finished. Play Games ids are blank, so this stays local.
	if run.is_empty() or profile == null:
		return
	var who: = profile.player_name if str(profile.player_name).strip_edges() != "" else "You"
	NightBoard.submit(who, str(run.get("difficulty", "normal")), maxi(0, int(run.day) - 1))


func _has_save() -> bool:
	return FileAccess.file_exists(run_path) or FileAccess.file_exists(run_path + ".bak")




func _delete_save() -> void :
	if run_save_locked:
		return
	for file in [run_path, run_path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func _on_confirm_new() -> void :
	if run_save_locked:
		ui.toast("This run was saved by a newer version and was not removed")
		return
	_delete_save()
	_push_into_forest()


func _on_restore_backup_pressed() -> void :
	var result: = SaveBackups.restore_last_backup()
	if not bool(result.get("ok", false)):
		ui.set_restore_backup_status("No backup to restore")
		return
	profile.save_locked = false
	run_save_locked = false
	var loaded: = profile.load_profile()
	if not loaded and profile.save_locked:
		ui.set_restore_backup_status("Restored files could not be read")
		return
	ui.render_settings(profile.settings, services.status_text() if services else "")
	var label: = str(result.get("dir_name", "previous save"))
	ui.set_restore_backup_status("Restored backup from %s" % label)




func _save_run(interrupted: = false) -> void :
	if run_save_locked or run.is_empty() or mode != "play":
		return
	run.phase = cycle.phase
	run.phase_t = cycle.t
	run.phase_frac = cycle.frac()

	var at: = _outside_pos()
	var data: = {"v": SaveMigrations.RUN_VERSION, "run": run, "player": [at.x, at.z], "interrupted": interrupted, "world": Expansions.WORLD_VERSION}
	if not Profile.write_atomic(run_path, JSON.stringify(data)):
		return
	profile.save()


static func resumes_on_launch(save: Dictionary) -> bool:
	return typeof(save.get("run")) == TYPE_DICTIONARY and bool(save.get("interrupted", false))



func _load_run() -> bool:
	if not FileAccess.file_exists(run_path) and not FileAccess.file_exists(run_path + ".bak"):
		return false
	var d: = Profile.read_with_backup(run_path)
	if not SaveMigrations.is_run_document_usable(d):
		push_error("Saved run and its backup are unreadable; moving them aside and starting fresh")
		SaveBackups.quarantine_pair(run_path)
		return false
	if SaveMigrations.is_newer_run(d):
		push_error("Run version %d is newer than this build (%d); keeping the files and not saving over them" % [SaveMigrations.run_version(d), SaveMigrations.RUN_VERSION])
		run_save_locked = true
		return false
	d = SaveMigrations.migrate_run_document(d)
	if Profile.last_read_tampered and not profile.tampered:
		push_warning("Run save signature mismatch: progress kept, leaderboards and achievements off")
		profile.tampered = true
		profile.save()
	run = d.run

	var hp: = float(run.get("hp", _max_hp()))
	run.hp = clampf(hp if not is_nan(hp) else _max_hp(), 1.0, _max_hp())
	run.pistol_owned = bool(run.get("pistol_owned", false))
	_ensure_shop_fields()
	if not run.has("loot_searched"):
		run.loot_searched = {}
	for k in run.lvl:
		run.lvl[k] = int(run.lvl[k])
	player.apply_look(profile.look)
	player.position = Vector3(d.player[0], 0, d.player[1])
	if not bool(run.get("school_passed", false)) and not _in_forest(player.position):
		player.position = _woods_spawn()
	player.position.y = 0.0
	if StoryState.has_watch(run):
		_attach_wrist_watch()
	player.rotation = Vector3(0, PI / 2, 0)
	cycle.phase = run.phase
	Season.apply(run)
	var phase_len: = DayNightCycle.NIGHT_SECONDS if run.phase == "night" else Season.day_seconds(run.season)
	cycle.t = DayNightCycle.resume_t(run, phase_len)
	_enter_play()
	if cycle.phase == "night":
		spawner.begin(run.day, player.position, run.weather, get_world_3d().navigation_map, _loop_seated_count())
		spawner.skip(cycle.t)
	print("resume: phase=%s phase_t=%.0f day=%d" % [cycle.phase, cycle.t, run.day])
	return true




func _update_spitter(z: Zombie, delta: float, pp: Vector3, nav_map: RID) -> void :
	var flat: = pp - z.position
	flat.y = 0
	if flat.length() > 9.0:
		z.steer(pp, delta, nav_map)
		z.play("walk", z.t.speed / 1.1)
		return
	z.play("walk", 0.0)
	z.rotation.y = atan2(flat.x, flat.z)
	z.attack_cd -= delta
	if z.attack_cd <= 0:
		z.attack_cd = 3.0
		var blob: = MeshInstance3D.new()
		var sphere: = SphereMesh.new()
		sphere.radius = 0.15
		sphere.height = 0.3
		blob.mesh = sphere
		blob.material_override = _unshaded(Color("9bd14a"))
		add_child(blob)
		var from: = z.position + Vector3(0, 1.4, 0)
		blob.position = from
		audio.play("spit", z.position, 0)
		z.spit()
		effects.append({"node": blob, "life": 0.9, "spit": true, "t": 0.0, "from": from, "to": pp + Vector3(0, 1, 0)})



func _attack_cause() -> String:
	return "night" if cycle.phase == "night" else "day"


func _spit_land() -> void :
	if not debug_god:
		_hurt(Difficulty.zombie_dmg(Zombie.TYPES.spitter.player_dmg, run))
	ui.hurt_flash()
	if run.hp <= 0:
		_die(_attack_cause())




func _take_shot(path: String, quit_after: bool) -> void :

	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_move_to_foreground()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err: = get_viewport().get_texture().get_image().save_png(path)
	var alive: = zombies.filter( func(z): return not z.dead).size()
	var day: int = run.get("day", 0)
	if cycle == null:
		print("shot saved: %s (%s) loading" % [path, error_string(err)])
	else:
		print("shot saved: %s (%s) day=%d phase=%s t=%.0f fps=%d zombies=%d spawned=%d hp=%.0f hunger=%.0f pos=%s rad=%s dead_zone=%s food=%d medicine=%d ammo=%d pistol=%s money=%d" % [
			path, error_string(err), day, cycle.phase, cycle.t, Engine.get_frames_per_second(), alive, spawner.spawned, 
			run.get("hp", 0.0), run.get("hunger", 0.0), player.position, player.in_radiation, player.in_dead_zone, 
			run.get("food", 0), run.get("medicine", 0), run.get("ammo_reserve", 0), run.get("pistol_owned", false), profile.coins])
	if not quit_after:
		return
	if recorder:
		recorder.set_recording_active(false)
		print("audio saved: %s" % error_string(recorder.get_recording().save_to_wav(record_path)))
	get_tree().quit()




func _update_ambience(delta: float) -> void :
	var indoors: = player != null and world != null and world.is_indoors(player.position)
	audio.set_ambience(weather.rain_sound_level(), delta, indoors)
	audio.set_music(_is_night(), delta, indoors and mode == "play", int(run.get("day", 1)) >= 12)
	audio.set_health(float(run.get("hp", 100)) / _max_hp() if mode == "play" else 1.0, delta)
	audio.tick_v102(self, delta)
	if mode == "menu":

		menu_sfx_timer -= delta
		if menu_sfx_timer <= 0:
			var burst: = 1 + randi() % 3
			for i in burst:
				get_tree().create_timer(i * randf_range(0.18, 0.4)).timeout.connect( func(): audio.play("distant_gun", null, -14, 0.1))
			menu_sfx_timer = randf_range(2.5, 7.0)




func _on_google() -> void :
	if not services.is_android:
		ui.toast("Google Play Games is available in the Android version")
		return
	services.sign_in()


func _on_services_status() -> void :
	ui.render_settings(profile.settings, services.status_text())
	if mode == "menu":
		ui.render_menu(_saved_day(), profile.best_day, int(profile.best_nightmare_nights))



func _fog_mult() -> float:
	return 1.5 if run.get("weather", "") == "fog" else 1.0




const SHOP_STAGE: = Vector3(0, 0, -3000)
const SHOP_DOOR_RANGE: = 5.0


func _near_shop() -> bool:
	return not run.is_empty() and world.has_shop() and player.position.distance_to(world.get_shop_point()) < SHOP_DOOR_RANGE



func _ensure_shop_fields() -> void :
	run.gun = str(run.get("gun", "pistol"))
	run.guns = run.get("guns", [])


	for inv in [run, run.get("bag", {}).get("items", {})]:
		if not ShopStock.GUNS.has(str(inv.get("gun", "pistol"))):
			inv.gun = "pistol"
		inv.guns = inv.get("guns", []).filter( func(g): return ShopStock.GUNS.has(g))
		var items: Dictionary = inv.get("items", {})
		for id in items.keys():
			if not LootTable.ITEMS.has(id):
				items.erase(id)
	for k in ["clips", "ammo"]:
		var d: Dictionary = run.get(k, {})
		for key in d:
			d[key] = int(d[key])
		run[k] = d

	run.grenades = int(run.get("grenades", 0)) if ShopStock.LETHALS_ENABLED else 0
	run.molotovs = int(run.get("molotovs", 0)) if ShopStock.LETHALS_ENABLED else 0
	run.smoke_bombs = int(run.get("smoke_bombs", 0)) if ShopStock.LETHALS_ENABLED else 0
	run.armor = float(run.get("armor", 0.0))
	if not run.has("attachments") or typeof(run.attachments) != TYPE_DICTIONARY:
		run.attachments = {}
	if not run.has("covers") or typeof(run.covers) != TYPE_ARRAY:
		run.covers = []
	LateLock.ensure_defaults(run)
	LevelRewards.ensure_defaults(run)
	_ensure_mission_fields()



func _enter_shop() -> void :
	if world and world.forest_only:
		return
	if mode != "play":
		return
	for z in zombies:
		if not z.dead and z.position.distance_to(player.position) < 12.0:
			ui.toast("Clear the zombies first")
			return
	mode = "loading"
	cycle.running = false
	shop_ui.set_prompt(false)
	_show_loading()
	await _fake_load("Walking into the store")
	audio.play("store_door", null, -2)
	loading_zombie.queue_free()
	loading_zombie = null
	shop_interior = ShopInterior.new()
	shop_interior.position = SHOP_STAGE
	add_child(shop_interior)
	shop_interior.build()
	env.background_color = Color.BLACK
	env.fog_enabled = false
	env.ambient_light_energy = 0.35
	sun.light_energy = 0.0
	flood.light_energy = 0.0
	camera.far = 60
	cam_pos = SHOP_STAGE + shop_interior.camera_pos
	cam_target = SHOP_STAGE + shop_interior.camera_target
	camera.position = cam_pos
	cam_look = cam_target
	camera.look_at(cam_look)
	mode = "shop"
	ui.show_screen("shop")
	if _shop_open_category != "":
		shop_ui.category = _shop_open_category
		shop_ui.locked_category = _shop_open_category
		shop_ui.show_craft = _shop_open_category == WorkbenchStation.OPEN_CATEGORY
		_shop_open_category = ""
	else:
		shop_ui.locked_category = ""
		shop_ui.show_craft = false
	shop_ui.open(profile, run)
	_owner_greet()
	print("shop: entered coins=%d spent=%d" % [profile.coins, profile.shop_spent])



func _owner_greet() -> void :
	owner_idle = 0.0
	var story: = ShopOwner.pending_story(profile)
	var offer: bool = ShopOwner.offers_job(profile) and not run.mission.get("owner", false)
	shop_ui.show_job(offer)
	if story != "":

		profile.owner_stories = 2 if profile.shop_spent >= ShopOwner.JOB_AT else 1
		profile.save()
		_owner_say(story)
		print("owner: story %s" % story)
		return
	if ShopOwner.reveals_warehouse(profile):
		profile.warehouse_known = true
		profile.save()
		_update_markers()
		_owner_say("warehouse")
		print("owner: reveals the warehouse")
		return
	_owner_say("job_later" if offer else "greet")



func _owner_say(kind: String) -> void :
	if owner_voice == null:
		owner_voice = AudioStreamPlayer.new()
		owner_voice.bus = "SFX"
		owner_voice.process_mode = Node.PROCESS_MODE_ALWAYS
		owner_voice.finished.connect(_owner_next)
		add_child(owner_voice)
	owner_queue = ShopOwner.speech(profile, kind)
	print("owner: says %s" % [owner_queue])
	_owner_next()


func _owner_next() -> void :
	if owner_queue.is_empty():
		return
	owner_voice.stream = load(owner_queue.pop_front())
	owner_voice.play()



func _update_owner(delta: float) -> void :
	if owner_voice and owner_voice.playing:
		return
	owner_idle += delta
	if owner_idle > OWNER_IMPATIENT_SECONDS and not shop_ui.job_panel.visible:
		owner_idle = 0.0
		_owner_say("impatient")


func _on_owner_job(accepted: bool) -> void :
	owner_idle = 0.0
	shop_ui.show_job(false)
	if not accepted:
		_owner_say("job_later")
		return
	if not run.mission.is_empty():
		_owner_say("job_busy")
		return
	run.mission = ShopOwner.job()
	run.mission.day = run.day
	run.mission.spawned = false
	run.mission.held = 0.0
	run.mission.outside = 0.0
	_update_markers()
	_save_run()
	_owner_say("job_taken")
	print("owner: job accepted pays %d" % run.mission.payout)


func _leave_shop() -> void :
	if mode != "shop":
		return
	mode = "loading"
	shop_ui.locked_category = ""
	shop_ui.show_craft = false
	shop_ui.close()
	_owner_say("leave")
	shop_interior.queue_free()
	shop_interior = null
	_show_loading()
	await _fake_load("Heading back out")
	loading_zombie.queue_free()
	loading_zombie = null
	env.fog_enabled = true
	camera.far = 3000
	if typeof(_shop_return) == TYPE_DICTIONARY:
		player.position = _shop_return.pos
		player.rotation = _shop_return.rot
	else:
		player.position = world.get_shop_point() + Vector3( - SHOP_DOOR_RANGE - 1.0, 0, 0)
		player.rotation = Vector3(0, - PI / 2, 0)
	_shop_return = null
	mode = "play"
	cycle.running = true
	ui.show_screen("play")
	_frame_camera("play")
	camera.position = cam_pos
	cam_look = cam_target
	_update_hud()
	_save_run()

	services.upload()
	print("shop: left coins=%d guns=%s" % [profile.coins, ShopStock.owned_guns(run)])




const WAREHOUSE_DOOR_RANGE: = 3.5



func _outside_pos() -> Vector3:
	if env_world and env_world.inside():
		return env_world.outside_pos()
	return world.get_warehouse_point() if warehouse else player.position



func _enter_warehouse() -> void :
	if world and world.forest_only:
		return
	if mode != "play" or warehouse:
		return
	for z in zombies:
		if not z.dead and z.position.distance_to(player.position) < 12.0:
			ui.toast("Clear the zombies first")
			return
	mode = "loading"
	shop_ui.set_prompt(false)
	_show_loading()
	warehouse = WarehouseInterior.new()
	add_child(warehouse)
	warehouse.build()

	var baked: = [false]
	warehouse.nav.bake_finished.connect( func(): baked[0] = true, CONNECT_ONE_SHOT)
	warehouse.nav.bake_navigation_mesh(true)
	await _fake_load("Prying open the warehouse")
	while not baked[0]:
		await get_tree().process_frame

	var nav_map: = get_world_3d().navigation_map
	var probe: = warehouse.get_exit_point()
	for i in 60:
		if NavigationServer3D.map_get_closest_point(nav_map, probe).distance_to(probe) < 1.0:
			break
		await get_tree().physics_frame
	loading_zombie.queue_free()
	loading_zombie = null
	for m in warehouse.markers:
		m.searched_day = int(run.loot_searched.get(LootTable.key(m.position), -1))
		m._refresh(run.day)

	var left: = maxi(0, WarehouseInterior.ZOMBIES - int(run.warehouse_dead))
	var points: = warehouse.zombie_points()
	for i in left:
		var at: = NavigationServer3D.map_get_closest_point(nav_map, points[i])
		var z: = _spawn_at("runner" if i % 5 == 4 else "walker", at)
		z.set_meta("roam", true)
		z.set_meta("home", at)
		z.set_meta("warehouse", true)


	for i in PestBody.WAREHOUSE_COUNT:
		var spot: Vector3 = points[(i * 7) % points.size()] + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		var at: = NavigationServer3D.map_get_closest_point(nav_map, spot)
		var p: = _spawn_at("bird" if i % 3 == 2 else "rat", at)
		p.set_meta("roam", true)
		p.set_meta("home", at)
		p.set_meta("warehouse", true)
		p.set_meta("aggro", Roamers.PEST_AGGRO)
	env.fog_enabled = false
	weather.precip_fx.visible = false
	player.position = warehouse.get_exit_point()
	player.rotation = Vector3(0, PI / 2, 0)
	mode = "play"
	ui.show_screen("play")
	_frame_camera("play")
	camera.position = cam_pos
	cam_look = cam_target
	_light_warehouse()
	_update_hud()
	print("warehouse: entered zombies=%d pests=%d containers=%d dead_before=%d" % [left, PestBody.WAREHOUSE_COUNT, warehouse.markers.size(), run.warehouse_dead])



func _leave_warehouse() -> void :
	if mode != "play" or warehouse == null:
		return
	mode = "loading"
	shop_ui.set_prompt(false)
	_drop_warehouse()
	_show_loading()
	await _fake_load("Heading back out")
	loading_zombie.queue_free()
	loading_zombie = null
	env.fog_enabled = true
	camera.far = 3000
	player.position = world.get_warehouse_point() + Vector3( - WAREHOUSE_DOOR_RANGE - 1.0, 0, 0)
	player.rotation = Vector3(0, - PI / 2, 0)
	mode = "play"
	ui.show_screen("play")
	_frame_camera("play")
	camera.position = cam_pos
	cam_look = cam_target
	_update_hud()
	_save_run()
	print("warehouse: left dead=%d" % run.warehouse_dead)



func _drop_warehouse() -> void :
	if warehouse == null:
		return
	for i in range(zombies.size() - 1, -1, -1):
		if zombies[i].has_meta("warehouse"):
			zombies[i].queue_free()
			zombies.remove_at(i)
	warehouse.queue_free()
	warehouse = null
	if weather and weather.precip_fx:
		weather.precip_fx.visible = true
	if env:
		env.fog_enabled = true
	if camera:
		camera.far = 3000




func _light_warehouse() -> void :
	sun.light_energy = 0.0
	flood.light_energy = 0.0
	flood.visible = false
	env.ambient_light_energy = 0.3
	env.background_color = Color.BLACK


func _fake_load(_step: String) -> void :
	return


func _shop_stash_for(id: String) -> Dictionary:
	var it: = ShopStock.item(id)
	if it.is_empty():
		return run
	if not (coop and coop.is_authority() and _act_origin != null and _act_origin != player):
		return run
	if it.kind not in ["gun", "ammo", "melee", "attachment"]:
		return run
	var slot: = _slot_for_avatar(_act_origin)
	if slot == 0:
		return run
	var st: Dictionary = coop.ensure_combat(slot)
	if not st.has("pistol_owned"):
		st["pistol_owned"] = false
	if not st.has("ammo_reserve"):
		st["ammo_reserve"] = 0
	if typeof(st.get("guns", null)) != TYPE_ARRAY:
		st["guns"] = []
	if typeof(st.get("clips", null)) != TYPE_DICTIONARY:
		st["clips"] = {}
	if typeof(st.get("ammo", null)) != TYPE_DICTIONARY:
		st["ammo"] = {}
	if typeof(st.get("melee_owned", null)) != TYPE_ARRAY:
		st["melee_owned"] = ["bat"]
	if typeof(st.get("lvl", null)) != TYPE_DICTIONARY:
		st["lvl"] = run.get("lvl", {})
	if typeof(st.get("upgrades", null)) != TYPE_DICTIONARY:
		st["upgrades"] = {}
	if typeof(st.get("attachments", null)) != TYPE_DICTIONARY:
		st["attachments"] = {}
	return st


func _coop_friend_may_shop(id: String) -> bool:
	var it: = ShopStock.item(id)
	if it.is_empty():
		return false

	return ShopStock.guest_may_buy(id, _act_origin != null and bool(_act_origin.get_meta("in_workbench", false)))


func _on_buy(id: String) -> void :
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("shop", {"id": id})
		return
	if coop and coop.is_authority() and _act_origin != null:
		if _coop_actor_dead(_act_origin) or not _coop_at_shop_for(_act_origin):
			return
		if _act_origin != player and not _coop_friend_may_shop(id):
			ui.toast("Only the host can buy or sell that")
			return
	var stash: = _shop_stash_for(id)
	var before: = profile.coins
	var reason: = ShopStock.buy(profile, stash, id)
	if bot and reason == "":
		bot.record("sales" if id.begins_with("sell:") else "shop", profile.coins - before)
	owner_idle = 0.0
	if reason != "":
		audio.play("denied", null, -4)
		ui.toast(reason)
		if reason == "Not enough cash":
			_owner_say("broke")
		return
	var it: = ShopStock.item(id)
	audio.play("reload" if it.kind in ["gun", "ammo", "upgrade"] else "rummage", null, -2)
	audio.play("cash", null, -4, 0.02)
	if it.kind == "gun":
		stash["gun"] = id
		stash["weapon"] = "pistol"
	elif it.kind == "melee":
		stash["melee"] = id
	ui.toast({"upgrade": "Upgraded %s", "sell": "Sold %s"}.get(it.kind, "Bought %s") % it.name.to_lower())
	if shop_ui and shop_ui.profile:
		shop_ui.refresh()
	if ShopOwner.pending_story(profile) != "":
		_owner_greet()
	else:
		_owner_say("bought")
	print("shop: bought %s coins=%d" % [id, profile.coins])


func _hurt(dmg: float) -> void :
	if respawn_grace > 0:
		return
	player.avatar.hurt()
	var soak: = minf(run.armor, dmg * 0.5)
	run.armor -= soak
	run.hp -= dmg - soak


func _throw(kind: String) -> void :
	if not ShopStock.LETHALS_ENABLED:
		return
	if kind != "grenade" and kind != "molotov" and kind != "smoke_bomb":
		return
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("throw", {"kind": kind})
		return
	var key: = kind + "s"
	if (_act_origin == null and mode != "play") or run.is_empty():
		return
	if int(run.get(key, 0)) <= 0:
		if _act_origin == null or _act_origin == player:
			ui.toast("No %s. Buy them at the gun store" % {"grenade": "grenades", "molotov": "molotovs", "smoke_bomb": "smoke bombs"}.get(kind, kind))
		return
	if not _coop_consume_ready():
		return
	run[key] -= 1
	_coop_arm_consume()
	var who: = _actor()
	var z: = _nearest_zombie()
	var fwd: = Vector3(sin(who.rotation.y), 0, cos(who.rotation.y))
	var target: Vector3 = z.position if z else who.position + fwd * 9.0
	_face(target)
	if who.avatar:
		who.avatar.throw_item()
	audio.play("swing", null, -6)
	var g: = Grenade.new()
	add_child(g)
	g.throw(kind, who.position + Vector3(0, 1.6, 0), Vector3(target.x, 0.15, target.z))
	g.burst.connect(_on_burst.bind(kind))
	_update_hud()


func _on_burst(pos: Vector3, radius: float, dmg: int, kind: String) -> void :
	if kind == "smoke_bomb":
		for z in zombies.duplicate():
			if z.dead:
				continue
			var d: = Vector3(z.position.x - pos.x, 0, z.position.z - pos.z)
			if d.length() <= radius:
				z.snare = maxf(float(z.snare), LoopTuning.SMOKE_SNARE)
		return
	if kind == "grenade":
		audio.play("explosion", pos, 6, 0.1)
		audio.play("thunder", pos, -4, 0.2)
	else:
		audio.play("glass", pos, 0, 0.1)
		audio.play("ignite", pos, 0, 0.1)
	for z in zombies.duplicate():
		if z.dead:
			continue
		var d: = Vector3(z.position.x - pos.x, 0, z.position.z - pos.z)
		if d.length() > radius:
			continue
		var hit: = dmg if kind != "grenade" else maxi(1, roundi(dmg * (1.0 - 0.6 * d.length() / radius)))
		_damage_zombie(z, hit, z.position + Vector3(0, 1.0, 0))
		if kind == "grenade" and not z.dead and z.type != "boss":
			z.position += d.normalized() * 2.0
	var pd: = Vector3(player.position.x - pos.x, 0, player.position.z - pos.z).length()
	if pd < radius * 0.6 and not debug_god:
		_hurt(dmg * 0.5 if kind == "grenade" else 1.0)
		ui.hurt_flash()



func _pellet_splash(main: Zombie, point: Vector3, spec: Dictionary) -> void :
	for i in 3:
		_queue_shot_tracer(point + Vector3((randf() - 0.5) * 1.6, (randf() - 0.5) * 0.6, (randf() - 0.5) * 1.6))
	for z in zombies:
		if z == main or z.dead:
			continue
		if z.position.distance_to(main.position) < 2.5:
			_damage_zombie(z, _gun_dmg() * 2, z.impact_point())


func _check_snaps() -> void :
	for s in snaps.duplicate():
		if elapsed >= s.t:
			snaps.erase(s)
			_take_shot("%s/%s.png" % [shot_out, s.name], snaps.is_empty())


func _fire_held() -> bool:
	if debug_bot_days > 0 or debug_tour != "":
		return false
	if is_chat_open():
		return false
	var trigger: = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	var face: = Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE) or ui.fire_btn.button_pressed or trigger or face


func _debug_release(pos: Vector2) -> void :
	var ev: = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)




const RADIO_AT_BASE: = Vector3(4, 0, 3)
const BAG_PICKUP_RANGE: = 2.0
const NEST_WAKE_RANGE: = 25.0

const RESPAWN_GRACE: = 5.0


func _forest_or_guide_hint() -> String:
	# Forest story objectives replace the survival hint while that opening is running.
	var story_hint: = ForestStory.objective(self)
	if story_hint != "":
		return story_hint
	return SurvivalGuide.hint(run, profile.tutorial_done, cycle.phase, not world.forest_only)


func _interact_text() -> String:
	if mode != "play" or run.is_empty():
		return ""
	var forest_prompt: = ForestStory.prompt(self)
	if forest_prompt != "":
		return forest_prompt

	if bool(run.get("downed", false)) or _coop_self_downed:
		return "You're down. A teammate can revive you"
	if _nearest_downed(player) != null:
		return "Revive teammate"

	if StoryDirector.of(self).dialogue_open():
		return ""
	var omj_text: = StoryDirector.of(self).interact_text()
	if omj_text != "":
		return omj_text
	var haul_text: = AnimHooks.haul_text(self)
	if haul_text != "":
		return haul_text
	if env_world:
		var env_text: = env_world.interact_text()
		if env_text != "":
			return env_text

	var as_guest: = coop != null and coop.role == CoopSession.Role.CLIENT
	if workbench and not as_guest and workbench.near(player.position):
		return workbench.interact_text()
	var bed_text: = "" if as_guest else BedSave.interact_text(self, player.position)
	if bed_text != "":
		return bed_text
	if not as_guest and _late_pass_text() != "":
		return _late_pass_text()
	if _near_shop():
		return "Enter store"
	if warehouse == null and not world.forest_only and player.position.distance_to(world.get_warehouse_point()) < WAREHOUSE_DOOR_RANGE:
		return "Enter warehouse"
	if warehouse and warehouse.near_exit(player.position):
		return "Leave warehouse"
	if machine and warehouse == null and machine.near(player.position):
		return machine.interact_text()
	if radio_node and player.position.distance_to(radio_node.position) < Radio.PICKUP_RANGE:
		return "Open radio" if run.radio_found else "Pick up the radio"
	var hint: String = loot._barricade_hint()
	if hint != "":
		return hint
	var weather_text: = weather.interact_text()
	if weather_text != "":
		return weather_text
	if Carry.count(run, "cover") > 0 and warehouse == null and not as_guest:
		return "Place cover"
	return ""


func _interact() -> void :
	# Forest story claims the generator and the radio parts before the other prompts.
	if ForestStory.interact(self):
		return
	if StoryDirector.of(self).interact():
		return
	if coop and coop.role == CoopSession.Role.CLIENT:
		if _coop_self_downed:
			return

		if _nearest_downed(player) != null:
			coop.send_action("revive")
			if ui:
				ui.toast("Reviving...")
			return
		coop.send_action("interact")
		return
	if bool(run.get("downed", false)):
		return
	if _interact_text() == "Revive teammate":
		_begin_revive(player)
		return
	if AnimHooks.haul_interact(self, player):
		return
	if env_world and env_world.interact(env_world.interact_text()):
		return
	if _try_job_interact():
		return
	if _interact_text().begins_with("Repair barricade"):
		loot._repair_barricade()
		return
	if machine and warehouse == null and machine.near(player.position):
		AnimHooks.machine_used(self, player, machine.interact_text())
		machine.interact()
		return
	match _interact_text():
		"Upgrade at the workbench":
			_shop_open_category = WorkbenchStation.OPEN_CATEGORY
			_shop_return = {"pos": player.position, "rot": player.rotation}
			_enter_shop()
		"Place cover":
			_place_cover()
		BedSave.PROMPT:
			_save_at_bed()
		"Pick up the armory pass":
			_take_armory_pass()
		"Enter store":
			_shop_return = null
			_enter_shop()
		"Enter warehouse":
			_enter_warehouse()
		"Leave warehouse":
			_leave_warehouse()
		"Pick up the radio":
			run.radio_found = true
			run.missions = Missions.generate(run.day, mission_rng, Difficulty.reward_mult(run), _unlocked_regions())
			_place_radio()
			ui.flash_banner("Radio found")
			audio.play("radio_static", null, -4)
			ui.toast("It's yours now. It will wait for you at camp.")
			audio.play("rummage", null, -2)
			_save_run()
			print("radio: found at %s" % [run.radio_spot])
		"Open radio":
			_open_board()
		"Build a campfire":
			weather.build_campfire()



func _place_run_props() -> void :
	_place_radio()
	_place_bag()
	_place_armory_pass()
	_update_markers()


func _place_radio() -> void :
	if radio_node:
		radio_node.queue_free()
		radio_node = null
	# Radio.SPOTS and the job zones are in the old town map; forest-only has no radio.
	if run.is_empty() or world.forest_only or ( not run.radio_found and not Missions.available(run.day)):
		return
	radio_node = Radio.new()
	add_child(radio_node)
	radio_node.build()
	var spot: Array = run.radio_spot
	radio_node.position = world.get_spawn_point() + RADIO_AT_BASE if run.radio_found else Vector3(spot[0], 0, spot[1])


func _place_bag() -> void :
	if bag_node:
		bag_node.queue_free()
		bag_node = null
	if run.is_empty() or run.bag.is_empty():
		return
	bag_node = Node3D.new()
	add_child(bag_node)
	var sack: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = 0.45
	s.height = 0.7
	sack.mesh = s
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color("5a4a2c")
	m.roughness = 1.0
	sack.material_override = m
	sack.position.y = 0.35
	bag_node.add_child(sack)
	var glow: = OmniLight3D.new()
	glow.light_color = Color("7fd0ff")
	glow.light_energy = 1.5
	glow.omni_range = 4.0
	glow.position.y = 1.2
	bag_node.add_child(glow)
	var label: = Label3D.new()
	label.text = "Your gear"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 64
	label.modulate = Color("bfe6ff")
	label.no_depth_test = true
	label.position.y = 1.4
	bag_node.add_child(label)
	var p: Array = run.bag.pos
	bag_node.position = Vector3(p[0], 0, p[1])


func _update_markers() -> void :
	var ms: = []
	if not run.is_empty() and not run.mission.is_empty():
		ms.append({"pos": MapLayout.ZONES[run.mission.zone].center, "color": Color("ffb347")})
	if not run.is_empty() and not run.bag.is_empty():
		ms.append({"pos": Vector3(run.bag.pos[0], 0, run.bag.pos[1]), "color": Color("7fd0ff")})
	if profile.warehouse_known:
		ms.append({"pos": MapLayout.WAREHOUSE, "color": Color("c9a0ff")})
	ms.append({"pos": Vector3(-322, 0, 22), "color": Color("ffd27a")})
	ui.minimap.markers = ms



func _respawn(cause: String) -> void :
	var at: = _outside_pos()
	_drop_warehouse()
	var items: = DeathBag.pack(run)
	if DeathBag.is_empty_bag(items) and not run.bag.is_empty():
		at = Vector3(run.bag.pos[0], 0, run.bag.pos[1])
	else:
		if not run.bag.is_empty():
			items = DeathBag.merge(run.bag.items, items)
		run.bag = {"pos": [at.x, at.z], "items": items, "left": DeathBag.HARD_LIFETIME}
	respawn_grace = RESPAWN_GRACE
	var lost: = 0
	if run.difficulty == "hard":
		lost = profile.coins / 4
		profile.coins -= lost
		if bot:
			bot.record("death", - lost)
		profile.save()
	if not run.mission.is_empty() and run.mission.type == "hold":
		_end_mission(false, "You fell. The hold is lost.")
	run.hp = _max_hp()
	run.hunger = 100.0
	player.position = _woods_spawn()
	player.rotation = Vector3(0, PI / 2, 0)
	_frame_camera("play")
	camera.position = cam_pos
	_place_bag()
	_update_markers()
	ui.flash_banner("You woke up at camp")
	ui.toast("Your gear is where you fell%s" % (". You lost $%d" % lost if lost > 0 else ""))
	_save_run()
	_update_hud()
	print("respawn: cause=%s bag=(%.0f, %.0f) lost=%d" % [cause, at.x, at.z, lost])


func _update_run_props(delta: float) -> void :
	respawn_grace -= delta
	if not run.bag.is_empty():
		var p: Array = run.bag.pos
		if player.position.distance_to(Vector3(p[0], 0, p[1])) < BAG_PICKUP_RANGE:
			DeathBag.unpack(run.bag.items, run)
			run.bag = {}
			_place_bag()
			_update_markers()
			audio.play("rummage", null, 0)
			ui.toast("Got your gear back")
			_save_run()
			print("bag: recovered guns=%s ammo_reserve=%d" % [ShopStock.owned_guns(run), run.ammo_reserve])
		elif run.difficulty == "hard":
			run.bag.left -= delta
			if run.bag.left <= 0:
				run.bag = {}
				_place_bag()
				_update_markers()
				ui.toast("Your gear bag is gone")
	_update_mission(delta)


func _mission_dawn() -> void :
	if world.forest_only:
		run.missions = []
	elif run.day == Missions.FIRST_DAY and not run.radio_found:
		_place_radio()
		ui.toast("Your radio picked up a signal. Find the FM radio.")
		ui.flash_banner("A signal in the static")
		audio.play("radio_static", null, -4)
	if run.radio_found and not world.forest_only:
		run.missions = Missions.generate(run.day, mission_rng, Difficulty.reward_mult(run), _unlocked_regions())

	mission_nest.clear()
	if not run.mission.is_empty():
		run.mission.spawned = false


		if run.mission.type == "hold" and run.mission.get("held", 0.0) > 0:
			run.mission.held = 0.0
			run.mission.outside = 0.0
			ui.toast("Dawn broke before the hold was done. It starts over tonight.")


func _open_board() -> void :
	if not run.get("radio_found", false) or not Missions.available(run.day):
		return
	audio.play("radio_static", null, -6)
	mission_ui.open(run.missions, run.mission)


func _on_accept_mission(i: int) -> void :
	if not run.mission.is_empty() or i >= run.missions.size():
		return
	run.mission = run.missions.pop_at(i)
	run.mission.spawned = false
	run.mission.held = 0.0
	run.mission.outside = 0.0
	mission_ui.close()
	_update_markers()
	ui.toast("Marked on your map")
	print("mission: accepted %s at %s pays %d" % [run.mission.type, run.mission.zone, run.mission.payout])


func _end_mission(success: bool, text: String) -> void :
	var m: Dictionary = run.mission
	run.mission = {}
	mission_nest.clear()
	if mission_ring:
		mission_ring.queue_free()
		mission_ring = null
	mission_ui.set_tracker("")
	if success:
		if m.get("owner", false):
			profile.owner_job_done = true
		profile.coins += m.payout
		var parts: Dictionary = m.get("parts", {})
		for id in parts:
			run.items[id] = int(run.items.get(id, 0)) + int(parts[id])
		var job_xp: = Progression.mission_xp_for(m)
		if job_xp > 0 and profile.add_xp(job_xp):
			_on_level_up()
		if bot:
			bot.record("missions", m.payout)
		profile.save()
		services.upload()
		ui.flash_banner("Job done. +" + Missions.reward_text(m))
		audio.play("job_complete", null, -2, 0.0)
	ui.toast(text)
	_update_markers()
	_save_run()
	print("mission: %s %s coins=%d" % ["done" if success else "failed", m.type, profile.coins])
	if bot:
		bot.stats["missions_done" if success else "missions_failed"] += 1
		bot.note("MISSION %s: %s (%s)" % ["done" if success else "failed", Missions.title(m), text])


func _update_mission(delta: float) -> void :
	if run.mission.is_empty():
		mission_ui.set_tracker("")
		return
	var m: Dictionary = run.mission
	if m.type == "retrieve":
		_update_retrieve_job(m)
		return
	if m.type == "search":
		_update_search_job(m)
		return
	var center: Vector3 = MapLayout.ZONES[m.zone].center
	var d: = Vector3(player.position.x - center.x, 0, player.position.z - center.z).length()
	if m.type == "clear":
		if not m.spawned and d < 70.0:
			m.spawned = true
			for i in m.count:
				var kind: = "runner" if i % 5 == 4 else "walker"
				if run.day >= 12 and i % 8 == 7:
					kind = "spitter"
				if run.day >= 18 and i % 11 == 10:
					kind = "brute"
				var at: = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, center + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12)))
				var z: = _spawn_at(kind, at)
				z.set_meta("nest", true)
				mission_nest.append(z)
		var left: = 0
		for z in mission_nest:
			if is_instance_valid(z) and not z.dead:
				left += 1
		if m.spawned and left == 0:
			_end_mission(true, "The area is cleared")
			return
		mission_ui.set_tracker("%s · %s" % [Missions.title(m), ("%d left" % left) if m.spawned else "%.0f m away" % d])
		return

	if mission_ring == null:
		mission_ring = MeshInstance3D.new()
		var t: = TorusMesh.new()
		t.inner_radius = Missions.HOLD_RADIUS - 0.25
		t.outer_radius = Missions.HOLD_RADIUS
		mission_ring.mesh = t
		var rm: = StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.albedo_color = Color("ffb347")
		mission_ring.material_override = rm
		mission_ring.position = center + Vector3(0, 0.05, 0)
		add_child(mission_ring)
	if not _is_night():
		mission_ui.set_tracker("%s · wait for night" % Missions.title(m))
		return
	var inside: = d < Missions.HOLD_RADIUS
	if m.held > 0 and not inside:
		m.outside += delta
		if m.outside > Missions.HOLD_GRACE:
			_end_mission(false, "You left the circle. The hold is lost.")
			return
	elif inside:
		m.outside = 0.0
		m.held += delta
		hold_spawn_t -= delta
		if hold_spawn_t <= 0:
			hold_spawn_t = 3.0
			var a: = randf() * TAU
			_spawn_at("runner" if randf() < 0.3 else "walker", center + Vector3(cos(a), 0, sin(a)) * 22.0)
		if m.held >= Missions.HOLD_SECONDS:
			_end_mission(true, "You held the line")
			return
	if m.held > 0:
		mission_ui.set_tracker("Hold · %d s left%s" % [ceili(Missions.HOLD_SECONDS - m.held), "" if inside else " · get back in the circle"])
	else:
		mission_ui.set_tracker("%s · %.0f m away" % [Missions.title(m), d])


func _spawn_at(type: String, pos: Vector3) -> Zombie:
	var z: = Zombie.new()
	add_child(z)
	z.init_zombie(type, run.day, skins)
	z.hp = Difficulty.zombie_hp(z.hp, run)
	z.position = pos
	zombies.append(z)
	return z



func _ensure_mission_fields() -> void :
	run.upgrades = run.get("upgrades", {})
	for k in run.upgrades:
		run.upgrades[k] = int(run.upgrades[k])
	Difficulty.migrate(run)
	run.radio_found = bool(run.get("radio_found", false))
	if not run.has("radio_spot"):
		mission_rng.seed = debug_seed if debug_bot_days > 0 else randi()
		var spot: = Radio.pick_spot(mission_rng)
		run.radio_spot = [spot.x, spot.z]
	run.missions = run.get("missions", [])
	run.mission = run.get("mission", {})
	if not run.mission.is_empty():
		run.mission.spawned = false
	run.bag = run.get("bag", {})
	run.warehouse_dead = int(run.get("warehouse_dead", 0))

func _on_screenrec_setting(key: String, on: bool) -> void :
	if screen_recorder == null:
		return
	if key == "enabled":
		screen_recorder.set_enabled(on)
	elif key == "mic":
		screen_recorder.set_mic_enabled(on)


func _parse_coop_args() -> void :
	for a in OS.get_cmdline_user_args():
		if a == "--server":
			coop_cmd = "server"
		elif a == "--host":
			coop_cmd = "host"
		elif a == "--bind-lan":
			coop_bind_lan = true
		elif a.begins_with("--bind="):
			coop_bind_explicit = a.substr(7).strip_edges()
		elif a == "--coop-test":
			coop_test = true
		elif a == "--coop-gun-test":
			coop_gun_test = true
		elif a == "--dev-menu":
			coop_dev_menu = true
		elif a.begins_with("--join="):
			coop_cmd = "join"
			coop_join_ip = a.substr(7)
			coop_join_flag = true
		elif a.begins_with("--port="):
			coop_port = int(a.substr(7))
			coop_port_flag = true
		elif a.begins_with("--password-file="):

			coop_password_file = a.substr(16)
		elif a.begins_with("--password="):
			coop_join_password = a.substr(11)
		elif a.begins_with("--max-peers="):
			coop_max_peers = clampi(int(a.substr("--max-peers=".length())), 1, CoopSession.MAX_PEERS_LIMIT)
		elif a.begins_with("--ws-port="):
			coop_ws_port = int(a.substr("--ws-port=".length()))
		elif a.begins_with("--ws-bind="):
			coop_ws_bind = a.substr("--ws-bind=".length()).strip_edges()
		elif a.begins_with("--ws-url="):
			coop_ws_url = a.substr("--ws-url=".length()).strip_edges()


func _coop_bind_ip() -> String:
	if coop_bind_explicit != "":
		return coop_bind_explicit
	if not coop_bind_lan:
		return "127.0.0.1"
	var lan: = CoopSession.lan_ipv4()
	if lan == "":
		return ""
	return lan


func _coop_fatal(msg: String) -> void :
	printerr(msg)
	print(msg)
	push_error(msg)
	get_tree().quit(1)


func _use_coop_saves() -> void :
	if _coop_paths_active:
		return
	_solo_profile_path = profile.path
	_solo_run_path = run_path
	profile.path = "user://coop_profile.json"
	run_path = "user://coop_run.json"
	_coop_paths_active = true


func _restore_solo_saves() -> void :
	if not _coop_paths_active:
		return
	profile.path = _solo_profile_path
	run_path = _solo_run_path
	_coop_paths_active = false
	profile.load_profile()


func _coop_boot() -> void :
	# Multiplayer is parked. Do not host, join, or start a relay session.
	return
	if coop_bind_explicit != "":
		var refused: = CoopSession.bind_error(coop_bind_explicit)
		if refused != "":
			_coop_fatal(refused)
			return
	if coop_cmd == "server":
		_use_coop_saves()
		if coop_password_file != "":
			OS.set_environment("BADJUJU_JOIN_PASSWORD_FILE", coop_password_file)
		var bind: = _coop_bind_ip()
		if bind == "":
			_coop_fatal("No LAN IPv4 found; not binding 127.0.0.1 for --bind-lan")
			return
		if coop_max_peers > 0:
			coop.set_max_peers(coop_max_peers)
		coop.ws_port = coop_ws_port
		coop.ws_bind = coop_ws_bind
		if coop.start_dedicated(coop_port, bind) != OK:
			_coop_fatal("Could not start dedicated server on %s:%d" % [bind, coop_port])
			return
		_on_start()
		player.visible = false
		if coop_test:
			_coop_test_phase = "host_wait"
		if coop_gun_test:
			_coop_gun_phase = "wait_join"
			_coop_gun_host_weapon = str(run.get("weapon", "melee"))
	elif coop_cmd == "host":
		if coop_test:
			_coop_test_phase = "menu_host"
		elif coop_bind_explicit != "":
			_start_host_at(coop_bind_explicit)
		else:
			_on_host_loopback() if not coop_bind_lan else _on_host_lan()
	elif coop_cmd == "join":
		if coop_test:
			_coop_test_phase = "menu_join"
		else:
			_on_join_coop(coop_join_ip)
			if coop_gun_test:
				_coop_gun_phase = "client_wait"


func _on_host_loopback() -> void :
	_start_host_at("127.0.0.1")


func _on_host_lan() -> void :
	var lan: = CoopSession.lan_ipv4()
	if lan == "":
		if ui:
			ui.set_coop_status("No LAN IPv4 found. Other PCs cannot join. Use Host co-op to play on this PC only, or connect to a network and try again.")
		return
	_start_host_at(lan)


func _apply_identity_to_coop() -> void :
	if profile == null or coop == null:
		return
	profile.load_profile()
	coop.player_id = profile.player_id
	coop.install_secret = profile.install_secret_hex()
	coop.player_name = profile.display_name()



func _on_add_friend_by_code(code: String) -> void :
	if coop:
		coop.request_add_friend_by_code(code)
	_refresh_friends_ui()


func _on_add_friend_from_list(public_id: String) -> void :
	if coop:
		coop.request_add_friend_from_list(public_id)
	_refresh_friends_ui()


func _on_favorite_requested(public_id: String, favored: bool) -> void :
	if coop and coop.has_method("set_favorite"):
		coop.set_favorite(public_id, favored)
	_refresh_friends_ui()


func _on_friends_view_received(_view: Dictionary) -> void :
	_refresh_friends_ui()


func _refresh_friends_ui() -> void :
	if ui == null or coop == null or not ui.has_method("refresh_friends_list"):
		return

	var owner: = str(coop.public_id)
	if owner == "":
		return
	var roster: Array = []
	if coop.is_authority():
		for id in coop.players:
			var rec: Dictionary = coop.players[id]
			if rec.get("connected", false):
				var pub: = str(rec.get("public_id", ""))
				if pub != "":
					roster.append({"public_id": pub, "display_name": str(rec.get("name", ""))})
	else:
		var snap: Variant = coop.last_snapshot.get("roster", {})
		if snap is Dictionary:
			for id in snap:
				var rec: Dictionary = snap[id]
				var pub: = str(rec.get("public_id", ""))

				if pub != "" and not (pub.length() == 36 and pub.find("-") >= 0):
					roster.append({"public_id": pub, "display_name": str(rec.get("name", rec.get("display_name", "")))})
	ui.refresh_friends_list(owner, coop.social, roster)


func _start_host_at(ip: String) -> void :
	if not _town_ready:
		await _prepare_town()
	_use_coop_saves()
	_apply_identity_to_coop()
	if coop.start_host(coop_port, ip) != OK:
		_restore_solo_saves()
		if coop_cmd != "":
			_coop_fatal("Could not host on %s:%d" % [ip, coop_port])
		return
	coop.apply_remote_input = Callable(self, "_coop_apply_remote_input")
	coop.apply_remote_action = Callable(self, "_coop_apply_remote_action")
	if voice:
		voice.reset_for_join()
	_on_start()
	if ui:
		ui.set_coop_status("Hosting on %s:%d" % [ip, coop_port])


func _join_uses_websocket(ip: String) -> bool:
	if OS.has_feature("web"):
		return true
	if coop_ws_url != "":
		return true
	var t: = ip.strip_edges()
	return t.begins_with("ws://") or t.begins_with("wss://")


func _ws_join_url(ip: String) -> String:
	if coop_ws_url != "":
		return coop_ws_url
	var t: = ip.strip_edges()
	if t.begins_with("ws://") or t.begins_with("wss://"):
		return t
	var port: = coop_ws_port if coop_ws_port > 0 else CoopSession.DEFAULT_WS_PORT
	return "ws://%s:%d" % [t, port]


func _on_join_coop(ip: String) -> void :
	_use_coop_saves()
	_apply_identity_to_coop()
	if coop_password_file != "":
		var loaded: = coop.load_join_password_file(coop_password_file)
		coop.password_required = false
		if loaded != OK or coop.join_password == "":
			_coop_fatal("Could not read join password file")
			return
	elif coop_join_password != "":
		coop.join_password = coop_join_password
	elif ui and ui.join_password:
		var typed: = str(ui.join_password.text)
		if typed != "":
			coop.join_password = typed

	var rejoin: = coop.token
	if rejoin == "":
		rejoin = coop.load_rejoin_token()
	if _join_uses_websocket(ip):
		var url: = _ws_join_url(ip)
		if coop.join_websocket(url, rejoin) != OK:
			_restore_solo_saves()
			return
		if ui:
			ui.set_coop_status("Joining %s" % url)
	elif coop.join(ip, coop_port, rejoin) != OK:
		_restore_solo_saves()
		return
	elif ui:
		ui.set_coop_status("Joining %s:%d" % [ip, coop_port])



func _on_quick_join() -> void :
	_start_live_join("quick")


func _on_private_create() -> void :
	_start_live_join("create")


func _on_private_join(code: String) -> void :
	var cleaned: = code.strip_edges().to_upper()
	if cleaned == "":
		if ui:
			ui.show_room_error("Enter a room code")
		return
	if ui:
		ui.show_room_error("")
	_start_live_join("join:%s" % cleaned)


func _on_private_play() -> void :
	if coop == null or not coop.is_networked():
		if ui:
			ui.toast("The room is not ready yet")
		return
	if mode != "play":
		_new_run()
		_enter_play_as_client()


func _start_live_join(pending: String) -> void :
	_menu_pending = pending
	var host_over: = coop_join_ip if coop_join_flag else ""
	var port_over: = coop_port if coop_port_flag else 0
	var target: = CoopSession.quick_join_target(OS.has_feature("web"), coop_ws_url, host_over, port_over)
	_use_coop_saves()
	_apply_identity_to_coop()

	var rejoin: = coop.token if coop else ""
	if rejoin == "" and coop:
		rejoin = coop.load_rejoin_token()
	var err: = OK
	if str(target.get("kind", "")) == "ws":
		var url: = str(target.get("url", ""))
		err = coop.join_websocket(url, rejoin)
		if err == OK and ui:
			ui.set_coop_status("Joining %s" % url)
	else:
		var host: = str(target.get("host", ""))
		var port: = int(target.get("port", 0))
		if port > 0:
			coop_port = port
		err = coop.join(host, coop_port, rejoin)
		if err == OK and ui:
			ui.set_coop_status("Joining %s:%d" % [host, coop_port])
	if err != OK:
		_menu_pending = ""
		_restore_solo_saves()
		if ui:
			ui.set_coop_status("Could not connect")
			if pending.begins_with("join:"):
				ui.show_room_error("Could not connect")


func _send_pending_session_request() -> void :
	if coop == null:
		return
	var pending: = _menu_pending
	if pending == "quick":
		coop.send_session_request({"t": "sess_quick_play"})
	elif pending == "create":
		coop.send_session_request({
			"t": "sess_create", 
			"name": "Private", 
			"max_players": CoopSession.MAX_PEERS, 
			"password": "", 
			"private": true, 
		})
	elif pending.begins_with("join:"):
		coop.send_session_request({"t": "sess_join", "room_code": pending.substr(5), "password": coop_join_password})


func _on_session_reply(r: Dictionary) -> void :
	if ui:
		ui.apply_session_reply(r)
	if _menu_pending == "":
		return
	var pending: = _menu_pending
	var ok: = bool(r.get("ok", false))
	if not ok:
		var msg: = _room_error_text(str(r.get("error", "")))
		_menu_pending = ""
		if ui:
			ui.set_coop_status(msg)
			ui.toast(msg)
			if pending.begins_with("join:"):
				ui.show_room_error(msg)
		if coop and coop.has_method("stop"):
			coop.stop()
		_restore_solo_saves()
		return
	if pending == "create":
		var code: = str(r.get("room_code", "")).to_upper()
		_menu_pending = ""
		if ui:
			ui.show_room_code(code)
			ui.show_menu_screen("private_create")
			ui.set_coop_status("Share this code with friends")
		return
	_menu_pending = ""
	if mode != "play":
		_new_run()
		_enter_play_as_client()


func _room_error_text(code: String) -> String:
	match code:
		"unknown_room", "unknown_session":
			return "No room with that code"
		"invalid_room_code", "bad_request":
			return "That is not a valid room code"
		"locked":
			return "Too many tries. Wait a minute and try again"
		"password_required":
			return "That room needs a password"
		"bad_password":
			return "Wrong room password"
		"session_full":
			return "That room is full"
		"rate_limited":
			return "Please wait a moment and try again"
		"server_full":
			return "The server is full"
		"not_connected":
			return "Could not reach the server"
		_:
			return "Could not join" if code == "" else "Could not join (%s)" % code


func _voice_is_chat_open() -> bool:
	return is_chat_open()


func _coop_on_join_failed(reason: String) -> void :
	var pending: = _menu_pending
	_menu_pending = ""
	if ui:
		ui.set_coop_status(reason)
		ui.toast(reason)
		if pending.begins_with("join:"):
			ui.show_room_error(reason)
		if pending != "":
			ui.show_screen("menu")
	print("coop: %s" % reason)
	if mode == "play" and (coop == null or not coop.is_authority()):
		_restore_solo_saves()
		_enter_menu()
	elif pending != "" and mode != "play":
		_restore_solo_saves()


func _coop_on_welcome(info: Dictionary) -> void :
	if not _town_ready:
		await _prepare_town()
	if _menu_pending != "":
		_send_pending_session_request()
	elif mode != "play":
		_new_run()
		_enter_play_as_client()

	if coop_test and _coop_test_client_id != 0 and int(info.get("id", 0)) == _coop_test_client_id:
		_coop_test_rejoined = true


func _enter_play_as_client() -> void :
	_drop_warehouse()
	mode = "play"
	player.visible = true
	player.position = _woods_spawn()
	world.set_menu_breach(false)
	_clear_zombies()
	cycle.running = false
	ui.show_screen("play")
	_frame_camera("play")
	_ensure_mission_fields()
	_place_run_props()
	defenses.rebuild()
	if cover_field:
		cover_field.rebuild()
	RadMachine.ensure(run)
	if machine:
		machine._rebuild_bolt_ons()
	_update_hud()


func _coop_on_peer_joined(id: int) -> void :
	if coop.is_authority() and id != 1:
		var avatar: = _ensure_coop_avatar(id)
		if coop_test and avatar and world:
			avatar.position = world.get_shop_point()
	if coop_test and coop.is_authority() and id != 1:
		_coop_test_client_id = id

	_refresh_friends_ui()


func _coop_on_peer_left(id: int) -> void :
	if coop_avatars.has(id) and is_instance_valid(coop_avatars[id]):
		coop_avatars[id].visible = false
	if coop_test and coop.is_authority() and id == _coop_test_client_id:
		_coop_test_left = true

	_refresh_friends_ui()


func _ensure_coop_avatar(id: int) -> Player:
	if coop_avatars.has(id) and is_instance_valid(coop_avatars[id]):
		coop_avatars[id].visible = true
		return coop_avatars[id]
	var p: = Player.new()
	add_child(p)
	p.setup()
	p.apply_look(profile.look)
	p.position = _woods_spawn() + Vector3(1.6, 0, 1.2)
	p.set_meta("coop_hp", _max_hp())
	coop_avatars[id] = p
	return p


func _clear_coop_avatars() -> void :
	for id in coop_avatars:
		if is_instance_valid(coop_avatars[id]):
			coop_avatars[id].queue_free()
	coop_avatars.clear()


func _free_coop_avatar(id: int) -> void :
	if coop_avatars.has(id) and is_instance_valid(coop_avatars[id]):
		coop_avatars[id].queue_free()
	coop_avatars.erase(id)


const CONSUME_COOLDOWN_SEC: = 0.5
var _consume_ready_at: = 0.0


func _coop_consume_ready() -> bool:
	return Time.get_ticks_msec() / 1000.0 >= _consume_ready_at


func _coop_arm_consume() -> void :
	_consume_ready_at = Time.get_ticks_msec() / 1000.0 + CONSUME_COOLDOWN_SEC


func _coop_eat() -> void :
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("eat")
		return
	if _act_origin != null and _coop_actor_dead(_act_origin):
		return
	loot._eat()


func _coop_use_medicine() -> void :
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("medicine")
		return
	if _act_origin != null and _coop_actor_dead(_act_origin):
		return
	loot._use_medicine()


func _coop_remote_interact(actor: Player) -> void :
	if actor == null or _coop_actor_dead(actor) or _is_downed(actor):
		return

	if _nearest_downed(actor) != null:
		_begin_revive(actor)
		return
	if AnimHooks.haul_interact(self, actor):
		return
	if env_world and env_world.remote_interact(actor):
		return

	if workbench and BenchHost.workbench_in_range(workbench, actor.position):
		var open: = not bool(actor.get_meta("in_workbench", false))
		actor.set_meta("in_workbench", open)
		actor.set_meta("in_shop", open)
		return





	if world and actor.position.distance_to(world.get_shop_point()) < SHOP_DOOR_RANGE:
		actor.set_meta("in_shop", not bool(actor.get_meta("in_shop", false)))
		actor.set_meta("in_workbench", false)


func _tick_coop_combat(delta: float) -> void :
	coop_combat_updates += 1
	if coop == null or not coop.is_authority():
		return
	coop.tick_combat(delta)
	for id in coop.players:
		var slot: = int(id)
		if slot == 1 and coop.role == CoopSession.Role.HOST:
			continue
		var st: Dictionary = coop.ensure_combat(slot)
		if float(st.get("reloading", 0.0)) <= 0.0 and st.get("_reload_armed", false):
			st["_reload_armed"] = false
			var avatar: Player = coop_avatars.get(slot, null)
			_act_origin = avatar
			var n: = mini(_clip_size() - _clip(), _reserve())
			if n > 0:
				_set_clip(_clip() + n)
				_set_reserve(_reserve() - n)
			_act_origin = null
		elif float(st.get("reloading", 0.0)) > 0.0:
			st["_reload_armed"] = true
		if coop_avatars.has(slot):
			var who: Player = coop_avatars[slot]
			if who and is_instance_valid(who) and bool(who.get_meta("coop_dead", false)):
				var dead_t: = float(who.get_meta("coop_dead_t", 0.0)) + delta
				who.set_meta("coop_dead_t", dead_t)
				if dead_t >= 8.0:
					who.set_meta("coop_hp", _max_hp())
					who.set_meta("coop_dead", false)
					who.set_meta("coop_dead_t", 0.0)
					who.visible = true
					if world:
						who.position = world.get_shop_point()
					st["dead"] = false
					coop.players[slot]["dead"] = false


func _coop_client_input(delta: float) -> void :
	if run.is_empty() or mode != "play":
		return
	var dir: = ui.joystick.value
	if is_chat_open():
		dir = Vector2.ZERO
	elif dir.length() < 0.05:
		dir = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), 
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var fwd: = - camera.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right: = Vector3( - fwd.z, 0, fwd.x)
	var world_dir: = right * dir.x - fwd * dir.y
	coop.set_local_input(Vector2(world_dir.x, world_dir.z), _fire_held(), AnimHooks.input_extras(self))
	if coop_test and _coop_test_phase == "client_move":
		coop.set_local_input(Vector2(1, 0), false)
	player.speed_mult = Carry.speed_factor(Carry.weight(run)) * (env_world.move_factor(player.position) if env_world else 1.0)
	AnimHooks.drive_local(self, player.move(Vector2(world_dir.x, world_dir.z), delta), delta)


func _coop_apply_remote_input(peer_id: int, inp: Dictionary) -> void :
	var avatar: = _ensure_coop_avatar(peer_id)
	var move_v: Variant = inp.get("move", Vector2.ZERO)
	if typeof(move_v) != TYPE_VECTOR2:
		return
	var move: Vector2 = move_v
	AnimHooks.remote_move(self, avatar, move, inp, _coop_frame_delta)
	if bool(inp.get("fire", false)) and float(coop.ensure_combat(peer_id).get("fire_cd", 0.0)) <= 0.0:
		_coop_apply_remote_action(peer_id, "fire", inp)


func _coop_apply_remote_action(peer_id: int, act: String, msg: Dictionary) -> void :
	if coop == null or not coop.is_authority():
		return
	if act not in ["fire", "build", "shop", "throw", "eat", "medicine", "interact", "swap", "revive", "craft"]:
		return
	var actor: = _ensure_coop_avatar(peer_id)
	if _coop_actor_dead(actor):
		return
	if act in ["interact", "revive", "shop", "build", "craft"] and _is_downed(actor):
		return
	if act == "shop" and not _coop_at_shop_for(actor):
		return
	if act in ["fire", "build", "throw"] and actor.get_meta("in_shop", false):
		return
	if coop_test:
		_coop_test_log[act] = int(_coop_test_log.get(act, 0)) + 1
		print("COOP_PLAY_ACTION ", JSON.stringify({"act": act, "id": peer_id}))
	_act_origin = actor
	match act:
		"fire":
			_fire_nearest()
		"build":
			_build_defense()
		"shop":
			_on_buy(str(msg.get("id", "")))
		"throw":
			_throw(str(msg.get("kind", "grenade")))
		"eat":
			loot._eat()
		"medicine":
			loot._use_medicine()
		"interact":
			_coop_remote_interact(actor)
		"swap":
			_select_weapon(str(msg.get("w", "pistol")))
		"revive":
			_begin_revive(actor)
		"craft":
			_craft_from_bench(str(msg.get("id", "")))
	_act_origin = null


func _coop_pack_combat(st: Dictionary) -> Dictionary:
	var guns: Array = st.get("guns", []) if typeof(st.get("guns", null)) == TYPE_ARRAY else []
	var melee_owned: Array = st.get("melee_owned", ["bat"]) if typeof(st.get("melee_owned", null)) == TYPE_ARRAY else ["bat"]
	var clips: Dictionary = st.get("clips", {}) if typeof(st.get("clips", null)) == TYPE_DICTIONARY else {}
	var ammo: Dictionary = st.get("ammo", {}) if typeof(st.get("ammo", null)) == TYPE_DICTIONARY else {}
	return {
		"weapon": str(st.get("weapon", "melee")), 
		"gun": str(st.get("gun", "pistol")), 
		"pistol_owned": bool(st.get("pistol_owned", false)), 
		"guns": guns.duplicate(), 
		"ammo_clip": int(st.get("ammo_clip", 0)), 
		"ammo_reserve": int(st.get("ammo_reserve", 0)), 
		"clips": clips.duplicate(true), 
		"ammo": ammo.duplicate(true), 
		"melee": str(st.get("melee", "bat")), 
		"melee_owned": melee_owned.duplicate(), 
		"reloading": float(st.get("reloading", 0.0)), 
		"attachments": (st.get("attachments", {}) if typeof(st.get("attachments", null)) == TYPE_DICTIONARY else {}).duplicate(true), 
	}


func _coop_apply_own_combat(dest: Dictionary, combat: Dictionary) -> void :
	if dest.is_empty() or combat.is_empty():
		return
	for key in ["weapon", "gun", "pistol_owned", "ammo_clip", "ammo_reserve", "melee", "reloading"]:
		if combat.has(key):
			dest[key] = combat[key]
	if combat.has("guns") and typeof(combat.guns) == TYPE_ARRAY:
		dest["guns"] = (combat.guns as Array).duplicate()
	if combat.has("melee_owned") and typeof(combat.melee_owned) == TYPE_ARRAY:
		dest["melee_owned"] = (combat.melee_owned as Array).duplicate()
	if combat.has("clips") and typeof(combat.clips) == TYPE_DICTIONARY:
		dest["clips"] = (combat.clips as Dictionary).duplicate(true)
	if combat.has("ammo") and typeof(combat.ammo) == TYPE_DICTIONARY:
		dest["ammo"] = (combat.ammo as Dictionary).duplicate(true)
	if combat.has("attachments") and typeof(combat.attachments) == TYPE_DICTIONARY:
		dest["attachments"] = (combat.attachments as Dictionary).duplicate(true)


func _coop_pack_state() -> Dictionary:
	if run.is_empty():
		return {}
	var plist: = {}
	if coop.role == CoopSession.Role.HOST:
		plist[1] = {"pos": player.position, "rot_y": player.rotation.y, "hp": run.hp, "downed": bool(run.get("downed", false)), "connected": true, "combat": _coop_pack_combat(run), "workbench": bool(player.get_meta("in_workbench", false))}
	for id in coop_avatars:
		var p: Player = coop_avatars[id]
		if p and is_instance_valid(p):
			plist[id] = {"pos": p.position, "rot_y": p.rotation.y, "hp": p.get_meta("coop_hp", 100.0), "downed": bool(p.get_meta("downed", false)), "connected": p.visible or bool(p.get_meta("downed", false)), "combat": _coop_pack_combat(coop.ensure_combat(int(id))), "workbench": bool(p.get_meta("in_workbench", false))}
	var zlist: = {}
	for z in zombies:
		if not z.has_meta("coop_id"):
			z.set_meta("coop_id", coop_zombie_seq)
			coop_zombie_seq += 1
		if z.dead:
			continue
		var zid: int = z.get_meta("coop_id")
		zlist[zid] = {"type": z.type, "pos": z.position, "rot_y": z.rotation.y, "hp": z.hp, "dead": z.dead}
	var state: = {
		"money": profile.coins, 
		"day": run.day, 
		"phase": cycle.phase, 
		"phase_t": cycle.t, 
		"wave": _coop_wave(), 
		"horde": _coop_horde(), 
		"players": plist, 
		"zombies": zlist, 
		"defenses": run.get("defenses", []), 
		"covers": run.get("covers", []), 
		"barricade_hp": run.get("barricade_hp", 0.0), 
		"hunger": run.hunger, 
		"hp": run.hp, 
		"food": int(run.get("food", 0)), 
		"medicine": int(run.get("medicine", 0)), 
		"items": (run.get("items", {}) as Dictionary).duplicate(true), 
		"worn": (run.get("worn", {}) as Dictionary).duplicate(true), 
		"env": env_world.pack_state() if env_world else {}, 
		"map": world.map_zones.pack_state() if world != null and world.map_zones != null else {}, 
	}
	AnimHooks.pack_into(self, state)
	if coop_test and _coop_test_hit_id != 0:
		state["hit"] = {
			"zid": _coop_test_hit_id, 
			"before": _coop_test_hp_before, 
			"dmg": _coop_test_hp_dmg, 
			"after": _coop_test_hp_after, 
		}
	return state




func _coop_wave() -> int:
	if run.is_empty():
		return 0
	return int(run.day)


func _coop_horde() -> int:
	var n: = 0
	for z in zombies:
		if not z.dead and not z.has_meta("warehouse"):
			n += 1
	return n


func _coop_apply_snapshot(state: Dictionary) -> void :
	if run.is_empty() and mode != "play":
		return
	if state.has("money"):
		profile.coins = int(state.money)
	if state.has("day"):
		run.day = int(state.day)
	if state.has("hp") and coop.role == CoopSession.Role.CLIENT:
		run.hp = float(state.hp) if coop.local_id == 1 else float(_coop_player_hp(state, coop.local_id, run.hp))
	if state.has("hunger"):
		run.hunger = float(state.hunger)
	if coop and coop.role == CoopSession.Role.CLIENT:
		if state.has("food"):
			run.food = int(state.food)
		if state.has("medicine"):
			run.medicine = int(state.medicine)
		if state.has("items") and typeof(state.items) == TYPE_DICTIONARY:
			run.items = (state.items as Dictionary).duplicate(true)
		if state.has("worn") and typeof(state.worn) == TYPE_DICTIONARY:
			run.worn = (state.worn as Dictionary).duplicate(true)
		if state.has("env") and env_world:
			env_world.apply_state(state.env)
		if state.has("map") and typeof(state.map) == TYPE_DICTIONARY and world != null and world.map_zones != null:
			world.map_zones.apply_state(state.map)
	if cycle and state.has("phase"):
		cycle.running = false
		cycle.phase = str(state.phase)
		cycle.t = float(state.get("phase_t", cycle.t))
	if state.has("defenses"):
		var incoming: Variant = state.defenses
		if typeof(incoming) == TYPE_ARRAY and incoming != run.get("defenses", []):
			run.defenses = incoming
			defenses.rebuild()
			if cover_field:
				cover_field.rebuild()
	if state.has("covers"):
		var incoming_c: Variant = state.covers
		if typeof(incoming_c) == TYPE_ARRAY and incoming_c != run.get("covers", []):
			run.covers = incoming_c
			if cover_field:
				cover_field.rebuild()
	if state.has("barricade_hp"):
		run.barricade_hp = float(state.barricade_hp)
	_coop_apply_player_snap(state.get("players", {}))
	AnimHooks.before_zombie_snap(self, state)
	_coop_apply_zombie_snap(state.get("zombies", {}))
	AnimHooks.apply_snap(self, state)
	if coop and coop.role == CoopSession.Role.CLIENT:
		_update_hud()
		if loot and loot.bag_open:
			loot._show_bag()


func _coop_player_hp(state: Dictionary, id: int, fallback: float) -> float:
	var ps: Variant = state.get("players", {})
	if typeof(ps) != TYPE_DICTIONARY:
		return fallback
	for key in ps:
		if int(key) == id:
			return float(ps[key].get("hp", fallback))
	return fallback


func _coop_apply_player_snap(ps: Variant) -> void :
	if typeof(ps) != TYPE_DICTIONARY:
		return
	for key in ps:
		var id: = int(key)
		var rec: Dictionary = ps[key]
		var pos: Vector3 = rec.get("pos", Vector3.ZERO)
		if id == coop.local_id:
			if coop.role == CoopSession.Role.CLIENT:
				_coop_self_downed = bool(rec.get("downed", false))
			if rec.has("combat") and typeof(rec.get("combat", null)) == TYPE_DICTIONARY and coop.role == CoopSession.Role.CLIENT:
				_coop_apply_own_combat(run, rec.combat)
			if coop.role == CoopSession.Role.CLIENT:
				_coop_client_workbench(bool(rec.get("workbench", false)))
			if player:

				player.position = pos if player.position.distance_to(pos) > 50.0 else player.position.lerp(pos, 0.5)
				if rec.has("rot_y"):
					player.rotation.y = float(rec.rot_y)
			continue
		var avatar: = _ensure_coop_avatar(id)
		avatar.position = pos
		if rec.has("rot_y"):
			avatar.rotation.y = float(rec.rot_y)
		avatar.set_meta("coop_hp", rec.get("hp", 100.0))
		if coop.role == CoopSession.Role.CLIENT:
			avatar.set_meta("downed", bool(rec.get("downed", false)))
		avatar.visible = bool(rec.get("connected", true))
		if rec.has("combat") and typeof(rec.get("combat", null)) == TYPE_DICTIONARY:
			_coop_draw_avatar_gun(avatar, rec.combat)


func _coop_apply_zombie_snap(zs: Variant) -> void :
	if typeof(zs) != TYPE_DICTIONARY:
		return
	var seen: = {}
	for key in zs:
		var zid: = int(key)
		seen[zid] = true
		var rec: Dictionary = zs[key]
		var z: = _coop_find_zombie(zid)
		if z == null:
			z = _spawn_at(str(rec.get("type", "walker")), rec.get("pos", Vector3.ZERO))
			z.set_meta("coop_id", zid)
		z.position = rec.get("pos", z.position)
		if rec.has("rot_y"):
			z.rotation.y = float(rec.rot_y)
		z.dead = bool(rec.get("dead", false))
		if rec.has("hp"):
			z.hp = int(rec.hp)
	AnimHooks.keep_dying(self, seen)
	CoopSession.prune_zombie_list(zombies, seen)


func _coop_find_zombie(zid: int) -> Zombie:
	for z in zombies:
		if z.has_meta("coop_id") and int(z.get_meta("coop_id")) == zid:
			return z
	return null


func _prey_position() -> Vector3:
	return _prey_player(player.position if player else Vector3.ZERO).position


func _prey_player(from: Vector3) -> Player:
	var best: Player = player
	var best_d: = from.distance_to(player.position)
	if coop == null or not coop.is_networked():
		return best
	for id in coop_avatars:
		var p: Player = coop_avatars[id]
		if p == null or not is_instance_valid(p) or not p.visible:
			continue
		if float(p.get_meta("coop_hp", 100.0)) <= 0.0:
			continue
		var d: = from.distance_to(p.position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _hurt_player(who: Player, dmg: float, cause: = "") -> void :
	if who == null or who == player:
		_hurt(dmg)
		return
	if _is_downed(who) or bool(who.get_meta("coop_dead", false)):
		return
	var hp: = maxf(0.0, float(who.get_meta("coop_hp", 100.0)) - dmg)
	who.set_meta("coop_hp", hp)
	if who.avatar:
		who.avatar.hurt()
	if hp <= 0.0:
		var why: = cause if cause != "" else _attack_cause()
		_enter_downed(who, why)
		if why in ENV_DEATHS:
			_expire_downed(who)


func _coop_gun_test_tick(delta: float) -> void :
	if not coop_gun_test or _coop_gun_phase == "":
		return
	_coop_gun_t += delta
	if _coop_gun_t > 90.0:
		_coop_gun_finish(false, "timeout in %s" % _coop_gun_phase)
		return
	match _coop_gun_phase:
		"wait_join":
			if _coop_connected_clients() >= 1 and world:
				profile.coins = maxi(int(profile.coins), 500)
				if not run.is_empty():
					run["weapon"] = "melee"
					_coop_gun_host_weapon = "melee"
				for id in coop_avatars:
					var av: Player = coop_avatars[id]
					if av == null:
						continue
					av.position = world.get_shop_point()
					av.set_meta("in_shop", true)
				_coop_gun_phase = "wait_buy"
				_coop_gun_t = 0.0
				print("COOP_GUN_TEST waiting for friend buy")
		"wait_buy":
			var slot: = 0
			var st: = {}
			for id in coop.players:
				if int(id) == 1:
					continue
				var rec: Dictionary = coop.ensure_combat(int(id))
				if ShopStock.owned_guns(rec).has("pistol"):
					slot = int(id)
					st = rec
					break
			if slot == 0:
				return
			if str(run.get("weapon", "melee")) != "melee" or ShopStock.owned_guns(run).has("pistol"):
				_coop_gun_finish(false, "host weapon or guns changed after friend buy host_weapon=%s guns=%s" % [str(run.get("weapon", "")), str(ShopStock.owned_guns(run))])
				return
			var av: Player = _ensure_coop_avatar(slot)
			av.set_meta("in_shop", false)
			av.position = world.get_shop_point() + Vector3( - SHOP_DOOR_RANGE - 1.0, 0, 0)
			var z: Zombie = Zombie.new()
			z.position = av.position + Vector3(1.1, 0, 0)
			add_child(z)
			z.init_zombie("walker", 1)
			z.hp = 40
			z.dead = false
			zombies.append(z)
			z.set_meta("coop_id", coop_zombie_seq)
			coop_zombie_seq += 1
			_coop_gun_zid = int(z.get_meta("coop_id"))
			_coop_gun_hp_before = int(z.hp)
			_coop_gun_phase = "wait_shot"
			_coop_gun_t = 0.0
			print("COOP_GUN_TEST friend owns pistol slot=%d clip=%s host_weapon=%s" % [slot, st.get("ammo_clip", 0), run.get("weapon", "")])
		"wait_shot":
			var z: Zombie = null
			for candidate in zombies:
				if candidate and is_instance_valid(candidate) and int(candidate.get_meta("coop_id", 0)) == _coop_gun_zid:
					z = candidate
					break
			var hp_now: = 0 if z == null or not is_instance_valid(z) or z.dead else int(z.hp)
			if z == null or z.dead or hp_now < _coop_gun_hp_before:
				_coop_gun_dmg = _coop_gun_hp_before - hp_now
				if z != null and is_instance_valid(z) and z.dead:
					_coop_gun_dmg = _coop_gun_hp_before
				_coop_gun_finish(true, "friend pistol damaged a zombie")
				return
			if _coop_gun_t > 20.0:
				_coop_gun_finish(false, "friend pistol did not damage a zombie")
		"client_wait":
			if mode == "play" and coop and coop.local_id != 0:
				_coop_gun_phase = "client_buy"
				_coop_gun_t = 0.0
		"client_buy":
			if _coop_gun_t >= 1.0:
				coop.send_action("shop", {"id": "pistol"})
				_coop_gun_phase = "client_fire"
				_coop_gun_t = 0.0
				print("COOP_GUN_TEST client sent shop pistol")
		"client_fire":
			if _coop_gun_t >= 2.0:
				coop.send_action("fire")


func _coop_gun_finish(ok: bool, reason: String) -> void :
	var payload: = {
		"passed": ok, 
		"reason": reason, 
		"host_weapon": str(run.get("weapon", "")), 
		"host_guns": ShopStock.owned_guns(run) if not run.is_empty() else [], 
		"dmg": _coop_gun_dmg, 
		"hp_before": _coop_gun_hp_before, 
	}
	print("COOP_GUN_TEST %s" % JSON.stringify(payload))
	_coop_gun_phase = ""
	get_tree().quit(0 if ok else 1)

func _coop_test_tick(delta: float) -> void :
	if not coop_test or _coop_test_phase == "":
		return
	_coop_test_t += delta
	if _coop_test_t > 90.0:
		_coop_test_finish(false, "timeout in %s" % _coop_test_phase)
		return
	match _coop_test_phase:
		"menu_host":
			if ui == null or ui.host_btn == null or not is_instance_valid(ui.host_btn):
				return
			print("COOP_PLAY_MENU_CLICK {\"role\":\"host\",\"button\":\"host_btn\"}")
			ui.host_btn.pressed.emit()
			_coop_test_menu_clicked = true
			_coop_test_phase = "host_wait"
			_coop_test_t = 0.0
		"menu_join":
			if ui == null or ui.join_btn == null or ui.join_ip == null or not is_instance_valid(ui.join_btn):
				return
			ui.join_ip.text = coop_join_ip
			print("COOP_PLAY_MENU_CLICK {\"role\":\"join\",\"button\":\"join_btn\",\"ip\":\"%s\"}" % ui.join_ip.text)
			ui.join_btn.pressed.emit()
			ui.confirm_online(true)
			_coop_test_menu_clicked = true
			_coop_test_phase = "client_wait"
			_coop_test_t = 0.0
		"host_wait":
			if mode != "play" or run.is_empty() or coop == null or not coop.is_authority():
				return
			print("COOP_PLAY_HOST_READY {\"bind\":\"%s\",\"port\":%d}" % [coop.bind_ip, coop.port])
			profile.coins = 250
			run.defenses = [{"x": player.position.x + 3.0, "z": player.position.z, "hp": 60.0}]
			defenses.rebuild()
			if cover_field:
				cover_field.rebuild()
			if zombies.is_empty():
				_spawn_at("walker", player.position + Vector3(6, 0, 0))
			_coop_apply_test_hit()
			_coop_test_phase = "host_clients"
		"host_clients":
			if _coop_connected_clients() >= 1:
				_coop_test_phase = "host_wave_before"
				_coop_test_t = 0.0
		"host_wave_before":

			if _coop_test_t >= 2.0:
				_coop_test_wave_before = _coop_wave()
				print("COOP_PLAY_WAVE {\"when\":\"before\",\"role\":\"host\",\"wave\":%d,\"horde\":%d}" % [_coop_test_wave_before, _coop_horde()])
				_on_dawn()
				_coop_test_wave_after = _coop_wave()
				_coop_test_log["local_horde"] = _coop_horde()
				print("COOP_PLAY_WAVE {\"when\":\"after\",\"role\":\"host\",\"wave\":%d,\"horde\":%d,\"zombies\":%d}" % [_coop_test_wave_after, _coop_horde(), zombies.size()])
				_coop_test_phase = "host_hold"
				_coop_test_t = 0.0
		"host_hold":
			if _coop_test_left and _coop_connected_clients() >= 1:
				if not _coop_test_rejoined:
					_coop_test_log["visible_on_rejoin"] = _coop_visible_avatar_count()
					_coop_test_log["avatar_slots"] = coop_avatars.size()
				_coop_test_rejoined = true
			if _coop_test_t >= 8.0:
				_coop_test_finish(_coop_test_result_ok(), _coop_test_result_error())
		"client_wait":
			if mode == "play" and not run.is_empty() and coop.local_id != 0:
				_coop_test_saved_token = coop.token
				_coop_test_client_id = coop.local_id
				_coop_test_phase = "client_sync"
		"client_sync":
			var snap: = coop.last_snapshot
			if int(snap.get("money", 0)) == 250 and int(snap.get("wave", 0)) >= 1 and _coop_snap_has_defenses(snap) and _coop_observe_hit(snap):
				_coop_test_wave_before = int(snap.get("wave", 0))
				print("COOP_PLAY_WAVE {\"when\":\"before\",\"role\":\"join\",\"wave\":%d,\"horde\":%d}" % [_coop_test_wave_before, int(snap.get("horde", 0))])
				_coop_test_phase = "client_wave"
				_coop_test_t = 0.0
		"client_wave":
			var wave_snap: = coop.last_snapshot
			var wave_now: = int(wave_snap.get("wave", 0))
			if wave_now == _coop_test_wave_before + 1:
				_coop_test_wave_after = wave_now
				var snap_horde: = int(wave_snap.get("horde", 0))
				var local_horde: = _coop_horde()
				_coop_test_log["snap_horde"] = snap_horde
				_coop_test_log["local_horde"] = local_horde
				print("COOP_PLAY_WAVE {\"when\":\"after\",\"role\":\"join\",\"wave\":%d,\"horde\":%d,\"local_horde\":%d,\"zombies\":%d}" % [_coop_test_wave_after, snap_horde, local_horde, zombies.size()])
				_coop_test_phase = "client_move"
				_coop_test_t = 0.0
		"client_move":
			if not _coop_test_log.get("actions_sent", false):
				coop.send_action("fire")
				coop.send_action("build")
				coop.send_action("shop", {"id": "pistol_ammo"})
				_coop_test_log["actions_sent"] = true
			if _coop_test_t >= 1.5:
				_coop_test_phase = "client_drop"
		"client_drop":
			_coop_test_left = true
			coop.stop()
			_coop_test_phase = "client_rejoin"
			_coop_test_t = 0.0
		"client_rejoin":
			if _coop_test_t >= 0.4 and not _coop_test_rejoined:
				if ui and ui.join_ip:
					ui.join_ip.text = coop_join_ip
				print("COOP_PLAY_MENU_CLICK {\"role\":\"join\",\"button\":\"join_btn\",\"ip\":\"%s\",\"rejoin\":true}" % coop_join_ip)
				if ui and ui.join_btn and is_instance_valid(ui.join_btn):
					ui.join_btn.pressed.emit()
					ui.confirm_online(true)
				else:
					coop.join(coop_join_ip, coop_port)
				_coop_test_phase = "client_rejoined_wait"
		"client_rejoined_wait":
			if _coop_test_rejoined or (coop.local_id == _coop_test_client_id and coop.local_id != 0):
				_coop_test_rejoined = true
				_coop_test_finish(_coop_test_result_ok(), _coop_test_result_error())



func _coop_apply_test_hit() -> void :
	var z: Zombie = null
	for cand in zombies:
		if cand and is_instance_valid(cand) and not cand.dead:
			z = cand
			break
	if z == null:
		z = _spawn_at("walker", player.position + Vector3(8, 0, 0))
	if not z.has_meta("coop_id"):
		z.set_meta("coop_id", coop_zombie_seq)
		coop_zombie_seq += 1
	_coop_test_hit_id = int(z.get_meta("coop_id"))
	_coop_test_hp_before = 40
	_coop_test_hp_dmg = 7
	z.hp = _coop_test_hp_before
	_damage_zombie(z, _coop_test_hp_dmg, z.position + Vector3(0, 1, 0))
	_coop_test_hp_after = int(z.hp)
	_coop_test_hp_seen = _coop_test_hp_after
	_coop_test_hit_ok = _coop_test_hp_after == (_coop_test_hp_before - _coop_test_hp_dmg)
	print("COOP_PLAY_HIT ", JSON.stringify({
		"role": "host", 
		"hit_id": _coop_test_hit_id, 
		"hp_before": _coop_test_hp_before, 
		"hp_dmg": _coop_test_hp_dmg, 
		"hp_after": _coop_test_hp_after, 
		"expected": _coop_test_hp_before - _coop_test_hp_dmg, 
		"hit_ok": _coop_test_hit_ok, 
	}))


func _coop_observe_hit(snap: Dictionary) -> bool:
	var hit: Variant = snap.get("hit", {})
	if typeof(hit) != TYPE_DICTIONARY or int(hit.get("zid", 0)) == 0:
		return false
	_coop_test_hit_id = int(hit.get("zid", 0))
	_coop_test_hp_before = int(hit.get("before", 0))
	_coop_test_hp_dmg = int(hit.get("dmg", 0))
	_coop_test_hp_after = int(hit.get("after", 0))
	var seen: = -1
	var z: = _coop_find_zombie(_coop_test_hit_id)
	if z:
		seen = int(z.hp)
	else:
		var zs: Variant = snap.get("zombies", {})
		if typeof(zs) == TYPE_DICTIONARY:
			for key in zs:
				if int(key) == _coop_test_hit_id:
					seen = int(zs[key].get("hp", -1))
					break
	_coop_test_hp_seen = seen
	var expected: = _coop_test_hp_before - _coop_test_hp_dmg
	_coop_test_hit_ok = _coop_test_hp_after == expected and seen == expected
	if _coop_test_hit_ok:
		print("COOP_PLAY_HIT ", JSON.stringify({
			"role": "join", 
			"hit_id": _coop_test_hit_id, 
			"hp_before": _coop_test_hp_before, 
			"hp_dmg": _coop_test_hp_dmg, 
			"hp_after": _coop_test_hp_after, 
			"hp_seen": seen, 
			"expected": expected, 
			"hit_ok": true, 
		}))
	return _coop_test_hit_ok


func _coop_test_result_ok() -> bool:
	return _coop_test_result_error() == ""


func _coop_test_result_error() -> String:
	if not _coop_test_menu_clicked:
		return "menu buttons were not clicked"
	if _coop_test_hit_id == 0:
		return "no hit was applied"
	var expected: = _coop_test_hp_before - _coop_test_hp_dmg
	if not _coop_test_hit_ok or _coop_test_hp_after != expected or _coop_test_hp_seen != expected:
		return "hit hp mismatch before=%d dmg=%d after=%d seen=%d expected=%d" % [_coop_test_hp_before, _coop_test_hp_dmg, _coop_test_hp_after, _coop_test_hp_seen, expected]
	if _coop_test_wave_before < 1:
		return "wave_before missing"
	if _coop_test_wave_after != _coop_test_wave_before + 1:
		return "wave did not advance before=%d after=%d" % [_coop_test_wave_before, _coop_test_wave_after]
	if coop and not coop.is_authority():
		var snap_horde: = int(_coop_test_log.get("snap_horde", -1))
		var local_horde: = int(_coop_test_log.get("local_horde", -1))
		if snap_horde < 0 or local_horde != snap_horde:
			return "zombie count mismatch local=%d snap=%d" % [local_horde, snap_horde]
	if coop and coop.is_authority():
		if int(_coop_test_log.get("local_horde", -1)) < 1:
			return "host horde missing after wave 2"
	if coop and coop.is_authority():
		if int(_coop_test_log.get("fire", 0)) < 1:
			return "client fire action not applied"
		if int(_coop_test_log.get("build", 0)) < 1:
			return "client build action not applied"
		if int(_coop_test_log.get("shop", 0)) < 1:
			return "client shop action not applied"
		if int(_coop_test_log.get("avatar_slots", 0)) != 1:
			return "rejoin left a ghost avatar slots=%d" % int(_coop_test_log.get("avatar_slots", 0))
		if int(_coop_test_log.get("visible_on_rejoin", 0)) != 1:
			return "rejoin did not reclaim the same visible avatar count=%d" % int(_coop_test_log.get("visible_on_rejoin", 0))
	return ""


func _coop_connected_clients() -> int:
	var n: = 0
	for id in coop.players:
		if int(id) != 1 and coop.players[id].get("connected", false):
			n += 1
	return n


func _coop_visible_avatar_count() -> int:
	var n: = 0
	for id in coop_avatars:
		var p: Player = coop_avatars[id]
		if p and is_instance_valid(p) and p.visible:
			n += 1
	return n


func _coop_snap_has_defenses(snap: Dictionary) -> bool:
	var d: Variant = snap.get("defenses", [])
	return typeof(d) == TYPE_ARRAY and d.size() > 0


func _coop_test_finish(ok: bool, err: String) -> void :
	if _coop_test_phase == "done":
		return
	_coop_test_phase = "done"
	var snap: = coop.last_snapshot if coop else {}
	var payload: = {
		"passed": ok and err == "", 
		"role": coop_cmd, 
		"error": err, 
		"money": profile.coins if coop and coop.is_authority() else int(snap.get("money", profile.coins)), 
		"wave": _coop_wave() if coop and coop.is_authority() else int(snap.get("wave", 0)), 
		"wave_before": _coop_test_wave_before, 
		"wave_after": _coop_test_wave_after, 
		"horde": _coop_horde() if coop and coop.is_authority() else int(snap.get("horde", 0)), 
		"day": 0 if run.is_empty() else run.day, 
		"zombies": zombies.size(), 
		"defenses": 0 if run.is_empty() else run.get("defenses", []).size(), 
		"left_once": _coop_test_left, 
		"rejoined": _coop_test_rejoined, 
		"bind": coop.bind_ip if coop else "", 
		"port": coop.port if coop else 0, 
		"local_id": coop.local_id if coop else 0, 
		"elapsed": _coop_test_t, 
		"pos": [player.position.x, player.position.z] if player else [0, 0], 
		"menu_clicked": _coop_test_menu_clicked, 
		"hit_id": _coop_test_hit_id, 
		"hp_before": _coop_test_hp_before, 
		"hp_dmg": _coop_test_hp_dmg, 
		"hp_after": _coop_test_hp_after, 
		"hp_seen": _coop_test_hp_seen, 
		"hit_ok": _coop_test_hit_ok, 
		"actions": {
			"fire": int(_coop_test_log.get("fire", 0)), 
			"build": int(_coop_test_log.get("build", 0)), 
			"shop": int(_coop_test_log.get("shop", 0)), 
		}, 
		"avatar_slots": int(_coop_test_log.get("avatar_slots", 0)), 
		"visible_on_rejoin": int(_coop_test_log.get("visible_on_rejoin", 0)), 
		"snap_horde": int(_coop_test_log.get("snap_horde", 0)), 
		"local_horde": int(_coop_test_log.get("local_horde", 0)), 
	}
	print("COOP_PLAY_TEST ", JSON.stringify(payload))
	if coop:
		coop.stop()
	get_tree().quit(0 if payload["passed"] else 1)




func _unlocked_regions() -> Array:
	return Expansions.unlocked.duplicate()


func _craft_from_bench(output: String) -> void :
	if coop and coop.role == CoopSession.Role.CLIENT:
		coop.send_action("craft", {"id": output})
		return
	var who: = _actor() if _actor() else player
	if who == null or workbench == null:
		return
	var reason: = BenchHost.craft(run, output, workbench, who.position)
	if reason != "":
		ui.toast(reason)
		return
	if shop_ui and shop_ui.profile:
		shop_ui.refresh()
		if shop_ui.has_method("_refresh_craft"):
			shop_ui._refresh_craft()
	ui.toast("Crafted")
	_save_run()
	_update_hud()


func _save_at_bed() -> void :
	if mode != "play" or run.is_empty():
		return
	_save_run()
	ui.toast("Progress saved")
	ui.flash_banner("Progress saved")


func _late_pass_text() -> String:
	return "Pick up the armory pass" if _late_pass_near(player.position) else ""


func _late_pass_near(pos: Vector3) -> bool:
	if run.is_empty() or LateLock.has_pass(run) or _armory_pass_node == null or not is_instance_valid(_armory_pass_node):
		return false
	return Vector2(pos.x - _armory_pass_node.position.x, pos.z - _armory_pass_node.position.z).length() < LateLock.USE_RANGE


func _take_armory_pass() -> void :
	if LateLock.take_pass(run):
		if _armory_pass_node and is_instance_valid(_armory_pass_node):
			_armory_pass_node.queue_free()
			_armory_pass_node = null
		ui.toast("Armory pass collected")
		_save_run()


func _place_armory_pass() -> void :
	if _armory_pass_node and is_instance_valid(_armory_pass_node):
		_armory_pass_node.queue_free()
		_armory_pass_node = null
	if run.is_empty() or LateLock.has_pass(run):
		return
	if not Expansions.is_unlocked("town"):
		return
	_armory_pass_node = LateLock.pass_model()
	add_child(_armory_pass_node)
	var door: Vector3 = EnvLayout.SITES.police.door
	_armory_pass_node.position = door + Vector3(2.5, 0.9, 1.5)
	_armory_pass_node.set_meta("late_lock_pass", LateLock.PASS_ID)


func _coop_client_workbench(open: bool) -> void :
	if shop_ui == null:
		return
	if open:
		if shop_ui.panel and shop_ui.panel.visible and shop_ui.locked_category == WorkbenchStation.OPEN_CATEGORY:
			return
		shop_ui.locked_category = WorkbenchStation.OPEN_CATEGORY
		shop_ui.show_craft = true
		shop_ui.category = WorkbenchStation.OPEN_CATEGORY
		shop_ui.open(profile, run)
	elif shop_ui.locked_category == WorkbenchStation.OPEN_CATEGORY:
		shop_ui.close()
		shop_ui.locked_category = ""
		shop_ui.show_craft = false


func _coop_draw_avatar_gun(who: Player, st: Dictionary) -> void :
	if who == null or who.avatar == null:
		return
	var atts: Dictionary = st.get("attachments", {}) if typeof(st.get("attachments", null)) == TYPE_DICTIONARY else {}
	var night: = cycle != null and cycle.phase == "night"
	var prev: Dictionary = ItemModels.run_ctx
	ItemModels.set_run({"attachments": atts, "is_night": night})
	var has_gun: = not ShopStock.owned_guns(st).is_empty()
	var kind: = "melee" if str(st.get("weapon", "melee")) == "melee" else ("gun" if has_gun else "")
	var id: = str(st.get("melee", "bat")) if kind == "melee" else str(st.get("gun", "pistol"))
	who.avatar.hold(kind, id, bool(who.avatar.pose.aiming) if who.avatar.pose else false, ItemModels.gear_sig(atts))
	if who.avatar.weapon:
		ItemModels.sync_weapon_light(who.avatar.weapon, night)
	ItemModels.set_run(prev if prev else run)


func _update_retrieve_job(m: Dictionary) -> void :
	if not bool(m.get("holding", false)) and Missions.pickup_retrieve(m, player.position):
		ui.toast("Got the bag. Take it to camp.")
	if Missions.deliver_retrieve(m, player.position):
		_end_mission(true, "You brought it back")
		return
	if bool(m.get("holding", false)):
		var d: = player.position.distance_to(Missions.job_center(m, "drop"))
		mission_ui.set_tracker("Return the bag to camp · %.0f m" % d)
	else:
		var d2: = player.position.distance_to(Missions.job_center(m, "at"))
		mission_ui.set_tracker("%s · %.0f m away" % [Missions.title(m), d2])


func _update_search_job(m: Dictionary) -> void :
	var d: = player.position.distance_to(Missions.job_center(m, "at"))
	mission_ui.set_tracker("%s · %.0f m away" % [Missions.title(m), d])


func _try_job_interact() -> bool:
	if run.is_empty() or run.mission.is_empty():
		return false
	var m: Dictionary = run.mission
	if m.type == "retrieve":
		if Missions.pickup_retrieve(m, player.position):
			ui.toast("Got the bag. Take it to camp.")
			return true
		if Missions.deliver_retrieve(m, player.position):
			_end_mission(true, "You brought it back")
			return true
	if m.type == "search" and Missions.finish_search(m, player.position):
		_end_mission(true, "You searched the site")
		return true
	return false


func dusk_outlook() -> Dictionary:
	return DuskOutlook.report(run, _loop_seated_count(), str(run.get("weather", "")))




func _menu_forest_view() -> bool:
	if menu_view_ready:
		return true
	if world == null:
		return false
	var pts: Array[Vector3] = EnvNature.forest_points(world)
	if pts.is_empty():
		menu_forest = false
		return false
	var camp: = Omj.MENU_CAMP
	var region: Rect2 = Expansions.REGIONS["forest"].grow(-6.0)
	var base: Dictionary = MapLayout.ZONES["base"]
	var best: = -1.0
	var best_eye: = Vector3.ZERO
	for dist in MENU_FOREST_DISTS:
		for i in 36:
			var ang: = TAU * float(i) / 36.0
			var dir: = Vector3(cos(ang), 0, sin(ang))
			var eye: = camp + dir * float(dist)
			var q: = Vector2(eye.x, eye.z)
			if not region.has_point(q):
				continue
			if q.distance_to(Vector2(base.center.x, base.center.z)) < float(base.radius) + 10.0:
				continue
			var fwd: = - dir
			var lane_end: = camp + fwd * MENU_FOREST_RUN_FROM
			var blocked: = false
			var framed: = 0.0
			for t in pts:
				var tp: = Vector2(t.x, t.z)
				var a: = Vector2(eye.x, eye.z)
				var b: = Vector2(lane_end.x, lane_end.z)
				if Geometry2D.get_closest_point_to_segment(tp, a, b).distance_to(tp) < MENU_FOREST_LANE:
					blocked = true
					break
				var rel: = Vector3(t.x, 0, t.z) - eye
				var d: = rel.length()
				if d < 3.0 or d > 40.0:
					continue
				var c: = rel.normalized().dot(fwd)
				if c > 0.8:
					framed += 1.0 / (1.0 + d * 0.05)
			if blocked:
				continue
			if framed > best:
				best = framed
				best_eye = eye
		if best >= 0.0:
			break
	if best < 0.0:
		menu_forest = false
		return false
	menu_fwd = (camp - best_eye).normalized()
	menu_right = menu_fwd.cross(Vector3.UP).normalized()
	menu_eye = best_eye + Vector3(0, MENU_FOREST_EYE_H, 0)
	menu_look = camp + Vector3(0, MENU_FOREST_EYE_H - 0.15, 0)
	menu_view_ready = true
	return true


func _menu_forest_spawn() -> void :
	world.set_menu_breach(false)
	preload("res://scripts/map/thick_forest.gd").ensure_menu(self)
	preload("res://scripts/map/forest_path.gd").ensure_menu(self)
	preload("res://scripts/menu/menu_forest.gd").clear_near(world, menu_eye, 20.0)
	world.set_meta("menu_logs_hidden", true)
	if menu_cull.active:
		menu_cull.restore()
	if ui and ui.menu_backdrop and ui.menu_backdrop.has_method("clear_crack"):
		ui.menu_backdrop.clear_crack()
	menu_runner = null
	menu_runner_state = "wait"
	menu_runner_t = 1.0
	menu_glass_hits = 0
	MenuZombies.spawn_bg(self)


func _menu_forest_bg(z: Zombie, delta: float) -> void :
	var axis: Vector3 = z.get_meta("bg_axis")
	var home: Vector3 = z.get_meta("bg_home")
	var dir: float = z.get_meta("bg_dir")

	var v: = _menu_stride(z, "walk", float(z.get_meta("bg_rate", 0.8)))
	z.position += axis * dir * v * delta
	z.position.y = 0.0
	var off: = (z.position - home).dot(axis)
	if absf(off) > 4.0:
		dir = - signf(off)
		z.set_meta("bg_dir", dir)
	var face: = axis * dir
	z.rotation.y = atan2(face.x, face.z)




func _menu_stride(z: Zombie, anim: String, rate: float) -> float:
	var role: = "run" if anim == "run" else AnimRoles.walk_role(z.anim_seed())
	var h: = float(z.t.get("height", 1.8))
	var authored: = (3.0 if anim == "run" else 1.1) * h / AnimRoles.REF_HEIGHT
	if z.body is MixamoCharacter:
		var mc: = z.body as MixamoCharacter
		var kind: = AnimRoles.kind_for(mc.model_key)
		if mc.anim and mc.anim.has_animation(role):
			authored = AnimRoles.authored_speed(kind, role, mc.anim.get_animation(role), h)
	var ground: = authored * rate
	if anim == "run":
		ground = maxf(ground, 2.05)
	z.play(anim, ground / 1.1)
	return ground * absf(z.scale.z)


func _menu_runner_stand() -> Vector3:
	var ground: = Vector3(menu_eye.x, 0, menu_eye.z)
	return ground + menu_fwd * MENU_FOREST_STAND + menu_right * 0.8


func _menu_forest_runner_tick(delta: float) -> void :
	MenuZombies.tick_bg(self, delta)
	var z: = menu_runner
	match menu_runner_state:
		"wait":
			if menu_kick_done:
				return
			menu_runner_t -= delta
			if menu_runner_t <= 0:
				if ui and ui.menu_backdrop and ui.menu_backdrop.has_method("clear_crack"):
					ui.menu_backdrop.clear_crack()
				z = Zombie.new()
				add_child(z)
				z.init_zombie("runner", 3, skins, "zombie_runner_lean")
				z.scale = MENU_RUNNER_SCALE
				var ground: = Vector3(menu_eye.x, 0, menu_eye.z)
				z.position = ground + menu_fwd * (menu_eye.distance_to(menu_look) + MENU_FOREST_RUN_FROM)
				var face: = - menu_fwd
				z.rotation.y = atan2(face.x, face.z)
				z.set_meta("assault", true)
				zombies.append(z)
				menu_runner = z
				menu_runner_state = "sprint"
				menu_glass_hits = 0
				_menu_lightning()
				audio.play("zombie_attack", z.position + Vector3.UP, 0, 0.1)
		"sprint":
			if z == null or not is_instance_valid(z):
				menu_runner_state = "wait"
				menu_runner_t = 2.0
				return
			var stand: = _menu_runner_stand()
			var to: = stand - z.position
			to.y = 0
			var stepd: = MenuZombies.run_step(z, delta)
			z.position.y = 0.0
			if to.length() <= stepd + 0.05:
				z.position = stand
				menu_runner_state = "slam"
				menu_swing_t = -1.0
				menu_step = 0
				z.attack_cd = 0.0
			else:
				z.position += to.normalized() * stepd
		"slam":
			if z == null or not is_instance_valid(z):
				menu_runner_state = "wait"
				menu_runner_t = 2.0
				return
			if menu_swing_t >= 0:
				menu_swing_t -= delta
				if menu_swing_t < 0:
					_menu_glass_hit(z)
			if menu_glass_hits >= MENU_FOREST_HITS and menu_swing_t < 0:


				menu_runner_state = "down"
				menu_runner_t = 0.0
				z.stumble_t = 0.0
				MenuZombies.c_fall(z)
				return
			if menu_step == 0 or z.body.is_done():
				var step: Array = MENU_COMBO[menu_step % 3]
				menu_step += 1
				z.play_once(step[0], MENU_COMBO_SPEED)
				menu_swing_t = _attack_hit_time(z) if step[0] == "attack" else float(step[1])
				menu_swing_t /= MENU_COMBO_SPEED
		"down":
			if z == null or not is_instance_valid(z):
				return

			if MenuZombies.c_tick(self, z, delta):
				zombies.erase(z)
				z.queue_free()
				menu_runner = null
				menu_runner_state = "wait"
		"leave":
			if z == null or not is_instance_valid(z):
				menu_runner_state = "wait"
				menu_runner_t = randf_range(4.0, 6.0)
				return
			var away: = menu_fwd
			z.rotation.y = atan2(away.x, away.z)

			z.position += away * 1.0 * delta
			z.play("walk", 0.9)
			if (z.position - Vector3(menu_eye.x, 0, menu_eye.z)).dot(menu_fwd) > menu_eye.distance_to(menu_look) + MENU_FOREST_RUN_FROM:
				zombies.erase(z)
				z.queue_free()
				menu_runner = null
				menu_runner_state = "wait"
				menu_runner_t = randf_range(4.0, 6.0)




func _menu_glass_hit(z: Zombie) -> void :
	menu_glass_hits += 1
	menu_cam_kick = 1.0
	menu_shake = 1.0
	menu_kick_done = true
	_menu_hit_stop()
	if ui and ui.menu_backdrop:
		var vp: = get_viewport().get_visible_rect().size
		var head: = z.global_position + Vector3(0, 1.3, 0)
		if camera and not camera.is_position_behind(head) and vp.x > 1.0 and vp.y > 1.0:
			var sp: = camera.unproject_position(head)
			if menu_glass_hits == 1 and ui.menu_backdrop.has_method("set_impact"):
				ui.menu_backdrop.set_impact(Vector2(sp.x / vp.x, sp.y / vp.y))
		ui.menu_backdrop.kick_now()
	audio.play("barricade_hit", z.position, 2, 0.05)
	audio.play("melee_hit", z.position, -2, 0.05)
	if OS.has_feature("mobile") and not ui.reduced_flash:
		Input.vibrate_handheld(120)



func _menu_hit_stop() -> void :
	if Engine.time_scale < 0.5:
		return
	var was: = Engine.time_scale
	Engine.time_scale = MENU_HIT_STOP_SCALE
	await get_tree().create_timer(MENU_HIT_STOP, true, false, true).timeout
	Engine.time_scale = was
