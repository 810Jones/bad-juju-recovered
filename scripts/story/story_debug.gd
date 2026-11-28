class_name StoryDebug
extends RefCounted




const JUMPS: = {
	"start": "Start of mission (go to camp)", 
	"at_camp": "Stand at OMJ's camp", 
	"camp_done_trust": "Camp done, chose 'who' + 'thanked'", 
	"camp_done_doubt": "Camp done, chose 'silent' + 'doubted'", 
	"generator": "Generator step (HELD hook)", 
	"clear_flags": "Clear all story flags", 
}




static func enabled() -> bool:
	# "Story QA" is the debug jump menu, not the wake Q&A. It stays off unless asked for.
	for a in OS.get_cmdline_user_args():
		if a == "--story-qa" or a.begins_with("--story-jump"):
			return true
	return false


static func apply(run: Dictionary, id: String) -> Variant:
	var st: = StoryState.ensure(run)
	match id:
		"start":
			st.step = "go_to_camp"
			st.steps_done = []
			st.flags = {}
			return EnvExtras.COT_SPAWN
		"at_camp":
			st.step = "go_to_camp"
			st.steps_done = []
			return Omj.CAMP + Vector3(2.0, 0, 0)
		"camp_done_trust", "camp_done_doubt":
			st.flags = {}
			StoryState.set_flag(run, "omj_first_ask", "who" if id == "camp_done_trust" else "silent")
			StoryState.set_flag(run, "omj_trust", "thanked" if id == "camp_done_trust" else "doubted")
			st.step = "go_to_camp"
			st.steps_done = []
			StoryState.complete_step(run, "go_to_camp")
			return null
		"generator":
			st.steps_done = ["go_to_camp"]
			st.step = "build_generator"
			return null
		"clear_flags":
			st.flags = {}
			return null
	push_error("unknown story jump '%s'" % id)
	return null
