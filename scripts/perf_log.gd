class_name PerfLog
extends Node




const INTERVAL: = 5.0
const HITCH_SEC: = 1.0 / 30.0

var game: Node3D
var window: = FrameWindow.new()
var timer: = 0.0
var last_usec: = 0


class FrameWindow:
	var deltas: PackedFloat32Array = []

	func add(delta: float) -> void :
		deltas.append(delta)

	func reset() -> void :
		deltas.clear()

	func summary() -> Dictionary:
		var n: = deltas.size()
		if n == 0:
			return {"frames": 0, "avg_fps": 0.0, "low_fps": 0.0, "worst_ms": 0.0, "hitches": 0}
		var total: = 0.0
		var hitches: = 0
		for d in deltas:
			total += d
			if d > HITCH_SEC:
				hitches += 1
		var sorted: = deltas.duplicate()
		sorted.sort()

		var slow: = maxi(1, n / 100)
		var slow_total: = 0.0
		for i in slow:
			slow_total += sorted[n - 1 - i]
		return {"frames": n, "avg_fps": n / total, "low_fps": slow / slow_total, 
			"worst_ms": sorted[n - 1] * 1000.0, "hitches": hitches}


static func format_line(frames: Dictionary, render: Dictionary, state: Dictionary) -> String:
	return "perf: fps=%.1f low=%.1f worst=%.1fms hitches=%d | draws=%d objects=%d prims=%d | cpu=%.1fms physics=%.1fms vram=%.0fMB ram=%.0fMB | %s day=%d %s %s weather=%s zombies=%d indoors=%s" % [
		frames.avg_fps, frames.low_fps, frames.worst_ms, frames.hitches, 
		render.draw_calls, render.objects, render.primitives, 
		render.process_ms, render.physics_ms, render.vram_mb, render.ram_mb, 
		state.mode, state.day, state.season, state.phase, state.weather, state.zombies, state.indoors]


func _ready() -> void :
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS



func _process(_delta: float) -> void :
	var now: = Time.get_ticks_usec()
	if last_usec == 0:
		last_usec = now
		return
	var real: = (now - last_usec) / 1000000.0
	last_usec = now
	window.add(real)
	timer += real
	if timer < INTERVAL:
		return
	timer = 0.0
	print(format_line(window.summary(), _render_stats(), _game_state()))
	window.reset()


func _render_stats() -> Dictionary:
	return {
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), 
		"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), 
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), 
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 
		"ram_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 
	}


func _game_state() -> Dictionary:
	var run: Dictionary = game.run
	var playing: bool = game.mode == "play" and not run.is_empty()
	return {
		"mode": game.mode, 
		"day": int(run.get("day", 0)), 
		"season": str(run.get("season", "")), 
		"phase": str(game.cycle.phase) if playing and game.cycle else "", 
		"weather": (str(run.get("weather", "")) if run.get("weather", "") != "" else "clear") + ("+rain" if playing and game.weather.is_raining() else ""), 
		"zombies": game.zombies.size(), 
		"indoors": playing and game.world.is_indoors(game.player.position), 
	}
