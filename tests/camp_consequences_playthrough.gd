extends SceneTree
# Automated headless start-to-finish playthrough check for Bad Juju camp consequences.
# Drives every (omj_first_ask, omj_trust) combination plus missing-keys saves through
# StoryDialogue -> ForestStory (talk -> generator -> 5 radio parts -> tower repair -> cutscene -> signal).
# Fails on any soft-lock (no progress for SOFT_LOCK_SEC) or dead-end.

const SOFT_LOCK_SEC: = 10.0

class MockGame:
	extends Node3D
	var run: Dictionary = {}
	var player: Node3D
	var ui: Node = null
	var audio: Node = null
	var camera: Camera3D
	var cam_pos: Vector3 = Vector3(0, 2, 5)
	var cam_target: Vector3 = Vector3.ZERO
	var cam_look: Vector3 = Vector3.ZERO
	var coop_avatars: Dictionary = {}
	var saves: int = 0
	var hud_updates: int = 0

	func _ready() -> void:
		player = Node3D.new()
		player.name = "MockPlayer"
		add_child(player)
		camera = Camera3D.new()
		add_child(camera)

	func _save_run() -> void:
		saves += 1

	func _update_hud() -> void:
		hud_updates += 1

	func _frame_camera(_mode: String) -> void:
		pass


var _failures: Array[String] = []
var _seen_talk: Dictionary = {}
var _seen_gen: Dictionary = {}
var _seen_pilot: Dictionary = {}
var _seen_signal: Dictionary = {}
var _repair_ticks: Dictionary = {}


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Bad Juju Camp Consequences Headless Playthrough Check ===")
	if not StoryDialogue.all_paths_end("camp_arrival"):
		_fail("StoryDialogue.all_paths_end('camp_arrival') returned false (dead end in dialogue tree)")
	if not ForestStory.self_check():
		_fail("ForestStory.self_check() failed")

	var cases: Array = [
		{"label": "who_thanked", "ask_i": 0, "trust_i": 0, "expect_ask": "who", "expect_trust": "thanked", "expect_key": "who_thanked", "expect_coins": 25, "expect_crate": true, "std": true},
		{"label": "who_doubted", "ask_i": 0, "trust_i": 1, "expect_ask": "who", "expect_trust": "doubted", "expect_key": "who_doubted", "expect_coins": 0, "expect_crate": false, "std": true},
		{"label": "where_thanked", "ask_i": 1, "trust_i": 0, "expect_ask": "where", "expect_trust": "thanked", "expect_key": "where_thanked", "expect_coins": 25, "expect_crate": true, "std": true},
		{"label": "where_doubted", "ask_i": 1, "trust_i": 1, "expect_ask": "where", "expect_trust": "doubted", "expect_key": "where_doubted", "expect_coins": 0, "expect_crate": false, "std": true},
		{"label": "silent_thanked", "ask_i": 2, "trust_i": 0, "expect_ask": "silent", "expect_trust": "thanked", "expect_key": "silent_thanked", "expect_coins": 25, "expect_crate": true, "std": true},
		{"label": "silent_doubted", "ask_i": 2, "trust_i": 1, "expect_ask": "silent", "expect_trust": "doubted", "expect_key": "silent_doubted", "expect_coins": 0, "expect_crate": false, "std": true},
		{"label": "missing_both_keys", "raw_run": {"day": 1, "coins": 0, "hp": 100}, "expect_key": "default", "expect_coins": 0, "expect_crate": false, "std": false},
		{"label": "missing_first_ask", "raw_run": {"day": 1, "coins": 0, "hp": 100, "story": {"flags": {"omj_trust": "thanked"}}}, "expect_key": "default", "expect_coins": 0, "expect_crate": false, "std": false},
		{"label": "missing_trust", "raw_run": {"day": 1, "coins": 0, "hp": 100, "story": {"flags": {"omj_first_ask": "who"}}}, "expect_key": "default", "expect_coins": 0, "expect_crate": false, "std": false},
	]

	for c in cases:
		await _run_case(c)

	# Divergence assertions across all 6 standard combinations.
	if _seen_talk.size() != 6:
		_fail("Expected 6 unique talk lines across combos, got %d" % _seen_talk.size())
	if _seen_gen.size() != 6:
		_fail("Expected 6 unique generator_done lines across combos, got %d" % _seen_gen.size())
	if _seen_pilot.size() != 6:
		_fail("Expected 6 unique pilot lines across combos, got %d" % _seen_pilot.size())
	if _seen_signal.size() != 6:
		_fail("Expected 6 unique signal objectives across combos, got %d" % _seen_signal.size())

	# Gameplay divergence check: thanked repair must complete strictly faster than doubted.
	if int(_repair_ticks.get("who_thanked", 999)) >= int(_repair_ticks.get("who_doubted", 0)):
		_fail("Expected trusted repair_ticks (%s) < doubted repair_ticks (%s)" % [_repair_ticks.get("who_thanked", -1), _repair_ticks.get("who_doubted", -1)])

	print("=== SUMMARY ===")
	print("Cases run: %d | Unique talk: %d/6 | Unique gen: %d/6 | Unique pilot: %d/6 | Unique signal: %d/6" % [cases.size(), _seen_talk.size(), _seen_gen.size(), _seen_pilot.size(), _seen_signal.size()])
	print("Repair ticks (0.25s step): who_thanked=%s vs who_doubted=%s" % [_repair_ticks.get("who_thanked", -1), _repair_ticks.get("who_doubted", -1)])
	if _failures.is_empty():
		print("CAMP_CONSEQUENCES_PLAYTHROUGH PASS (%d/%d cases)" % [cases.size(), cases.size()])
		quit(0)
	else:
		for f in _failures:
			print("FAIL: %s" % f)
		print("CAMP_CONSEQUENCES_PLAYTHROUGH FAIL (%d failures)" % _failures.size())
		quit(1)


func _run_case(c: Dictionary) -> void:
	var label: String = str(c.label)
	var game: = MockGame.new()
	get_root().add_child(game)
	await process_frame

	if c.has("raw_run"):
		game.run = (c.raw_run as Dictionary).duplicate(true)
	else:
		game.run = {"day": 1, "coins": 0, "hp": 100}
		var dlg: = StoryDialogue.start("camp_arrival")
		var safety: = 0
		while safety < 20:
			safety += 1
			var ch: = StoryDialogue.choices(dlg)
			var pick: = -1
			if not ch.is_empty():
				pick = int(c.ask_i) if str(dlg.node) == "hello" else int(c.trust_i)
			var keep: = StoryDialogue.advance(game.run, dlg, pick)
			if not keep:
				break
		if safety >= 20:
			_fail("[%s] camp_arrival dialogue did not terminate (dead end)" % label)
			game.queue_free()
			return
		var got_ask: = StoryState.get_flag(game.run, "omj_first_ask")
		var got_trust: = StoryState.get_flag(game.run, "omj_trust")
		if got_ask != str(c.expect_ask) or got_trust != str(c.expect_trust):
			_fail("[%s] flag mismatch: got (%s, %s), expected (%s, %s)" % [label, got_ask, got_trust, c.expect_ask, c.expect_trust])
		if StoryState.step(game.run) != "build_generator":
			_fail("[%s] camp_arrival did not advance step to build_generator (got %s)" % [label, StoryState.step(game.run)])

	# Attach and begin ForestStory.
	ForestStory.attach(game)
	await process_frame
	var fs: ForestStory = game.get_node_or_null("ForestStory") as ForestStory
	if fs == null:
		_fail("[%s] ForestStory failed to attach" % label)
		game.queue_free()
		return

	# Beat 1: Agent Jones camp talk.
	ForestStory.begin_after_opening(game)
	await process_frame
	var st: Dictionary = ForestStory.ensure(game.run)
	if str(st.step) != "talk":
		_fail("[%s] expected step 'talk', got '%s'" % [label, st.step])
	if str(st.consequence_key) != str(c.expect_key):
		_fail("[%s] consequence_key mismatch: got '%s', expected '%s'" % [label, st.consequence_key, c.expect_key])
	var talk_text: = fs.line_label.text
	if talk_text == "":
		_fail("[%s] empty talk line" % label)
	if int(game.run.get("coins", 0)) != int(c.expect_coins):
		_fail("[%s] coins mismatch: got %d, expected %d" % [label, int(game.run.get("coins", 0)), int(c.expect_coins)])
	var crate_vis: = fs.camp_supply_crate != null and fs.camp_supply_crate.visible
	if crate_vis != bool(c.expect_crate):
		_fail("[%s] camp_supply_crate.visible mismatch: got %s, expected %s" % [label, crate_vis, c.expect_crate])

	# Advance Beat 1 -> generator (fast-forward talk completion safely without waiting real 2.8s).
	fs._finish_talk()
	var wait_t: = 0.0
	while str(ForestStory.ensure(game.run).step) == "talk" and wait_t < SOFT_LOCK_SEC:
		await process_frame
		wait_t += 0.05
	if str(ForestStory.ensure(game.run).step) != "generator":
		_fail("[%s] SOFT-LOCK in talk -> generator (stuck at '%s' after %.1fs)" % [label, ForestStory.ensure(game.run).step, wait_t])
		game.queue_free()
		return

	# Beat 2: Generator interaction.
	game.player.position = ForestStory.CAMP + Vector3(6.0, 0.0, -3.0)
	var gen_prompt: = ForestStory.prompt(game)
	if gen_prompt == "":
		_fail("[%s] missing generator prompt at generator position" % label)
	if not ForestStory.interact(game):
		_fail("[%s] generator interact() returned false" % label)
	if str(ForestStory.ensure(game.run).step) != "radio":
		_fail("[%s] generator interact did not advance to 'radio' (got '%s')" % [label, ForestStory.ensure(game.run).step])
	var gen_text: = fs.line_label.text
	if gen_text == "":
		_fail("[%s] empty generator_done line" % label)

	# Radio parts collection with soft-lock watchdog.
	var sim_t: = 0.0
	var last_progress_t: = 0.0
	var last_sig: = _state_sig(game.run)
	for i in ForestStory.PARTS.size():
		game.player.position = ForestStory.PARTS[i]
		fs._process(0.1)
		sim_t += 0.1
		var sig: = _state_sig(game.run)
		if sig != last_sig:
			last_sig = sig
			last_progress_t = sim_t
		if sim_t - last_progress_t >= SOFT_LOCK_SEC:
			_fail("[%s] SOFT-LOCK during radio parts at part %d" % [label, i])
			game.queue_free()
			return
	if str(ForestStory.ensure(game.run).step) != "repair":
		_fail("[%s] collecting 5 parts did not advance to 'repair' (got '%s')" % [label, ForestStory.ensure(game.run).step])

	# Tower repair with soft-lock watchdog.
	game.player.position = ForestStory.REPAIR_AT
	fs._hold = true
	var repair_steps: = 0
	last_progress_t = sim_t
	last_sig = _state_sig(game.run)
	while str(ForestStory.ensure(game.run).step) == "repair":
		fs._process(0.25)
		sim_t += 0.25
		repair_steps += 1
		var sig: = _state_sig(game.run)
		if sig != last_sig:
			last_sig = sig
			last_progress_t = sim_t
		if sim_t - last_progress_t >= SOFT_LOCK_SEC or repair_steps > 200:
			_fail("[%s] SOFT-LOCK during tower repair (repair=%.2f)" % [label, float(ForestStory.ensure(game.run).repair)])
			game.queue_free()
			return
	fs._hold = false
	_repair_ticks[label] = repair_steps

	# Beat 3: Cutscene -> signal with soft-lock watchdog.
	if str(ForestStory.ensure(game.run).step) != "cutscene":
		_fail("[%s] repair did not enter 'cutscene' (got '%s')" % [label, ForestStory.ensure(game.run).step])
	var pilot_text: = fs.line_label.text
	if pilot_text == "":
		_fail("[%s] empty pilot broadcast line in cutscene" % label)
	var cut_t: = 0.0
	while str(ForestStory.ensure(game.run).step) == "cutscene":
		fs._process(0.25)
		cut_t += 0.25
		if cut_t >= SOFT_LOCK_SEC:
			_fail("[%s] SOFT-LOCK in cutscene after %.1fs" % [label, cut_t])
			game.queue_free()
			return

	if str(ForestStory.ensure(game.run).step) != "signal":
		_fail("[%s] cutscene did not end in 'signal' (got '%s')" % [label, ForestStory.ensure(game.run).step])
	var signal_obj: = ForestStory.objective(game)
	if signal_obj == "":
		_fail("[%s] empty signal objective at end of forest story" % label)

	if bool(c.std):
		_seen_talk[talk_text] = label
		_seen_gen[gen_text] = label
		_seen_pilot[pilot_text] = label
		_seen_signal[signal_obj] = label

	print("PASS [%-17s] key=%-14s coins=%2d crate=%-5s repair_ticks=%2d | signal='%s'" % [
		label, str(ForestStory.ensure(game.run).consequence_key), int(game.run.get("coins", 0)),
		str(crate_vis), repair_steps, signal_obj
	])
	print("     Beat1(talk): %s" % talk_text)
	print("     Beat2(gen):  %s" % gen_text)
	print("     Beat3(cut):  %s" % pilot_text)

	game.queue_free()
	await process_frame


func _state_sig(run: Dictionary) -> String:
	var st: = ForestStory.ensure(run)
	return "%s:%d:%.3f" % [str(st.step), int(st.parts), float(st.repair)]


func _fail(msg: String) -> void:
	_failures.append(msg)
