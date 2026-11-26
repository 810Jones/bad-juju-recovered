class_name EnvSync
extends RefCounted







const MAX_BYTES: = 8192


static func pack(run: Dictionary) -> Dictionary:
	if run.is_empty():
		return {}


	if typeof(run.get("env", null)) != TYPE_DICTIONARY or not run.env.has("sites"):
		return {}
	var env: Dictionary = run.env
	return {
		"v": EnvMissions.ENV_VERSION, 
		"unlocked": (env.unlocked as Array).duplicate(), 
		"keys": (env["keys"] as Array).duplicate(), 
		"done": (env.done as Array).duplicate(), 
		"sites": (env.sites as Dictionary).duplicate(true), 
		"passes": (env.get("passes", []) as Array).duplicate(), 
	}




static func apply(run: Dictionary, st: Variant) -> Array:
	if typeof(st) != TYPE_DICTIONARY or run.is_empty():
		return []
	if var_to_bytes(st).size() > MAX_BYTES:
		return []
	var list: Array = ["forest"]
	var incoming: Variant = st.get("unlocked", [])
	if typeof(incoming) == TYPE_ARRAY:
		for r in Expansions.ORDER.slice(1):
			if incoming.has(r) and list.size() == Expansions.ORDER.find(r):
				list.append(r)
	var env: = {
		"unlocked": list, 
		"keys": (st.get("keys", []) as Array).duplicate() if typeof(st.get("keys", null)) == TYPE_ARRAY else [], 
		"done": (st.get("done", []) as Array).duplicate() if typeof(st.get("done", null)) == TYPE_ARRAY else [], 
		"sites": st.get("sites", {}), 
		"passes": (st.get("passes", []) as Array).duplicate() if typeof(st.get("passes", null)) == TYPE_ARRAY else [], 
		"v": EnvMissions.ENV_VERSION, 
	}
	EnvMissions.migrate(env)
	if typeof(run.get("env", null)) == TYPE_DICTIONARY and run.env == env and Expansions.unlocked == list:
		return []
	var before: Array = Expansions.unlocked.duplicate()
	run["env"] = env
	if before != list:
		Expansions.reset(list)
	var opened: = []
	for r in Expansions.unlocked:
		if not before.has(r):
			opened.append(r)
	return opened
