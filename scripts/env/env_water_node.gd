class_name EnvWaterNode
extends Node3D






const GROUP: = "water"


func _init() -> void :
	name = "SwampWaterDepth"
	add_to_group(GROUP)
	set_meta("water_depth", EnvWater.SHALLOW_DEPTH)


func depth_at(pos: Vector3) -> float:
	return EnvWater.depth_at(pos)
