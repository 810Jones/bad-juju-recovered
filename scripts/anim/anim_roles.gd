class_name AnimRoles
extends RefCounted
















const PLAYER: = {
	"idle": {"files": ["idle", "pl_rifle_idle", "idle"], "ph": "idle", "loop": true}, 
	"idle_aim": {"files": ["idle aiming", "idle aiming", "pl_rifle_idle"], "ph": "idle", "loop": true}, 
	"walk": {"files": ["pl_rifle_walk", "walk forward"], "ph": "walk", "loop": true, "speed": 1.4}, 
	"walk_back": {"files": ["pl_walk_back", "walk backward"], "ph": "walk", "ph_speed": -1.0, "loop": true, "speed": 1.4}, 
	"strafe_l": {"files": ["pl_strafe_l", "walk left"], "ph": "strafe", "loop": true, "speed": 1.3}, 
	"strafe_r": {"files": ["pl_strafe_r", "walk right"], "ph": "strafe", "ph_speed": -1.0, "loop": true, "speed": 1.3}, 
	"run": {"files": ["pl_rifle_run", "run forward"], "ph": "run", "loop": true, "speed": 3.6}, 
	"run_back": {"files": ["run backward", "pl_walk_back"], "ph": "run", "ph_speed": -1.0, "loop": true, "speed": 3.2}, 
	"sprint": {"files": ["pl_sprint", "sprint forward"], "ph": "run", "ph_speed": 1.4, "loop": true, "speed": 5.6}, 
	"crouch_idle": {"files": ["idle crouching", "pl_crouch_idle", "idle crouching"], "ph": "crouch_idle", "loop": true}, 
	"crouch_walk": {"files": ["pl_crouch_walk", "walk crouching forward"], "ph": "crouch_walk", "loop": true, "speed": 1.1}, 
	"crouch_back": {"files": ["walk crouching backward", "pl_crouch_walk"], "ph": "crouch_walk", "ph_speed": -1.0, "loop": true, "speed": 1.0}, 
	"jump_up": {"files": ["jump up", "pl_jump"], "ph": "jump"}, 
	"jump_air": {"files": ["jump loop"], "ph": "jump", "loop": true}, 
	"land": {"files": ["jump down"], "ph": "land"}, 
	"fire": {"files": ["firing rifle", "pl_fire_stand"], "ph": "idle", "upper": true}, 
	"fire_crouch": {"files": ["crouch rapid fire", "pl_fire_crouch"], "ph": "idle", "upper": true}, 
	"reload": {"files": ["reloading", "pl_reload"], "ph": "idle", "upper": true}, 
	"draw": {"files": ["rifle pull out", "pl_swap_draw"], "ph": "idle", "upper": true}, 
	"throw": {"files": ["toss grenade", "pl_grenade"], "ph": "idle", "upper": true}, 
	"melee_swing": {"files": ["standing melee attack horizontal", "pl_melee_swing"], "ph": "idle", "upper": true}, 
	"melee_rifle": {"files": ["rifle punch", "pl_melee_rifle"], "ph": "idle", "upper": true}, 
	"hit_front": {"files": ["hit reaction", "pl_hit_front"], "ph": "hit", "upper": true}, 
	"death": {"files": ["death from the front", "pl_death_a", "death from the front"], "ph": "death"}, 
	"death_b": {"files": ["death from the back", "pl_death_b", "death from the back"], "ph": "death_b"}, 
	"death_c": {"files": ["rifle death", "death from right", "pl_death_c", "death from right"], "ph": "death_c"}, 
	"downed_fall": {"files": ["knocked down", "pl_downed_fall"], "ph": "downed_fall"}, 
	"downed": {"files": ["fallen idle", "pl_downed_loop"], "ph": "downed", "loop": true}, 
	"hit_back": {"files": ["rifle hit to back", "pl_hit_back"], "ph": "hit", "upper": true}, 
	"downed_crawl": {"files": ["crawling", "injured crawl", "zombie crawl", "pl_downed_crawl"], "ph": "downed_crawl", "loop": true, "speed": 0.6}, 
	"revive_getup": {"files": ["getting up", "pl_revive_getup"], "ph": "standup"}, 
	"revive_helper": {"files": ["rifle kneel idle", "pl_revive_helper"], "ph": "revive_helper", "loop": true}, 
	"build": {"files": ["kneeling pointing", "pl_build"], "overlay": "build", "ph": "build"}, 
	"terminal": {"files": ["button pushing", "pl_terminal"], "ph": "terminal"}, 
	"swim": {"files": ["swimming", "pl_swim"], "ph": "swim", "loop": true, "speed": 1.6}, 
	"tread": {"files": ["treading water", "pl_tread"], "ph": "tread", "loop": true}, 
	"drown": {"files": ["pl_drown"], "derive": {"from": "treading water", "rate": 1.6, "sink": 0.35}, "ph": "drown", "loop": true}, 
	"emote_wave": {"files": ["waving", "em_wave"], "ph": "wave"}, 
	"emote_cheer": {"files": ["cheering", "em_cheer"], "ph": "cheer"}, 
	"emote_point": {"files": ["pointing", "em_point"], "ph": "point"}, 
	"emote_salute": {"files": ["salute", "em_salute"], "ph": "salute"}, 
	"emote_dance": {"files": ["hip hop dancing", "em_dance"], "ph": "dance"}, 
	"emote_taunt": {"files": ["standing taunt chest thump", "em_taunt"], "ph": "taunt"}, 
	"emote_clap": {"files": ["standing clap", "em_clap"], "ph": "clap"}, 
	"emote_victory": {"files": ["victory", "em_victory"], "ph": "victory"}, 



	"aim_pistol": {"files": ["pistol idle", "pl_pistol_idle"], "ph": "idle", "loop": true},
	"pistol_run": {"files": ["pistol run"], "ph": "run", "loop": true, "speed": 3.2},
	"pistol_back": {"files": ["pistol walk backward"], "ph": "walk", "loop": true, "speed": 1.2},
	"pistol_strafe": {"files": ["pistol strafe"], "ph": "strafe", "loop": true, "speed": 1.2},
	"pistol_strafe_r": {"files": ["pistol strafe"], "ph": "strafe", "loop": true, "speed": 1.2},
	"gesture_nod": {"files": ["head nod yes"], "ph": "idle"},
	"gesture_ack": {"files": ["acknowledging"], "ph": "idle"},
	"gesture_think": {"files": ["thoughtful head shake"], "ph": "idle"},
	"gesture_shake": {"files": ["shaking head no"], "ph": "idle"}, 
	"fire_pistol": {"files": ["shooting pistol", "shooting", "pistol shoot", "pl_pistol_fire"], "ph": "idle", "upper": true}, 
	"reload_pistol": {"files": ["pistol reload", "pl_pistol_reload"], "alias": {"role": "reload", "rate": 1.15}, "ph": "idle", "upper": true}, 
	"aim_pistol_move": {"files": ["pistol walk", "pl_pistol_walk"], "alias": {"role": "aim_pistol"}, "ph": "idle", "loop": true}, 
	"aim_revolver": {"files": ["pistol idle", "pl_revolver_idle"], "ph": "idle", "loop": true}, 
	"fire_revolver": {"files": ["pl_revolver_fire"], "alias": {"role": "fire_pistol", "rate": 0.75}, "ph": "idle", "upper": true}, 
	"reload_revolver": {"files": ["pl_revolver_reload"], "alias": {"role": "reload", "rate": 0.9}, "ph": "idle", "upper": true}, 
	"aim_revolver_move": {"files": ["pistol walk", "pl_revolver_walk"], "alias": {"role": "aim_revolver"}, "ph": "idle", "loop": true}, 
	"aim_shotgun": {"files": ["shotgun idle", "pl_shotgun_idle"], "alias": {"role": "idle_aim"}, "ph": "idle", "loop": true}, 
	"fire_shotgun": {"files": ["shoot shotgun", "pl_shotgun_fire"], "alias": {"role": "fire", "rate": 0.7}, "ph": "idle", "upper": true}, 
	"reload_shotgun": {"files": ["reload shotgun", "pl_shotgun_reload"], "alias": {"role": "reload", "rate": 0.85}, "ph": "idle", "upper": true}, 
	"aim_smg": {"files": ["smg idle", "pl_smg_idle"], "alias": {"role": "idle_aim"}, "ph": "idle", "loop": true}, 
	"fire_smg": {"files": ["smg fire", "pl_smg_fire"], "alias": {"role": "fire", "rate": 1.6}, "ph": "idle", "upper": true}, 
	"reload_smg": {"files": ["smg reload", "pl_smg_reload"], "alias": {"role": "reload", "rate": 1.25}, "ph": "idle", "upper": true}, 
	"aim_rifle": {"files": ["rifle aiming idle", "pl_rifle_aim"], "alias": {"role": "idle_aim"}, "ph": "idle", "loop": true}, 

	"melee_2h": {"files": ["standing melee attack downward", "great sword slash", "pl_melee_2h"], "alias": {"role": "melee_swing", "rate": 0.9}, "ph": "chop"}, 
	"melee_blade": {"files": ["sword and shield slash", "stabbing", "pl_melee_blade"], "ph": "slash", "upper": true}, 

	"use_med": {"files": ["drinking", "pl_use_med"], "ph": "med", "upper": true}, 
	"eat": {"files": ["eating", "drinking", "pl_eat"], "ph": "eat", "upper": true}, 
	"drink": {"files": ["drinking", "pl_drink"], "ph": "drink", "upper": true}, 

	"vault": {"files": ["vault over box", "jumping over", "vault", "pl_vault"], "ground_end": true, "alias": {"role": "jump_up", "rate": 0.9}, "ph": "vault"}, 
	"climb_out": {"files": ["climbing to top", "pl_climb_out"], "ground_end": true, "alias": {"role": "revive_getup", "rate": 1.5}, "ph": "climb_out"}, 
	"gasp": {"files": ["out of breath", "pl_gasp"], "ph": "gasp", "upper": true}, 

	"injured_idle": {"files": ["injured idle", "pl_injured_idle"], "alias": {"role": "idle"}, "ph": "limp_idle", "loop": true}, 
	"injured_walk": {"files": ["injured walk", "pl_injured_walk"], "ph": "limp", "loop": true, "speed": 1.0}, 
	"injured_run": {"files": ["injured run", "pl_injured_run"], "alias": {"role": "injured_walk", "rate": 1.5}, "ph": "limp", "ph_speed": 1.5, "loop": true, "speed": 1.6}, 

	"carry": {"files": ["box idle", "carrying", "pl_carry"], "ph": "carry", "loop": true}, 
	"carry_move": {"files": ["box walk arc", "pl_carry_walk"], "alias": {"role": "carry"}, "ph": "carry", "loop": true}, 
	"drag": {"files": ["pull heavy object", "pulling", "drag body", "pl_drag"], "ph": "drag", "loop": true, "speed": 1.0}, 


	"machine_refuel": {"files": ["pouring", "bartending", "pl_machine_refuel"], "ph": "refuel"}, 


	"talk": {"files": ["talking", "pl_talk"], "ph": "idle", "loop": true}, 
	"yell": {"files": ["yelling", "pl_yell"], "ph": "idle", "loop": true}, 

	"bat_idle": {"files": ["baseball idle"], "alias": {"role": "idle"}, "ph": "idle", "loop": true}, 
	"bat_swing": {"files": ["baseball hit"], "alias": {"role": "melee_swing"}, "ph": "idle", "upper": true}, 
	"omj_idle": {"files": ["old man idle"], "alias": {"role": "idle"}, "ph": "idle", "loop": true}, 
	"omj_walk": {"files": ["old man walk"], "alias": {"role": "walk"}, "ph": "walk", "loop": true, "speed": 1.0}, 
	"pickup": {"files": ["picking up"], "ph": "idle"}, 
	"give": {"files": ["picking up (end held)"], "ph": "idle"}, 
}

const ZOMBIE: = {
	"idle": {"files": ["zombie idle", "zb_idle", "zb_idle_b"], "ph": "idle", "loop": true}, 
	"walk": {"files": ["zombie walk", "zb_walk_a"], "ph": "walk", "loop": true, "speed": 1.1}, 
	"walk_b": {"files": ["zombie stumbling", "zb_walk_b"], "ph": "walk", "ph_speed": 0.9, "loop": true, "speed": 1.0}, 
	"walk_c": {"files": ["injured walk", "zb_walk_c"], "ph": "walk", "ph_speed": 1.1, "loop": true, "speed": 1.2}, 
	"run": {"files": ["zombie running", "zb_run"], "ph": "run", "loop": true, "speed": 3.0}, 
	"crawl": {"files": ["zombie crawl", "running crawl", "zb_crawl"], "ph": "walk", "loop": true, "speed": 0.5}, 
	"attack": {"files": ["zombie attack", "zb_attack"], "ph": "attack"}, 
	"attack_b": {"files": ["zombie punching", "zb_punch"], "ph": "attack"}, 
	"bite": {"files": ["zombie biting", "zb_bite"], "ph": "headbutt"}, 
	"kick": {"files": ["zombie kicking", "zb_kick"], "ph": "kick"}, 
	"headbutt": {"files": ["zombie headbutt", "zb_headbutt", "zb_bite"], "ph": "headbutt"}, 
	"scream": {"files": ["zombie scream", "zb_scream"], "ph": "scream"}, 
	"hit": {"files": ["zombie reaction hit", "zb_hit"], "ph": "hit"}, 
	"hit_b": {"files": ["big hit to head", "zb_hit"], "ph": "hit"}, 
	"transition": {"files": ["zombie transition", "zb_transition"], "ph": "transition"}, 
	"standup": {"files": ["zombie stand up", "zb_standup"], "ph": "standup"}, 
	"death": {"files": ["zombie death", "zb_death_a"], "ph": "death"}, 
	"death_b": {"files": ["zombie dying", "zb_death_b"], "ph": "death_b"}, 
	"death_c": {"files": ["falling back death", "zb_death_c"], "ph": "death_c"}, 
	"bang": {"files": ["zombie punching", "zb_attack"], "ph": "attack"}, 


	"wade": {"files": ["zombie wade", "zb_wade"], "alias": {"role": "walk_b", "rate": 0.7}, "ph": "wade", "loop": true, "speed": 0.7}, 
	"swim": {"files": ["swimming", "zb_swim"], "ph": "swim", "loop": true, "speed": 1.0}, 

	"climb_window": {"files": ["climbing up wall", "climbing", "zombie climb", "zb_climb_window"], "ph": "climb_window"}, 
	"door_break": {"files": ["zombie door kick", "zombie kicking", "zb_door_break"], "alias": {"role": "attack_b", "rate": 1.2}, "ph": "attack"}, 

	"spit": {"files": ["zombie spit", "zb_spit"], "ph": "spit"}, 
	"grab": {"files": ["zombie neck bite", "zb_grab"], "alias": {"role": "bite", "rate": 0.9}, "ph": "grab"}, 
	"shove": {"files": ["mutant punch", "zb_shove"], "alias": {"role": "attack", "rate": 1.1}, "ph": "shove"}, 


	"mz_walk": {"files": ["zombie walk (travelling)"], "ph": "walk", "loop": true, "speed": 0.31}, 
	"mz_run": {"files": ["zombie running (travelling)"], "ph": "run", "loop": true, "speed": 2.83}, 
	"mz_scratch": {"files": ["zombie scratch idle"], "ph": "idle"}, 
	"mz_agonize": {"files": ["zombie agonizing"], "ph": "idle"}, 
	"mz_look": {"files": ["zombie idle (looking around)"], "ph": "idle"}, 
	"mz_death": {"files": ["zombie death"], "ph": "death"}, 
	"mz_standup": {"files": ["zombie stand up (from back)"], "ph": "standup"}, 
	"mz_scream": {"files": ["zombie scream"], "ph": "scream"}, 
}

const BOSS: = {
	"idle": {"files": ["zombie scratch idle", "zombie idle", "bs_idle_unlisted", "zb_idle"], "ph": "idle", "loop": true}, 
	"walk": {"files": ["mutant walking", "bs_walk"], "ph": "walk", "loop": true, "speed": 0.8}, 
	"walk_b": {"files": ["mutant walking", "bs_walk"], "ph": "walk", "loop": true, "speed": 0.8}, 
	"walk_c": {"files": ["mutant walking", "bs_walk"], "ph": "walk", "loop": true, "speed": 0.8}, 
	"run": {"files": ["mutant run", "bs_run"], "ph": "run", "loop": true, "speed": 2.0}, 
	"attack": {"files": ["mutant swiping", "bs_swipe"], "ph": "attack"}, 
	"attack_b": {"files": ["mutant jump attack", "bs_slam"], "ph": "attack"}, 
	"bite": {"files": ["mutant swiping", "bs_swipe"], "ph": "headbutt"}, 
	"kick": {"files": ["mutant jump attack", "bs_slam"], "ph": "kick"}, 
	"headbutt": {"files": ["mutant swiping", "bs_swipe"], "ph": "headbutt"}, 
	"scream": {"files": ["mutant roaring", "bs_roar"], "ph": "scream"}, 
	"hit": {"files": ["big hit to head", "bs_big_hit"], "ph": "hit"}, 
	"hit_b": {"files": ["big hit to head", "bs_big_hit"], "ph": "hit"}, 
	"transition": {"files": ["mutant roaring", "bs_roar"], "ph": "transition"}, 
	"standup": {"files": ["zombie stand up", "zb_standup"], "ph": "standup"}, 
	"death": {"files": ["mutant dying", "bs_death"], "ph": "death"}, 
	"death_b": {"files": ["mutant dying", "bs_death"], "ph": "death_b"}, 
	"death_c": {"files": ["falling forward death", "bs_death"], "ph": "death_c"}, 
	"bang": {"files": ["mutant swiping", "bs_slam"], "ph": "attack"}, 
}

const EMOTES: = ["wave", "cheer", "point", "salute", "dance", "taunt", "clap", "victory"]
const LIBS: = {"player": "res://assets/anim/player.res", "zombie": "res://assets/anim/zombie.res", "boss": "res://assets/anim/boss.res"}
const REF_HEIGHT: = 1.8


static func kind_for(model_key: String) -> String:
	if model_key == "zombie_boss_titan":
		return "boss"
	if model_key.begins_with("zombie"):
		return "zombie"
	return "player"


static func roles(kind: String) -> Dictionary:
	match kind:
		"zombie":
			return ZOMBIE
		"boss":
			return BOSS
	return PLAYER




static var server_override: = -1


static func animation_enabled() -> bool:
	if server_override >= 0:
		return server_override == 0
	if OS.has_feature("dedicated_server"):
		return false
	return not ("--server" in OS.get_cmdline_user_args())



static func variant(seed_id: int, count: int) -> int:
	if count <= 1:
		return 0
	var h: = (seed_id * 2654435761) & 2147483647
	h = (h ^ (h >> 13)) & 2147483647
	return h % count





static func walk_role(_zid: int) -> String:
	return "walk"


static func death_role(seed_id: int) -> String:
	return ["death", "death_b", "death_c"][variant(seed_id, 3)]


static func authored_speed(kind: String, role: String, anim: Animation, height: float) -> float:
	var spec: = float(roles(kind).get(role, {}).get("speed", 0.0))
	var base: = spec
	if anim and anim.has_meta("authored_speed"):
		base = float(anim.get_meta("authored_speed"))


		if str(anim.get_meta("speed_source", "foot")) == "foot" and spec > 0.0 and (base < spec * 0.5 or base > spec * 2.0):
			base = spec
	return base * height / REF_HEIGHT



static func match_rate(actual_speed: float, authored: float) -> float:
	if authored <= 0.01 or actual_speed <= 0.01:
		return 1.0
	return clampf(actual_speed / authored, 0.6, 1.6)




const GUN_CLASS: = {"pistol": "pistol", "revolver": "revolver", "shotgun": "shotgun", "smg": "smg", "rifle": "rifle", 
	"hunting_rifle": "rifle"}


const AWAITING: = {



	"player": ["reload_pistol", "fire_revolver", "reload_revolver", "aim_shotgun", "fire_shotgun", "reload_shotgun", "aim_smg", 
		"fire_smg", "reload_smg", "aim_rifle", "gasp"], 
	"zombie": ["wade", "spit"], 
}
const MELEE_2H: = ["bat", "spiked_bat", "axe", "sledgehammer", "shovel", "hockey_stick"]
const MELEE_BLADE: = ["machete", "kitchen_knife"]

const LIMP_HP: = 0.3

const WADE_DEPTH: = 0.6



static func gun_role(base: String, gun_id: String) -> String:
	var c: String = GUN_CLASS.get(gun_id, "")
	if c == "":
		return ""
	var r: = base + "_" + c
	return r if PLAYER.has(r) else ""


static func melee_role(melee_id: String) -> String:
	if melee_id in MELEE_2H:
		return "melee_2h"
	if melee_id in MELEE_BLADE:
		return "melee_blade"
	return "melee_swing"
