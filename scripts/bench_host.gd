


class_name BenchHost
extends Object


static func workbench_in_range(bench: Node3D, actor_pos: Vector3) -> bool:
	if bench == null or not is_instance_valid(bench):
		return false
	if bench.has_method("near"):
		return bool(bench.near(actor_pos))
	return Vector2(actor_pos.x - bench.position.x, actor_pos.z - bench.position.z).length() < WorkbenchStation.USE_RANGE


static func cover_at(who: Node3D) -> Vector3:
	var yaw: = 0.0
	if who:
		yaw = who.rotation.y
	var fwd: = Vector3(sin(yaw), 0, cos(yaw))
	var origin: = who.position if who else Vector3.ZERO
	return origin + fwd * 2.0


static func place_cover(run: Dictionary, who: Node3D, at: Variant = null) -> String:
	if Carry.count(run, "cover") <= 0:
		return "No cover to place"
	if who == null:
		return "No one to place cover"
	return DeployableCover.place(run, at if at is Vector3 else cover_at(who))


static func craft(run: Dictionary, output: String, bench: Node3D, actor_pos: Vector3) -> String:
	if not workbench_in_range(bench, actor_pos):
		return "Too far from the workbench"
	return Crafting.craft(run, output)
