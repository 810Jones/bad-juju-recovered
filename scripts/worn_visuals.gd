class_name WornVisuals
extends Object




const GROUP: = "worn_visuals"
const BONES: = {
	"head": ["Head", "mixamorig:Head", "mixamorig_Head", "head"], 
	"neck": ["Neck", "mixamorig:Neck", "mixamorig_Neck", "neck", "Spine2", "mixamorig:Spine2"], 
	"hands": ["LeftHand", "mixamorig:LeftHand", "mixamorig_LeftHand", "RightHand", "mixamorig:RightHand"], 
	"torso": ["Spine2", "mixamorig:Spine2", "mixamorig_Spine2", "Spine1", "mixamorig:Spine1", "Spine", "mixamorig:Spine"], 
}

const KEY_META: = "worn_visuals_key"
const PART_META: = "worn_visual"

static var run_ctx: Dictionary = {}

static var _owner: WeakRef = null




static func set_run(run: Dictionary, owner: Node = null) -> void :
	run_ctx = run
	if owner != null:
		_owner = weakref(owner)


static func refresh(player: Node) -> void :
	if player == null:
		return
	var sk: = _skeleton(player)
	if sk == null:
		return
	var mine: Node = _owner.get_ref() if _owner != null else null
	if mine != null and player != mine:
		if sk.has_meta(KEY_META):
			_clear(sk)
			sk.remove_meta(KEY_META)
		return
	var worn: Dictionary = run_ctx.get("worn", {})
	var armor: = float(run_ctx.get("armor", 0.0))
	var key: = "%s|%.1f" % [str(worn), armor]
	if str(sk.get_meta(KEY_META, "")) == key:
		return
	sk.set_meta(KEY_META, key)
	_clear(sk)

	var holder: = sk
	if worn.has("head"):
		_attach(sk, holder, "head", _hat(str(worn.head)))
	if worn.has("neck"):
		_attach(sk, holder, "neck", _scarf(str(worn.neck)))
	if worn.has("hands"):
		_attach(sk, holder, "hands", _gloves(str(worn.hands)))
		_attach(sk, holder, "hands_r", _gloves(str(worn.hands)))
	if worn.has("torso"):
		_attach(sk, holder, "torso", _torso(str(worn.torso)))
	if armor > 1.0:
		_attach(sk, holder, "torso", _armor())


static func _skeleton(player: Node) -> Skeleton3D:
	var avatar: Node = player.get("avatar") if "avatar" in player else null
	if avatar == null:
		return null
	var body: Node = avatar.get("body") if "body" in avatar else null
	if body == null:
		return null
	var sk: Variant = body.get("skeleton") if "skeleton" in body else null
	return sk as Skeleton3D


static func _clear(sk: Skeleton3D) -> void :
	for c in sk.get_children():
		if c.has_meta(PART_META):
			sk.remove_child(c)
			c.free()


static func _attach(sk: Skeleton3D, holder: Node, slot: String, mesh: Node3D) -> void :
	var names: Array = BONES.get(slot, BONES.get("torso", []))
	if slot == "hands_r":
		names = ["RightHand", "mixamorig:RightHand", "mixamorig_RightHand"]
	var bone: = -1
	var bone_name: = ""
	for n in names:
		bone = sk.find_bone(n)
		if bone >= 0:
			bone_name = n
			break
	if bone < 0:
		mesh.queue_free()
		return
	var att: = BoneAttachment3D.new()
	att.name = "%s_%s" % [GROUP, slot]
	att.set_meta(PART_META, true)
	holder.add_child(att)
	att.bone_name = bone_name
	att.add_child(mesh)


static func _mat(c: Color, rough: = 0.85) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _box(size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c)
	mi.position = pos
	return mi


static func _hat(id: String) -> Node3D:
	var root: = Node3D.new()
	var color: = Color("c8b58a") if id == "wool_hat" else Color("6b4a32")
	root.add_child(_box(Vector3(0.22, 0.1, 0.22), Vector3(0, 0.12, 0), color))
	root.add_child(_box(Vector3(0.26, 0.03, 0.26), Vector3(0, 0.07, 0.02), color.darkened(0.15)))
	return root


static func _scarf(id: String) -> Node3D:
	var root: = Node3D.new()
	var color: = Color("7a2e28") if id == "scarf" else Color("4a5560")
	root.add_child(_box(Vector3(0.18, 0.08, 0.14), Vector3(0, 0.02, 0), color))
	root.add_child(_box(Vector3(0.06, 0.22, 0.04), Vector3(0.04, -0.12, 0.06), color))
	return root


static func _gloves(id: String) -> Node3D:
	var root: = Node3D.new()
	var color: = Color("4a4036") if id == "gloves" else Color("2e2e2e")
	root.add_child(_box(Vector3(0.07, 0.08, 0.1), Vector3(0, -0.02, 0.02), color))
	return root


static func _torso(id: String) -> Node3D:
	var root: = Node3D.new()
	var color: = Color("5d636b") if id == "hoodie" else Color("7a3b2a")
	var thick: = 0.04 if id == "hoodie" else 0.07
	root.add_child(_box(Vector3(0.38, 0.5, 0.24 + thick), Vector3(0, 0.05, 0), color))
	if id == "hoodie":
		root.add_child(_box(Vector3(0.2, 0.12, 0.16), Vector3(0, 0.28, -0.04), color.darkened(0.1)))
	else:
		root.add_child(_box(Vector3(0.44, 0.16, 0.28), Vector3(0, 0.22, 0), color.darkened(0.12)))
	return root


static func _armor() -> Node3D:
	var root: = Node3D.new()
	var plate: = Color("4b5056")
	root.add_child(_box(Vector3(0.36, 0.38, 0.16), Vector3(0, 0.06, 0.08), plate))
	root.add_child(_box(Vector3(0.12, 0.12, 0.04), Vector3(0, 0.12, 0.16), Color("2f3338")))
	root.add_child(_box(Vector3(0.1, 0.28, 0.12), Vector3(-0.2, 0.04, 0.02), plate))
	root.add_child(_box(Vector3(0.1, 0.28, 0.12), Vector3(0.2, 0.04, 0.02), plate))
	return root
