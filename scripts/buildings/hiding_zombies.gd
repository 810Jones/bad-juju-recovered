class_name HidingZombies
extends RefCounted






const WAKE_NEAR: = 3.0
const WAKE_IN_BUILDING: = 8.0


var game

var sleepers: Array[Dictionary] = []
var _run: Dictionary = {}
var _day: = -1


func update(_delta: float) -> void :
	if game.mode != "play" or game.run.is_empty():
		if not sleepers.is_empty():
			clear()
		_run = {}
		return
	if not is_same(game.run, _run) or int(game.run.day) != _day:
		_populate()
	var pp: Vector3 = game.player.position
	var inside: String = game.world.building_at(pp)
	for i in range(sleepers.size() - 1, -1, -1):
		var s: Dictionary = sleepers[i]
		var z: Zombie = s.zombie

		if z.dead:
			game.zombies.append(z)
			sleepers.remove_at(i)
			continue
		var d: = Vector2(pp.x - z.position.x, pp.z - z.position.z).length()
		if d < WAKE_NEAR or (d < WAKE_IN_BUILDING and inside == s.building):
			_wake(z)
			sleepers.remove_at(i)


func clear() -> void :
	for s in sleepers:
		if is_instance_valid(s.zombie):
			s.zombie.queue_free()
	sleepers.clear()


func _populate() -> void :
	clear()
	_run = game.run
	_day = int(game.run.day)
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash("hiders:%d" % _day)
	for spot in game.world.get_hiding_spots(_day):
		var z: = Zombie.new()
		game.add_child(z)
		z.init_zombie(_pick_type(rng), _day, game.skins)
		z.hp = Difficulty.zombie_hp(z.hp, _run)
		z.position = spot.pos
		z.rotation.y = spot.rot_y
		_lie_down(z)
		sleepers.append({"zombie": z, "building": spot.building})
	print("hiders: day %d, %d lying in back rooms" % [_day, sleepers.size()])





func _lie_down(z: Zombie) -> void :
	z.body.hold_frame("standup", 0.0)



func _pick_type(rng: RandomNumberGenerator) -> String:
	var roll: = rng.randf()
	if _day >= 5 and roll < 0.15:
		return "brute"
	if _day >= 3 and roll < 0.4:
		return "runner"
	return "walker"


func _wake(z: Zombie) -> void :
	print("hiders: %s woke at %s" % [z.type, z.position])
	z.set_meta("nest", true)
	z.play_once("standup", 1.6)
	game.audio.play("zombie_groan", z.position + Vector3.UP, 2.0, 0.1)
	game.zombies.append(z)
