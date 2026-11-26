class_name StoryDialogue
extends RefCounted




const TREES: = {
	"camp_arrival": {
		"start": "hello", 
		"nodes": {
			"hello": {"line": "omj_camp_hello", "choices": [
				{"text": "Who are you?", "flag": "omj_first_ask", "value": "who", "next": "who"}, 
				{"text": "Where am I?", "flag": "omj_first_ask", "value": "where", "next": "where"}, 
				{"text": "(Say nothing)", "flag": "omj_first_ask", "value": "silent", "next": "silent"}, 
			]}, 
			"who": {"line": "omj_camp_who", "next": "trust"}, 
			"where": {"line": "omj_camp_where", "next": "trust"}, 
			"silent": {"line": "omj_camp_silent", "next": "trust"}, 
			"trust": {"line": "omj_camp_trust", "choices": [
				{"text": "Thank you.", "flag": "omj_trust", "value": "thanked", "next": "thanked"}, 
				{"text": "I don't trust anyone.", "flag": "omj_trust", "value": "doubted", "next": "doubted"}, 
			]}, 
			"thanked": {"line": "omj_camp_thanked", "next": "end"}, 
			"doubted": {"line": "omj_camp_doubted", "next": "end"}, 

			"end": {"line": "omj_camp_end", "end": true, "completes": "go_to_camp"}, 
		}, 
	}, 
	"wander_chat": {
		"start": "chat", 
		"nodes": {"chat": {"line": "omj_wander_*", "end": true}}, 
	}, 
}


static func start(tree: String) -> Dictionary:
	return {"tree": tree, "node": str(TREES[tree].start)}


static func node(state: Dictionary) -> Dictionary:
	return TREES[state.tree].nodes[state.node]


static func line_id(state: Dictionary) -> String:
	var id: = str(node(state).line)
	if id.ends_with("*"):
		var pool: = Omj.LINES.keys().filter( func(k): return str(k).begins_with(id.trim_suffix("*")))
		id = str(pool.pick_random())
	return id


static func choices(state: Dictionary) -> Array:
	return node(state).get("choices", [])


static func is_end(state: Dictionary) -> bool:
	return bool(node(state).get("end", false))




static func advance(run: Dictionary, state: Dictionary, i: = -1) -> bool:
	var n: = node(state)
	var ch: = choices(state)
	if not ch.is_empty():
		if i < 0 or i >= ch.size():
			return true
		var c: Dictionary = ch[i]
		StoryState.set_flag(run, str(c.flag), str(c.value))
		state.node = str(c.next)
		return true
	if bool(n.get("end", false)):
		if n.has("completes"):
			StoryState.complete_step(run, str(n.completes))
		return false
	state.node = str(n.next)
	return true



static func all_paths_end(tree: String) -> bool:
	var nodes: Dictionary = TREES[tree].nodes
	var seen: = {}
	var stack: Array = [str(TREES[tree].start)]
	while not stack.is_empty():
		var id: String = stack.pop_back()
		if seen.has(id):
			continue
		seen[id] = true
		if not nodes.has(id):
			return false
		var n: Dictionary = nodes[id]
		if bool(n.get("end", false)):
			continue
		var nexts: Array = []
		for c in n.get("choices", []):
			nexts.append(str(c.next))
		if n.has("next"):
			nexts.append(str(n.next))
		if nexts.is_empty():
			return false
		stack.append_array(nexts)
	return true
