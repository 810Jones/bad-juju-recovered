class_name Platform
extends RefCounted
# Shared camera and input limits. Pitch stays clamped; phones start closer in.





const INPUT_AUTO: = "auto"
const INPUT_TOUCH: = "touch"
const INPUT_KBM: = "kbm"

const FOV_MIN: = 40.0
const FOV_MAX: = 80.0
const FOV_DEFAULT: = 50.0
const SENS_MIN: = 0.25
const SENS_MAX: = 2.0
const SENS_DEFAULT: = 1.0
const SMOOTH_DEFAULT: = 0.5


const CAM_DIST_MIN: = 2.5
const CAM_DIST_MAX: = 9.0
const CAM_DIST_DEFAULT: = 4.4
const CAM_HEIGHT_MIN: = 1.6
const CAM_HEIGHT_MAX: = 7.0
const CAM_HEIGHT_DEFAULT: = 3.4
const PITCH_MIN: = -0.45
const PITCH_MAX: = 0.5

const LOOK_PIXEL_SCALE: = 0.01


static var test_mobile: = ""
static var test_touch: = ""
static var keyboard_seen: = false


static func reset_test_hooks() -> void :
	test_mobile = ""
	test_touch = ""
	keyboard_seen = false


static func is_mobile_os() -> bool:
	if test_mobile == "mobile":
		return true
	if test_mobile == "pc":
		return false
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func is_touchscreen() -> bool:
	if test_touch == "yes":
		return true
	if test_touch == "no":
		return false
	return DisplayServer.is_touchscreen_available()


static func auto_input_mode() -> String:
	if is_mobile_os():
		return INPUT_TOUCH
	if is_touchscreen() and not keyboard_seen:
		return INPUT_TOUCH
	return INPUT_KBM



static func input_mode(settings: Dictionary = {}) -> String:
	var choice: = str(settings.get("input_mode", INPUT_AUTO))
	if choice == INPUT_TOUCH or choice == INPUT_KBM:
		return choice
	return auto_input_mode()


static func wants_touch(settings: Dictionary = {}) -> bool:
	return input_mode(settings) == INPUT_TOUCH


static func default_look_settings() -> Dictionary:
	return {
		"input_mode": INPUT_AUTO, 
		"look_sensitivity": SENS_DEFAULT, 
		"invert_y": false, 
		"fov": FOV_DEFAULT, 
		"look_smoothing": SMOOTH_DEFAULT, 
		"cam_distance": CAM_DIST_DEFAULT, 
		"cam_height": CAM_HEIGHT_DEFAULT, 
		"input_prompt_done": false, 
	}


static func merge_look_settings(settings: Dictionary) -> Dictionary:
	var out: = default_look_settings()
	out.merge(settings, true)
	out["input_mode"] = _clamp_mode(str(out.get("input_mode", INPUT_AUTO)))
	out["look_sensitivity"] = clampf(float(out.get("look_sensitivity", SENS_DEFAULT)), SENS_MIN, SENS_MAX)
	out["invert_y"] = bool(out.get("invert_y", false))
	out["fov"] = clampf(float(out.get("fov", FOV_DEFAULT)), FOV_MIN, FOV_MAX)
	out["look_smoothing"] = clampf(float(out.get("look_smoothing", SMOOTH_DEFAULT)), 0.0, 1.0)
	out["input_prompt_done"] = bool(out.get("input_prompt_done", false))
	out["cam_distance"] = clampf(float(out.get("cam_distance", CAM_DIST_DEFAULT)), CAM_DIST_MIN, CAM_DIST_MAX)
	out["cam_height"] = clampf(float(out.get("cam_height", CAM_HEIGHT_DEFAULT)), CAM_HEIGHT_MIN, CAM_HEIGHT_MAX)
	return out


static func _clamp_mode(choice: String) -> String:
	if choice == INPUT_TOUCH or choice == INPUT_KBM or choice == INPUT_AUTO:
		return choice
	return INPUT_AUTO




static func apply_look_delta(yaw: float, pitch: float, dx: float, dy: float, sensitivity: float, invert_y: bool) -> Vector2:
	var sens: = clampf(sensitivity, SENS_MIN, SENS_MAX)
	var y_sign: = -1.0 if invert_y else 1.0
	var new_yaw: = yaw - dx * LOOK_PIXEL_SCALE * sens
	var new_pitch: = clampf(pitch - dy * LOOK_PIXEL_SCALE * sens * y_sign, PITCH_MIN, PITCH_MAX)
	return Vector2(new_yaw, new_pitch)



static func camera_lerp_rate(smoothing: float) -> float:
	var s: = clampf(smoothing, 0.0, 1.0)
	if s <= 0.5:
		return lerpf(12.0, 3.0, s / 0.5)
	return lerpf(3.0, 1.0, (s - 0.5) / 0.5)



static func orbit_offset(base: Vector3, yaw: float, pitch: float) -> Vector3:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * base




static func cam_offset_for(settings: Dictionary) -> Vector3:
	var s: = merge_look_settings(settings)
	var dist: = float(s.cam_distance)
	if wants_touch(settings) and is_equal_approx(dist, CAM_DIST_DEFAULT):
		dist = 3.2
	var back: = Vector2(-1.2, 6.4).normalized() * dist
	return Vector3(back.x, float(s.cam_height), back.y)
