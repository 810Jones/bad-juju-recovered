class_name EnvPlans
extends RefCounted





const PLANS: = {

	"shack": {
		"kind": "home", 
		"size": Vector2(8, 6), 
		"height": 2.5, 
		"siding": "planks_weathered", 
		"rooms": [
			{"name": "main", "rect": Rect2(-4, -3, 5, 6), "floor": "floor_wood", "wall": "wall_utility"}, 
			{"name": "back", "rect": Rect2(1, -3, 3, 6), "floor": "floor_wood", "wall": "wall_bedroom"}, 
		], 
		"walls": [
			{"a": Vector2(-4, 3), "b": Vector2(4, 3), "open": [["door", -1.8, 1.3], ["window_boarded", 2.5, 1.0]]}, 
			{"a": Vector2(-4, -3), "b": Vector2(4, -3), "open": [["window_boarded", -2.0, 1.2]]}, 
			{"a": Vector2(-4, -3), "b": Vector2(-4, 3), "open": [["window", 0.0, 1.2]]}, 
			{"a": Vector2(4, -3), "b": Vector2(4, 3), "open": [["window_boarded", -1.8, 1.0], ["door", 1.5, 1.1]]}, 
			{"a": Vector2(1, -3), "b": Vector2(1, 3), "open": [["door", 1.2, 1.1]]}, 
		], 
		"furniture": [
			["table", -2.0, -1.0, 0.0], ["chair_fallen", -1.0, -0.2, 0.9], ["armchair", -3.3, 1.6, PI / 2], 
			["boxes", 0.3, 2.3, 0.4], ["bed", 2.5, -1.8, 0.0], 
		], 
		"slots": [
			["cabinet", -2.0, -2.6, 0.0, "main"], ["stash", 3.3, 2.4, 0.3, "back"], 
			["dresser", 3.55, 0.2, - PI / 2, "back"], 
		], 
		"hiders": [[2.6, 0.6, "back"]], 
	}, 



	"cabin": {
		"kind": "home", 
		"size": Vector2(12, 8), 
		"height": 2.6, 
		"siding": "planks_grey", 
		"rooms": [
			{"name": "living", "rect": Rect2(-6, 0, 7, 4), "floor": "floor_wood", "wall": "wall_living"}, 
			{"name": "kitchen", "rect": Rect2(1, 0, 5, 4), "floor": "floor_wood", "wall": "wall_kitchen"}, 
			{"name": "bedroom", "rect": Rect2(-6, -4, 6, 4), "floor": "floor_carpet", "wall": "wall_bedroom"}, 
			{"name": "store", "rect": Rect2(0, -4, 6, 4), "floor": "floor_concrete", "wall": "wall_utility"}, 
		], 
		"walls": [
			{"a": Vector2(-6, 4), "b": Vector2(6, 4), "open": [["window_boarded", -4.5, 1.4], ["door", -1.5, 1.3], ["window", 3.5, 1.4]]}, 
			{"a": Vector2(-6, -4), "b": Vector2(6, -4), "open": [["window", -3.0, 1.2], ["window_boarded", 3.0, 1.2]]}, 
			{"a": Vector2(-6, -4), "b": Vector2(-6, 4), "open": [["window_boarded", -2.0, 1.0], ["window", 2.0, 1.2]]}, 
			{"a": Vector2(6, -4), "b": Vector2(6, 4), "open": [["door", -2.0, 1.2], ["window_boarded", 2.0, 1.2]]}, 
			{"a": Vector2(-6, 0), "b": Vector2(6, 0), "open": [["door", -2.5, 1.1], ["door", 5.2, 1.0]]}, 
			{"a": Vector2(1, 0), "b": Vector2(1, 4), "open": [["arch", 2.0, 1.8]]}, 
			{"a": Vector2(0, -4), "b": Vector2(0, 0), "open": []}, 
		], 
		"furniture": [
			["couch", -3.5, 3.4, PI], ["coffee_table", -3.5, 2.0, 0.0], ["chair_fallen", -5.0, 1.0, 1.2], 
			["counter_sink", 2.2, 0.42, 0.0], ["stove", 3.2, 0.42, 0.0], ["table", 4.0, 2.6, 0.0], ["chair", 3.4, 2.0, 0.0], 
			["bed", -3.5, -2.8, 0.0], ["nightstand", -5.2, -3.6, 0.0], 
			["workbench", 0.47, -2.3, PI / 2], ["boxes", 5.0, -3.3, 0.5], 
		], 
		"slots": [
			["fridge", 5.5, 0.46, 0.0, "kitchen"], ["cabinet", 5.5, 3.6, PI, "kitchen"], 
			["dresser", -5.55, -1.3, PI / 2, "bedroom"], ["stash", -1.0, -3.3, 0.4, "bedroom"], 
			["toolbox", 0.5, -2.3, PI / 2, "store", 0.97], ["shelf", 3.0, -3.6, 0.0, "store"], 
		], 
		"hiders": [[3.5, -1.5, "store"], [-1.5, -1.5, "bedroom"]], 
	}, 
}



static func plan(name: String) -> Dictionary:
	if PLANS.has(name):
		return PLANS[name]
	if name.ends_with("_dark"):
		var p: Dictionary = PLANS[name.trim_suffix("_dark")].duplicate()
		p["siding"] = "planks_grey" if p.siding == "planks_weathered" else "planks_weathered"
		return p
	return {}
