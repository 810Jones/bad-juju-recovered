class_name Profile
extends RefCounted

const VERSION: = 2



const SIG_SALT: = "bad-juju/2026/rad-machine"
const SIG_TAG: = "\n#sig "

const SIGNED_FROM: = 2

static var last_read_tampered: = false

var path: = "user://profile.json"

const START_COINS: = 40

var coins: = START_COINS
var owned: Array = []
var look: Dictionary = Wardrobe.default_look()
var player_name: = ""
var player_id: = ""

var install_secret: PackedByteArray = PackedByteArray()
var best_day: = 0
var best_nightmare_nights: = 0
var tips: Array = []
var earned: Array = []
var total_kills: = 0
var xp: = 0
var goal_banner_shown: = false
var tutorial_done: = false

var shop_spent: = 0
var owner_stories: = 0
var owner_job_done: = false
var warehouse_known: = false

var fresh_starts: = 0
var settings: = {"sfx": 0.8, "music": 0.6, "quality": "medium", "damage_numbers": false, "reduced_flash": false, "left_handed": false, "input_mode": "auto", "look_sensitivity": 1.0, "invert_y": false, "fov": 50.0, "look_smoothing": 0.5, "input_prompt_done": false, "cam_distance": 4.4, "cam_height": 3.4}

var save_locked: = false

var tampered: = false


func _init() -> void :
	var args: = OS.get_cmdline_args()
	for i in args.size():
		if args[i] in ["-s", "--script"] and i + 1 < args.size():
			path = "user://fixture_%s_profile.json" % args[i + 1].get_file().get_basename()
			return

	var user_args: = OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
	if not user_args.is_empty():
		path = preload("res://scripts/debug_saves.gd").resolve(user_args).profile




func load_profile() -> bool:
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		_commit_identity()
		return true

	SaveBackups.snapshot_player_files(path)
	var d: = read_with_backup(path)
	if d.is_empty():
		push_error("Profile and backup unreadable; keeping defaults and not saving over them")
		save_locked = true
		return false
	if SaveMigrations.is_newer_profile(d):
		push_error("Profile version %d is newer than this build (%d); keeping defaults and not saving over it" % [int(d.get("version", 0)), VERSION])
		save_locked = true
		return false
	d = SaveMigrations.migrate_profile(d)
	tampered = bool(d.get("tampered", false)) or last_read_tampered
	if last_read_tampered:
		push_warning("Profile signature mismatch: progress kept, leaderboards and achievements off")
	coins = maxi(0, int(d.get("coins", 0)))
	owned = d.get("owned", [])
	look = Wardrobe.normalize(d.get("look"))
	player_name = str(d.get("name", ""))
	best_day = int(d.get("best_day", 0))
	best_nightmare_nights = int(d.get("best_nightmare_nights", 0))
	tips = d.get("tips", [])
	earned = d.get("earned", [])
	total_kills = int(d.get("total_kills", 0))
	xp = maxi(0, int(d.get("xp", 0)))
	goal_banner_shown = bool(d.get("goal_banner_shown", false))
	tutorial_done = bool(d.get("tutorial_done", false))
	shop_spent = int(d.get("shop_spent", 0))
	owner_stories = int(d.get("owner_stories", 0))
	owner_job_done = bool(d.get("owner_job_done", false))
	warehouse_known = bool(d.get("warehouse_known", false))
	fresh_starts = int(d.get("fresh_starts", 0))
	var saved_settings = d.get("settings", {})
	if typeof(saved_settings) == TYPE_DICTIONARY:
		settings.merge(saved_settings, true)
	player_id = str(d.get("player_id", ""))
	_load_install_secret()
	_commit_identity()
	return true



static func read_with_backup(file: String) -> Dictionary:
	var d: = _read(file)
	if d.is_empty() and FileAccess.file_exists(file + ".bak"):
		push_error("%s unreadable, trying backup" % file)
		d = _read(file + ".bak")
	return d


static func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var f: = FileAccess.open(file, FileAccess.READ)
	if f == null:
		push_error("Could not open %s: %s" % [file, FileAccess.get_open_error()])
		return {}
	var text: = f.get_as_text()
	var d = JSON.parse_string(body_of(text))
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	last_read_tampered = is_tampered(text, d)
	return d



static func body_of(text: String) -> String:
	var at: = text.rfind(SIG_TAG)
	return text if at < 0 else text.substr(0, at)



static func is_tampered(text: String, parsed: Dictionary) -> bool:
	var at: = text.rfind(SIG_TAG)
	var sig: = "" if at < 0 else text.substr(at + SIG_TAG.length()).strip_edges()
	var needs_sig: = int(parsed.get("version", parsed.get("v", 0))) >= SIGNED_FROM
	return (sig != "" or needs_sig) and sig != signature(body_of(text))


static func signature(body: String) -> String:
	return (SIG_SALT + body).sha256_text()




func save() -> bool:
	if save_locked:
		return false
	_ensure_identity()
	var ok: = write_atomic(path, JSON.stringify(to_dict()))
	if ok:
		_save_install_secret()
	return ok





static func write_atomic(file: String, text: String, signed: = true) -> bool:
	var tmp: = file + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Could not write %s: %s" % [tmp, FileAccess.get_open_error()])
		return false

	var body: = body_of(text)
	f.store_string(body + SIG_TAG + signature(body) if signed else text)
	var write_err: = f.get_error()
	f.close()

	if write_err != OK:
		push_error("Could not write %s: %s" % [tmp, error_string(write_err)])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var abs_file: = ProjectSettings.globalize_path(file)
	var abs_tmp: = ProjectSettings.globalize_path(tmp)
	if FileAccess.file_exists(file):
		var err: = DirAccess.copy_absolute(abs_file, abs_file + ".bak")
		if err != OK:
			push_error("Could not back up %s: %s" % [file, error_string(err)])
			return false
	var err: = DirAccess.rename_absolute(abs_tmp, abs_file)
	if err != OK:
		push_error("Could not replace %s: %s" % [file, error_string(err)])
		return false
	return true


static func write_atomic_bytes(file: String, data: PackedByteArray) -> bool:
	var tmp: = file + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Could not write %s: %s" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_buffer(data)
	var write_err: = f.get_error()
	f.close()
	if write_err != OK:
		push_error("Could not write %s: %s" % [tmp, error_string(write_err)])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var abs_file: = ProjectSettings.globalize_path(file)
	var abs_tmp: = ProjectSettings.globalize_path(tmp)
	if FileAccess.file_exists(file):
		var err: = DirAccess.copy_absolute(abs_file, abs_file + ".bak")
		if err != OK:
			push_error("Could not back up %s: %s" % [file, error_string(err)])
			return false
	var err: = DirAccess.rename_absolute(abs_tmp, abs_file)
	if err != OK:
		push_error("Could not replace %s: %s" % [file, error_string(err)])
		return false
	return true


static func read_bytes(file: String) -> PackedByteArray:
	if not FileAccess.file_exists(file):
		return PackedByteArray()
	var f: = FileAccess.open(file, FileAccess.READ)
	if f == null:
		return PackedByteArray()
	var data: = f.get_buffer(f.get_length())
	f.close()
	return data


static func file_or_backup_exists(file: String) -> bool:
	return FileAccess.file_exists(file) or FileAccess.file_exists(file + ".bak")


static func read_text_with_backup(file: String) -> String:
	for candidate in [file, file + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var f: = FileAccess.open(candidate, FileAccess.READ)
		if f == null:
			continue
		var text: = f.get_as_text()
		f.close()
		if text.strip_edges() != "":
			return text
	return ""


func to_dict() -> Dictionary:
	return {
		"version": VERSION, "coins": coins, "owned": owned, "look": look, "name": player_name, "player_id": player_id, "best_day": best_day, 
		"best_nightmare_nights": best_nightmare_nights, 
		"settings": settings, "tips": tips, "tutorial_done": tutorial_done, "earned": earned, "total_kills": total_kills, 
		"xp": xp, "goal_banner_shown": goal_banner_shown, "shop_spent": shop_spent, "owner_stories": owner_stories, "owner_job_done": owner_job_done, 
		"warehouse_known": warehouse_known, "fresh_starts": fresh_starts, "tampered": tampered, 
	}



func merge_cloud(d: Dictionary) -> void :
	var theirs: = int(d.get("fresh_starts", 0))
	if theirs > fresh_starts:
		fresh_starts = theirs
		coins = int(d.get("coins", 0))
		xp = int(d.get("xp", 0))
	elif theirs == fresh_starts:
		coins = maxi(coins, int(d.get("coins", 0)))
		xp = maxi(xp, int(d.get("xp", 0)))
	tampered = tampered or bool(d.get("tampered", false))
	best_day = maxi(best_day, int(d.get("best_day", 0)))
	best_nightmare_nights = maxi(best_nightmare_nights, int(d.get("best_nightmare_nights", 0)))
	total_kills = maxi(total_kills, int(d.get("total_kills", 0)))
	tutorial_done = tutorial_done or bool(d.get("tutorial_done", false))
	shop_spent = maxi(shop_spent, int(d.get("shop_spent", 0)))
	owner_stories = maxi(owner_stories, int(d.get("owner_stories", 0)))
	owner_job_done = owner_job_done or bool(d.get("owner_job_done", false))
	warehouse_known = warehouse_known or bool(d.get("warehouse_known", false))
	for list_name in ["owned", "tips", "earned"]:
		var mine: Array = get(list_name)
		for item in d.get(list_name, []):
			if not mine.has(item):
				mine.append(item)
	if player_name == "":
		player_name = str(d.get("name", ""))
	if not is_player_id(player_id):
		var their_id: = str(d.get("player_id", ""))
		if is_player_id(their_id):
			player_id = their_id.strip_edges().to_lower()
	save()


func display_name() -> String:
	_ensure_identity()
	return player_name


const PLAYER_ID_RE: = "^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"
const DEFAULT_NAME_CHARS: = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"


static func is_player_id(value: String) -> bool:
	var r: = RegEx.new()
	r.compile(PLAYER_ID_RE)
	return r.search(value.strip_edges().to_lower()) != null


static func new_player_id() -> String:
	var b: = Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 15) | 64
	b[8] = (b[8] & 63) | 128
	var h: = b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


static func new_default_display_name() -> String:
	var raw: = Crypto.new().generate_random_bytes(4)
	var suffix: = ""
	for i in 4:
		suffix += DEFAULT_NAME_CHARS[int(raw[i]) % DEFAULT_NAME_CHARS.length()]
	return "Player-" + suffix



func _ensure_identity() -> bool:
	var changed: = false
	var minted_id: = false
	if not is_player_id(player_id):
		player_id = new_player_id()
		changed = true
		minted_id = true
	if player_name.strip_edges() == "":
		player_name = new_default_display_name()
		changed = true
	if install_secret.size() != 32:
		_load_install_secret()
	if install_secret.size() != 32:


		if not minted_id and is_player_id(player_id):
			return changed
		install_secret = new_install_secret()
		changed = true
	return changed


func _commit_identity() -> void :
	if _ensure_identity():
		save()
	elif install_secret.size() == 32:
		_save_install_secret()


func install_secret_path() -> String:
	return path + ".install_secret"


func install_secret_hex() -> String:
	if install_secret.size() != 32:
		return ""
	return install_secret.hex_encode()


static func is_install_secret_hex(value: String) -> bool:
	var s: = value.strip_edges().to_lower()
	if s.length() != 64:
		return false
	for i in s.length():
		var c: = s.unicode_at(i)
		var is_digit: = c >= 48 and c <= 57
		var is_hex: = c >= 97 and c <= 102
		if not is_digit and not is_hex:
			return false
	return true


static func new_install_secret() -> PackedByteArray:
	return Crypto.new().generate_random_bytes(32)


static func hex_to_bytes(h: String) -> PackedByteArray:
	var s: = h.strip_edges().to_lower()
	var out: = PackedByteArray()
	if s.length() % 2 != 0:
		return out
	out.resize(s.length() / 2)
	for i in out.size():
		out[i] = s.substr(i * 2, 2).hex_to_int()
	return out


func _parse_secret_bytes(data: PackedByteArray) -> PackedByteArray:
	if data.size() == 32:
		return data

	var as_text: = data.get_string_from_utf8().strip_edges().to_lower()
	if is_install_secret_hex(as_text):
		return hex_to_bytes(as_text)
	return PackedByteArray()


func _load_install_secret() -> void :
	var file: = install_secret_path()
	var parsed: = _parse_secret_bytes(read_bytes(file))
	if parsed.size() == 32:
		install_secret = parsed
		return
	parsed = _parse_secret_bytes(read_bytes(file + ".bak"))
	if parsed.size() == 32:
		install_secret = parsed


func _save_install_secret() -> void :
	if save_locked or install_secret.size() != 32:
		return
	var file: = install_secret_path()

	if _parse_secret_bytes(read_bytes(file)) == install_secret:
		return
	if not write_atomic_bytes(file, install_secret):
		push_error("Could not write install secret sidecar")





const KILL_XP: = {"walker": 5, "runner": 6, "spitter": 8, "brute": 15, "boss": 150, "rat": 1, "bird": 1}
const HP_PER_LEVEL: = 10.0



static func xp_to_reach(lvl: int) -> int:
	return 750 * (lvl - 1) * lvl


static func level_for(amount: int) -> int:
	var lvl: = 1
	while amount >= xp_to_reach(lvl + 1):
		lvl += 1
	return lvl


static func max_hp_for(lvl: int) -> float:
	return 100.0 + HP_PER_LEVEL * (lvl - 1)



func start_fresh() -> void :
	coins = START_COINS
	xp = 0
	fresh_starts += 1




func meta_pistol_unlocked() -> bool:
	return best_day >= LoopTuning.PISTOL_UNLOCK_DAY


func level() -> int:
	return level_for(xp)



func add_xp(amount: int) -> bool:
	var before: = level()
	xp += amount
	return level() > before
