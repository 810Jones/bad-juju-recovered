class_name EnvCamClamp
extends RefCounted
# Follow-camera collision. A ray from the head pivot toward the desired eye
# shortens the arm when a tree or other solid is in the way, then a floor
# probe keeps the eye off the ground and out of water.
# The arm never goes below MIN_DIST, so the eye stays outside the body even
# when the hull is pressed into a trunk. apply() writes the target (cam_pos)
# only; the live camera still lerps and must not be teleported.

const MASK: = 1
const MARGIN: = 0.35
const MIN_DIST: = 2.0
const MIN_H: = 0.6
const FLOOR_PROBE: = 60.0
const PIVOT_HEIGHT: = 1.6


static func exclude_actor(node: Node) -> Array[RID]:
	var ex: Array[RID] = []
	if node == null:
		return ex
	if node is CollisionObject3D:
		ex.append((node as CollisionObject3D).get_rid())
	for c in node.find_children("*", "CollisionObject3D", true, false):
		ex.append((c as CollisionObject3D).get_rid())
	return ex


static func clear_arm(space: PhysicsDirectSpaceState3D, pivot: Vector3, want: Vector3, exclude: Array[RID] = []) -> Vector3:
	var dir: Vector3 = want - pivot
	var desired: = dir.length()
	if desired < 0.001:
		return pivot + Vector3(0, 0, MIN_DIST)
	dir /= desired
	if space == null:
		return pivot + dir * maxf(desired, MIN_DIST)
	var q: = PhysicsRayQueryParameters3D.create(pivot, want, MASK, exclude)
	q.collide_with_areas = false
	var hit: = space.intersect_ray(q)
	if hit.is_empty():
		return want
	var hit_dist: = pivot.distance_to(hit.position as Vector3)
	var d: = clampf(hit_dist - MARGIN, MIN_DIST, desired)
	return pivot + dir * d


static func clamp_pos(space: PhysicsDirectSpaceState3D, want: Vector3, look: Vector3, exclude: Array[RID] = [], pivot: Vector3 = Vector3.INF) -> Vector3:
	var origin: Vector3 = look if not pivot.is_finite() else pivot
	var pos: = clear_arm(space, origin, want, exclude)
	if space == null:
		return _floor_fallback(pos, look)
	var top: = Vector3(pos.x, maxf(pos.y, look.y) + 0.1, pos.z)
	var q2: = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * FLOOR_PROBE, MASK, exclude)
	q2.collide_with_areas = false
	var floor_hit: = space.intersect_ray(q2)
	if not floor_hit.is_empty():
		pos.y = maxf(pos.y, (floor_hit.position as Vector3).y + MIN_H)
	else:
		pos = _floor_fallback(pos, look)
	# If the floor lift shortened the arm below MIN_DIST, push back out along the arm.
	var lifted: Vector3 = pos - origin
	if lifted.length() < MIN_DIST - 0.001 and lifted.length() > 0.001:
		pos = origin + lifted.normalized() * MIN_DIST
		pos.y = maxf(pos.y, origin.y - 0.2)
	return _water(pos, look)


static func _floor_fallback(pos: Vector3, look: Vector3) -> Vector3:
	var lowest: = minf(0.0, look.y - 1.0) + MIN_H
	pos.y = maxf(pos.y, lowest)
	return _water(pos, look)


static func _water(pos: Vector3, look: Vector3) -> Vector3:
	if look.y > EnvWater.SURFACE_Y and EnvWater.depth_at(pos) > 0.0:
		pos.y = maxf(pos.y, EnvWater.SURFACE_Y + MIN_H)
	return pos


static func apply(game: Node) -> void:
	# Adjust the follow target only. Never write camera.global_position here;
	# that bypassed the lerp and made the arm snap to 0 and back.
	if game == null or not ("cam_pos" in game):
		return
	var cam: Camera3D = game.get("camera")
	var player: Node = game.get("player")
	var look: Vector3 = game.cam_look
	var pivot: Vector3 = look
	if player and player is Node3D:
		pivot = (player as Node3D).position + Vector3(0, PIVOT_HEIGHT, 0)
	var space: PhysicsDirectSpaceState3D = null
	if cam and cam.is_inside_tree() and cam.get_world_3d():
		space = cam.get_world_3d().direct_space_state
	elif game is Node3D and (game as Node3D).is_inside_tree() and (game as Node3D).get_world_3d():
		space = (game as Node3D).get_world_3d().direct_space_state
	game.cam_pos = clamp_pos(space, game.cam_pos, look, exclude_actor(player), pivot)
