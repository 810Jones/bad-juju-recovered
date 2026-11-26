class_name DeployableCover
extends Node3D




const LoopTuning = preload("res://scripts/loop_tuning.gd")

var game: Node
var pieces: Array[Node3D] = []
var cooldown: = 0.0


static func place(run: Dictionary, at: Vector3) -> String:
	var deployed: Array = run.get("covers", [])
	if deployed.size() >= LoopTuning.COVER_MAX:
		return "Four covers are already standing"
	for entry in deployed:
		if Vector2(at.x, at.z).distance_to(Vector2(entry.x, entry.z)) < LoopTuning.COVER_SPACING:
			return "Leave space between covers"
	if Carry.count(run, "cover") < 1:
		return "You need a cover plate"
	run.items["cover"] -= 1
	if run.items["cover"] == 0:
		run.items.erase("cover")
	deployed.append({"x": at.x, "z": at.z, "hp": LoopTuning.COVER_HP})
	run.covers = deployed
	return ""


func rebuild() -> void :
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	for entry in game.run.get("covers", []):
		var stand: = Node3D.new()
		stand.position = Vector3(entry.x, 0, entry.z)
		var model: = ItemModels.cover()
		stand.add_child(model)
		add_child(stand)
		pieces.append(stand)


func step(delta: float) -> void :
	if game.mode != "play":
		return
	cooldown -= delta
	if cooldown > 0:
		return
	cooldown = 0.8
	var deployed: Array = game.run.get("covers", [])
	for i in range(deployed.size() - 1, -1, -1):
		var entry: Dictionary = deployed[i]
		var at: = Vector3(entry.x, 0, entry.z)
		for zombie in game.zombies:
			if not zombie.dead and zombie.position.distance_to(at) < LoopTuning.COVER_RANGE:
				zombie.snare = 1.0
				entry.hp -= 4
				if entry.hp <= 0:
					break
		if entry.hp <= 0:
			deployed.remove_at(i)
			game.audio.play("barricade_break", at, -5)
			rebuild()
