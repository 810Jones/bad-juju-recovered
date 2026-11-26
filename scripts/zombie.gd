class_name Zombie
extends Node3D

const Bones: = preload("res://scripts/bones.gd")
const TYPES: = {
	"walker": {"speed": 1.1, "player_dmg": 8, "height": 1.8, "models": ["zombie_walker_gaunt"], "tint": Color(1, 1, 1)}, 
	"runner": {"speed": 2.8, "player_dmg": 5, "height": 1.7, "models": ["zombie_runner_lean"], "tint": Color("d8e0c8")}, 
	"brute": {"speed": 0.8, "player_dmg": 20, "height": 2.3, "models": ["zombie_brute_heavy"], "tint": Color("c89a9a")}, 
	"spitter": {"speed": 1.2, "player_dmg": 5, "height": 1.7, "models": ["zombie_spitter_bloat"], "tint": Color(1, 1, 1)}, 
	"boss": {"speed": 0.7, "player_dmg": 40, "height": 3.4, "models": ["zombie_boss_titan"], "tint": Color(1, 1, 1)}, 

	"rat": {"speed": 3.0, "player_dmg": 1, "height": 0.4, "models": ["rat"], "tint": Color(1, 1, 1), "pest": true}, 
	"bird": {"speed": 2.4, "player_dmg": 2, "height": 1.5, "models": ["bird"], "tint": Color(1, 1, 1), "pest": true}, 
}
const HIT_LAYER: = 2

var type: = "walker"
var t: Dictionary
var hp: = 1
var attack_cd: = 0.0
var dead: = false
var dead_time: = 0.0
var flash: = 0.0
var hitbox: StaticBody3D
var body: MixamoCharacter
var model: Node3D
var path: PackedVector3Array = []
var path_i: = 0
var path_timer: = 0.0
var _one_shot: = false
var snare: = 0.0

var stagger: = 0.0
var windup_t: = 0.0
var attack_ring: MeshInstance3D

var net_clip: = "walk"
var net_rate: = 1.0
var net_seq: = 0

const WATER_POLL: = 0.25
var _water_depth: = 0.0
var _water_at: = -1.0
var _bang_until: = 0


var crawler: = false
var screamer: = false
var max_hp: = 0



const STUMBLE_SECONDS: = 1.4
const TRIP_MIN_GAP: = 25.0
const TRIP_CHANCE_PER_S: = 0.02
var stumble_t: = 0.0
var _trip_gap: = TRIP_MIN_GAP


static func hp_for(zombie_type: String, day: int) -> int:
	match zombie_type:

		"runner":
			return 3 + day / 4
		"brute":
			return 20 + 2 * day
		"spitter":
			return 8 + day / 2
		"boss":
			return 150 + 8 * day
		"rat", "bird":
			return 1
	return 5 + day / 2


func init_zombie(zombie_type: String, day: int, _skins: Dictionary = {}, model_key: = "") -> void :
	type = zombie_type
	t = TYPES[type]
	hp = hp_for(type, day)
	body = PestBody.new() if t.get("pest", false) else MixamoCharacter.new()
	add_child(body)
	var models: Array = t.models
	body.setup(model_key if model_key != "" else models.pick_random(), t.height)
	model = body.model
	if t.tint != Color(1, 1, 1):
		body.set_tint(t.tint)
	hitbox = StaticBody3D.new()
	hitbox.collision_layer = HIT_LAYER
	hitbox.collision_mask = 0
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(0.6, 1.0, 0.6) * t.height
	shape.shape = box
	shape.position.y = 0.52 * t.height
	hitbox.add_child(shape)
	hitbox.set_meta("zombie", self)
	add_child(hitbox)
	path_timer = randf() * 0.5
	play("walk", t.speed / 1.1)



func impact_point() -> Vector3:
	if crawler:
		return to_global(Vector3(0, float(t.get("height", 1.8)) * 0.22, 0))
	if body and body.skeleton:
		var sk: = body.skeleton
		var chest: = Bones.find(sk, "Spine2")
		if chest >= 0:
			return sk.to_global(sk.get_bone_global_pose(chest).origin)
	return to_global(Vector3(0, float(t.get("height", 1.8)) * 0.65, 0))



func anim_seed() -> int:
	return int(get_meta("coop_id")) if has_meta("coop_id") else get_instance_id()






func play(anim_name: String, speed: = 1.0) -> void :
	if _one_shot and not body.is_done():
		return
	_one_shot = false
	var role: = anim_name
	var rate: = speed
	if _roles_on() and crawler and anim_name in ["walk", "run"]:

		role = _has("crawl", anim_name)
		var ground_c: = speed * 1.1
		rate = AnimRoles.match_rate(ground_c, Creatures.CRAWL_SPEED) if ground_c > 0.01 else 0.0
		net_clip = role
		net_rate = rate
		body.play(role, rate)
		return
	if _roles_on() and anim_name in ["walk", "run"]:
		var ground: = speed * 1.1
		var kind: = AnimRoles.kind_for((body as MixamoCharacter).model_key)
		if ground <= 0.01:
			role = _has("idle", anim_name)
			rate = 1.0
		else:
			role = _has("run" if ground > 2.0 else AnimRoles.walk_role(anim_seed()), anim_name)
			if stumble_t > 0.0:
				role = _has("walk_b", role)

		var wr: = _water_role()
		if wr != "":
			role = _has(wr, role)
		if ground > 0.01:
			var a: Animation = body.anim.get_animation(role) if body.anim.has_animation(role) else null
			rate = AnimRoles.match_rate(ground, AnimRoles.authored_speed(kind, role, a, float(t.get("height", 1.8))))
		else:
			rate = 1.0
		_water_offset(role)
	net_clip = role
	net_rate = rate
	body.play(role, rate)


func play_once(anim_name: String, speed: = 1.0) -> void :
	_one_shot = true
	var role: = anim_name
	if _roles_on():
		match anim_name:
			"death":
				role = _has(AnimRoles.death_role(anim_seed()), anim_name)
			"hit":
				role = _has(["hit", "hit_b"][AnimRoles.variant(anim_seed() + net_seq, 2)], anim_name)
			"attack":
				if type == "brute":

					role = _has(["grab", "shove"][AnimRoles.variant(anim_seed() + net_seq, 2)], anim_name)
				else:
					role = _has(["attack", "attack_b", "bite"][AnimRoles.variant(anim_seed() + net_seq, 3)], anim_name)
	net_clip = role
	net_rate = speed
	net_seq = (net_seq + 1) & 255
	body.play_once(role, speed)



func _roles_on() -> bool:
	return body is MixamoCharacter and not t.get("pest", false)



func _has(role: String, fallback: String) -> String:
	if body is MixamoCharacter and not (body as MixamoCharacter).animating:
		return role
	return role if body.anim.has_animation(role) else fallback


func _depth() -> float:
	var now: = Time.get_ticks_msec() / 1000.0
	if _water_at < 0.0 or now - _water_at >= WATER_POLL:
		_water_at = now
		_water_depth = WaterQuery.depth_at(get_tree(), global_position) if is_inside_tree() else 0.0
	return _water_depth


func _water_role() -> String:
	var d: = _depth()
	if d >= EnvWater.SWIM_DEPTH:
		return "swim"
	if d >= AnimRoles.WADE_DEPTH:
		return "wade"
	return ""



func _water_offset(clip: String) -> void :
	if body == null:
		return
	match clip:
		"swim":
			body.position.y = - float(t.get("height", 1.8)) * 0.62
		"wade":
			body.position.y = - minf(_depth(), EnvWater.SWIM_DEPTH) * 0.35
		_:
			body.position.y = 0.0


func net_bytes() -> PackedByteArray:
	return AnimNet.pack_zombie(net_clip, AnimRoles.variant(anim_seed(), 3), net_rate, net_seq)



func apply_net(b: PackedByteArray, at: = 0) -> void :
	var st: = AnimNet.unpack_zombie(b, at)
	if st.is_empty() or dead:
		return
	var clip: String = st.clip
	if int(st.seq) != net_seq:
		net_seq = int(st.seq)
		if not clip in AnimNet.ZLOOPS:
			_one_shot = true
			net_clip = clip
			body.play_once(clip, maxf(0.1, float(st.rate)))
			return
	if _one_shot and not body.is_done():
		return
	_one_shot = false
	net_clip = clip
	net_rate = float(st.rate)
	if _roles_on():
		_water_offset(clip)
	body.play(clip, maxf(0.05, net_rate))



func kill_net() -> void :
	if dead:
		return
	kill()



func steer(target: Vector3, delta: float, nav_map: RID) -> float:
	path_timer -= delta
	if path_timer <= 0 or path.is_empty():
		path_timer = 0.5 + randf() * 0.2
		path = NavigationServer3D.map_get_path(nav_map, position, target, true)
		path_i = 1 if path.size() > 1 else 0

		if has_meta("guard_box"):
			path = PackedVector3Array([position, target])
			path_i = 1
	var to: = target - position
	to.y = 0
	var next: = target
	if path_i < path.size():
		next = path[path_i]
		if Vector2(next.x, next.z).distance_to(Vector2(position.x, position.z)) < 0.6:
			path_i += 1
			if path_i < path.size():
				next = path[path_i]
	var step: = next - position
	step.y = 0
	if step.length() > 0.01:
		rotation.y = atan2(step.x, step.z)
		position += step.normalized() * minf(t.speed * delta * (0.0 if stagger > 0 else 0.35 if snare > 0 or stumble_t > 0 else 1.0), step.length())
		_maybe_trip(delta)
	if has_meta("guard_box"):
		var gb: AABB = get_meta("guard_box")
		position.x = clampf(position.x, gb.position.x, gb.end.x)
		position.z = clampf(position.z, gb.position.z, gb.end.z)
	return to.length()


func attack() -> void :
	play_once("attack", 1.6)


func bang() -> void :
	play_once("attack", 1.4)


func lunge() -> void :
	attack()



func spit() -> void :
	play_once("spit", 1.0)



func door_break() -> void :
	if dead or not _roles_on():
		return
	var now: = Time.get_ticks_msec()
	if now < _bang_until:
		return
	_bang_until = now + 1600
	play_once("door_break", 1.0)



func climb_window() -> void :
	if dead or not _roles_on():
		return
	play_once("climb_window", 1.0)


func take_hit() -> void :
	flash = 0.12

	if not dead and type == "walker" and not crawler and hp > 0 and max_hp > 0\
	and hp <= ceili(max_hp * Creatures.CRAWL_HP_SHARE) and AnimRoles.variant(anim_seed(), 2) == 0:
		make_crawler()
		return
	if dead:
		return
	var r: = randf()
	if r < 0.4:
		play_once("hit", 1.5)
	elif r < 0.6:
		stumble()



func stumble(seconds: = STUMBLE_SECONDS) -> void :
	if dead or crawler or t.get("pest", false) or type in ["boss", "brute"]:
		return
	stumble_t = maxf(stumble_t, seconds)
	_trip_gap = TRIP_MIN_GAP
	_one_shot = false
	if _roles_on():
		var role: = _has("walk_b", "walk")
		var a: Animation = body.anim.get_animation(role) if body.anim.has_animation(role) else null
		if a:
			body.play(role, 1.0)
			net_clip = role
			net_rate = 1.0



func _maybe_trip(delta: float) -> void :
	if stumble_t > 0.0 or stagger > 0.0 or crawler or type != "walker":
		return
	_trip_gap -= delta
	if _trip_gap <= 0.0 and randf() < TRIP_CHANCE_PER_S * delta:
		stumble()



func make_crawler() -> void :
	if crawler or t.get("pest", false):
		return
	crawler = true
	screamer = false
	t = t.duplicate()
	t["speed"] = Creatures.CRAWL_SPEED
	if hitbox and is_instance_valid(hitbox) and hitbox.get_child_count() > 0:
		var shape: = hitbox.get_child(0) as CollisionShape3D
		var h: = float(t.get("height", 1.8))
		var box: = BoxShape3D.new()
		box.size = Vector3(0.6 * h, Creatures.CRAWL_HITBOX * h, 0.9 * h)
		shape.shape = box
		shape.position.y = 0.5 * Creatures.CRAWL_HITBOX * h
	_one_shot = false
	play("walk", t.speed / 1.1)


func make_screamer() -> void :
	if crawler or t.get("pest", false):
		return
	screamer = true



func scream() -> void :
	if dead:
		return
	play_once("scream", 1.0)



func breach() -> void :
	if dead:
		return
	play_once("door_break", 1.0)
	stagger = maxf(stagger, 1.3)



func climb_in() -> void :
	if dead:
		return
	play_once("climb_window", 1.0)
	stagger = maxf(stagger, 1.6)


func kill() -> void :
	dead = true
	if attack_ring:
		attack_ring.visible = false
	hitbox.queue_free()
	play_once("death", 1.0)



func update_visuals(delta: float) -> bool:
	max_hp = maxi(max_hp, hp)
	snare = maxf(0, snare - delta)
	stagger = maxf(0, stagger - delta)
	stumble_t = maxf(0, stumble_t - delta)
	body.set_emission(Color(0.7, 0, 0) if flash > 0 else Color.BLACK)
	flash -= delta
	if dead:
		dead_time += delta
		if dead_time > 3.2:
			position.y -= delta * 0.5
		return dead_time > 5
	return false


func warn_attack(reach: float, seconds: float) -> void :
	windup_t = seconds
	if attack_ring == null:
		attack_ring = MeshInstance3D.new()
		var ring: = TorusMesh.new()
		ring.inner_radius = reach - 0.09
		ring.outer_radius = reach
		ring.rings = 24
		ring.ring_segments = 6
		attack_ring.mesh = ring
		var warning: = StandardMaterial3D.new()
		warning.albedo_color = Color("d86948")
		warning.roughness = 1.0
		attack_ring.material_override = warning
		attack_ring.position.y = 0.1
		add_child(attack_ring)
	attack_ring.visible = true
	play_once("attack", 0.7 if type in ["brute", "boss"] else 1.3)
