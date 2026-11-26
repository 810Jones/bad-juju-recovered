extends LootMarker






const VARIANT_COUNT: = 2
const PAINT: = [Color("3a3328"), Color("2a3034")]
const MODEL: = "res://assets/props/models/helicopter.glb"

const LENGTH: = 10.0

@export_range(0, 1) var variant: = 0


func is_full(_day: int) -> bool:
	return searched_day < 0


func _ready() -> void :
	theme = "toolbox"
	super._ready()
	_build()
	if glow:
		glow.position.y = 1.6


func _build() -> void :
	var v: = clampi(variant, 0, VARIANT_COUNT - 1)
	var body: = Node3D.new()
	body.name = "Body"
	add_child(body)
	var mi: = LootPropKit.add_glb_model(body, MODEL, PAINT[v], LENGTH)
	if v == 0:

		body.rotation = Vector3(0.05, 0.25, 1.15)
	else:

		body.rotation = Vector3(0.7, -0.2, 0.08)
	LootPropKit.sit_on_ground(body)
	if mi:
		LootPropKit.add_model_body(body, mi)
