extends Area3D
# South door of the ruined school. Walking through it opens the swamp.


func _ready() -> void:
	body_entered.connect(_entered)
	monitoring = true


func _entered(body: Node) -> void:
	if body == null or not body.is_in_group("player"):
		return
	var game: Node = get_tree().current_scene if get_tree() else null
	if game and game.has_method("on_school_passed"):
		game.on_school_passed()
