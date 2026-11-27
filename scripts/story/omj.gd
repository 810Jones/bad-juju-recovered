class_name Omj
extends RefCounted






const NAME: = "Old Man Jones"
const IMMUNE: = true
const REGION: = "forest"



const LOOK: = {"body": 0, "tone": 5, "hair": 0, "hair_color": 5, "eyes": 0, "shirt_color": 4, "pants_color": 2}
const HAIR_WHITE: = Color(0.9, 0.89, 0.86)
const EYES_OLD: = Color(0.36, 0.25, 0.16)
const SPEED: = 0.55
const TALK_RANGE: = 3.0



const CAMP: = Vector3(-206, 0, 3)

const FIRE: = Vector3(-204, 0, 0)

const MENU_CAMP: = Vector3(-235, 0, -140)
const CAMP_RADIUS: = 7.0

const ROUTE: Array[Vector3] = [
	Vector3(-250, 0, -70), Vector3(-300, 0, -70), Vector3(-340, 0, -62), Vector3(-212, 0, -182), 
	Vector3(-110, 0, -181), Vector3(-200, 0, 40), Vector3(-120, 0, 40), Vector3(-60, 0, 38), 
	Vector3(-380, 0, -140), Vector3(-380, 0, 0), 
]
const REST_MIN: = 4.0
const REST_MAX: = 14.0



const VOICE_DIR: = "res://assets/audio/omj/"
const LINES: = {
	"omj_camp_hello": "[placeholder] There you are. Come sit by the fire.", 
	"omj_camp_who": "[placeholder] Folks call me Old Man Jones. That's enough for now.", 
	"omj_camp_where": "[placeholder] Deep in the forest, far from the town. Safer here. For now.", 
	"omj_camp_silent": "[placeholder] Not a talker. That's all right.", 
	"omj_camp_trust": "[placeholder] You'll want to trust somebody out here. Might as well be me.", 
	"omj_camp_thanked": "[placeholder] Don't thank me yet.", 
	"omj_camp_doubted": "[placeholder] Smart. Doubt keeps you breathing.", 
	"omj_camp_end": "[placeholder] Rest up. We've got work to do before the radiation comes.", 
	"omj_wander_0": "[placeholder] Just stretching these old legs.", 
	"omj_wander_1": "[placeholder] They don't bother me. Never have. Don't ask me why.", 
	"omj_wander_2": "[placeholder] Keep moving, young blood.", 



	"omj_wake": "[placeholder] Hey! HEY! Wake up!", 
	"omj_wake_2": "[placeholder] Get up, young blood! They're comin'!", 
	"omj_wake_3": "[placeholder] On your feet. Stay close to me, you hear?", 
	"omj_hud_intro": "", 


	"omj_intro_easy": "[placeholder] Easy now. Easy. You took a hard knock out there.", 
	"omj_intro_name": "[placeholder] My camp. You're safe, for tonight. What do they call you?", 
	"omj_intro_named": "[placeholder] %s. Good. Folks call me Old Man Jones.", 
	"omj_intro_past": "[placeholder] What were you, before all this?", 
	"omj_intro_past_medic": "[placeholder] Good hands. We'll need 'em.", 
	"omj_intro_past_mechanic": "[placeholder] Then you'll keep that machine of ours running.", 
	"omj_intro_past_hunter": "[placeholder] Then you know how to stay quiet in these woods.", 
	"omj_intro_past_forgot": "[placeholder] Maybe that's a mercy.", 
	"omj_intro_watch": "[placeholder] Here. Take my old watch. It'll tell you how you're holding up, and what's coming.", 
	"omj_intro_end": "[placeholder] Dark comes fast out here. Stay close to camp.", 
}




static func age(p: Node) -> void :
	var model: Node = p.get("model")
	if model == null:
		return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or not (mi.material_override is ShaderMaterial):
			continue
		var m: ShaderMaterial = mi.material_override
		match String(mi.name):
			"hair_short", "hair_bob", "brows":
				m.set_shader_parameter("tint", Wardrobe._v(HAIR_WHITE))
				m.set_shader_parameter("roughness", 0.55)
				m.set_shader_parameter("rim_amount", 0.35)
			"hair_buzz":
				m.set_shader_parameter("tint", Wardrobe._v(HAIR_WHITE))
			"body":
				m.set_shader_parameter("age", 1.0)
				m.set_shader_parameter("detail_contrast", 1.5)
				m.set_shader_parameter("roughness", 0.86)
			"eyes":
				m.set_shader_parameter("tint", Wardrobe._v(EYES_OLD))
				m.set_shader_parameter("age", 1.0)


static func voice_path(id: String) -> String:
	return VOICE_DIR + id + ".ogg"


static func has_voice(id: String) -> bool:
	return ResourceLoader.exists(voice_path(id))


static func in_region(p: Vector3) -> bool:
	var r: Rect2 = Expansions.REGIONS[REGION]
	return r.has_point(Vector2(p.x, p.z))


static func next_route_point(rng: RandomNumberGenerator, last: int) -> int:
	var i: = rng.randi_range(0, ROUTE.size() - 1)
	if i == last:
		i = (i + 1) % ROUTE.size()
	return i



static func hurt(_hp: float, _amount: float) -> float:
	return _hp
