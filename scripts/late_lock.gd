



class_name LateLock
extends Object

const LOCK_ID: = "armory"
const PASS_ID: = "armory_pass"
const PASS_TITLE: = "ARMORY"
const PASS_SUB: = "PASS"
const GROUP: = "late_locks"
const ENV_DOOR: = "police_armory"
const META: = "late_lock"
const USE_RANGE: = 2.2
const BLOCK_THICKNESS: = 0.4


static func has_pass(run: Dictionary) -> bool:
	var keys: Variant = run.get("late_keys", [])
	return typeof(keys) == TYPE_ARRAY and keys.has(PASS_ID)


static func take_pass(run: Dictionary) -> bool:
	if has_pass(run):
		return false
	if not run.has("late_keys") or typeof(run.late_keys) != TYPE_ARRAY:
		run.late_keys = []
	run.late_keys.append(PASS_ID)
	EnvMissions.grant_pass(run, PASS_ID)
	return true


static func can_open(run: Dictionary, lock_id: String = LOCK_ID) -> bool:
	return lock_id == LOCK_ID and has_pass(run)


static func lock_reason(run: Dictionary, lock_id: String = LOCK_ID) -> String:
	if lock_id != LOCK_ID:
		return ""
	if has_pass(run):
		return ""
	return "Locked. Find the armory pass"



static func village_lock_reason(run: Dictionary, site: String) -> String:
	return EnvMissions.lock_reason(run, site)


static func is_lock_node(n: Node) -> bool:
	if n == null:
		return false
	if n.is_in_group(GROUP):
		return true
	return str(n.get_meta(META, "")) == LOCK_ID


static func register_door(n: Node) -> void :
	if n == null:
		return
	if not n.is_in_group(GROUP):
		n.add_to_group(GROUP)
	n.set_meta(META, LOCK_ID)


static func pass_model() -> Node3D:
	return KeyProps.named_card(PASS_TITLE, PASS_SUB, Color("2d5a3a"), Color("d8c36a"))





static func armory_local_rect() -> Rect2:
	var size: Vector2 = EnvInterior.SIZES.police
	var hw: = size.x * 0.5
	var hd: = size.y * 0.5
	var c: = 2.5
	var x: = - hw
	var w: float = float(PoliceInterior.NORTH[0][1])
	return Rect2(x, - hd, w, hd - c)


static func armory_door_local() -> Vector3:
	var r: = armory_local_rect()

	return Vector3(r.get_center().x, 0, r.end.y)


static func ensure_defaults(run: Dictionary) -> void :
	if not run.has("late_keys") or typeof(run.late_keys) != TYPE_ARRAY:
		run.late_keys = []
	run.late_keys = (run.late_keys as Array).filter( func(k): return typeof(k) == TYPE_STRING)
	hang_on_env_door(run)



static func hang_on_env_door(run: Dictionary) -> void :
	EnvMissions.set_door_pass(ENV_DOOR, PASS_ID)
	if has_pass(run):
		EnvMissions.grant_pass(run, PASS_ID)
