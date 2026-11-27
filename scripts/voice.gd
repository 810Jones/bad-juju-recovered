class_name VoiceChat
extends Node
# Mic capture. Settings can scale the mic, force push-to-talk, and mute other players.













signal mic_live_changed(on: bool)
signal note_changed(text: String)
signal speaking_changed(slot: int, on: bool)
signal self_muted_changed(on: bool)

enum Mode{PTT, OPEN, OFF}
enum Perm{UNKNOWN, REQUESTED, GRANTED, DENIED}

const CODEC: = preload("res://scripts/voice_codec.gd")
const GATE_RMS: = 0.01
const HANGOVER_FRAMES: = 10
const RELEASE_CLOSE_SEC: = 0.25
const JITTER_START: = 2
const JITTER_MAX: = 3
const SPEAKING_HOLD_MS: = 300
const PERMISSION: = "android.permission.RECORD_AUDIO"
const NOTE_DENIED: = "Mic blocked. You can still hear everyone. Allow the mic in Android settings to talk."
const NOTE_NO_MIC: = "No microphone found. You can still hear everyone."
const NOTE_HEADPHONES: = "Open mic is on. Use headphones so others don't hear an echo."
const CAPTURE_BUS: = "VoiceCapture"
const ACTION: = "voice_ptt"
const MUTE_ACTION: = "voice_self_mute"
const SETTINGS_PATH: = "user://voice_settings.cfg"
const WEB_LIVE_HOLD_SEC: = 0.5



class Jitter:
	const START: = 2
	const MAX: = 3
	var _q: Array = []
	var _last: = -1

	static func newer(a: int, b: int) -> bool:
		return a != b and ((a - b) & 65535) < 32768

	func push(seq: int, payload: PackedByteArray) -> void :
		if _last >= 0 and not newer(seq, _last):
			return
		var at: = _q.size()
		for i in _q.size():
			if int(_q[i][0]) == seq:
				return
			if newer(int(_q[i][0]), seq):
				at = i
				break
		_q.insert(at, [seq, payload])
		while _q.size() > MAX:
			_q.pop_front()

	func ready() -> bool:
		return _q.size() >= START

	func pop() -> Array:
		var item: Array = _q.pop_front()
		_last = int(item[0])
		return item

	func size() -> int:
		return _q.size()


var session: Node = null
var mode: int = Mode.PTT
var mic_gain: = 1.0
var mute_others: = false
var ptt_held: = false
var self_muted: = true
var mic_missing: = false

var chat_open_check: Callable = Callable()
var seated_check: Callable = Callable()
var send_hook: Callable = Callable()
var capture_source: Callable = Callable()
var permission_granted_check: Callable = Callable()
var permission_request: Callable = Callable()
var mic_available_check: Callable = Callable()
var capture_rate: float = 44100.0
var platform_android: bool = OS.has_feature("android")
var platform_web: bool = OS.has_feature("web")
var perm_state: int = Perm.UNKNOWN
var mic_open: = false
var mic_open_count: = 0
var real_mic_player: AudioStreamPlayer = null
var _shut_down: = false
var frames_sent: = 0
var frames_played: = 0
var voice_volume: Dictionary = {}
var settings_path: = SETTINGS_PATH

var _capture: AudioEffectCapture = null
var _raw: = PackedFloat32Array()
var _phase: = 0.0
var _encoder = CODEC.new()
var _seq: = 0
var _hangover: = 0
var _idle: = 0.0
var _speakers: Dictionary = {}
var _web_capture_live: = false
var _web_loud_age: = 999.0



func _ready() -> void :
	capture_rate = AudioServer.get_mix_rate() if not capture_source.is_valid() else capture_rate
	if session != null and session.has_signal("voice_frame_received"):
		session.voice_frame_received.connect(receive_frame)
	var tree: = get_tree()
	if tree != null and tree.has_signal("on_request_permissions_result"):
		tree.on_request_permissions_result.connect(on_permission_result)
	if session != null and session.has_signal("welcome_received"):
		session.welcome_received.connect( func(_info: Dictionary): reset_for_join())
	ensure_actions()
	load_settings()




func reset_for_join() -> void :
	ptt_held = false
	mode = Mode.PTT
	set_self_mute(true)
	if mic_open:
		_close_mic()
	mic_live_changed.emit(false)


func _process(delta: float) -> void :
	tick(delta)


func _unhandled_input(event: InputEvent) -> void :
	if event.is_action(ACTION) and not event.is_echo():
		set_ptt(event.is_pressed())
	elif event.is_action(MUTE_ACTION) and event.is_pressed() and not event.is_echo():
		if not is_chat_open():
			toggle_self_mute()


static func ensure_actions() -> void :
	ensure_ptt_action()
	if InputMap.has_action(MUTE_ACTION):
		return
	InputMap.add_action(MUTE_ACTION)
	var ev: = InputEventKey.new()
	ev.physical_keycode = KEY_M
	InputMap.action_add_event(MUTE_ACTION, ev)


static func ensure_ptt_action() -> void :
	if InputMap.has_action(ACTION):
		return
	InputMap.add_action(ACTION)
	var ev: = InputEventKey.new()
	ev.physical_keycode = KEY_V
	InputMap.action_add_event(ACTION, ev)


func set_ptt(on: bool) -> void :
	if on and not ptt_held and mode == Mode.PTT and perm_state == Perm.DENIED:
		note_changed.emit(NOTE_DENIED)
	ptt_held = on


func set_mode(m: int) -> void :
	mode = m
	if m == Mode.OPEN:
		if perm_state == Perm.DENIED:
			note_changed.emit(NOTE_DENIED)
		elif mic_missing:
			note_changed.emit(NOTE_NO_MIC)
		else:
			note_changed.emit(NOTE_HEADPHONES)
	elif m == Mode.OFF:
		ptt_held = false


func set_self_mute(on: bool) -> void :
	if self_muted == on:
		return
	self_muted = on
	self_muted_changed.emit(on)


func toggle_self_mute() -> void :
	set_self_mute( not self_muted)


func is_chat_open() -> bool:
	return chat_open_check.is_valid() and bool(chat_open_check.call())


func wants_transmit() -> bool:
	if mode == Mode.OFF or self_muted or not _seated() or is_chat_open():
		return false
	return mode == Mode.OPEN or ptt_held


func tick(delta: float) -> void :

	if mic_open and _needs_mic_permission() and not _perm_granted():
		_close_mic()
	if wants_transmit():
		_idle = 0.0
		if _ensure_mic():
			_pump_capture(delta)
	else:
		_hangover = 0
		_raw.clear()
		if _capture != null:
			_capture.clear_buffer()
		if mic_open:
			_idle += delta
			if _idle >= RELEASE_CLOSE_SEC:
				_close_mic()
	_refresh_web_live(delta)
	_pump_playback()


func on_permission_result(permission: String, granted: bool) -> void :
	if permission != PERMISSION and not permission.ends_with("RECORD_AUDIO"):
		return
	if granted:
		perm_state = Perm.GRANTED
		note_changed.emit("")
	else:
		perm_state = Perm.DENIED
		note_changed.emit(NOTE_DENIED)
		if mic_open:
			_close_mic()
		else:
			mic_live_changed.emit(false)



func receive_frame(slot: int, pub: String, frame: PackedByteArray) -> void :
	if session != null and slot != 0 and slot == int(session.get("local_id")):
		return
	if pub != "" and is_muted(pub):
		return
	var h: Dictionary = CODEC.parse_header(frame)
	if not h.get("ok", false) or int(h["codec"]) != CODEC.CODEC_ADPCM:
		return
	var sp: = _speaker(slot, pub)
	sp["jitter"].push(int(h["seq"]), h["payload"])
	sp["heard"] = Time.get_ticks_msec()
	if not sp["speaking"]:
		sp["speaking"] = true
		speaking_changed.emit(slot, true)


func is_speaking(slot: int) -> bool:
	return _speakers.has(slot) and bool(_speakers[slot]["speaking"])


func speaker_count() -> int:
	return _speakers.size()


func get_volume(pub: String) -> float:
	return float(voice_volume.get(pub, 1.0))


func set_volume(pub: String, value: float) -> void :
	if pub == "":
		return
	voice_volume[pub] = clampf(value, 0.0, 2.0)
	for slot in _speakers:
		if str(_speakers[slot]["pub"]) == pub:
			(_speakers[slot]["player"] as AudioStreamPlayer).volume_db = _db(get_volume(pub))
	save_settings()


func is_muted(pub: String) -> bool:
	return session != null and pub in session.get("my_muted")


func toggle_mute(pub: String) -> void :
	if session != null and session.has_method("send_mute") and pub != "":
		session.send_mute(pub, not is_muted(pub))


func load_settings() -> void :
	if settings_path == "":
		return
	var cfg: = ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	var vols: Variant = cfg.get_value("voice", "volume", {})
	if typeof(vols) == TYPE_DICTIONARY:
		for k in vols:
			voice_volume[str(k)] = clampf(float(vols[k]), 0.0, 2.0)


func save_settings() -> void :
	if settings_path == "":
		return
	var cfg: = ConfigFile.new()
	cfg.set_value("voice", "volume", voice_volume)

	var tmp: = settings_path + ".tmp"
	if cfg.save(tmp) != OK:
		return
	var real: = ProjectSettings.globalize_path(settings_path)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real) != OK:
		DirAccess.remove_absolute(real)
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real)


func _seated() -> bool:
	if seated_check.is_valid():
		return bool(seated_check.call())
	if session == null or not session.has_method("is_networked") or not session.is_networked():
		return false
	if session.is_authority():
		return session.get("role") == CoopSession.Role.HOST
	return int(session.get("local_id")) != 0


func _needs_mic_permission() -> bool:


	return platform_android


func _perm_granted() -> bool:

	if permission_granted_check.is_valid():
		return bool(permission_granted_check.call())
	if perm_state == Perm.GRANTED:
		return true
	if not _needs_mic_permission():
		return true
	return PERMISSION in OS.get_granted_permissions()


func _ask_permission() -> void :
	perm_state = Perm.REQUESTED
	if permission_request.is_valid():
		permission_request.call()
		return
	var granted: = false
	if OS.has_method("request_permission"):
		granted = bool(OS.request_permission(PERMISSION))




	if platform_android and granted and PERMISSION in OS.get_granted_permissions():
		perm_state = Perm.GRANTED
		return

	if OS.has_method("request_permissions"):
		OS.request_permissions()


func _mark_mic_missing() -> void :
	if mic_missing:
		return
	mic_missing = true
	note_changed.emit(NOTE_NO_MIC)


func _device_available() -> bool:
	if mic_missing:
		return false
	if mic_available_check.is_valid():
		return bool(mic_available_check.call())
	if capture_source.is_valid():
		return true
	if AudioServer.has_method("get_input_device_list"):
		return AudioServer.get_input_device_list().size() > 0
	return true


func _ensure_mic() -> bool:
	if mic_open:
		if _needs_mic_permission() and not _perm_granted():
			_close_mic()
			return false
		return true
	if _needs_mic_permission() and not _perm_granted():
		if perm_state == Perm.UNKNOWN:
			_ask_permission()
		if not _perm_granted():
			return false
	if platform_web:
		if perm_state == Perm.DENIED:
			return false
		if perm_state == Perm.UNKNOWN:
			_ask_permission()


	if not _device_available():
		_mark_mic_missing()
		return false
	_open_mic()
	return mic_open


func is_mic_live() -> bool:



	if not mic_open:
		return false
	if platform_web:
		return _web_capture_live
	if _needs_mic_permission() and not _perm_granted():
		return false
	if capture_source.is_valid():
		return true
	return real_mic_player != null and is_instance_valid(real_mic_player)


func _open_mic() -> void :
	if _needs_mic_permission() and not _perm_granted():
		mic_live_changed.emit(false)
		return
	mic_open = true
	mic_open_count += 1
	_raw.clear()
	_phase = 0.0
	_hangover = 0
	if not capture_source.is_valid():
		_start_device_capture()
	if platform_web:


		if not capture_source.is_valid() and (real_mic_player == null or not is_instance_valid(real_mic_player)):
			_close_mic()
		return
	if is_mic_live():
		mic_live_changed.emit(true)
	else:
		if mic_open:
			_close_mic()
		else:
			mic_live_changed.emit(false)


func _start_device_capture() -> void :
	var bus: = AudioServer.get_bus_index(CAPTURE_BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, CAPTURE_BUS)

		AudioServer.set_bus_mute(bus, true)
		var cap: = AudioEffectCapture.new()
		cap.buffer_length = 0.5
		AudioServer.add_bus_effect(bus, cap)
	_capture = AudioServer.get_bus_effect(bus, 0) as AudioEffectCapture
	if _capture != null:
		_capture.clear_buffer()
	capture_rate = AudioServer.get_mix_rate()
	real_mic_player = AudioStreamPlayer.new()
	real_mic_player.stream = AudioStreamMicrophone.new()
	real_mic_player.bus = CAPTURE_BUS
	add_child(real_mic_player)
	real_mic_player.play()


func _close_mic() -> void :
	mic_open = false
	_web_capture_live = false
	_web_loud_age = 999.0
	_idle = 0.0
	var to_free: Array = []
	AudioServer.lock()
	if real_mic_player != null:
		if is_instance_valid(real_mic_player):
			real_mic_player.stop()
			real_mic_player.stream = null
			to_free.append(real_mic_player)
		real_mic_player = null
	if _capture != null:
		_capture.clear_buffer()
	_raw.clear()
	AudioServer.unlock()
	_free_audio_players(to_free)
	mic_live_changed.emit(false)


func _exit_tree() -> void :
	shutdown()



func _drop_playback(sp: Dictionary) -> void :
	if sp.get("pb", null) == null:
		return
	AudioServer.lock()
	sp["pb"] = null
	AudioServer.unlock()


func _release_speakers(players_to_free: Array) -> void :
	for slot in _speakers.keys():
		var sp: Dictionary = _speakers[slot]
		sp["pb"] = null
		sp["playing"] = false
		var player = sp.get("player", null)
		if player != null and is_instance_valid(player):
			player.stop()
			player.stream = null
			if player.get_parent() == self:
				remove_child(player)




			player.free()
	_speakers.clear()


func _free_audio_players(players: Array) -> void :





	if is_queued_for_deletion() or not is_inside_tree():
		return
	for player in players:
		if player == null or not is_instance_valid(player):
			continue
		if not player.is_queued_for_deletion():
			player.queue_free()









func shutdown() -> void :
	if _shut_down:
		return
	_shut_down = true
	set_process(false)
	if session != null and session.has_signal("voice_frame_received") and session.voice_frame_received.is_connected(receive_frame):
		session.voice_frame_received.disconnect(receive_frame)
	var tree: = get_tree()
	if tree != null and tree.has_signal("on_request_permissions_result") and tree.on_request_permissions_result.is_connected(on_permission_result):
		tree.on_request_permissions_result.disconnect(on_permission_result)
	var was_open: = mic_open or real_mic_player != null
	var to_free: Array = []
	AudioServer.lock()
	mic_open = false
	_web_capture_live = false
	_web_loud_age = 999.0
	_idle = 0.0
	if real_mic_player != null:
		if is_instance_valid(real_mic_player):
			real_mic_player.stop()
			real_mic_player.stream = null
			to_free.append(real_mic_player)
		real_mic_player = null
	if _capture != null:
		_capture.clear_buffer()
	_raw.clear()
	_release_speakers(to_free)
	_capture = null
	var bus: = AudioServer.get_bus_index(CAPTURE_BUS)
	if bus >= 0:
		AudioServer.remove_bus(bus)
	AudioServer.unlock()

	if was_open:
		mic_live_changed.emit(false)


func _capture_chunk_loud(frames: PackedVector2Array) -> bool:
	if frames.is_empty():
		return false
	var acc: = 0.0
	for f in frames:
		var s: = (f.x + f.y) * 0.5
		acc += s * s
	return sqrt(acc / float(frames.size())) >= GATE_RMS


func _refresh_web_live(delta: float) -> void :
	if not platform_web:
		return
	_web_loud_age += delta
	var live: = mic_open and _web_loud_age <= WEB_LIVE_HOLD_SEC
	if live == _web_capture_live:
		return
	_web_capture_live = live
	mic_live_changed.emit(live)


func _pump_capture(delta: float) -> void :
	var frames: = PackedVector2Array()
	if capture_source.is_valid():
		frames = capture_source.call(int(round(capture_rate * delta)))
	elif _capture != null:
		var n: = _capture.get_frames_available()
		if n > 0:
			frames = _capture.get_buffer(n)
	if platform_web and frames.size() > 0 and _capture_chunk_loud(frames):
		_web_loud_age = 0.0
		if perm_state != Perm.DENIED:
			perm_state = Perm.GRANTED
	for f in frames:
		_raw.append((f.x + f.y) * 0.5)
	var ratio: = capture_rate / CODEC.SAMPLE_RATE
	var n_out: int = CODEC.FRAME_SAMPLES
	while _raw.size() > int(_phase + (n_out - 1) * ratio) + 1:
		var pcm: = PackedFloat32Array()
		pcm.resize(n_out)
		for i in n_out:
			var p: = _phase + i * ratio
			var j: = int(p)
			pcm[i] = (_raw[j] + (_raw[j + 1] - _raw[j]) * (p - j)) * clampf(mic_gain, 0.0, 1.0)
		var advance: = _phase + n_out * ratio
		var used: = int(advance)
		_phase = advance - used
		_raw = _raw.slice(used)
		_emit_frame(pcm)


func _emit_frame(pcm: PackedFloat32Array) -> void :
	if CODEC.rms(pcm) >= GATE_RMS:
		_hangover = HANGOVER_FRAMES
	elif _hangover > 0:
		_hangover -= 1
	else:
		return




	if platform_web:
		_web_loud_age = 0.0
		if perm_state != Perm.DENIED:
			perm_state = Perm.GRANTED
		_refresh_web_live(0.0)
		if not is_mic_live():
			return
	var frame: PackedByteArray = CODEC.pack(CODEC.CODEC_ADPCM, _seq, _encoder.encode_frame(pcm))
	_seq = CODEC.next_seq(_seq)
	frames_sent += 1
	if send_hook.is_valid():
		send_hook.call(frame)
	elif session != null and session.has_method("send_voice"):
		session.send_voice(frame)


func _speaker(slot: int, pub: String = "") -> Dictionary:
	if _speakers.has(slot):
		if pub != "" and str(_speakers[slot]["pub"]) != pub:
			_speakers[slot]["pub"] = pub
			(_speakers[slot]["player"] as AudioStreamPlayer).volume_db = _db(get_volume(pub))
		return _speakers[slot]
	var gen: = AudioStreamGenerator.new()
	gen.mix_rate = CODEC.SAMPLE_RATE
	gen.buffer_length = 0.2
	var player: = AudioStreamPlayer.new()
	player.stream = gen
	player.volume_db = _db(get_volume(pub))
	add_child(player)



	var sp: = {"jitter": Jitter.new(), "player": player, "pb": null, "playing": false, "heard": 0, "speaking": false, "pub": pub}
	_speakers[slot] = sp
	return sp


func _pump_playback() -> void :
	var now: = Time.get_ticks_msec()
	for slot in _speakers.keys():
		var sp: Dictionary = _speakers[slot]
		var player = sp.get("player", null)
		if player == null or not is_instance_valid(player):
			_drop_playback(sp)
			sp["playing"] = false
			continue
		var j = sp["jitter"]
		if mute_others:
			while j.size() > 0:
				j.pop()
			continue
		if not sp["playing"] and j.ready():
			sp["playing"] = true
		if sp["playing"]:
			if sp["pb"] == null:
				if not player.playing:
					player.play()
				sp["pb"] = player.get_stream_playback()
			var pb: AudioStreamGeneratorPlayback = sp["pb"]
			while pb != null and j.size() > 0 and pb.get_frames_available() >= CODEC.FRAME_SAMPLES:
				var item: Array = j.pop()
				var pcm: PackedFloat32Array = CODEC.decode_frame(item[1])
				var buf: = PackedVector2Array()
				buf.resize(pcm.size())
				for i in pcm.size():
					buf[i] = Vector2(pcm[i], pcm[i])
				pb.push_buffer(buf)
				frames_played += 1
			if j.size() == 0:




				sp["playing"] = false
		if sp["speaking"] and now - int(sp["heard"]) > SPEAKING_HOLD_MS:
			sp["speaking"] = false
			speaking_changed.emit(int(slot), false)


static func _db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)
