class_name CreateFraming
extends RefCounted






const LAND_EYE: = Vector3(1.1, 1.35, 2.9)
const LAND_LOOK: = Vector3(0.9, 0.95, 0.0)
const PORTRAIT_DIST: = 5.6
const PORTRAIT_EYE_Y: = 1.6
const PORTRAIT_LOOK_Y: = -0.6




const PORTRAIT_PAN_RIGHT: = -0.095
const PORTRAIT_PAN_Y: = 0.0



static func create_camera(p: Vector3, portrait: bool) -> Array:
	if not portrait:
		return [p + LAND_EYE, p + LAND_LOOK]
	var dir: = Vector3(LAND_EYE.x, 0.0, LAND_EYE.z).normalized()
	var right: = ( - dir).cross(Vector3.UP).normalized()
	var pan: = right * PORTRAIT_PAN_RIGHT + Vector3(0, PORTRAIT_PAN_Y, 0)
	return [p + dir * PORTRAIT_DIST + Vector3(0, PORTRAIT_EYE_Y, 0) + pan, p + Vector3(0, PORTRAIT_LOOK_Y, 0) + pan]


static func is_portrait(view: Vector2) -> bool:
	return view.y > view.x
