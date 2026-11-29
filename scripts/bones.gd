extends RefCounted





const MAP: = {
	"Hips": "Hips", 
	"Spine": "Spine", 
	"Spine1": "Chest", 
	"Spine2": "UpperChest", 
	"Neck": "Neck", 
	"Head": "Head", 
	"LeftShoulder": "LeftShoulder", 
	"LeftArm": "LeftUpperArm", 
	"LeftForeArm": "LeftLowerArm", 
	"LeftHand": "LeftHand", 
	"LeftHandMiddle1": "LeftMiddleProximal", 
	"LeftUpLeg": "LeftUpperLeg", 
	"LeftLeg": "LeftLowerLeg", 
	"LeftFoot": "LeftFoot", 
	"LeftToeBase": "LeftToes", 
	"RightShoulder": "RightShoulder", 
	"RightArm": "RightUpperArm", 
	"RightForeArm": "RightLowerArm", 
	"RightHand": "RightHand", 
	"RightHandMiddle1": "RightMiddleProximal", 
	"RightUpLeg": "RightUpperLeg", 
	"RightLeg": "RightLowerLeg", 
	"RightFoot": "RightFoot", 
	"RightToeBase": "RightToes", 
}


static func rig(role: String) -> String:
	assert (MAP.has(role), "no bone for role " + role)
	return MAP[role]


# Role (Mixamo short name) -> bone index. Retargeted rigs use the humanoid
# profile name; the Ch01 / Ch02 / character.fbx rigs keep Mixamo names with a
# "mixamorig_", "mixamorig12_" or "mixamorig:" prefix. Returns -1 if absent.
static func find(sk: Skeleton3D, role: String) -> int:
	var i: = sk.find_bone(rig(role))
	if i >= 0:
		return i
	for b in sk.get_bone_count():
		var n: = sk.get_bone_name(b)
		if n.begins_with("mixamorig") and (n.ends_with("_" + role) or n.ends_with(":" + role)):
			return b
	return -1
