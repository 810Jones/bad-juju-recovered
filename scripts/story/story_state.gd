class_name StoryState
extends RefCounted




const VERSION: = 1


const STEPS: = ["go_to_camp", "build_generator"]
const STEP_TITLES: = {"go_to_camp": "Go to camp", "build_generator": "Build a generator"}

const FLAGS: = {
	"omj_first_ask": "", 
	"omj_trust": "", 
	"player_past": "", 
}


static func ensure(run: Dictionary) -> Dictionary:
	var s: Variant = run.get("story", null)
	if typeof(s) != TYPE_DICTIONARY:
		s = {}
	var st: Dictionary = s
	st["v"] = VERSION
	var flags: Variant = st.get("flags", {})
	var clean: = {}
	if typeof(flags) == TYPE_DICTIONARY:
		for k in flags:
			if typeof(k) == TYPE_STRING and FLAGS.has(k):
				clean[k] = str(flags[k]).left(32)
	st["flags"] = clean
	var cur: = str(st.get("step", STEPS[0]))
	st["step"] = cur if STEPS.has(cur) else STEPS[0]
	var done: Variant = st.get("steps_done", [])
	var done_clean: Array = []
	if typeof(done) == TYPE_ARRAY:
		for d in done:
			if STEPS.has(str(d)) and not done_clean.has(str(d)):
				done_clean.append(str(d))
	st["steps_done"] = done_clean

	st["woke"] = _truthy(st.get("woke", false))
	st["omj_met"] = _truthy(st.get("omj_met", false))


	st["watch"] = _truthy(st.get("watch", st.woke))
	run["story"] = st
	return st


static func _truthy(v: Variant) -> bool:
	if typeof(v) == TYPE_BOOL:
		return v
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) != 0.0
	return false


static func set_flag(run: Dictionary, flag: String, value: String) -> bool:
	if not FLAGS.has(flag):
		push_error("story flag '%s' is not in StoryState.FLAGS / the story bible" % flag)
		return false
	ensure(run).flags[flag] = value
	return true


static func get_flag(run: Dictionary, flag: String) -> String:
	return str(ensure(run).flags.get(flag, FLAGS.get(flag, "")))


static func step(run: Dictionary) -> String:
	return str(ensure(run).step)


static func is_done(run: Dictionary, id: String) -> bool:
	return ensure(run).steps_done.has(id)



static func complete_step(run: Dictionary, id: String) -> String:
	var st: = ensure(run)
	if st.step != id:
		return ""
	if not st.steps_done.has(id):
		st.steps_done.append(id)
	var i: = STEPS.find(id)
	if i + 1 < STEPS.size():
		st.step = STEPS[i + 1]
	return str(st.step)



static func at_camp(run: Dictionary, pos: Vector3) -> bool:
	return step(run) == "go_to_camp" and Vector2(pos.x, pos.z).distance_to(Vector2(Omj.CAMP.x, Omj.CAMP.z)) <= Omj.CAMP_RADIUS


static func tracker_text(run: Dictionary, pos: Vector3) -> String:
	# Forest story v1 uses its own objective until that opening is finished.
	if typeof(run.get("forest_story")) == TYPE_DICTIONARY and str(run.forest_story.get("step", "")) != "done":
		return ""
	var s: = step(run)
	if s == "go_to_camp":

		var d: = Vector2(pos.x, pos.z).distance_to(Vector2(Omj.CAMP.x, Omj.CAMP.z))
		var at_cot: = Vector2(pos.x, pos.z).distance_to(Vector2(EnvExtras.COT_SPAWN.x, EnvExtras.COT_SPAWN.z)) < 8.0
		if d <= Omj.CAMP_RADIUS + 3.0 or at_cot:
			return ""
		return "%s · %.0f m" % [STEP_TITLES[s], d]
	return ""



static func has_watch(run: Dictionary) -> bool:
	return bool(ensure(run).watch)


static func give_watch(run: Dictionary) -> void :
	ensure(run).watch = true
