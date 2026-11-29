class_name Wardrobe
extends RefCounted




const DIR: = "res://assets/chars/survivor/"
const SHADER: = preload("res://assets/chars/survivor/survivor.gdshader")
const CUTOUT: = preload("res://assets/chars/survivor/survivor_cutout.gdshader")
const BUZZ: = preload("res://assets/chars/survivor/survivor_buzz.gdshader")
const REFS: JSON = preload("res://assets/chars/survivor/refs.json")

const MODELS: = ["survivor_m", "survivor_f"]
const HEIGHTS: = {"survivor_m": 1.8, "survivor_f": 1.68, "agent_jones": 1.8}
const TONES: = [Color("f6d5bc"), Color("e9b993"), Color("cf9366"), Color("a86f45"), Color("764a2c"), Color("4b2e1c")]
const HAIR_COLORS: = [Color("1c1311"), Color("4b2d1b"), Color("8b5a2b"), Color("d1a24f"), Color("8d221c"), Color("bdbdbd")]
const EYE_COLORS: = [Color("3b2a1a"), Color("2f5f93"), Color("3f7d3c"), Color("7b7b7b")]
const SHIRT_COLORS: = [Color("ffffff"), Color("d9432f"), Color("2f6fb5"), Color("3d8b4a"), Color("2b2b2b"), Color("c9a227")]
const PANTS_COLORS: = [Color("38547a"), Color("2b2b2b"), Color("7a6a4f"), Color("6b2f2f")]



const FIELDS: = [["body", "Body"], ["tone", "Skin"], ["hair", "Hair"], ["eyes", "Eyes"]]
const COUNTS: = {"body": 2, "tone": 6, "hair": 4, "hair_color": 6, "eyes": 4, "shirt_color": 6, "pants_color": 4}
const BODY_NAMES: = ["Man", "Woman"]
const HAIR_NAMES: = ["Short", "Buzz cut", "Bob", "Bald"]
const HAIR_PARTS: = ["hair_short", "hair_buzz", "hair_bob", ""]
const PLAIN_PARTS: = ["body", "eyes", "brows", "lashes", "teeth", "outfit", "shoes"]
const CUTOUT_PARTS: = ["brows", "lashes", "hair_short", "hair_bob"]


static func default_look() -> Dictionary:
	return {"body": 0, "tone": 1, "hair": 0, "hair_color": 1, "eyes": 0, "shirt_color": 0, "pants_color": 0}


static func normalize(look: Variant) -> Dictionary:
	var out: = default_look()
	if typeof(look) == TYPE_DICTIONARY:
		for k in COUNTS:
			out[k] = posmod(int(look.get(k, out[k])), COUNTS[k])

		if look.get("shirt_tint") is Color:
			out.shirt_tint = look.shirt_tint
	return out


static func step(look: Dictionary, field: String, dir: int) -> Dictionary:
	var out: = normalize(look)
	out[field] = posmod(out[field] + dir, COUNTS[field])
	return out


static func value_text(look: Dictionary, field: String) -> String:
	var v: int = look[field]
	match field:
		"body":
			return BODY_NAMES[v]
		"hair":
			return HAIR_NAMES[v]
	return "%d / %d" % [v + 1, COUNTS[field]]


static func swatch(look: Dictionary, field: String) -> Variant:
	var v: int = look[field]
	match field:
		"tone":
			return TONES[v]
		"hair_color":
			return HAIR_COLORS[v]
		"eyes":
			return EYE_COLORS[v]
		"shirt_color":
			return SHIRT_COLORS[v]
		"pants_color":
			return PANTS_COLORS[v]
	return null


static func model_key(look: Dictionary) -> String:
	return MODELS[look.body]



static func parts(look: Dictionary) -> Array:
	var out: = PLAIN_PARTS.duplicate()
	if HAIR_PARTS[look.hair] != "":
		out.append(HAIR_PARTS[look.hair])
	return out


static func material(part: String, look: Dictionary) -> ShaderMaterial:
	var sex: String = ["m", "f"][look.body]
	var refs: Dictionary = REFS.data[sex].get(part, {})
	var m: = ShaderMaterial.new()
	m.shader = BUZZ if part == "hair_buzz" else (CUTOUT if part in CUTOUT_PARTS else SHADER)
	if part != "hair_buzz":
		m.set_shader_parameter("albedo_tex", load("%s%s_%s_color.png" % [DIR, sex, part]))
	var normal: = "%s%s_%s_normal.png" % [DIR, sex, part]
	if ResourceLoader.exists(normal):
		m.set_shader_parameter("normal_tex", load(normal))
		m.set_shader_parameter("use_normal", true)
	var tint: = Color.WHITE
	var ref: = Vector3.ONE
	match part:
		"body":
			tint = TONES[look.tone]
			ref = _ref(refs.all)
		"brows", "hair_short", "hair_bob", "hair_buzz":
			tint = HAIR_COLORS[look.hair_color]
			ref = Vector3.ONE if part == "hair_buzz" else _ref(refs.all)
		"eyes":
			m.set_shader_parameter("mode", 1)
			tint = EYE_COLORS[look.eyes]
			ref = _ref(refs.iris)
		"outfit":
			m.set_shader_parameter("mode", 2)
			tint = look.get("shirt_tint", SHIRT_COLORS[look.shirt_color])
			ref = _ref(refs.shirt)
			m.set_shader_parameter("tint2", _v(PANTS_COLORS[look.pants_color]))
			m.set_shader_parameter("tint2_ref", _ref(refs.pants))
	if part == "lashes" or part == "teeth" or part == "shoes":
		m.set_shader_parameter("tint", Vector3.ONE)
		m.set_shader_parameter("tint_ref", Vector3.ONE)
	else:
		m.set_shader_parameter("tint", _v(tint))
		m.set_shader_parameter("tint_ref", ref)
	return m



static func _v(c: Color) -> Vector3:
	var l: = c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _ref(rgb: Array) -> Vector3:
	return Vector3(rgb[0], rgb[1], rgb[2])
