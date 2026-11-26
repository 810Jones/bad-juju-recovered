extends Node3D


const ENABLED: = true
const MAX_COUNT: = 3
const COST: = {"wood": 2, "scrap": 1}
var game: Node
var pieces: Array[Node3D] = []
var cooldown: = 0.0

static func place(run: Dictionary, at: Vector3) -> String:
	var deployed: Array = run.get("defenses", [])
	if deployed.size() >= MAX_COUNT:
		return "Three defenses are already standing"
	for entry in deployed:
		if Vector2(at.x, at.z).distance_to(Vector2(entry.x, entry.z)) < 3:
			return "Leave space between defenses"
	for id in COST:
		if Carry.count(run, id) < COST[id]:
			return "Stakes need 2 wood and 1 scrap"
	for id in COST:
		run.items[id] -= COST[id]
		if run.items[id] == 0:
			run.items.erase(id)
	deployed.append({"x": at.x, "z": at.z, "hp": 60.0})
	run.defenses = deployed
	return ""

func rebuild() -> void :
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	for entry in game.run.get("defenses", []):
		var stand: = Node3D.new()
		stand.position = Vector3(entry.x, 0, entry.z)
		var wood: = StandardMaterial3D.new()
		wood.albedo_color = Color("76634a")
		wood.roughness = 1
		var steel: = StandardMaterial3D.new()
		steel.albedo_color = Color("9b9f92")
		steel.roughness = 0.85
		for x in [-0.8, 0.0, 0.8]:
			var stake: = MeshInstance3D.new()
			var shape: = CylinderMesh.new()
			shape.height = 1.4
			shape.top_radius = 0
			shape.bottom_radius = 0.12
			shape.radial_segments = 5
			stake.mesh = shape
			stake.material_override = wood
			stake.position = Vector3(x, 0.62, 0)
			stake.rotation.x = 0.45
			stand.add_child(stake)
		var brace: = MeshInstance3D.new()
		var beam: = BoxMesh.new()
		beam.size = Vector3(2.0, 0.12, 0.12)
		brace.mesh = beam
		brace.material_override = steel
		brace.position.y = 0.5
		stand.add_child(brace)
		add_child(stand)
		pieces.append(stand)

func step(delta: float) -> void :
	if game.mode != "play":
		return
	cooldown -= delta
	if cooldown > 0:
		return
	cooldown = 0.8
	var deployed: Array = game.run.get("defenses", [])
	for i in range(deployed.size() - 1, -1, -1):
		var entry: Dictionary = deployed[i]
		var at: = Vector3(entry.x, 0, entry.z)
		for zombie in game.zombies:
			if not zombie.dead and zombie.position.distance_to(at) < 2.4:
				zombie.snare = 1.0
				entry.hp -= 6
				game._damage_zombie(zombie, 3, zombie.position + Vector3.UP)
				if entry.hp <= 0:
					break
		if entry.hp <= 0:
			deployed.remove_at(i)
			game.audio.play("barricade_break", at, -5)
			rebuild()
