extends SceneTree
# Headless check for the forest story data and step rules.


func _init() -> void:
	var ok: = ForestStory.self_check()
	print("FOREST_STORY_TEST %s" % ("ok" if ok else "fail"))
	quit(0 if ok else 1)
