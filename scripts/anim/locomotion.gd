class_name Locomotion
extends RefCounted








enum State{STAND, CROUCH, AIR, SWIM, TREAD, DROWN, DOWNED, DEAD, EMOTE}

const CROUCH_MULT: = 0.5
const SPRINT_MULT: = 1.55
const DOWNED_MULT: = 0.15
const SPRINT_DRAIN: = 1.0 / 6.0
const SPRINT_REGEN: = 1.0 / 4.0
const SPRINT_MIN: = 0.2
const JUMP_V: = 4.2
const GRAVITY: = 12.0
const WADE_DEPTH: = 0.45
const SWIM_DEPTH: = EnvWater.SWIM_DEPTH
const UNDER_DEPTH: = EnvWater.SINK_DEPTH
const BREATH_MAX: = EnvWater.BREATH_MAX
const BREATH_REGEN: = EnvWater.BREATH_REFILL
const DROWN_DPS: = EnvWater.DROWN_DAMAGE

var crouch: = false
var sprint_held: = false
var sprinting: = false
var stamina: = 1.0
var air_y: = 0.0
var air_v: = 0.0
var airborne: = false
var water_depth: = 0.0
var breath: = BREATH_MAX
var downed: = false
var dead: = false
var emote: = -1
var moving: = false
var emote_t: = 0.0
var events: Array[String] = []


var injured: = false
var dragging: = false
var carrying: = false


func request_jump() -> bool:
	if airborne or downed or dead or in_deep_water() or crouch:
		return false
	airborne = true
	air_v = JUMP_V
	emote = -1
	events.append("jump")
	return true


func toggle_crouch() -> void :
	if downed or dead or in_deep_water():
		return
	crouch = not crouch
	if crouch:
		sprinting = false


func set_sprint(held: bool) -> void :
	sprint_held = held


func start_emote(id: int, length: = 2.5) -> bool:
	if id < 0 or id >= AnimRoles.EMOTES.size() or downed or dead or airborne or in_deep_water():
		return false
	emote = id
	emote_t = length
	return true


func in_deep_water() -> bool:
	return water_depth >= SWIM_DEPTH


func underwater() -> bool:
	return water_depth >= UNDER_DEPTH


func drowning() -> bool:
	return underwater() and breath <= 0.0



func speed_factor() -> float:
	if dead:
		return 0.0
	if downed:
		return DOWNED_MULT
	if in_deep_water():
		return 1.0
	var m: = 1.0
	if crouch:
		m *= CROUCH_MULT
	elif sprinting:
		m *= SPRINT_MULT
	return m



func tick(delta: float, moving: bool, depth: float) -> float:

	if not dead and not downed:
		if water_depth >= SWIM_DEPTH and depth < 0.3:
			events.append("climb_out")
		if water_depth >= UNDER_DEPTH and depth < UNDER_DEPTH and breath < BREATH_MAX * 0.6:
			events.append("gasp")
	water_depth = depth
	self.moving = moving
	var dmg: = 0.0
	if in_deep_water() or downed:
		crouch = false
	var want: = sprint_held and moving and not crouch and not downed and not in_deep_water() and not dead
	if want and (sprinting or stamina >= SPRINT_MIN) and stamina > 0.0:
		sprinting = true
		stamina = maxf(0.0, stamina - SPRINT_DRAIN * delta)
		if stamina <= 0.0:
			sprinting = false
	else:
		sprinting = false
		stamina = minf(1.0, stamina + SPRINT_REGEN * delta)
	if airborne:
		air_v -= GRAVITY * delta
		air_y += air_v * delta
		if air_y <= 0.0:
			air_y = 0.0
			air_v = 0.0
			airborne = false
			events.append("land")
	if underwater() and not dead:
		var was: = breath
		breath = maxf(0.0, breath - delta)
		if was > 0.0 and breath <= 0.0:
			events.append("drown_start")
		if breath <= 0.0:
			dmg = DROWN_DPS * delta
	else:
		breath = minf(BREATH_MAX, breath + BREATH_REGEN * delta)
	if emote >= 0:
		emote_t -= delta
		if emote_t <= 0.0 or moving:
			emote = -1
	return dmg


func state() -> int:
	if dead:
		return State.DEAD
	if downed:
		return State.DOWNED
	if in_deep_water():
		if drowning():
			return State.DROWN
		return State.SWIM if moving else State.TREAD
	if airborne:
		return State.AIR
	if emote >= 0:
		return State.EMOTE
	if crouch:
		return State.CROUCH
	return State.STAND



func body_offset() -> float:
	if in_deep_water():
		return -1.25 - (0.3 if drowning() else 0.0)
	if water_depth > 0.05:
		return - minf(water_depth, SWIM_DEPTH) * 0.6
	return air_y
