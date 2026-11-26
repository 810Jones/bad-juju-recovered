class_name MenuCull
extends RefCounted








const MARGIN: = 1.0


var _changed: Array = []

var _lights: Array[Light3D] = []
var active: = false





static func outside(aabb: AABB, ap: Dictionary, cam_box: AABB) -> bool:
	if aabb.position.x <= ap.x:
		return false
	var t0: float = aabb.position.x - ap.x
	var t1: float = aabb.end.x - ap.x
	var d0: float = ap.x - cam_box.end.x
	var d1: float = ap.x - cam_box.position.x
	if _off_axis(aabb.position.z, aabb.end.z, ap.z0, ap.z1, cam_box.position.z, cam_box.end.z, d0, d1, t0, t1):
		return true
	return _off_axis(aabb.position.y, aabb.end.y, ap.y0, ap.y1, cam_box.position.y, cam_box.end.y, d0, d1, t0, t1)





static func _off_axis(lo: float, hi: float, a0: float, a1: float, c0: float, c1: float, d0: float, d1: float, t0: float, t1: float) -> bool:
	var up: = a1 - c0
	var s_hi: = up / (d0 if up >= 0.0 else d1)
	var down: = a0 - c1
	var s_lo: = down / (d0 if down <= 0.0 else d1)
	var reach_hi: = a1 + maxf(s_hi * t0, s_hi * t1)
	var reach_lo: = a0 + minf(s_lo * t0, s_lo * t1)
	return lo > reach_hi or hi < reach_lo


func apply(root: Node, ap: Dictionary, cam_box: AABB) -> void :
	restore()
	active = true
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var aabb: = (mi.global_transform * mi.get_aabb()).grow(MARGIN)
		if not outside(aabb, ap, cam_box):
			continue
		match mi.cast_shadow:
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				_changed.append([mi, mi.cast_shadow, mi.layers])
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:

				_changed.append([mi, mi.cast_shadow, mi.layers])
				mi.layers = 0
	for light: Light3D in root.find_children("*", "Light3D", true, false):
		if light is DirectionalLight3D or not light.visible:
			continue
		var r: float = light.omni_range if light is OmniLight3D else light.spot_range
		var reach: = AABB(light.global_position - Vector3.ONE * r, Vector3.ONE * r * 2.0)
		if outside(reach, ap, cam_box):
			light.visible = false
			_lights.append(light)


func restore() -> void :
	for entry in _changed:

		var obj: Variant = entry[0]
		if is_instance_valid(obj):
			var mi: = obj as MeshInstance3D
			mi.cast_shadow = entry[1]
			mi.layers = entry[2]
	_changed.clear()
	for i in _lights.size():
		var l: Variant = _lights[i]
		if is_instance_valid(l):
			(l as Light3D).visible = true
	_lights.clear()
	active = false
