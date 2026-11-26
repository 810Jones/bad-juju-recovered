class_name NightSpawner
extends Node
const LoopTuning = preload("res://scripts/loop_tuning.gd")
const Progression = preload("res://scripts/progression.gd")

const REANCHOR_SECONDS: = 30.0

signal pacing_event(name: String)

var queue: Array[String] = []
var anchor: = Vector3.ZERO
var interval: = 2.0
var timer: = 1.0
var reanchor: = REANCHOR_SECONDS
var weather: = ""
var nav_map: RID
var spawned: = 0
var night_t: = 0.0
var breather_announced: = false
var cleanup_announced: = false
var elites_left: = 0




static func theme_of(day: int) -> String:
	if day % 10 == 0:
		return ""
	if day >= 12:
		return ["runner", "brute", "spitter"][day % 3]
	return {5: "runner", 8: "brute", 11: "spitter"}.get(day, "")



static func elite_count(day: int) -> int:
	if day % 10 == 0 or day < 3:
		return 0
	if day % 3 != 0:
		return 0
	return mini(3, 1 + day / 9)


func wave(day: int, conditions: String, player_count: int = 1) -> Array[String]:
	var list: Array[String] = []
	for i in LoopTuning.walker_count(day):
		list.append("walker")
	for i in LoopTuning.extra_walkers(player_count):
		list.append("walker")
	for i in clampi((day - 2) * 2, 0, 14):
		list.append("runner")
	for i in clampi((day - 4) / 3, 0, 6):
		list.append("brute")
	for i in clampi((day - 7) / 3, 0, 5):
		list.append("spitter")
	if day >= 12:
		var specialty: String = ["runner", "brute", "spitter"][day % 3]
		for i in 3 + mini(3, day / 12):
			list.append(specialty)


	if day < 12:
		var theme: = theme_of(day)
		if theme != "":
			for i in LoopTuning.THEME_EXTRA:
				list.append(theme)
	if conditions == "fog":
		for i in mini(10, day):
			list.append("walker")
	list.shuffle()
	if day % 10 == 0:
		list.insert(list.size() / 3, "boss")
	return list


static func forecast(day: int) -> String:
	if day % 10 == 0:
		return "Titan approaching"
	var text: = ""
	if day < 4:
		text = "Walkers after dark"
	elif day < 8:
		text = "Runners flank the streets"
	elif day < 12:
		text = "Brutes and acid spitters"
	else:
		text = ["Runner pack", "Brute siege", "Acid outbreak"][day % 3]
	var theme: = theme_of(day)
	if theme != "" and day < 12:
		text = "%s night" % theme.capitalize()
	var elites: = elite_count(day)
	if elites > 0:
		text += " · %d elite%s" % [elites, "s" if elites != 1 else ""]
	return text


func begin(day: int, at: Vector3, night_weather: String, map: RID, player_count: int = 1) -> void :
	anchor = at
	weather = night_weather
	nav_map = map
	spawned = 0
	night_t = 0.0
	breather_announced = false
	cleanup_announced = false
	elites_left = elite_count(day)
	queue = wave(day, weather, player_count)
	interval = LoopTuning.spawn_window_seconds() / float(maxi(1, queue.size()))
	timer = LoopTuning.FIRST_SPAWN_DELAY
	reanchor = REANCHOR_SECONDS


func take_elite(type: String) -> bool:
	if elites_left <= 0 or type == "boss":
		return false
	elites_left -= 1
	return true


static func elite_hp(type: String, day: int, run: Dictionary) -> int:
	var base: = Difficulty.zombie_hp(Zombie.hp_for(type, day), run)
	return ceili(float(base) * LoopTuning.ELITE_HP_MULT)


static func elite_pay(type: String, day: int) -> int:
	return roundi(float(Progression.kill_pay(type, day)) * LoopTuning.ELITE_CASH_MULT)



func skip(seconds: float) -> void :
	night_t = seconds
	if night_t >= LoopTuning.breather_start():
		breather_announced = true
	if night_t >= LoopTuning.cleanup_start():
		cleanup_announced = true
	var n: = 0
	if interval > 0.0:
		var total: = LoopTuning.spawn_window_seconds()
		var used: = LoopTuning.active_spawn_time(seconds)
		n = mini(queue.size(), int(round(used / total * float(queue.size()))))
	for i in n:
		queue.pop_front()
	spawned = n




func poll(delta: float, player_pos: Vector3, night_elapsed: float = -1.0) -> String:
	if night_elapsed >= 0.0:
		night_t = night_elapsed
	else:
		night_t += delta
	if LoopTuning.in_cleanup(night_t):
		if not cleanup_announced:
			cleanup_announced = true
			pacing_event.emit("cleanup")
		return ""
	if LoopTuning.in_breather(night_t):
		if not breather_announced:
			breather_announced = true
			pacing_event.emit("breather")
		return ""
	reanchor -= delta
	if reanchor <= 0:
		reanchor = REANCHOR_SECONDS
		anchor = player_pos
	if queue.is_empty():
		return ""
	timer -= delta
	if timer > 0:
		return ""
	timer = interval * (0.6 + randf() * 0.8)
	spawned += 1
	return queue.pop_front()


func pick_point(player_pos: Vector3) -> Vector3:
	var near: = 24.0
	var far: = 36.0
	match weather:
		"fog":
			near = 14.0
			far = 22.0
		"storm":
			near = 18.0
			far = 28.0
	var safe: Rect2 = MapLayout.SAFE_RECT
	var best: = anchor + Vector3(far, 0, 0)
	for i in 8:
		var a: = randf() * TAU
		var d: = near + randf() * (far - near)
		var p: = anchor + Vector3(cos(a) * d, 0, sin(a) * d)
		p = NavigationServer3D.map_get_closest_point(nav_map, p)
		p.y = 0
		best = p
		if safe.has_point(Vector2(p.x, p.z)) and p.distance_to(player_pos) >= 18.0:
			break
	return best
