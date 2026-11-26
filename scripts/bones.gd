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


static func find(sk: Skeleton3D, role: String) -> int:
	return sk.find_bone(rig(role))
