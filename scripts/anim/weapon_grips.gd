class_name WeaponGrips
extends RefCounted










const DEFAULT: = {"pos": Vector3(0.0, 0.08, 0.03), "rot": Vector3(0, 0, -90), "support": null}
const GRIPS: = {
	"pistol": {"pos": Vector3(0.0, 0.08, 0.03), "rot": Vector3(-21.1, 57.3, 94.8), "support": null}, 
	"revolver": {"pos": Vector3(0.0, 0.08, 0.03), "rot": Vector3(-21.1, 57.3, 94.8), "support": null}, 
	"rifle": {"pos": Vector3(0.0, 0.09, 0.04), "rot": Vector3(-21.9, 69.6, 75.9), "support": 0.55}, 
	"shotgun": {"pos": Vector3(0.0, 0.09, 0.04), "rot": Vector3(-21.9, 69.6, 75.9), "support": 0.5}, 
	"smg": {"pos": Vector3(0.0, 0.08, 0.03), "rot": Vector3(-21.9, 69.6, 75.9), "support": 0.4}, 
	"melee": {"pos": Vector3(0.0, 0.07, 0.02), "rot": Vector3(0, 0, -90), "support": null}, 
}


static func grip(id: String, kind: String) -> Dictionary:
	if GRIPS.has(id):
		return GRIPS[id]
	if kind == "melee":
		return GRIPS.melee
	return GRIPS.rifle if kind == "gun" else DEFAULT


static func offset(id: String, kind: String, scale: float) -> Transform3D:
	var g: = grip(id, kind)
	var r: Vector3 = g.rot * (PI / 180.0)
	return Transform3D(Basis.from_euler(r), (g.pos as Vector3) * scale)



static func support_local(id: String, kind: String, body_len: float) -> Variant:
	var s: Variant = grip(id, kind).get("support", null)
	if s == null:
		return null
	return Vector3(body_len * float(s), -0.02, 0.0)
