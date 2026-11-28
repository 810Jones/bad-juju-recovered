class_name PlayerAnim
extends Node











const LOCO_STATES: = ["stand", "crouch", "air", "swim", "tread", "drown", "downed", "downed_crawl", "dead_a", "dead_b", 
	"dead_c", "emote_0", "emote_1", "emote_2", "emote_3", "emote_4", "emote_5", "emote_6", "emote_7", "helper", "hurt", "drag"]
const XFADE: = 0.2

const GAIT_SPEEDS: = [0.0, 1.4, 3.6, 5.6]

var tree: AnimationTree
var body: MixamoCharacter
var gait_speeds: Array = GAIT_SPEEDS.duplicate()
var sources: = {}
var _loco_pb: AnimationNodeStateMachinePlayback
var _state: = "stand"
var _upper_anim: AnimationNodeAnimation
var _full_anim: AnimationNodeAnimation
var _hold_anim: AnimationNodeAnimation
var hold_role: = ""
var _driven: = false
var speed: = 0.0
var local_dir: = Vector2.ZERO
var rate: = 1.0


func setup(p_body: MixamoCharacter, p_sources: Dictionary) -> void :
	body = p_body
	sources = p_sources
	_measure_gaits()
	tree = AnimationTree.new()
	tree.name = "PlayerAnimTree"
	body.model.add_child(tree)
	tree.root_node = tree.get_path_to(body.model)
	tree.anim_player = tree.get_path_to(body.anim)
	var bt: = AnimationNodeBlendTree.new()
	var sm: = _build_loco()
	bt.add_node("loco", sm, Vector2(0, 0))
	var ts: = AnimationNodeTimeScale.new()
	bt.add_node("rate", ts, Vector2(200, 0))
	bt.connect_node("rate", 0, "loco")
	var upper: = AnimationNodeOneShot.new()
	upper.fadein_time = 0.08
	upper.fadeout_time = 0.18
	upper.filter_enabled = true
	for path in _upper_paths():
		upper.set_filter_path(path, true)
	bt.add_node("upper", upper, Vector2(400, 0))
	var hold: = AnimationNodeBlend2.new()
	hold.filter_enabled = true
	for path in _upper_paths():
		hold.set_filter_path(path, true)
	bt.add_node("hold", hold, Vector2(300, 0))
	_hold_anim = AnimationNodeAnimation.new()
	_hold_anim.animation = &"idle"
	bt.add_node("hold_clip", _hold_anim, Vector2(300, 300))
	bt.connect_node("hold", 0, "rate")
	bt.connect_node("hold", 1, "hold_clip")
	_upper_anim = AnimationNodeAnimation.new()
	_upper_anim.animation = &"fire"
	bt.add_node("upper_clip", _upper_anim, Vector2(200, 200))
	bt.add_node("upper_rate", AnimationNodeTimeScale.new(), Vector2(300, 200))
	bt.connect_node("upper_rate", 0, "upper_clip")
	bt.connect_node("upper", 0, "hold")
	bt.connect_node("upper", 1, "upper_rate")
	var full: = AnimationNodeOneShot.new()
	full.fadein_time = 0.1
	full.fadeout_time = 0.2
	bt.add_node("full", full, Vector2(600, 0))
	_full_anim = AnimationNodeAnimation.new()
	_full_anim.animation = &"land"
	bt.add_node("full_clip", _full_anim, Vector2(400, 200))
	bt.add_node("full_rate", AnimationNodeTimeScale.new(), Vector2(500, 200))
	bt.connect_node("full_rate", 0, "full_clip")
	bt.connect_node("full", 0, "upper")
	bt.connect_node("full", 1, "full_rate")
	bt.connect_node("output", 0, "full")
	tree.tree_root = bt
	tree.active = true
	tree.set("parameters/hold/blend_amount", 0.0)
	tree.set("parameters/upper_rate/scale", 1.0)
	tree.set("parameters/full_rate/scale", 1.0)
	_loco_pb = tree.get("parameters/loco/playback")


func _build_loco() -> AnimationNodeStateMachine:
	var sm: = AnimationNodeStateMachine.new()
	sm.add_node("stand", _blend8(["idle", "walk", "walk_back", "strafe_l", "strafe_r", "run", "run_back", "sprint"]))
	sm.add_node("crouch", _blend8(["crouch_idle", "crouch_walk", "crouch_back", "crouch_walk", "crouch_walk", "", "", ""]))
	sm.add_node("air", _anim("jump_air"))
	var swim: = AnimationNodeBlendSpace1D.new()
	swim.add_blend_point(_anim("tread"), 0.0, -1, &"tread")
	swim.add_blend_point(_anim("swim"), 1.0, -1, &"swim")
	sm.add_node("swim", swim)
	sm.add_node("tread", _anim("tread"))
	sm.add_node("drown", _anim("drown"))
	sm.add_node("downed", _anim("downed"))
	sm.add_node("downed_crawl", _anim("downed_crawl"))
	sm.add_node("dead_a", _anim("death"))
	sm.add_node("dead_b", _anim("death_b"))
	sm.add_node("dead_c", _anim("death_c"))
	for i in AnimRoles.EMOTES.size():
		sm.add_node("emote_%d" % i, _anim("emote_" + AnimRoles.EMOTES[i]))
	sm.add_node("helper", _anim("revive_helper"))

	sm.add_node("hurt", _blend8(["injured_idle", "injured_walk", "walk_back", "strafe_l", "strafe_r", "injured_run", "run_back", "injured_run"]))
	sm.add_node("drag", _anim("drag"))
	var start: = AnimationNodeStateMachineTransition.new()
	start.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition("Start", "stand", start)
	for a in LOCO_STATES:
		for b in LOCO_STATES:
			if a == b:
				continue
			var tr: = AnimationNodeStateMachineTransition.new()
			tr.xfade_time = XFADE
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			sm.add_transition(a, b, tr)
	return sm


func _anim(role: String) -> AnimationNodeAnimation:
	var n: = AnimationNodeAnimation.new()
	n.animation = StringName(role)
	return n



func _blend8(roles: Array) -> AnimationNodeBlendSpace2D:
	var bs: = AnimationNodeBlendSpace2D.new()
	bs.min_space = Vector2(-1.5, -2.5)
	bs.max_space = Vector2(1.5, 3.5)
	var pts: = [Vector2(0, 0), Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 2), Vector2(0, -2), Vector2(0, 3)]
	for i in roles.size():
		if roles[i] != "":
			bs.add_blend_point(_anim(roles[i]), pts[i], -1, StringName("p%d" % i))
	return bs


func _upper_paths() -> Array:
	var out: = []
	var sk: = body.skeleton
	var root: = sk.find_bone("Spine")
	if root < 0:
		return out
	var legs: = [sk.find_bone("LeftUpperLeg"), sk.find_bone("RightUpperLeg")]
	var stack: = [root]
	while not stack.is_empty():
		var b: int = stack.pop_back()
		if b in legs:
			continue
		out.append(NodePath("Skeleton3D:" + sk.get_bone_name(b)))
		for c in sk.get_bone_children(b):
			stack.append(c)
	return out


static func gait(spd: float, speeds: Array = GAIT_SPEEDS) -> float:
	for i in range(1, speeds.size()):
		if spd <= speeds[i]:
			var a: float = speeds[i - 1]
			var b: float = speeds[i]
			return float(i - 1) + (spd - a) / (b - a)
	return 3.0



static func authored_at(g: float, h: float, speeds: Array = GAIT_SPEEDS) -> float:
	var i: = clampi(int(floor(g)), 0, speeds.size() - 2)
	var f: = clampf(g - i, 0.0, 1.0)
	return lerpf(speeds[i], speeds[i + 1], f) * h / AnimRoles.REF_HEIGHT




func _measure_gaits() -> void :
	gait_speeds = GAIT_SPEEDS.duplicate()
	var prev: = 0.0
	for i in 3:
		var role: String = ["walk", "run", "sprint"][i]
		var a: Animation = body.anim.get_animation(role) if body.anim.has_animation(role) else null
		var s: = AnimRoles.authored_speed("player", role, a, AnimRoles.REF_HEIGHT) if is_real(role) else float(GAIT_SPEEDS[i + 1])
		gait_speeds[i + 1] = maxf(s, prev + 0.3)
		prev = gait_speeds[i + 1]



func set_move(local_v: Vector2) -> void :
	_driven = true
	speed = local_v.length()
	local_dir = local_v / speed if speed > 0.01 else Vector2.ZERO
	var h: = body.height
	var ref_speed: = speed * AnimRoles.REF_HEIGHT / maxf(h, 0.1)
	var g: = gait(ref_speed, gait_speeds)
	var pos: = local_dir * minf(g, 1.0) if g <= 1.0 else Vector2(local_dir.x, local_dir.y * g)
	if absf(local_dir.y) < 0.7 and g > 1.0:
		pos = local_dir * 1.0
	tree.set("parameters/loco/stand/blend_position", pos)
	tree.set("parameters/loco/crouch/blend_position", local_dir * minf(g, 1.0))
	tree.set("parameters/loco/hurt/blend_position", pos)
	tree.set("parameters/loco/swim/blend_position", 1.0 if speed > 0.2 else 0.0)
	var authored: = authored_at(minf(g, 3.0) if absf(local_dir.y) >= 0.7 else minf(g, 1.0), h, gait_speeds)
	if _state in ["crouch", "swim", "downed_crawl", "drag"] or (_state == "hurt" and g <= 1.0):
		var role: String = {"crouch": "crouch_walk", "swim": "swim", "downed_crawl": "downed_crawl", "drag": "drag", "hurt": "injured_walk"}[_state]
		authored = AnimRoles.authored_speed("player", role, body.anim.get_animation(role) if body.anim.has_animation(role) else null, h)
	rate = AnimRoles.match_rate(speed, authored) if speed > 0.05 and _state in ["stand", "crouch", "swim", "downed_crawl", "hurt", "drag"] else 1.0
	tree.set("parameters/rate/scale", rate)


func set_state(s: String) -> void :
	if s == _state or not s in LOCO_STATES:
		return
	_state = s
	_loco_pb.travel(s)


func state() -> String:
	return _state


func from_locomotion(st: int, moving: bool, emote: int, injured: = false, dragging: = false) -> String:
	if st == Locomotion.State.STAND and dragging:
		return "drag"
	# The Mixamo packs have no injured idle, so low health stays on the normal gait.
	if st == Locomotion.State.STAND and injured and is_real("injured_idle"):
		return "hurt"
	match st:
		Locomotion.State.CROUCH:
			return "crouch"
		Locomotion.State.AIR:
			return "air"
		Locomotion.State.SWIM:
			return "swim"
		Locomotion.State.TREAD:
			return "tread"
		Locomotion.State.DROWN:
			return "drown"
		Locomotion.State.DOWNED:
			return "downed_crawl" if moving else "downed"
		Locomotion.State.EMOTE:
			return "emote_%d" % clampi(emote, 0, 7)
		Locomotion.State.DEAD:
			return _state if _state.begins_with("dead") else "dead_a"
	return "stand"


func upper(role: String, p_rate: = 1.0) -> void :
	if not _has(role):
		return
	_upper_anim.animation = StringName(role)
	tree.set("parameters/upper_rate/scale", clampf(p_rate, 0.25, 4.0))
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func full(role: String, p_rate: = 1.0) -> void :
	if not _has(role):
		return
	_full_anim.animation = StringName(role)
	tree.set("parameters/full_rate/scale", clampf(p_rate, 0.25, 4.0))
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)




func set_hold(role: String, amount: = 1.0) -> void :
	if role == "" or not _has(role):
		tree.set("parameters/hold/blend_amount", 0.0)
		hold_role = ""
		return
	if role != hold_role:
		_hold_anim.animation = StringName(role)
		hold_role = role
		var hold: AnimationNodeBlend2 = tree.tree_root.get_node("hold") as AnimationNodeBlend2
		if hold:
			hold.filter_enabled = not (role.begins_with("aim_pistol") or role.begins_with("pistol_") or role.begins_with("gesture_"))
	tree.set("parameters/hold/blend_amount", clampf(amount, 0.0, 1.0))



func length_of(role: String) -> float:
	return body.anim.get_animation(role).length if _has(role) else 0.0


func is_real(role: String) -> bool:
	return str(sources.get(role, "")) == "mixamo"


func _has(role: String) -> bool:
	return body.anim.has_animation(role)


func die(variant: int) -> void :
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	set_state(["dead_a", "dead_b", "dead_c"][clampi(variant, 0, 2)])


func revive() -> void :
	set_state("stand")
	full("revive_getup")



func legacy(anim_name: String, spd: float) -> void :
	if _driven:
		return
	match anim_name:
		"idle":
			_apply_legacy(Vector2.ZERO)
		"run", "walk":
			_apply_legacy(Vector2(0, 4.0 * spd / 1.5 if anim_name == "run" else 1.4 * spd))


func _apply_legacy(v: Vector2) -> void :
	set_move(v)
	_driven = false


func _process(_delta: float) -> void :
	_driven = false
