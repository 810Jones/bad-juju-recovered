extends SceneTree
# Headless proof that the follow arm never collapses to 0 when the pivot is
# pressed against a trunk, including sideways and diagonal-back approaches.

var _fails: = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var world_root: = Node3D.new()
	root.add_child(world_root)
	var trunk: = StaticBody3D.new()
	trunk.name = "Trunk"
	trunk.collision_layer = 1
	trunk.collision_mask = 0
	var cs: = CollisionShape3D.new()
	var cyl: = CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = 4.0
	cs.shape = cyl
	cs.position = Vector3(0, 2, 0)
	trunk.add_child(cs)
	world_root.add_child(trunk)
	var player: = CharacterBody3D.new()
	player.collision_layer = 4
	player.collision_mask = 1
	var pcs: = CollisionShape3D.new()
	var cap: = CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	pcs.shape = cap
	pcs.position = Vector3(0, 0.9, 0)
	player.add_child(pcs)
	world_root.add_child(player)
	await physics_frame
	await physics_frame
	var space: = world_root.get_world_3d().direct_space_state
	if space == null:
		push_error("cam_arm_test: no space")
		quit(1)
		return
	var ex: Array[RID] = EnvCamClamp.exclude_actor(player)
	_case("open", space, Vector3(-8, 1.6, 0), Vector3(-12, 3.4, 4), ex, false)
	# Pressed against the trunk, then the follow eye wants to sit behind the back
	# in the same directions the clip showed: left, down-left, down-right, up-right.
	var dirs: Array[Vector3] = [
		Vector3(-1, 0.4, 0),
		Vector3(-1, 0.4, -1),
		Vector3(1, 0.4, -1),
		Vector3(-1, 0.4, 1),
		Vector3(1, 0.4, 1),
		Vector3(0, 0.4, -1),
		Vector3(-0.4, 0.2, -1),
	]
	for d in dirs:
		var n: Vector3 = d.normalized()
		# Hull pressed into the bark: origin just outside the 0.32 trunk + 0.4 capsule.
		var origin: = n * -(0.32 + 0.4 - 0.02)
		origin.y = 0
		var pivot: = origin + Vector3(0, EnvCamClamp.PIVOT_HEIGHT, 0)
		var want: = pivot + n * 5.5 + Vector3(0, 1.8, 0)
		_case("pressed %s" % d, space, pivot, want, ex, true)
	# A thin sapling-sized trunk still must not zero the arm.
	(cs.shape as CylinderShape3D).radius = 0.08
	await physics_frame
	var pivot2: = Vector3(-0.46, EnvCamClamp.PIVOT_HEIGHT, 0)
	var want2: = pivot2 + Vector3(-4.4, 1.8, 0)
	_case("thin sapling away", space, pivot2, want2, ex, false)
	# Ray crosses the thin stem so it must shorten, but not to 0.
	var want_cross: = Vector3(2.0, 3.4, 0.0)
	_case("thin sapling cross", space, pivot2, want_cross, ex, true)
	if _fails > 0:
		print("cam_arm_test FAILED %d" % _fails)
		quit(1)
	else:
		print("cam_arm_test OK")
		quit(0)


func _case(label: String, space: PhysicsDirectSpaceState3D, pivot: Vector3, want: Vector3, ex: Array[RID], expect_hit: bool) -> void:
	var got: Vector3 = EnvCamClamp.clamp_pos(space, want, pivot, ex, pivot)
	var arm: = pivot.distance_to(got)
	var old: Vector3 = _old_clear(space, pivot, want, ex)
	var old_arm: = pivot.distance_to(old)
	print("cam_arm_test %s arm=%.3f old=%.3f min=%.2f" % [label, arm, old_arm, EnvCamClamp.MIN_DIST])
	if arm < EnvCamClamp.MIN_DIST - 0.02:
		push_error("cam_arm_test %s arm collapsed to %.3f" % [label, arm])
		_fails += 1
	if arm < 0.05:
		push_error("cam_arm_test %s arm was near zero" % label)
		_fails += 1
	if expect_hit and old_arm < 0.6 and arm < EnvCamClamp.MIN_DIST - 0.02:
		push_error("cam_arm_test %s still follows the old zero-length path" % label)
		_fails += 1


func _old_clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, ex: Array[RID]) -> Vector3:
	# The previous ray: on a close hit it returned the hit point (arm ~ 0).
	var q: = PhysicsRayQueryParameters3D.create(from, to, 1, ex)
	q.collide_with_areas = false
	var hit: = space.intersect_ray(q)
	if hit.is_empty():
		return to
	var back: Vector3 = from - hit.position
	if back.length() < 0.05:
		return hit.position
	return hit.position + back.normalized() * 0.4
