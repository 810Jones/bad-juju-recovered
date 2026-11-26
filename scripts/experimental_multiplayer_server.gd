extends Node3D


var peer: = ENetMultiplayerPeer.new()
var players: Dictionary = {}
var zombies: Array[Zombie] = []
var inputs: = 0
var snapshots: = 0
var sim_ticks: = 0
var network_map: RID
var snapshot_timer: = 0.0

func start(port: int) -> Error:
	peer.set_bind_ip("127.0.0.1")
	var result: = peer.create_server(port, 32)
	if result != OK:
		return result
	peer.peer_connected.connect(_joined)
	peer.peer_disconnected.connect(_left)
	network_map = get_world_3d().navigation_map
	for entry in [["walker", 36], ["runner", 14], ["brute", 6], ["spitter", 5], ["runner", 6], ["boss", 1]]:
		for i in entry[1]:
			var z: = Zombie.new()
			z.type = entry[0]
			z.t = Zombie.TYPES[z.type]
			add_child(z)
			z.position = Vector3(cos(i * 13.0) * 35.0, 0, sin(i * 13.0) * 35.0)
			zombies.append(z)
	return OK

func _joined(id: int) -> void :
	var player: = Player.new()
	add_child(player)
	player.position = Vector3(cos(id) * 15.0, 0, sin(id) * 15.0)
	players[id] = {"node": player, "input": Vector2.ZERO}

func _left(id: int) -> void :
	if players.has(id):
		players[id].node.queue_free()
		players.erase(id)

func _physics_process(delta: float) -> void :
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.poll()
	while peer.get_available_packet_count() > 0:
		var id: = peer.get_packet_peer()
		var packet: = peer.get_packet()
		var value: Variant = bytes_to_var(packet)
		if players.has(id) and value is Vector2 and is_finite(value.x) and is_finite(value.y):
			players[id].input = value.limit_length(1.0)
			inputs += 1
	for state in players.values():
		state.node.move(state.input, delta)
	if not players.is_empty():
		for zombie in zombies:
			var nearest: Player
			var nearest_dist: = INF
			for state in players.values():
				var candidate: Player = state.node
				var distance: = zombie.position.distance_squared_to(candidate.position)
				if distance < nearest_dist:
					nearest_dist = distance
					nearest = candidate
			if nearest:
				zombie.steer(nearest.position, delta, network_map)
	sim_ticks += 1
	snapshot_timer += delta
	if snapshot_timer >= 0.1 and not players.is_empty():
		snapshot_timer = 0.0
		var snapshot: = {"players": {}, "zombies": []}
		for id in players:
			snapshot.players[id] = players[id].node.position
		for z in zombies:
			snapshot.zombies.append(z.position)
		peer.set_target_peer(0)
		peer.put_packet(var_to_bytes(snapshot))
		snapshots += 1

func stop() -> void :
	peer.close()
