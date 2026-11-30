extends SceneTree


func _init() -> void:
	var ok: = NightBoard.self_check() and ForestStory.self_check()
	print("NIGHT_BOARD_TEST %s" % ("ok" if ok else "fail"))
	quit(0 if ok else 1)
