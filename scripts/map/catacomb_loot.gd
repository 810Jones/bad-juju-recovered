extends LootMarker





const C: = preload("res://scripts/map/catacombs.gd")

var level: = 1

var day_override: = -1


func _day() -> int:
	if day_override >= 0:
		return day_override
	var main: Node = get_tree().current_scene if is_inside_tree() else null
	if main != null and typeof(main.get("run")) == TYPE_DICTIONARY and (main.run as Dictionary).has("day"):
		return int(main.run.day)
	return 1


func roll_prop_contents() -> Array:
	return C.roll(level, C.seed_for(LootTable.key(position), _day(), level))


func is_full(day: int) -> bool:
	return C.is_full(level, searched_day, day)
