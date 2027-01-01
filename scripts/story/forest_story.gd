class_name ForestStory
extends Node
# Data-driven forest opening. Lines live in data/forest_story.json.
# Props are existing models only: survivor via Player, factory/machine, furniture/radio, fences and crates.


const LINES_PATH: = "res://data/forest_story.json"
const SOLO_REPAIR: = 18.0
const REPAIR_RANGE: = 4.2
const PART_RANGE: = 1.7
const CAMP: = Vector3(-250, 0, -70)
const TOWER: = Vector3(-378, 0, -24)
const REPAIR_AT: = Vector3(-362, 0, -22)
const PARTS: Array[Vector3] = [
	Vector3(-300, 0, -96), Vector3(-332, 0, -48), Vector3(-276, 0, -28),
	Vector3(-352, 0, -110), Vector3(-220, 0, -58),
]
const VALID_FIRST_ASK: = ["who", "where", "silent"]
const VALID_TRUST: = ["thanked", "doubted"]


var game: Node
var lines: Dictionary = {}
var jones: Player
var fade: ColorRect
var card: PanelContainer
var line_label: Label
var choice_box: VBoxContainer
var bar_wrap: Control
var bar: ProgressBar
var bar_label: Label
var lights: Array[OmniLight3D] = []
var camp_lamp: OmniLight3D
var camp_supply_crate: MeshInstance3D
var part_nodes: Array[Node3D] = []
var _hp: = -1.0
var _hold: = false
var _cut_t: = 0.0


static func attach(game: Node) -> void:
	if game == null or game.get("run") == null or game.run.is_empty():
		return
	if game.get_node_or_null("ForestStory") != null:
		return
	ensure(game.run)
	if str(ensure(game.run).step) == "done":
		return
	var node: = ForestStory.new()
	node.name = "ForestStory"
	node.game = game
	game.add_child(node)


static func begin_after_opening(game: Node) -> void:
	var node: = _node(game)
	if node == null:
		return
	node._begin_after_opening()


static func camp_profile(run: Dictionary, lines_dict: Dictionary = {}) -> Dictionary:
	var src: Dictionary = lines_dict if not lines_dict.is_empty() else _read_lines()
	var raw_ask: = StoryState.get_flag(run, "omj_first_ask") if run != null else ""
	var raw_trust: = StoryState.get_flag(run, "omj_trust") if run != null else ""
	var ask: = raw_ask if VALID_FIRST_ASK.has(raw_ask) else ""
	var trust: = raw_trust if VALID_TRUST.has(raw_trust) else ""
	var key: = "%s_%s" % [ask, trust] if (ask != "" and trust != "") else "default"
	var table: Variant = src.get("camp_consequences", {})
	var entry: Dictionary = {}
	if typeof(table) == TYPE_DICTIONARY:
		var found: Variant = table.get(key, table.get("default", {}))
		if typeof(found) == TYPE_DICTIONARY:
			entry = found
	return {
		"key": key,
		"first_ask": ask,
		"trust": trust,
		"talk": str(entry.get("talk", src.get("intro", "Easy. I dragged you to the fire."))),
		"generator_done": str(entry.get("generator_done", src.get("generator_done", "The generator is running."))),
		"pilot": str(entry.get("pilot", src.get("pilot", "Pilot Jones Radio..."))),
		"signal": str(entry.get("signal", src.get("signal", "Follow the signal"))),
		"coins_bonus": int(entry.get("coins_bonus", 0)),
		"repair_mult": clampf(float(entry.get("repair_mult", 1.0)), 0.5, 2.5),
		"beacon_color": Color.from_string(str(entry.get("beacon_color", "#ffd280")), Color(1.0, 0.82, 0.5)),
		"camp_energy": clampf(float(entry.get("camp_energy", 1.5)), 0.2, 4.0),
	}


static func objective(game: Node) -> String:
	if game == null or game.get("run") == null or game.run.is_empty():
		return ""
	var st: Dictionary = ensure(game.run)
	var src: = _read_lines()
	match str(st.step):
		"generator":
			return str(src.get("generator", "Start the generator"))
		"radio":
			return "%s %d/5" % [str(src.get("parts", "Radio parts")), int(st.parts)]
		"repair":
			return str(src.get("repair_prompt", "Hold to repair the tower"))
		"signal":
			return str(camp_profile(game.run, src).get("signal", src.get("signal", "Follow the signal")))
		_:
			return ""


static func prompt(game: Node) -> String:
	var node: = _node(game)
	if node == null:
		return ""
	return node._prompt()


static func interact(game: Node) -> bool:
	var node: = _node(game)
	if node == null:
		return false
	return node._interact()


static func ensure(run: Dictionary) -> Dictionary:
	var raw: Variant = run.get("forest_story", null)
	var st: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var fresh: = raw == null
	if fresh and (int(run.get("day", 1)) > 1 or bool(run.get("look_chosen", false)) or StoryState.has_watch(run)):
		st["step"] = "done"
	st["step"] = str(st.get("step", "pending"))
	st["pistol"] = bool(st.get("pistol", false))
	st["fists"] = bool(st.get("fists", false))
	st["parts"] = clampi(int(st.get("parts", 0)), 0, 5)
	st["consequence_key"] = str(st.get("consequence_key", ""))
	st["camp_bonus_granted"] = bool(st.get("camp_bonus_granted", false))
	var got: Array = []
	var prev: Variant = st.get("got", [])
	for i in 5:
		var on: = false
		if typeof(prev) == TYPE_ARRAY and i < prev.size():
			on = bool(prev[i])
		got.append(on)
	st["got"] = got
	st["repair"] = clampf(float(st.get("repair", 0.0)), 0.0, 1.0)
	run["forest_story"] = st
	return st


static func self_check() -> bool:
	var src: = _read_lines()
	if src.is_empty() or not src.has("choices") or src.has("wake") or not src.has("camp_consequences"):
		return false
	var run: = {"day": 1}
	var st: = ensure(run)
	if str(st.step) != "pending":
		return false
	st.step = "radio"
	st.parts = 5
	if objective_from(st, src) != "Radio parts 5/5":
		return false
	var old: = {"day": 3, "look_chosen": true}
	if str(ensure(old).step) != "done":
		return false
	# Verify all 6 combinations diverge across talk, generator_done, pilot, and signal.
	var talks: = {}
	var gens: = {}
	var pilots: = {}
	var signals: = {}
	for ask in VALID_FIRST_ASK:
		for trust in VALID_TRUST:
			var r: = {"day": 1}
			StoryState.set_flag(r, "omj_first_ask", ask)
			StoryState.set_flag(r, "omj_trust", trust)
			var p: = camp_profile(r, src)
			if str(p.key) != "%s_%s" % [ask, trust]:
				return false
			talks[str(p.talk)] = true
			gens[str(p.generator_done)] = true
			pilots[str(p.pilot)] = true
			signals[str(p.signal)] = true
	if talks.size() != 6 or gens.size() != 6 or pilots.size() != 6 or signals.size() != 6:
		return false
	# Verify saves missing keys load with safe defaults and no errors.
	for missing in [{}, {"story": {}}, {"story": {"flags": {"omj_first_ask": "who"}}}, {"story": {"flags": {"omj_trust": "thanked"}}}]:
		var mp: = camp_profile(missing, src)
		if str(mp.key) != "default" or str(mp.talk) == "" or str(mp.generator_done) == "" or str(mp.pilot) == "":
			return false
	return true


static func objective_from(st: Dictionary, lines_dict: Dictionary) -> String:
	if str(st.step) != "radio":
		return ""
	return "%s %d/5" % [str(lines_dict.get("parts", "Radio parts")), int(st.parts)]


static func _read_lines() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _node(game: Node) -> ForestStory:
	if game == null:
		return null
	return game.get_node_or_null("ForestStory") as ForestStory


func _ready() -> void:
	lines = _read_lines()
	_build_ui()
	_place_world()
	_spawn_jones()
	_apply_camp_consequence(false)
	if jones:
		jones.visible = false
	var char_shot: = OS.get_environment("BJ_CHAR_SHOT")
	if char_shot != "":
		_char_shot(char_shot)
		return
	var frame: = OS.get_environment("BJ_FOREST_FRAME")
	if frame != "":
		if jones:
			jones.visible = true
		_present_frame(frame)
	elif StoryState.has_watch(game.run):
		_begin_after_opening()


func _process(delta: float) -> void:
	if game == null or game.run.is_empty():
		return
	var st: Dictionary = ensure(game.run)
	if str(st.step) == "radio":
		_collect_parts()
	elif str(st.step) == "repair":
		_tick_repair(delta)
	elif str(st.step) == "cutscene":
		_tick_cutscene(delta)
	if game.player and _hp < 0.0:
		_hp = float(game.run.get("hp", 100))


func _begin_after_opening() -> void:
	if jones:
		jones.visible = true
	_apply_camp_consequence(false)
	var step: = str(ensure(game.run).step)
	if step == "pending":
		_set_step("talk")
		_open_talk()
	else:
		_show_step(step)


func _apply_camp_consequence(grant_bonus: bool) -> Dictionary:
	var profile: = camp_profile(game.run, lines)
	var st: Dictionary = ensure(game.run)
	st["consequence_key"] = str(profile.key)
	var trusted: = str(profile.key) != "default" and str(profile.trust) == "thanked"
	var doubted: = str(profile.key) != "default" and str(profile.trust) == "doubted"
	if camp_supply_crate and is_instance_valid(camp_supply_crate):
		camp_supply_crate.visible = trusted
	if jones and is_instance_valid(jones):
		jones.position = CAMP + (Vector3(5.8, 0, -0.8) if doubted else Vector3(4.6, 0, 0.2))
		jones.rotation.y = atan2(-2.9, 0.3)
	if camp_lamp and is_instance_valid(camp_lamp):
		camp_lamp.light_color = profile.beacon_color
		camp_lamp.light_energy = float(profile.camp_energy)
	for i in lights.size():
		if is_instance_valid(lights[i]):
			lights[i].light_color = profile.beacon_color if i == 0 else (profile.beacon_color.lerp(Color.WHITE, 0.35))
	if grant_bonus and int(profile.coins_bonus) > 0 and not bool(st.get("camp_bonus_granted", false)):
		game.run["coins"] = int(game.run.get("coins", 0)) + int(profile.coins_bonus)
		var prof: Variant = game.get("profile")
		if prof != null and "coins" in prof:
			prof.coins = int(prof.coins) + int(profile.coins_bonus)
		st["camp_bonus_granted"] = true
		if game.has_method("_update_hud"):
			game._update_hud()
	return profile


func _open_talk() -> void:
	var profile: = _apply_camp_consequence(true)
	_look_at_camp()
	game.set_meta("forest_lock", true)
	_jones_say("%s: %s" % [str(lines.get("jones_name", "Agent Jones")), str(profile.talk)])
	_clear_choices()
	choice_box.visible = false
	# No pistol/fists choice. After the intro line, fade to the play camera.
	get_tree().create_timer(2.8).timeout.connect(_finish_talk)


func _finish_talk() -> void:
	if game == null or typeof(game.get("run")) != TYPE_DICTIONARY:
		return
	if str(ensure(game.run).step) != "talk":
		return
	await _release_to_play()


# After the Agent Jones talk: keep the screen black until the play camera has drawn a
# few frames (pipelines were warmed during load). Wake and the OMJ Q&A are unchanged.
func _release_to_play() -> void:
	var t0: = Time.get_ticks_msec()
	if fade:
		fade.visible = true
		fade.color = Color(0, 0, 0, 0)
		var tw: = create_tween()
		tw.tween_property(fade, "color:a", 1.0, 0.2)
		await tw.finished
	card.visible = false
	_jones_quiet()
	game.remove_meta("forest_cam")
	if game.has_method("_frame_camera"):
		game._frame_camera("play")
	if game.get("camera") and game.get("cam_pos") != null:
		game.camera.position = game.cam_pos
		game.cam_look = game.cam_target
		game.camera.look_at(game.cam_look)
	if game.has_method("_warm_play_forest"):
		await game._warm_play_forest()
	for _i in 4:
		await get_tree().process_frame
	print("forest_story: release_to_play %d ms" % (Time.get_ticks_msec() - t0))
	if fade:
		var tw2: = create_tween()
		tw2.tween_property(fade, "color:a", 0.0, 0.3)
		await tw2.finished
		fade.visible = false
	game.remove_meta("forest_lock")
	_set_step("generator")
	_save()


func _show_step(step: String) -> void:
	_apply_camp_consequence(false)
	match step:
		"talk":
			_open_talk()
		"generator", "radio", "repair", "signal":
			card.visible = false
			_jones_quiet()
			game.remove_meta("forest_lock")
			game.remove_meta("forest_cam")
		"cutscene":
			_start_cutscene()
		"done":
			card.visible = false
			_jones_quiet()


func _prompt() -> String:
	var st: Dictionary = ensure(game.run)
	var p: Vector3 = game.player.position if game.player else Vector3.ZERO
	match str(st.step):
		"generator":
			if p.distance_to(CAMP + Vector3(6, 0, -3)) < 3.2:
				return str(lines.get("generator_prompt", "Repair the generator"))
		"radio":
			if _near_part(p) >= 0:
				return str(lines.get("part_prompt", "Pick up radio part"))
		"repair":
			if _near_repair(p):
				return str(lines.get("repair_prompt", "Hold to repair the tower"))
	return ""


func _interact() -> bool:
	var st: Dictionary = ensure(game.run)
	var p: Vector3 = game.player.position if game.player else Vector3.ZERO
	if str(st.step) == "generator" and p.distance_to(CAMP + Vector3(6, 0, -3)) < 3.2:
		var profile: = _apply_camp_consequence(false)
		_set_step("radio")
		if camp_lamp and is_instance_valid(camp_lamp):
			camp_lamp.light_energy = float(profile.camp_energy) + 1.1
		_jones_say("%s: %s" % [str(lines.get("jones_name", "Agent Jones")), str(profile.generator_done)])
		choice_box.visible = false
		var tw: = create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(func():
			if str(ensure(game.run).step) == "radio":
				card.visible = false
				_jones_quiet()
		)
		_save()
		return true
	if str(st.step) == "radio":
		var i: = _near_part(p)
		if i >= 0:
			_take_part(i)
			return true
	return false


func _collect_parts() -> void:
	if game.player == null:
		return
	var i: = _near_part(game.player.position)
	if i >= 0:
		_take_part(i)


func _take_part(i: int) -> void:
	var st: Dictionary = ensure(game.run)
	var got: Array = st.got
	if i < 0 or i >= got.size() or bool(got[i]):
		return
	got[i] = true
	st.parts = int(st.parts) + 1
	if i < part_nodes.size() and is_instance_valid(part_nodes[i]):
		part_nodes[i].visible = false
	if int(st.parts) >= 5:
		_set_step("repair")
	_save()


func _tick_repair(delta: float) -> void:
	var holding: bool = _wants_hold() and game.player != null and _near_repair(game.player.position)
	var hp: = float(game.run.get("hp", 100))
	if _hp >= 0.0 and hp < _hp - 0.2:
		ensure(game.run).repair = 0.0
		holding = false
	_hp = hp
	var st: Dictionary = ensure(game.run)
	if holding:
		var mult: = float(camp_profile(game.run, lines).get("repair_mult", 1.0))
		var rate: = ((1.0 + 0.85 * float(_helpers())) * mult) / SOLO_REPAIR
		st.repair = minf(1.0, float(st.repair) + delta * rate)
	bar_wrap.visible = holding or float(st.repair) > 0.01
	bar.value = float(st.repair) * 100.0
	bar_label.text = str(lines.get("repairing", "Repairing the tower"))
	if float(st.repair) >= 1.0:
		bar_wrap.visible = false
		_set_step("cutscene")
		_start_cutscene()
		_save()


func _wants_hold() -> bool:
	if _hold:
		return true
	if Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_F):
		return true
	var btn: Control = game.ui.interact_btn if game.ui else null
	return btn != null and btn.visible and btn.button_pressed


func _helpers() -> int:
	var n: = 0
	var avatars: Dictionary = game.get("coop_avatars") if game.get("coop_avatars") != null else {}
	for id in avatars:
		var body: Node = avatars[id]
		if body is Node3D and (body as Node3D).global_position.distance_to(REPAIR_AT) <= REPAIR_RANGE + 2.0:
			n += 1
	return n


func _start_cutscene() -> void:
	var profile: = _apply_camp_consequence(false)
	_cut_t = 0.0
	_set_step("cutscene")
	game.set_meta("forest_lock", true)
	var eye: = REPAIR_AT + Vector3(8, 3.2, 7)
	game.set_meta("forest_cam", [eye, TOWER + Vector3(0, 5, 0)])
	for lamp in lights:
		lamp.light_energy = 0.2
	_jones_say(str(profile.pilot))
	choice_box.visible = false


func _tick_cutscene(delta: float) -> void:
	_cut_t += delta
	var on: = _cut_t < 4.2
	var flicker: = 1.4 + sin(_cut_t * 28.0) * 0.6 if on else 0.0
	for i in lights.size():
		lights[i].light_energy = flicker if on and (i == 0 or sin(_cut_t * 40.0 + float(i)) > 0.0) else 0.0
	if _cut_t > 3.2 and _cut_t < 4.4:
		line_label.text = str(lines.get("static", "..."))
	if _cut_t > 4.6 and str(ensure(game.run).step) == "cutscene":
		for lamp in lights:
			lamp.light_energy = 0.0
		card.visible = false
		_jones_quiet()
		game.remove_meta("forest_lock")
		game.remove_meta("forest_cam")
		_set_step("signal")
		_save()
		if game.audio and game.audio.has_method("play"):
			game.audio.play("radio_static_1", TOWER, -4, 0.0)


func _char_shot(which: String) -> void:
	fade.visible = false
	card.visible = false
	if jones:
		jones.visible = which == "jones"
	if which == "female" and game.player:
		game.player.apply_look({"body": 1, "tone": 1, "hair": 0, "hair_color": 1, "eyes": 0, "shirt_color": 0, "pants_color": 0})
	if which == "pistol" and game.player:
		game.run.weapon = "pistol"
		game.run.pistol_owned = true
		game.run.gun = "pistol"
		game.run.guns = ["pistol"]
		if game.player.avatar:
			game.player.avatar.hold("gun", "pistol", false, "")
	if which == "jones" and jones and jones.avatar:
		jones.avatar.set_talk("talk")
	var focus: Vector3 = CAMP + Vector3(0, 1.1, 0)
	var cam_from: = focus + Vector3(2.4, 0.6, 3.2)
	if which == "jones" and jones:
		focus = jones.position + Vector3(0, 1.25, 0)
		# The Mixamo body faces +Z, so the camera sits on basis.z to see his face.
		var fwd: = jones.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			fwd = Vector3(0, 0, 1)
		cam_from = focus + fwd.normalized() * 2.8 + Vector3(0, 0.35, 0)
	elif game.player:
		focus = game.player.position + Vector3(0, 1.1, 0)
		cam_from = focus + Vector3(2.4, 0.6, 3.2)
	game.set_meta("forest_cam", [cam_from, focus])
	game.set_meta("forest_lock", true)
	if str(game.get("shot_path")) != "":
		get_tree().create_timer(0.8).timeout.connect(func():
			if game.has_method("_take_shot"):
				game._take_shot(str(game.shot_path), true)
		)


func _present_frame(frame: String) -> void:
	fade.visible = false
	var profile: = _apply_camp_consequence(false)
	match frame:
		"talk":
			_set_step("talk")
			_open_talk()
		"parts":
			_set_step("radio")
			card.visible = false
			if game.player:
				game.player.position = PARTS[0] + Vector3(3.5, 0, 3.5)
			game.set_meta("forest_cam", [PARTS[0] + Vector3(7, 2.2, 6), PARTS[0] + Vector3(0, 0.6, 0)])
		"repair":
			_set_step("repair")
			ensure(game.run).repair = 0.45
			ensure(game.run).parts = 5
			bar_wrap.visible = true
			bar.value = 45
			bar_label.text = str(lines.get("repairing", ""))
			card.visible = false
			if game.player:
				game.player.position = REPAIR_AT
			game.set_meta("forest_cam", [REPAIR_AT + Vector3(5, 2.0, 4), TOWER + Vector3(0, 3, 0)])
		"cutscene":
			_set_step("cutscene")
			_cut_t = 1.2
			var eye: = REPAIR_AT + Vector3(9, 4, 8)
			game.set_meta("forest_cam", [eye, TOWER + Vector3(0, 6, 0)])
			game.set_meta("forest_lock", true)
			for lamp in lights:
				lamp.light_energy = 2.2
			line_label.text = str(profile.pilot)
			card.visible = true
	if str(game.get("shot_path")) != "":
		get_tree().create_timer(0.8).timeout.connect(func():
			if game.has_method("_take_shot"):
				game._take_shot(str(game.shot_path), true)
		)


func _place_world() -> void:
	var root: = Node3D.new()
	root.name = "ForestStoryProps"
	game.add_child(root)
	_mesh(root, "factory/machine", "StoryGenerator", CAMP + Vector3(6.2, 0, -3.4), 0.4, 1.3)
	camp_supply_crate = _mesh(root, "survival/box-large", "CampSupplyCrate", CAMP + Vector3(3.7, 0, 1.1), 0.35, 1.05)
	camp_supply_crate.visible = false
	camp_lamp = OmniLight3D.new()
	camp_lamp.name = "CampConsequenceLamp"
	camp_lamp.light_color = Color(1.0, 0.82, 0.5)
	camp_lamp.omni_range = 12.0
	camp_lamp.light_energy = 1.5
	camp_lamp.position = CAMP + Vector3(5.6, 2.2, -2.4)
	root.add_child(camp_lamp)
	for i in PARTS.size():
		var radio: = _mesh(root, "furniture/radio", "RadioPart%d" % i, PARTS[i] + Vector3(0, 0.35, 0), 0.2, 1.1)
		part_nodes.append(radio)
		if bool(ensure(game.run).got[i]):
			radio.visible = false
	var dress: Array = [
		["survival/fence-fortified", TOWER + Vector3(6, 0, 4), 0.4, 1.0],
		["survival/fence-fortified", TOWER + Vector3(6, 0, -2), 0.4, 1.0],
		["suburban/fence-low", TOWER + Vector3(-5, 0, 5), 1.2, 1.0],
		["pirate/crate", TOWER + Vector3(3.2, 0, 2.2), 0.6, 1.2],
		["survival/box-large", TOWER + Vector3(-3.0, 0, 3.4), 0.2, 1.15],
		["survival/barrel", TOWER + Vector3(2.4, 0, -2.6), 1.0, 1.1],
	]
	for i in dress.size():
		var spec: Array = dress[i]
		_mesh(root, str(spec[0]), "TowerDress%d" % i, spec[1], float(spec[2]), float(spec[3]))
	for i in 3:
		var lamp: = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.82, 0.45) if i == 0 else Color(0.8, 0.9, 1.0)
		lamp.omni_range = 14.0 if i == 0 else 6.0
		lamp.light_energy = 0.0
		lamp.position = TOWER + Vector3(0, 7.5 - float(i), 0.4 * float(i))
		root.add_child(lamp)
		lights.append(lamp)


func _mesh(parent: Node3D, key: String, node_name: String, at: Vector3, yaw: float, scale: float) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = EnvAssets.mesh(key)
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scale
	parent.add_child(mi)
	return mi


func _jones_say(text: String) -> void:
	line_label.text = text
	card.visible = true
	if jones:
		jones.set_talk("talk")


func _jones_quiet() -> void:
	if jones:
		jones.set_talk("")


func _spawn_jones() -> void:
	jones = Player.new()
	jones.name = "AgentJones"
	jones.collision_layer = 0
	jones.collision_mask = 0
	jones.set_meta("agent_jones", true)
	game.add_child(jones)
	if jones.has_method("setup"):
		# meta agent_jones is already set; setup builds the Jones Mixamo mesh, not Ch01.
		jones.setup()
	# Beside the fire pit (pit centre is CAMP + (1.7, 0, 0.5)), outside the log seats, facing the fire.
	jones.position = CAMP + Vector3(4.6, 0, 0.2)
	jones.rotation.y = atan2(-2.9, 0.3)
	jones.visible = true


func _look_at_camp() -> void:
	var eye: = CAMP + Vector3(5.2, 1.7, 4.6)
	game.set_meta("forest_cam", [eye, CAMP + Vector3(0.6, 1.0, 0.2)])


func _build_ui() -> void:
	var layer: = CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.visible = false
	layer.add_child(fade)
	card = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.offset_left = -220
	card.offset_right = 220
	card.offset_top = -280
	card.offset_bottom = -80
	card.visible = false
	layer.add_child(card)
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	line_label = Label.new()
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_label.custom_minimum_size = Vector2(400, 0)
	line_label.add_theme_font_size_override("font_size", 18)
	box.add_child(line_label)
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	choice_box.visible = false
	box.add_child(choice_box)
	bar_wrap = VBoxContainer.new()
	bar_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar_wrap.offset_left = -160
	bar_wrap.offset_right = 160
	bar_wrap.offset_top = -120
	bar_wrap.offset_bottom = -64
	bar_wrap.visible = false
	layer.add_child(bar_wrap)
	bar_label = Label.new()
	bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_wrap.add_child(bar_label)
	bar = ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(300, 16)
	bar_wrap.add_child(bar)
	if game.ui and game.ui.interact_btn:
		game.ui.interact_btn.button_down.connect(func(): _hold = true)
		game.ui.interact_btn.button_up.connect(func(): _hold = false)


func _clear_choices() -> void:
	for c in choice_box.get_children():
		c.queue_free()


func _near_part(p: Vector3) -> int:
	var got: Array = ensure(game.run).got
	for i in PARTS.size():
		if i < got.size() and bool(got[i]):
			continue
		if p.distance_to(PARTS[i]) <= PART_RANGE:
			return i
	return -1


func _near_repair(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(REPAIR_AT.x, REPAIR_AT.z)) <= REPAIR_RANGE


func _set_step(step: String) -> void:
	ensure(game.run).step = step


func _save() -> void:
	if game.has_method("_save_run"):
		game._save_run()
