class_name EnvForestLootMarker
extends LootMarker







const REFILL_DAYS_FOREST: = 1

var kind: = "camp"


func _ready() -> void :
	super._ready()
	if kind == "stash" and glow:
		glow.queue_free()
		glow = null


func is_full(day: int) -> bool:
	return searched_day < 0 or day - searched_day >= REFILL_DAYS_FOREST
