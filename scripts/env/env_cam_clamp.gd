class_name EnvCamClamp
extends RefCounted










const MASK: = 1

const MARGIN: = 0.25

const MIN_H: = 0.6

const FLOOR_PROBE: = 60.0




static func clamp_pos(space: PhysicsDirectSpaceState3D, want: Vector3, look: Vector3, exclude: Array[RID] = []) -> Vector3:
	var pos: = want
	if space == null:
		return _floor_fallback(pos, look)

	if look.distance_to(pos) > 0.01:
		var q: = PhysicsRayQueryParameters3D.create(look, pos, MASK, exclude)
		var hit: = space.intersect_ray(q)
		if not hit.is_empty():
			var back: Vector3 = (look - pos).normalized()
			pos = (hit.position as Vector3) + back * MARGIN

	var top: = Vector3(pos.x, maxf(pos.y, look.y) + 0.1, pos.z)
	var q2: = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * FLOOR_PROBE, MASK, exclude)
	var floor_hit: = space.intersect_ray(q2)
	if not floor_hit.is_empty():
		pos.y = maxf(pos.y, (floor_hit.position as Vector3).y + MIN_H)
	else:
		pos = _floor_fallback(pos, look)
	return _water(pos, look)




static func _floor_fallback(pos: Vector3, look: Vector3) -> Vector3:
	var lowest: = minf(0.0, look.y - 1.0) + MIN_H
	pos.y = maxf(pos.y, lowest)
	return _water(pos, look)



static func _water(pos: Vector3, look: Vector3) -> Vector3:
	if look.y > EnvWater.SURFACE_Y and EnvWater.depth_at(pos) > 0.0:
		pos.y = maxf(pos.y, EnvWater.SURFACE_Y + MIN_H)
	return pos



static func apply(game: Node) -> void :
	var cam: Camera3D = game.camera
	if cam == null or not cam.is_inside_tree():
		return
	var ex: Array[RID] = []
	if game.player and game.player is CollisionObject3D:
		ex.append((game.player as CollisionObject3D).get_rid())
	var space: = cam.get_world_3d().direct_space_state if cam.get_world_3d() else null
	cam.global_position = clamp_pos(space, cam.global_position, game.cam_look, ex)
