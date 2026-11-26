extends Node










signal recording_changed(on: bool)
signal clip_saved(path: String)
signal note_changed(text: String)

const WRITER: = preload("res://scripts/avi_writer.gd")
const ACTION: = "screen_record"
const FPS: = 15
const MAX_WIDTH: = 960
const JPEG_QUALITY: = 0.7
const MAX_SECONDS: = 300.0
const MAX_BYTES: = 900 * 1024 * 1024
const DIR: = "user://recordings"
const MIC_PERMISSION: = "android.permission.RECORD_AUDIO"
const MIC_BUS: = "ScreenRecMic"
const QUEUE_CAP: = 8

var settings_path: = "user://screenrec.cfg"
var enabled: = false
var mic_enabled: = false
var recording: = false
var max_seconds: = MAX_SECONDS
var max_bytes: = MAX_BYTES
var last_clip_path: = ""
var note: = ""
var elapsed: = 0.0
var platform_android: = OS.get_name() == "Android"
var queue_cap: = QUEUE_CAP
var dropped_frames: = 0
var max_pending: = 0
var last_encode_thread_id: = 0
var last_tick_thread_id: = 0


var frame_source: Callable
var audio_source: Callable
var mic_source: Callable
var audio_rate: = 0.0
var permission_granted_check: Callable
var permission_request: Callable
var encode_hook: Callable

var _writer: RefCounted
var _path: = ""
var _frame_acc: = 0.0
var _audio_done: = 0
var _rate: = 44100.0
var _mic_state: = ""
var _game_cap: AudioEffectCapture
var _mic_cap: AudioEffectCapture
var _mic_player: AudioStreamPlayer
var _thread: Thread
var _mutex: Mutex
var _sema: Semaphore
var _queue: Array = []
var _stop_thread: = false


func _ready() -> void :
	_load_settings()
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)
		var ev: = InputEventKey.new()
		ev.physical_keycode = KEY_F9
		InputMap.action_add_event(ACTION, ev)
	if not get_tree().on_request_permissions_result.is_connected(on_permission_result):
		get_tree().on_request_permissions_result.connect(on_permission_result)


func _exit_tree() -> void :
	stop()


func _process(delta: float) -> void :
	tick(delta)


func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed(ACTION):
		toggle()


func toggle() -> void :
	if recording:
		stop()
	else:
		start()


func set_enabled(on: bool) -> void :
	enabled = on
	if not on:
		stop()
	_save_settings()


func set_mic_enabled(on: bool) -> void :
	mic_enabled = on
	_save_settings()


func start() -> void :
	if recording:
		return
	if not enabled:
		_note("Turn on clip recording in Settings to use F9.")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_path = _new_path()
	_writer = null
	_rate = audio_rate if audio_rate > 0.0 else AudioServer.get_mix_rate()
	elapsed = 0.0
	_frame_acc = 1.0 / FPS
	_audio_done = 0
	_ensure_sync()
	_mutex.lock()
	_queue.clear()
	_stop_thread = false
	dropped_frames = 0
	max_pending = 0
	last_encode_thread_id = 0
	_mutex.unlock()
	if not _thread.is_started():
		_thread.start(_worker)
	recording = true
	if not audio_source.is_valid():
		_game_cap = _attach_capture(0)
	_note("Recording clip. Press F9 to stop.")
	if mic_enabled:
		_start_mic()
	recording_changed.emit(true)


func stop() -> void :
	if not recording:
		return
	recording = false
	_detach_audio()
	_stop_worker()
	if _writer != null:
		var saved: String = _writer.close()
		_writer = null
		if saved != "":
			last_clip_path = saved
			_note("Clip saved: %s" % saved.get_file())
			clip_saved.emit(saved)
		else:
			_note("Could not save the clip.")
	else:
		_note("Nothing was recorded.")
	recording_changed.emit(false)


func tick(delta: float) -> void :
	last_tick_thread_id = OS.get_thread_caller_id()
	if not recording:
		return
	elapsed += delta
	_frame_acc += delta
	var step: = 1.0 / FPS
	if _frame_acc >= step - 1e-05:
		_frame_acc = minf(_frame_acc - step, step)
		_grab_frame()
	_pump_audio()
	if elapsed >= max_seconds - 1e-05 or _writer_bytes() >= max_bytes:
		stop()
		_note("Clip hit the length or size limit and was saved.")


func pending_count() -> int:
	if _mutex == null:
		return 0
	_mutex.lock()
	var n: int = _queue.size()
	_mutex.unlock()
	return n


func is_worker_running() -> bool:
	return _thread != null and _thread.is_started()


func on_permission_result(permission: String, granted: bool) -> void :
	if permission != MIC_PERMISSION:
		return
	if granted:
		_mic_state = "granted"
		if recording and mic_enabled:
			_attach_mic()
			_note("Mic is on for this clip.")
	else:
		_mic_state = "denied"
		if recording:
			_note("Recording without your mic (permission denied).")


func _start_mic() -> void :
	if platform_android and not _has_mic_permission():
		if _mic_state == "denied":
			_note("Recording without your mic (permission denied).")
			return
		if _mic_state != "asked":
			_mic_state = "asked"
			_note("Recording without your mic until you allow it.")
			_request_mic_permission()
		return
	_mic_state = "granted"
	_attach_mic()


func _has_mic_permission() -> bool:
	if permission_granted_check.is_valid():
		return permission_granted_check.call()
	return MIC_PERMISSION in OS.get_granted_permissions()


func _request_mic_permission() -> void :
	if permission_request.is_valid():
		permission_request.call()
	else:
		OS.request_permission(MIC_PERMISSION)


func _new_path() -> String:
	var t: = Time.get_datetime_dict_from_system()
	var base: = "%s/clip-%04d%02d%02d-%02d%02d%02d" % [DIR, t.year, t.month, t.day, t.hour, t.minute, t.second]
	var p: = base + ".avi"
	var n: = 2
	while FileAccess.file_exists(p) or FileAccess.file_exists(p + ".part"):
		p = "%s-%d.avi" % [base, n]
		n += 1
	return p


func _ensure_sync() -> void :
	if _mutex == null:
		_mutex = Mutex.new()
	if _sema == null:
		_sema = Semaphore.new()
	if _thread == null:
		_thread = Thread.new()


func _stop_worker() -> void :
	if _thread == null or not _thread.is_started():
		if _mutex != null:
			_mutex.lock()
			_queue.clear()
			_stop_thread = true
			_mutex.unlock()
		return
	_mutex.lock()
	_stop_thread = true
	_mutex.unlock()
	_sema.post()
	_thread.wait_to_finish()


func _enqueue_frame(img: Image) -> void :
	_mutex.lock()
	if _stop_thread:
		_mutex.unlock()
		return
	var posted: = true
	if _queue.size() >= queue_cap:
		_queue.pop_front()
		dropped_frames += 1
		posted = false
	_queue.append(img)
	if _queue.size() > max_pending:
		max_pending = _queue.size()
	_mutex.unlock()
	if posted:
		_sema.post()


func _worker() -> void :
	while true:
		_sema.wait()
		_mutex.lock()
		if _queue.is_empty():
			var done: = _stop_thread
			_mutex.unlock()
			if done:
				break
			continue
		var img: Image = _queue.pop_front()
		_mutex.unlock()
		last_encode_thread_id = OS.get_thread_caller_id()
		var jpeg: PackedByteArray
		if encode_hook.is_valid():
			jpeg = encode_hook.call(img)
		else:
			jpeg = img.save_jpg_to_buffer(JPEG_QUALITY)
		_mutex.lock()
		if _writer != null:
			_writer.add_video(jpeg)
		_mutex.unlock()


func _writer_bytes() -> int:
	if _writer == null or _mutex == null:
		return 0
	_mutex.lock()
	var n: = 0
	if _writer != null:
		n = _writer.bytes_written
	_mutex.unlock()
	return n


func _grab_frame() -> void :
	var img: Image
	if frame_source.is_valid():
		img = frame_source.call()
	else:
		var tex: = get_viewport().get_texture()
		img = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	if _writer == null:
		var w: = img.get_width()
		var h: = img.get_height()
		if w > MAX_WIDTH:
			h = int(round(float(h) * MAX_WIDTH / w))
			w = MAX_WIDTH
		w -= w & 1
		h -= h & 1
		var writer = WRITER.new()
		if writer.open(_path, w, h, FPS, int(_rate)) != OK:
			recording = false
			_detach_audio()
			_stop_worker()
			_note("Could not write the clip to %s." % DIR)
			recording_changed.emit(false)
			return
		_mutex.lock()
		_writer = writer
		_mutex.unlock()
	if img.get_width() != _writer.width or img.get_height() != _writer.height:
		img.resize(_writer.width, _writer.height, Image.INTERPOLATE_BILINEAR)
	_enqueue_frame(img)


func _pump_audio() -> void :
	if _writer == null:
		return
	var buf: = PackedVector2Array()
	if audio_source.is_valid():
		var want: = int(elapsed * _rate) - _audio_done
		if want > 0:
			buf = audio_source.call(want)
	elif _game_cap != null:
		buf = _game_cap.get_buffer(_game_cap.get_frames_available())
	if buf.is_empty():
		return
	if mic_enabled and _mic_state == "granted":
		var mic: = PackedVector2Array()
		if mic_source.is_valid():
			mic = mic_source.call(buf.size())
		elif _mic_cap != null:
			mic = _mic_cap.get_buffer(mini(_mic_cap.get_frames_available(), buf.size()))
		for i in mini(mic.size(), buf.size()):
			buf[i] = (buf[i] + mic[i]).clamp(Vector2(-1, -1), Vector2(1, 1))
	_audio_done += buf.size()
	_mutex.lock()
	if _writer != null:
		_writer.add_audio(buf)
	_mutex.unlock()


func _attach_capture(bus: int) -> AudioEffectCapture:
	var cap: = AudioEffectCapture.new()
	cap.buffer_length = 0.5
	AudioServer.add_bus_effect(bus, cap)
	return cap


func _remove_capture(cap: AudioEffectCapture) -> void :
	for bus in AudioServer.bus_count:
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == cap:
				AudioServer.remove_bus_effect(bus, i)


func _attach_mic() -> void :
	if mic_source.is_valid() or _mic_cap != null:
		return
	var bus: = AudioServer.get_bus_index(MIC_BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, MIC_BUS)
		AudioServer.set_bus_mute(bus, true)
	_mic_cap = _attach_capture(bus)
	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = MIC_BUS
	add_child(_mic_player)
	_mic_player.play()


func _detach_audio() -> void :
	if _game_cap != null:
		_remove_capture(_game_cap)
		_game_cap = null
	if _mic_cap != null:
		_remove_capture(_mic_cap)
		_mic_cap = null
	if _mic_player != null:
		_mic_player.stop()
		_mic_player.queue_free()
		_mic_player = null


func _note(text: String) -> void :
	note = text
	note_changed.emit(text)


func _load_settings() -> void :
	if settings_path == "":
		return
	var cfg: = ConfigFile.new()
	if cfg.load(settings_path) == OK:
		enabled = bool(cfg.get_value("screenrec", "enabled", false))
		mic_enabled = bool(cfg.get_value("screenrec", "mic", false))


func _save_settings() -> void :
	if settings_path == "":
		return
	var cfg: = ConfigFile.new()
	cfg.set_value("screenrec", "enabled", enabled)
	cfg.set_value("screenrec", "mic", mic_enabled)
	var tmp: = settings_path + ".tmp"
	if cfg.save(tmp) == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(settings_path))
