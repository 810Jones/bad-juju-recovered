class_name WorkbenchStation
extends Node3D




const USE_RANGE: = 2.6
const OFFSET: = Vector3(2.6, 0, 1.4)
const OPEN_CATEGORY: = "Upgrades"

var game: Node
var _model: Node3D
var _prompt: Label3D


func setup(g: Node) -> void :
	game = g
	position = g.machine.position + OFFSET
	if _model:
		_model.queue_free()
	_model = ItemModels.workbench()
	add_child(_model)
	_prompt = Label3D.new()
	_prompt.text = "Workbench"
	_prompt.font_size = 32
	_prompt.pixel_size = 0.012
	_prompt.position = Vector3(0, 1.5, 0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.modulate = Color("e8d8b0")
	add_child(_prompt)


func near(p: Vector3) -> bool:
	return Vector2(p.x - position.x, p.z - position.z).length() < USE_RANGE


func interact_text() -> String:
	return "Upgrade at the workbench"
