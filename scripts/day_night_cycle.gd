class_name DayNightCycle
extends Node

signal nightfall
signal dawn

const DAY_SECONDS: = 240.0
const NIGHT_SECONDS: = 150.0


const LEGACY_DAY_SECONDS: = {"spring": 600.0, "summer": 720.0, "fall": 540.0, "winter": 420.0}
const LEGACY_NIGHT_SECONDS: = 360.0

var phase: = "day"
var t: = 0.0
var running: = false

var day_seconds: = DAY_SECONDS
var sun_peak: = 43.0

var lights: = {}
var _elapsed_stamp_usec: = 0
const MAX_CLOCK_STEP: = 2.0

var now_usec_source: Callable = Callable()


func _now_usec() -> int:
	return int(now_usec_source.call()) if now_usec_source.is_valid() else Time.get_ticks_usec()


func _notification(what: int) -> void :


	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_elapsed_stamp_usec = 0


func start_day() -> void :
	phase = "day"
	t = 0.0


func start_night() -> void :
	phase = "night"
	t = 0.0


func length() -> float:
	return day_seconds if phase == "day" else NIGHT_SECONDS



static func resume_t(run: Dictionary, phase_len: float) -> float:
	var f: float
	if run.has("phase_frac"):
		f = float(run.phase_frac)
	elif run.get("phase", "day") == "night":
		f = float(run.get("phase_t", 0.0)) / LEGACY_NIGHT_SECONDS
	else:
		f = float(run.get("phase_t", 0.0)) / LEGACY_DAY_SECONDS.get(run.get("season", "spring"), LEGACY_DAY_SECONDS["spring"])
	return clampf(f, 0.0, 1.0) * phase_len


func frac() -> float:
	return clampf(t / length(), 0.0, 1.0)


func _process(delta: float) -> void :
	if not running:
		_elapsed_stamp_usec = 0
		return




	var now: = _now_usec()
	var elapsed: = delta
	if _elapsed_stamp_usec > 0:
		var wall: = (now - _elapsed_stamp_usec) / 1000000.0
		elapsed = clampf(wall, 0.0, MAX_CLOCK_STEP) * Engine.time_scale
	_elapsed_stamp_usec = now
	t += elapsed
	if t < length():
		return
	if phase == "day":
		start_night()
		nightfall.emit()
	else:
		start_day()
		dawn.emit()



func light_targets() -> Dictionary:
	if phase == "night":
		return _blend(lights.dusk, lights.night, clampf(t / 20.0, 0.0, 1.0))
	var f: = frac()
	if f < 0.08:
		return _blend(lights.dusk, lights.day, f / 0.08)
	if f < 0.72:
		return lights.day
	return _blend(lights.day, lights.dusk, (f - 0.72) / 0.28)


func sun_elevation_deg() -> float:
	if phase == "night":
		return 20.0
	return 22.0 + sun_peak * sin(frac() * PI)


func _blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out: = {}
	for key in a:
		out[key] = a[key].lerp(b[key], k) if a[key] is Color else lerpf(a[key], b[key], k)
	return out
