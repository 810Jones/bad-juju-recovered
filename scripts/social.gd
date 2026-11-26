class_name Social
extends Node








const CODE_ALPHABET: = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const FRIEND_CODE_LEN: = 6
const MAX_CODE_TRIES: = 64
const MAX_REQUESTS: = 50
const REQUEST_TTL_SEC: = 14 * 24 * 60 * 60
const FRIEND_CAP: = 200
const MAX_BLOCKED: = 200
const GENERIC_ADD_ERROR: = "could not add friend"
const GENERIC_FAVORITE_ERROR: = "could not favorite"
const CORE_FIELDS: = ["first_seen", "last_seen", "online", "session_id", "is_owner", "public_id"]

var store_path: = "user://players.json"
var is_authority: = false
var now_unix: = 0
var save_count: = 0
var _records: Dictionary = {}
var _loaded: = false
var _store_locked: = false
var _client_owner_id: = ""
var _client_friend_code: = ""
var _client_view: Array = []
var _client_requests_in: Array = []
var _client_requests_out: Array = []
var _client_blocked: Array = []
var _client_favorites: Array = []
var _client_recently_online: Array = []

signal favorite_requested(public_id, favored)


func _now() -> int:
	if now_unix > 0:
		return now_unix
	return int(Time.get_unix_time_from_system())


func register_from_join_payload(payload: Dictionary) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var player_id: = str(payload.get("player_id", "")).strip_edges().to_lower()
	var display_name: = str(payload.get("name", "")).strip_edges()
	if display_name == "":
		display_name = str(payload.get("display_name", "")).strip_edges()
	var public_id: = str(payload.get("public_id", "")).strip_edges()
	if player_id == "" or not Profile.is_player_id(player_id):
		return _fail("missing player_id")
	if display_name == "":
		return _fail("missing display_name")
	if _records.has(player_id):
		var existing: Dictionary = _records[player_id]
		var before: = JSON.stringify(existing)
		existing["player_id"] = player_id
		existing["display_name"] = display_name
		if public_id != "":
			existing["public_id"] = public_id
		_ensure_arrays(existing)
		if str(existing.get("friend_code", "")) == "":
			var reused: = _new_friend_code()
			if reused == "":
				return _fail("could not assign friend_code")
			existing["friend_code"] = reused
		_records[player_id] = existing
		if JSON.stringify(existing) != before:
			var again: = save_store()
			if again != OK:
				return _fail("save failed")
		return {"ok": true, "error": "", "record": existing.duplicate(true)}
	var code: = _new_friend_code()
	if code == "":
		return _fail("could not assign friend_code")
	var rec: = {
		"player_id": player_id, 
		"display_name": display_name, 
		"friend_code": code, 
		"friends": [], 
		"favorites": [], 
		"friend_requests_in": [], 
		"friend_requests_out": [], 
		"blocked": [], 
	}
	if public_id != "":
		rec["public_id"] = public_id
	_records[player_id] = rec
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": "", "record": rec.duplicate(true)}


func register_from_seat(rec: Dictionary) -> Dictionary:
	return register_from_join_payload({
		"player_id": str(rec.get("player_id", "")), 
		"name": str(rec.get("name", "")), 
		"public_id": str(rec.get("public_id", "")), 
	})


func request_add_friend_by_code(requester_id: String, friend_code: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var requester: = _resolve(requester_id)
	var code: = _normalize_code(friend_code)
	if requester == "" or not _records.has(requester):
		return _fail(GENERIC_ADD_ERROR)
	if not _valid_code(code):
		return _fail(GENERIC_ADD_ERROR)
	var target: = _find_id_by_code(code)
	if target == "":
		return _fail(GENERIC_ADD_ERROR)
	return _open_request(requester, target)


func request_add_friend_from_list(requester_id: String, target_ref: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var requester: = _resolve(requester_id)
	var target: = _resolve_public(target_ref)
	if requester == "" or not _records.has(requester):
		return _fail(GENERIC_ADD_ERROR)
	if target == "" or not _records.has(target):
		return _fail(GENERIC_ADD_ERROR)
	if not _same_session(requester, target):
		return _fail(GENERIC_ADD_ERROR)
	return _open_request(requester, target)


func accept_friend_request(owner_id: String, from_ref: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var owner: = _resolve(owner_id)
	var other: = _resolve_public(from_ref)
	if owner == "" or other == "" or not _records.has(owner) or not _records.has(other):
		return _fail(GENERIC_ADD_ERROR)
	_prune(owner)
	_prune(other)
	if not _has_in(owner, other):
		return _fail(GENERIC_ADD_ERROR)
	if is_blocked(owner, other):
		return _fail(GENERIC_ADD_ERROR)
	if _friend_count(owner) >= FRIEND_CAP or _friend_count(other) >= FRIEND_CAP:
		return _fail(GENERIC_ADD_ERROR)
	if not _already_friends(owner, other):
		_link_friends(owner, other)
	_drop_requests_both(owner, other)
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": "", "friend_id": other, "public_id": _public_of(other)}


func decline_friend_request(owner_id: String, from_ref: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var owner: = _resolve(owner_id)
	var other: = _resolve_public(from_ref)
	if owner == "" or other == "":
		return _fail(GENERIC_ADD_ERROR)
	_drop_requests_both(owner, other)
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": ""}


func unfriend(owner_id: String, other_ref: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var owner: = _resolve(owner_id)
	var other: = _resolve_public(other_ref)
	if owner == "" or other == "":
		return _fail(GENERIC_ADD_ERROR)
	_unlink_friends(owner, other)
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": ""}


func block_player(owner_id: String, other_ref: String) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var owner: = _resolve(owner_id)
	var other: = _resolve_public(other_ref)
	if owner == "" or other == "" or owner == other or not _records.has(owner):
		return _fail(GENERIC_ADD_ERROR)
	_unlink_friends(owner, other)
	_drop_requests_both(owner, other)
	var rec: Dictionary = _records[owner]
	var blocked: Array = rec.get("blocked", [])
	if blocked.has(other):
		return {"ok": true, "error": ""}
	if blocked.size() >= MAX_BLOCKED:
		return _fail("block list full")
	blocked.append(other)
	rec["blocked"] = blocked
	_records[owner] = rec
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": ""}




func is_blocked(a: String, b: String) -> bool:
	if not is_authority:
		return false
	_ensure_loaded()
	if _store_locked:

		return true
	var aa: = _resolve(a)
	var bb: = _resolve(b)
	if aa == "" or bb == "":
		return false
	return _blocked_by(aa, bb) or _blocked_by(bb, aa)



func is_blocked_by(owner_id: String, sender_id: String) -> bool:
	if not is_authority:
		return false
	_ensure_loaded()
	if _store_locked:
		return true
	var owner: = _resolve(owner_id)
	var sender: = _resolve(sender_id)
	if owner == "" or sender == "" or not _records.has(owner):
		return false
	return _blocked_by(owner, sender)



func get_blocked_ids(player_ref: String) -> Array:
	if not is_authority:
		return []
	_ensure_loaded()
	var owner: = _resolve(player_ref)
	if owner == "" or not _records.has(owner):
		return []
	var out: Array = []
	for item in _records[owner].get("blocked", []):
		var pid: = str(item)
		if pid != "":
			out.append(pid)
	return out




func is_mutual_friend(pid_a: String, pid_b: String) -> bool:
	if not is_authority:
		return false
	_ensure_loaded()
	var a: = _resolve(pid_a)
	var b: = _resolve(pid_b)
	if a == "" or b == "" or not _records.has(a) or not _records.has(b):
		return false
	if is_blocked(a, b):
		return false
	return _already_friends(a, b) and _already_friends(b, a)


func mark_all_offline() -> Error:
	if not is_authority:
		return ERR_UNAUTHORIZED
	_ensure_loaded()
	if _store_locked:
		return ERR_INVALID_DATA
	var changed: = false
	for key_raw in _records.keys():
		var rec: Dictionary = _records[key_raw]
		var online: = bool(rec.get("online", false))
		var sid: Variant = rec.get("session_id", null)
		var has_sess: = not (sid == null or str(sid) == "")
		if online or has_sess:
			rec["online"] = false
			rec["session_id"] = null
			_records[key_raw] = rec
			changed = true
	if not changed:
		return OK
	return save_store()


func set_favorite(owner_id: String, target_ref: String, favored: bool) -> Dictionary:
	if not is_authority:
		return _fail("server only")
	_ensure_loaded()
	if _store_locked:
		return _fail("store unreadable")
	var owner: = _resolve(owner_id)
	var other: = _resolve_public(target_ref)
	if owner == "" or other == "" or not _records.has(owner) or not _records.has(other):
		return _fail(GENERIC_FAVORITE_ERROR)
	if owner == other:
		return _fail(GENERIC_FAVORITE_ERROR)
	if is_blocked(owner, other):
		return _fail(GENERIC_FAVORITE_ERROR)
	if not _already_friends(owner, other):
		return _fail(GENERIC_FAVORITE_ERROR)
	var rec: Dictionary = _records[owner]
	_ensure_arrays(rec)
	var has: = _has_favorite(owner, other)
	if favored == has:
		return {"ok": true, "error": "", "friend_id": other, "public_id": _public_of(other)}
	var favs: Array = []
	if favored:
		for item in rec.get("favorites", []):
			favs.append(item)
		favs.append(other)
	else:
		for item in rec.get("favorites", []):
			if str(item) != other:
				favs.append(item)
	rec["favorites"] = favs
	_records[owner] = rec
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": "", "friend_id": other, "public_id": _public_of(other)}


func get_recently_online(owner_id: String) -> Array:
	_ensure_loaded()
	if not is_authority:
		return _client_recently_online.duplicate(true)
	var out: Array = []
	for row_raw in get_friends_view(owner_id):
		if not (row_raw is Dictionary):
			continue
		var row: Dictionary = row_raw
		if bool(row.get("online", false)):
			continue
		if int(row.get("last_seen", 0)) <= 0:
			continue
		out.append({
			"public_id": str(row.get("public_id", "")), 
			"display_name": str(row.get("display_name", "")), 
			"last_seen": int(row.get("last_seen", 0)), 
			"is_favorite": bool(row.get("is_favorite", false)), 
		})
	out.sort_custom(_cmp_recent_row)
	return out


func format_last_seen(last_seen: int, now_ts: int = 0) -> String:
	if last_seen <= 0:
		return ""
	var now: = now_ts if now_ts > 0 else _now()
	var delta: = now - last_seen
	if delta < 0:
		delta = 0
	if delta < 60:
		return "just now"
	if delta < 3600:
		return "%dm ago" % int(delta / 60)
	if delta < 86400:
		return "%dh ago" % int(delta / 3600)
	return "%dd ago" % int(delta / 86400)


func _has_favorite(owner: String, other: String) -> bool:
	var rec: Dictionary = _records.get(owner, {})
	for item in rec.get("favorites", []):
		if str(item) == other:
			return true
	return false


func _favorite_public_ids(owner: String) -> Array:
	if not is_authority:
		return _client_favorites.duplicate()
	var out: Array = []
	var rec: Dictionary = get_record(owner)
	for item in rec.get("favorites", []):
		var fid: = str(item)
		if not _already_friends(owner, fid):
			continue
		var pub: = _public_of(fid)
		if pub != "":
			out.append(pub)
	return out


func _favorite_pubs_from(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for item in raw:
		if item is Dictionary:
			var pub: = str((item as Dictionary).get("public_id", "")).strip_edges()
			if pub != "" and not out.has(pub):
				out.append(pub)
		else:
			var pub: = str(item).strip_edges()
			if pub != "" and pub.find("-") < 0 and not out.has(pub):
				out.append(pub)
	return out


func _recent_from(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for item in raw:
		if item is Dictionary:
			var row: Dictionary = item
			out.append({
				"public_id": str(row.get("public_id", "")), 
				"display_name": str(row.get("display_name", "")), 
				"last_seen": int(row.get("last_seen", 0)), 
				"is_favorite": bool(row.get("is_favorite", false)), 
			})
	return out


func _favorite_sort_group(row: Dictionary) -> int:
	var fav: = bool(row.get("is_favorite", false))
	var online: = bool(row.get("online", false))
	if fav and online:
		return 0
	if fav:
		return 1
	if online:
		return 2
	return 3


func _cmp_friend_row(a, b) -> bool:
	var ga: = _favorite_sort_group(a)
	var gb: = _favorite_sort_group(b)
	if ga != gb:
		return ga < gb
	return str(a.get("display_name", "")) < str(b.get("display_name", ""))


func _cmp_recent_row(a, b) -> bool:
	var la: = int(a.get("last_seen", 0))
	var lb: = int(b.get("last_seen", 0))
	if la != lb:
		return la > lb
	return str(a.get("display_name", "")) < str(b.get("display_name", ""))


func pack_friends_view(owner_id: String) -> Dictionary:
	_ensure_loaded()
	var owner: = _resolve(owner_id)
	var rec: Dictionary = get_record(owner)
	_prune(owner)
	var friends: Array = []
	for row_raw in get_friends_view(owner):
		if row_raw is Dictionary:
			friends.append(row_raw)
	return {
		"public_id": _public_of(owner), 
		"friend_code": str(rec.get("friend_code", "")), 
		"friends": friends, 
		"favorites": _favorite_public_ids(owner), 
		"recently_online": get_recently_online(owner), 
		"friend_requests_in": _pack_refs(_in_ids(owner)), 
		"friend_requests_out": _pack_refs(_out_ids(owner)), 
		"blocked": _pack_refs(_blocked_ids(owner)), 
	}


func apply_friends_view(payload: Dictionary) -> Error:
	if is_authority:
		return ERR_UNAUTHORIZED
	_loaded = true
	var owner: = str(payload.get("public_id", "")).strip_edges()
	if owner == "":
		owner = str(payload.get("player_id", "")).strip_edges()
	if owner == "":
		return ERR_INVALID_PARAMETER
	var view: Array = []
	var raw: Variant = payload.get("friends", [])
	if raw is Array:
		for row_raw in raw:
			if not (row_raw is Dictionary):
				continue
			view.append(_pack_friend_row(row_raw))
	_client_owner_id = owner
	_client_friend_code = str(payload.get("friend_code", ""))
	_client_view = view
	_client_requests_in = _pack_refs_from(payload.get("friend_requests_in", []))
	_client_requests_out = _pack_refs_from(payload.get("friend_requests_out", []))
	_client_blocked = _pack_refs_from(payload.get("blocked", []))
	_client_favorites = _favorite_pubs_from(payload.get("favorites", []))
	_client_recently_online = _recent_from(payload.get("recently_online", []))
	_records = {}
	return OK


func get_friends_view(owner_id: String) -> Array:
	_ensure_loaded()


	if not is_authority:
		return _client_view.duplicate(true)
	var out: Array = []
	var owner: = _resolve(owner_id)
	var rec: Dictionary = get_record(owner)
	var friends: Array = rec.get("friends", [])
	for fid_raw in friends:
		var fid: = str(fid_raw)
		if not _already_friends(fid, owner):
			continue
		var fr: Dictionary = get_record(fid)
		if fr.is_empty():
			continue
		out.append({
			"public_id": _public_of(fid), 
			"display_name": str(fr.get("display_name", "")), 
			"online": bool(fr.get("online", false)), 
			"last_seen": int(fr.get("last_seen", 0)), 
			"session_id": fr.get("session_id", null), 
			"is_favorite": _has_favorite(owner, fid), 
		})
	out.sort_custom(_cmp_friend_row)
	return out


func owners_friended_with(player_id: String) -> Array:
	_ensure_loaded()
	var want: = _resolve(player_id)
	var out: Array = []
	if want == "":
		return out
	for key_raw in _records.keys():
		var rec: Dictionary = _records[key_raw]
		var friends: Array = rec.get("friends", [])
		if friends.has(want):
			out.append(str(rec.get("player_id", key_raw)))
	return out


func build_friends_list_ui(owner_id: String) -> Control:
	var box: = VBoxContainer.new()
	box.name = "FriendsList"
	for row_raw in get_friends_view(owner_id):
		if not (row_raw is Dictionary):
			continue
		var row: Dictionary = row_raw
		var pub: = str(row.get("public_id", ""))
		var line: = HBoxContainer.new()
		line.name = "FriendRow_%s" % pub
		var name_l: = Label.new()
		name_l.name = "DisplayName"
		name_l.text = str(row.get("display_name", ""))
		var online_l: = Label.new()
		online_l.name = "OnlineStatus"
		online_l.text = "online" if bool(row.get("online", false)) else "offline"
		var seen_l: = Label.new()
		seen_l.name = "LastSeen"
		seen_l.text = str(int(row.get("last_seen", 0)))
		var sess_l: = Label.new()
		sess_l.name = "Session"
		var sid: Variant = row.get("session_id", null)
		if sid == null or str(sid) == "":
			sess_l.text = "—"
		else:
			sess_l.text = str(sid)
		var star: = Button.new()
		star.name = "FavoriteToggle_%s" % pub
		var is_fav: = bool(row.get("is_favorite", false))
		star.text = "★" if is_fav else "☆"
		var next_state: = not is_fav
		star.pressed.connect( func():
			favorite_requested.emit(pub, next_state)
		)
		line.add_child(star)
		line.add_child(name_l)
		line.add_child(online_l)
		line.add_child(seen_l)
		line.add_child(sess_l)
		box.add_child(line)
	var section: = VBoxContainer.new()
	section.name = "RecentlyOnline"
	var header: = Label.new()
	header.name = "RecentlyOnlineHeader"
	header.text = "Recently Online"
	section.add_child(header)
	for row_raw in get_recently_online(owner_id):
		if not (row_raw is Dictionary):
			continue
		var row: Dictionary = row_raw
		var pub: = str(row.get("public_id", ""))
		var line: = HBoxContainer.new()
		line.name = "RecentRow_%s" % pub
		var name_l: = Label.new()
		name_l.name = "DisplayName"
		name_l.text = str(row.get("display_name", ""))
		var seen_l: = Label.new()
		seen_l.name = "LastSeenText"
		seen_l.text = format_last_seen(int(row.get("last_seen", 0)))
		line.add_child(name_l)
		line.add_child(seen_l)
		section.add_child(line)
	box.add_child(section)
	return box


func merge_core_fields(player_id: String, fields: Dictionary) -> Error:
	if not is_authority:
		return ERR_UNAUTHORIZED
	_ensure_loaded()
	if _store_locked:
		return ERR_INVALID_DATA
	var id: = _resolve(player_id)
	if id == "" or not _records.has(id):
		return ERR_DOES_NOT_EXIST
	var rec: Dictionary = _records[id]
	var before: = JSON.stringify(rec)


	var was_idle: = ( not bool(rec.get("online", false))) and (rec.get("session_id", null) == null or str(rec.get("session_id", "")) == "")
	for key_raw in fields.keys():
		var key: = str(key_raw)
		if key not in CORE_FIELDS:
			continue

		if was_idle and (key == "online" or key == "session_id" or key == "last_seen"):
			if key == "last_seen" and fields.get("online", false) == false:
				continue
			if key == "online" and bool(fields[key_raw]) == false:
				rec[key] = false
				continue
			if key == "session_id" and (fields[key_raw] == null or str(fields[key_raw]) == ""):
				rec[key] = null
				continue
		rec[key] = fields[key_raw]
	_records[id] = rec
	if JSON.stringify(rec) == before:
		return OK
	return save_store()


func get_record(player_id: String) -> Dictionary:
	_ensure_loaded()
	var id: = _resolve(player_id)
	if not _records.has(id):
		return {}
	var rec: Dictionary = _records[id]
	return rec.duplicate(true)


func _read_store_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var raw: = FileAccess.get_file_as_string(path)
	if raw.strip_edges() == "":
		return null
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


func load_store() -> Error:
	_loaded = true
	_store_locked = false
	var main_exists: = FileAccess.file_exists(store_path)
	var bak_exists: = FileAccess.file_exists(store_path + ".bak")
	if not main_exists and not bak_exists:
		_records = {}
		return OK
	var parsed: Variant = _read_store_dict(store_path)
	if typeof(parsed) != TYPE_DICTIONARY and bak_exists:
		push_warning("players.json unreadable; falling back to .bak")
		parsed = _read_store_dict(store_path + ".bak")
		if typeof(parsed) == TYPE_DICTIONARY:


			DirAccess.copy_absolute(ProjectSettings.globalize_path(store_path + ".bak"), ProjectSettings.globalize_path(store_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		_store_locked = true
		push_error("players.json and backup are unreadable; refusing to serve social")
		_records = {}
		return ERR_INVALID_DATA
	var data: Dictionary = parsed
	var cleaned: = {}
	for key_raw in data.keys():
		var key: = str(key_raw)
		var rec_raw: Variant = data[key_raw]
		if typeof(rec_raw) != TYPE_DICTIONARY:
			continue
		var rec: Dictionary = rec_raw
		_ensure_arrays(rec)
		if rec.has("last_seen"):
			rec["last_seen"] = int(rec.get("last_seen", 0))
		if rec.has("first_seen"):
			rec["first_seen"] = int(rec.get("first_seen", 0))
		cleaned[key] = rec
	_records = cleaned
	return OK


func save_store() -> Error:
	if not is_authority:
		return ERR_UNAUTHORIZED
	_ensure_loaded()
	if _store_locked:
		push_error("players.json is unreadable; refusing to overwrite")
		return ERR_INVALID_DATA
	if not Profile.write_atomic(store_path, JSON.stringify(_records, "\t"), false):
		return ERR_FILE_CANT_WRITE
	save_count += 1
	return OK


func _ensure_loaded() -> void :
	if not is_authority:
		_loaded = true
		return
	if not _loaded:
		load_store()


func _fail(msg: String) -> Dictionary:
	return {"ok": false, "error": msg}


func _normalize_code(code: String) -> String:
	return code.strip_edges().to_upper()


func _valid_code(code: String) -> bool:
	if code.length() != FRIEND_CODE_LEN:
		return false
	for i in code.length():
		if CODE_ALPHABET.find(code[i]) < 0:
			return false
	return true


func _new_friend_code() -> String:
	var crypto: = Crypto.new()
	for _i in MAX_CODE_TRIES:
		var bytes: = crypto.generate_random_bytes(FRIEND_CODE_LEN)
		var code: = ""
		for i in FRIEND_CODE_LEN:
			var idx: = int(bytes[i]) % CODE_ALPHABET.length()
			code += CODE_ALPHABET[idx]
		if _valid_code(code) and _find_id_by_code(code) == "":
			return code
	return ""


func _find_id_by_code(code: String) -> String:
	var wanted: = _normalize_code(code)
	for key_raw in _records.keys():
		var rec: Dictionary = _records[key_raw]
		if _normalize_code(str(rec.get("friend_code", ""))) == wanted:
			return str(rec.get("player_id", key_raw))
	return ""


func _resolve(token: String) -> String:
	var t: = token.strip_edges()
	if t == "":
		return ""
	var low: = t.to_lower()
	if _records.has(low):
		return low
	if _records.has(t):
		return t
	for key_raw in _records.keys():
		var rec: Dictionary = _records[key_raw]
		if str(rec.get("public_id", "")) == t:
			return str(rec.get("player_id", key_raw))
		if str(rec.get("player_id", "")).to_lower() == low:
			return str(rec.get("player_id", key_raw))

	return ""


func _resolve_public(token: String) -> String:

	var t: = token.strip_edges()
	if t == "":
		return ""
	for key_raw in _records.keys():
		var rec: Dictionary = _records[key_raw]
		if str(rec.get("public_id", "")) == t:
			return str(rec.get("player_id", key_raw))
	return ""


func _public_of(pid: String) -> String:
	var rec: Dictionary = _records.get(pid, {})
	var pub: = str(rec.get("public_id", ""))
	if pub != "":
		return pub
	if not is_authority and pid == _client_owner_id:
		return pid
	return str(rec.get("public_id", ""))


func _ensure_arrays(rec: Dictionary) -> void :
	if not (rec.get("friends") is Array):
		rec["friends"] = []
	if not (rec.get("favorites") is Array):
		rec["favorites"] = []
	if not (rec.get("friend_requests_in") is Array):
		rec["friend_requests_in"] = []
	if not (rec.get("friend_requests_out") is Array):
		rec["friend_requests_out"] = []
	if not (rec.get("blocked") is Array):
		rec["blocked"] = []


func _as_reqs(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for item in raw:
		if item is Dictionary:
			var pid: = str(item.get("player_id", "")).strip_edges()
			if pid == "":
				continue
			out.append({"player_id": pid, "at": int(item.get("at", 0))})
		else:
			var s: = str(item).strip_edges()
			if s != "":
				out.append({"player_id": s, "at": 0})
	return out


func _req_ids(raw: Variant) -> Array:
	var ids: Array = []
	for item in _as_reqs(raw):
		ids.append(str(item.get("player_id", "")))
	return ids


func _in_ids(pid: String) -> Array:
	if not _records.has(pid):
		return []
	_prune(pid)
	return _req_ids(_records[pid].get("friend_requests_in", []))


func _out_ids(pid: String) -> Array:
	if not _records.has(pid):
		return []
	return _req_ids(_records[pid].get("friend_requests_out", []))


func _blocked_ids(pid: String) -> Array:
	if not _records.has(pid):
		return []
	var out: Array = []
	for item in _records[pid].get("blocked", []):
		out.append(str(item))
	return out


func _prune(pid: String) -> void :
	if not _records.has(pid):
		return
	var rec: Dictionary = _records[pid]
	var kept: Array = []
	var now: = _now()
	for item in _as_reqs(rec.get("friend_requests_in", [])):
		var at: = int(item.get("at", 0))
		if at > 0 and now - at > REQUEST_TTL_SEC:
			var other: = str(item.get("player_id", ""))
			if _records.has(other):
				var o: Dictionary = _records[other]
				o["friend_requests_out"] = _drop_req_list(o.get("friend_requests_out", []), pid)
				_records[other] = o
			continue
		kept.append(item)
	rec["friend_requests_in"] = kept
	_records[pid] = rec


func _has_in(owner: String, other: String) -> bool:
	return _in_ids(owner).has(other)


func _drop_req_list(raw: Variant, pid: String) -> Array:
	var kept: Array = []
	for item in _as_reqs(raw):
		if str(item.get("player_id", "")) != pid:
			kept.append(item)
	return kept


func _drop_requests_both(a: String, b: String) -> void :
	if _records.has(a):
		var ra: Dictionary = _records[a]
		ra["friend_requests_in"] = _drop_req_list(ra.get("friend_requests_in", []), b)
		ra["friend_requests_out"] = _drop_req_list(ra.get("friend_requests_out", []), b)
		_records[a] = ra
	if _records.has(b):
		var rb: Dictionary = _records[b]
		rb["friend_requests_in"] = _drop_req_list(rb.get("friend_requests_in", []), a)
		rb["friend_requests_out"] = _drop_req_list(rb.get("friend_requests_out", []), a)
		_records[b] = rb


func _open_request(requester: String, target: String) -> Dictionary:
	if target == requester:
		return _fail(GENERIC_ADD_ERROR)
	if is_blocked(requester, target):
		return _fail(GENERIC_ADD_ERROR)
	if _already_friends(requester, target):
		return {"ok": true, "error": "", "friend_id": target, "public_id": _public_of(target)}
	_prune(requester)
	_prune(target)
	if _has_in(requester, target):

		return accept_friend_request(requester, _public_of(target))
	if _out_ids(requester).has(target):
		return {"ok": true, "error": "", "friend_id": target, "public_id": _public_of(target)}
	if _friend_count(requester) >= FRIEND_CAP or _friend_count(target) >= FRIEND_CAP:
		return _fail(GENERIC_ADD_ERROR)
	if _out_ids(requester).size() >= MAX_REQUESTS:
		return _fail(GENERIC_ADD_ERROR)
	if _in_ids(target).size() >= MAX_REQUESTS:
		return _fail(GENERIC_ADD_ERROR)
	var now: = _now()
	var req_a: Dictionary = _records[requester]
	var out: Array = _as_reqs(req_a.get("friend_requests_out", []))
	out.append({"player_id": target, "at": now})
	req_a["friend_requests_out"] = out
	_records[requester] = req_a
	var req_b: Dictionary = _records[target]
	var inn: Array = _as_reqs(req_b.get("friend_requests_in", []))
	inn.append({"player_id": requester, "at": now})
	req_b["friend_requests_in"] = inn
	_records[target] = req_b
	var err: = save_store()
	if err != OK:
		return _fail("save failed")
	return {"ok": true, "error": "", "friend_id": target, "public_id": _public_of(target)}


func _friend_count(pid: String) -> int:
	if not _records.has(pid):
		return 0
	var friends: Array = _records[pid].get("friends", [])
	return friends.size()


func _already_friends(a: String, b: String) -> bool:
	var rec: Dictionary = _records.get(a, {})
	var friends: Array = rec.get("friends", [])
	return friends.has(b)


func _link_friends(a: String, b: String) -> void :
	_ensure_in_friends(a, b)
	_ensure_in_friends(b, a)


func _unlink_friends(a: String, b: String) -> void :
	_drop_friend(a, b)
	_drop_friend(b, a)


func _drop_friend(owner_id: String, friend_id: String) -> void :
	if not _records.has(owner_id):
		return
	var rec: Dictionary = _records[owner_id]
	var friends: Array = []
	for item in rec.get("friends", []):
		if str(item) != friend_id:
			friends.append(item)
	rec["friends"] = friends
	var favs: Array = []
	for item in rec.get("favorites", []):
		if str(item) != friend_id:
			favs.append(item)
	rec["favorites"] = favs
	_records[owner_id] = rec


func _ensure_in_friends(owner_id: String, friend_id: String) -> void :
	if not _records.has(owner_id):
		return
	var rec: Dictionary = _records[owner_id]
	var friends: Array = rec.get("friends", [])
	if not friends.has(friend_id):
		friends.append(friend_id)
	rec["friends"] = friends
	_records[owner_id] = rec


func _same_session(a: String, b: String) -> bool:
	var rec_a: Dictionary = _records.get(a, {})
	var rec_b: Dictionary = _records.get(b, {})
	if not rec_a.has("session_id") or not rec_b.has("session_id"):
		return false
	var sa: Variant = rec_a.get("session_id", null)
	var sb: Variant = rec_b.get("session_id", null)
	if sa == null or sb == null:
		return false
	var a_s: = str(sa)
	var b_s: = str(sb)
	if a_s == "" or b_s == "":
		return false
	return a_s == b_s


func _blocked_by(owner: String, other: String) -> bool:
	if not _records.has(owner):
		return false
	var blocked: Array = _records[owner].get("blocked", [])
	return blocked.has(other)


func _pack_refs(ids: Array) -> Array:
	var out: Array = []
	for pid_raw in ids:
		var pid: = str(pid_raw)
		var rec: Dictionary = get_record(pid)
		out.append({
			"public_id": _public_of(pid), 
			"display_name": str(rec.get("display_name", "")), 
		})
	return out


func _pack_refs_from(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for item in raw:
		var pub: = ""
		var nam: = ""
		if item is Dictionary:
			pub = str((item as Dictionary).get("public_id", "")).strip_edges()
			nam = str((item as Dictionary).get("display_name", ""))
		else:
			pub = str(item).strip_edges()
		if pub == "":
			continue

		if Profile.is_player_id(pub) or (pub.length() == 36 and pub.find("-") >= 0):
			continue
		out.append({"public_id": pub, "display_name": nam})
	return out


func _pack_friend_row(row: Dictionary) -> Dictionary:
	return {
		"public_id": str(row.get("public_id", "")), 
		"display_name": str(row.get("display_name", "")), 
		"online": bool(row.get("online", false)), 
		"last_seen": int(row.get("last_seen", 0)), 
		"session_id": row.get("session_id", null), 
		"is_favorite": bool(row.get("is_favorite", false)), 
	}
