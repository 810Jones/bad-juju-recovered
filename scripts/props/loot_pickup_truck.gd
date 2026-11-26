extends LootMarker






const VARIANT_COUNT: = 3
const PAINT: = [Color("6a3a32"), Color("3d4a3a"), Color("8a8680")]
const MODEL: = "car/truck"
const TIRE: = "car/debris-tire"

const LENGTH: = 5.0

@export_range(0, 2) var variant: = 0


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
	var mi: = LootPropKit.add_env_model(body, MODEL, PAINT[v], LENGTH)
	if v == 2:
		var tire: = LootPropKit.add_env_model(body, TIRE, Color("2a2a2a"), 0.0)
		if tire:
			tire.rotation = Vector3(PI * 0.5, 0.3, 0.15)
			tire.position = Vector3(-1.7, 0.15, 1.8)
	if v == 0:
		body.rotation = Vector3(0, 0, 0.07)
	elif v == 1:
		body.rotation = Vector3(0.04, -0.12, -0.05)
	else:
		body.rotation = Vector3(0.02, 0.38, 0.04)
	LootPropKit.sit_on_ground(body)
	if mi:
		LootPropKit.add_model_body(body, mi)
