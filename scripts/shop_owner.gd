class_name ShopOwner
extends RefCounted









const STRANGER_AT: = 10000
const NAME_AT: = 50000
const JOB_AT: = 100000
const JOB_PAYOUT: = 100000
const DIR: = "res://assets/audio/owner/"


const LINES: = {
	"greet_0": "Door's open, not the till. What do you want?", 
	"greet_1": "Make it quick. I close when I feel like it.", 
	"stranger_0": "Stranger. Back again. Wallet first, questions never.", 
	"stranger_1": "Oh, it's you, stranger. Same rules. You break it, you bought it.", 
	"named_0": "Good. You're the only one who pays on time.", 
	"named_1": "Wipe your boots. Actually, don't bother. Look at this place.", 
	"impatient_0": "I'm not a museum.", 
	"impatient_1": "You gonna buy that or marry it?", 
	"bought_0": "Pleasure. Mostly mine.", 
	"bought_1": "Try not to shoot yourself with it.", 
	"broke_0": "That's not money, that's a rumour.", 
	"leave_0": "Don't die with my merchandise.", 
	"story_juju": "Sit down a second. Few winters back I saw it out by the crossroads. Juju. Tall as the lamp posts, walking slow, and every dead thing in the street turned to watch it, like it was the preacher. Didn't come in the store. Just looked at the sign. I closed early that night.", 
	"story_tall": "I ever tell you about Juju? I saw it again. Taller than the water tower this time, I swear on this counter. Walked straight through a bus like it was fog, and a thousand of them followed it, singing. Singing! It stopped right outside, bent down, and looked me dead in the eye through that window. I've got a job for somebody who isn't scared of that. You interested? Pays a hundred grand.", 
	"job_taken": "Good. The crossroads. Clear it, and don't bring anything back that's still moving.", 
	"job_busy": "Finish the job you've already got, then talk to me.", 
	"job_later": "Your funeral. Offer stands.", 
	"warehouse": "You keep coming back, so here's something for free. The old warehouse, west side, past the north road. Shelves still full. Nobody's cleared it because nobody's come out. I've marked it for you. Don't make me regret it.", 
}

const NAMED: = ["named", "story_juju", "story_tall", "job_later"]

static var _last: = {}



static func tier(profile: Profile) -> String:
	if profile.shop_spent >= NAME_AT:
		return "name"
	if profile.shop_spent >= STRANGER_AT:
		return "stranger"
	return ""




static func speech(profile: Profile, kind: String) -> Array:
	var id: = kind
	if kind == "greet":
		id = {"": "greet", "stranger": "stranger", "name": "named"}[tier(profile)]
	if not LINES.has(id):
		var pool_name: = id
		var pool: = LINES.keys().filter( func(k): return k.begins_with(pool_name + "_") and k != _last.get(pool_name, ""))

		if pool.is_empty():
			pool = LINES.keys().filter( func(k): return k.begins_with(pool_name + "_"))
		id = pool.pick_random()
		_last[pool_name] = id
	var out: = []
	if NAMED.has(id.get_slice("_", 0)) or NAMED.has(id):
		out.append(name_clip(profile))
	out.append(DIR + id + ".ogg")
	return out


static func name_clip(profile: Profile) -> String:
	var key: = profile.player_name.strip_edges().to_lower()
	var path: = DIR + "names/" + key + ".ogg"
	if key != "" and key.is_valid_filename() and ResourceLoader.exists(path):
		return path
	return DIR + "names/kid.ogg"



static func pending_story(profile: Profile) -> String:
	if profile.shop_spent >= JOB_AT and profile.owner_stories < 2:
		return "story_tall"
	if profile.shop_spent >= NAME_AT and profile.owner_stories < 1:
		return "story_juju"
	return ""



static func reveals_warehouse(profile: Profile) -> bool:
	return profile.shop_spent >= STRANGER_AT and not profile.warehouse_known


static func offers_job(profile: Profile) -> bool:
	return profile.shop_spent >= JOB_AT and not profile.owner_job_done


static func job() -> Dictionary:
	return {"type": "clear", "zone": "crossroads", "count": 60, "payout": JOB_PAYOUT, "owner": true}
