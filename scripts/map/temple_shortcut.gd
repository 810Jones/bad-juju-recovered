class_name TempleShortcut
extends StaticBody3D





signal state_changed(is_open: bool)

var is_open: = false


func open() -> void :
	_set_open(true)


func close() -> void :
	_set_open(false)


func _set_open(v: bool) -> void :
	is_open = v
	for ch in get_children():
		if ch is CollisionShape3D:
			(ch as CollisionShape3D).disabled = v
		elif ch is MeshInstance3D:
			(ch as MeshInstance3D).visible = not v
	state_changed.emit(v)
