extends RefCounted















const SESSION_ID_LEN: = 8
const ROOM_CODE_LEN: = 5
const SESSION_ID_ALPHABET: = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const NAME_MIN: = 1
const NAME_MAX: = 32
const MIN_PLAYERS: = 2
const MAX_PLAYERS_CAP: = 8
const DEFAULT_MAX_PLAYERS: = 4
const PASSWORD_MAX: = 64
const MAX_SESSION_PW_FAILS: = 3
const SESSION_PW_LOCKOUT_SEC: = 60
const CREATE_COOLDOWN_SEC: = 10
const MAX_SESSIONS: = 64
const MAX_LIST: = 50
const MAX_REQUESTS_PER_SEC: = 8
const REQUEST_TYPES: = ["sess_list", "sess_create", "sess_join", "sess_quick", "sess_quick_play", "sess_friend", "sess_leave"]

var sessions: Dictionary = {}
var _by_room: Dictionary = {}
var records: Dictionary = {}
var _by_public: Dictionary = {}
var _last_create: Dictionary = {}
var _req_window: Dictionary = {}
var max_sessions: = MAX_SESSIONS
var host: = ""
var port: = 0
var now_override: = -1
var core_writer: Callable = Callable()
var on_member_left: Callable = Callable()
var on_session_closed: Callable = Callable()
var friends_check: Callable = Callable()

var _pw_fails: Dictionary = {}

var pw_lockout_sec: = SESSION_PW_LOCKOUT_SEC
var code_lockout_sec: = SESSION_PW_LOCKOUT_SEC
var _code_fails: Dictionary = {}

var join_gate: Callable = Callable()
var store_path: = ""
var store_writes: = 0
var _dirty: = false


func _now() -> int:
	return now_override if now_override >= 0 else int(Time.get_unix_time_from_system())




func register_player(player_id: String, public_id: String) -> void :
	if player_id == "" or public_id == "":
		return
	if not records.has(player_id):
		records[player_id] = {"public_id": public_id, "online": false, "last_seen": 0, "session_id": null}
		_dirty = true
	elif records[player_id].public_id != public_id:
		_by_public.erase(records[player_id].public_id)
		records[player_id].public_id = public_id
		_dirty = true
	_by_public[public_id] = player_id


func get_record(player_id: String) -> Dictionary:
	return records.get(player_id, {})


func connect_player(player_id: String) -> void :
	if records.has(player_id):
		_set_core(player_id, {"online": true, "last_seen": _now()})


func disconnect_player(player_id: String) -> void :
	if not records.has(player_id):
		return
	var rec: Dictionary = records[player_id]
	if not rec.online and rec.session_id == null:
		return
	_remove_from_session(player_id)
	_set_core(player_id, {"online": false, "session_id": null, "last_seen": _now()})




func are_mutual_friends(a: String, b: String) -> bool:
	if friends_check.is_valid():
		return bool(friends_check.call(a, b))
	return false


func friend_presence(viewer_id: String, target_public_id: String) -> Dictionary:
	var target: = str(_by_public.get(target_public_id, ""))
	if target == "" or not are_mutual_friends(viewer_id, target):
		return {}
	var rec: Dictionary = records[target]
	return {"public_id": rec.public_id, "online": rec.online, "last_seen": rec.last_seen, "session_id": rec.session_id}




func has_session(session_id: String) -> bool:
	return sessions.has(session_id)


func create_session(player_id: String, p_name: Variant, p_max: Variant = DEFAULT_MAX_PLAYERS, p_password: Variant = "", p_private: Variant = false) -> Dictionary:
	if not records.has(player_id) or not records[player_id].online:
		return _err("unknown_player")
	if typeof(p_name) != TYPE_STRING or typeof(p_password) != TYPE_STRING:
		return _err("bad_request")
	if typeof(p_max) != TYPE_INT and typeof(p_max) != TYPE_FLOAT:
		return _err("bad_max_players")
	var name: = _sanitize_name(p_name)
	if name.length() < NAME_MIN or name.length() > NAME_MAX or str(p_name).length() > NAME_MAX * 4:
		return _err("bad_name")
	var max_players: = int(p_max)
	if max_players < MIN_PLAYERS or max_players > MAX_PLAYERS_CAP:
		return _err("bad_max_players")
	var password: String = p_password
	if password.length() > PASSWORD_MAX:
		return _err("bad_password_len")
	var last: int = _last_create.get(player_id, - CREATE_COOLDOWN_SEC - 1)
	if _now() - last <= CREATE_COOLDOWN_SEC:
		return _err("rate_limited")
	if sessions.size() >= max_sessions:
		return _err("server_full")
	var sid: = _new_session_id()
	var salt: = Crypto.new().generate_random_bytes(16).hex_encode()
	var room: = _new_room_code()
	var is_private: = bool(p_private)
	sessions[sid] = {
		"name": name, 
		"max_players": max_players, 
		"salt": salt, 
		"pw_hash": _hash(salt, password) if password != "" else "", 
		"members": [], 
		"created": _now(), 
		"room_code": room, 
		"private": is_private, 
	}
	_by_room[room] = sid
	_last_create[player_id] = _now()
	var joined: = join_session(player_id, sid, password)
	if not joined.ok:
		_by_room.erase(room)
		sessions.erase(sid)
		return joined
	return {"ok": true, "session_id": sid, "room_code": room}


func list_sessions() -> Array:
	var ids: = sessions.keys()
	ids.sort_custom( func(a, b): return sessions[a].created < sessions[b].created or (sessions[a].created == sessions[b].created and a < b))
	var out: Array = []
	for sid in ids:
		if out.size() >= MAX_LIST:
			break
		if bool(sessions[sid].get("private", false)):
			continue
		out.append(_public_row(sid))
	return out


func join_session(player_id: String, session_id: Variant, password: Variant = "") -> Dictionary:
	if not records.has(player_id) or not records[player_id].online:
		return _err("unknown_player")
	if not _valid_session_id(session_id):
		return _err("invalid_session_id")
	if typeof(password) != TYPE_STRING or str(password).length() > PASSWORD_MAX:
		return _err("bad_password")
	var sid: String = session_id
	if not sessions.has(sid):
		return _err("unknown_session")
	var s: Dictionary = sessions[sid]
	if join_gate.is_valid():
		var blocked: = str(join_gate.call(player_id, sid))
		if blocked != "":
			return _err(blocked)
	if records[player_id].session_id == sid:
		return {"ok": true, "session_id": sid}
	if s.members.size() >= s.max_players:
		return _err("session_full")
	if s.pw_hash != "":
		if _session_pw_locked(player_id):
			return _err("locked")
		if _hash(s.salt, password) != s.pw_hash:
			_note_session_pw_fail(player_id)
			if _session_pw_locked(player_id):
				return _err("locked")
			return _err("bad_password")
		_clear_session_pw_fail(player_id)
	_remove_from_session(player_id)
	s.members.append(player_id)
	_set_core(player_id, {"session_id": sid, "last_seen": _now()})
	return {"ok": true, "session_id": sid}


func quick_join(player_id: String) -> Dictionary:
	if not records.has(player_id) or not records[player_id].online:
		return _err("unknown_player")
	var best: = ""
	for sid in sessions:
		var s: Dictionary = sessions[sid]
		if s.pw_hash != "" or bool(s.get("private", false)) or s.members.size() >= s.max_players or records[player_id].session_id == sid:
			continue

		if best == "" or s.members.size() > sessions[best].members.size()\
		or (s.members.size() == sessions[best].members.size() and s.created < sessions[best].created):
			best = sid
	if best == "":
		return _err("no_open_session")
	return join_session(player_id, best)


func quick_join_or_create(player_id: String) -> Dictionary:
	var q: = quick_join(player_id)
	if bool(q.get("ok", false)) or str(q.get("error", "")) != "no_open_session":
		return q
	return _spawn_open_session(player_id, "Quick Play")


func join_room(player_id: String, code: Variant, password: Variant = "") -> Dictionary:
	if not records.has(player_id) or not records[player_id].online:
		return _err("unknown_player")
	if _room_code_locked(player_id):
		return _err("locked")
	var raw: = str(code).strip_edges().to_upper()
	if not _valid_room_code(raw):
		_note_code_fail(player_id)
		if _room_code_locked(player_id):
			return _err("locked")
		return _err("invalid_room_code")
	if not _by_room.has(raw):
		_note_code_fail(player_id)
		if _room_code_locked(player_id):
			return _err("locked")
		return _err("unknown_room")
	_clear_code_fail(player_id)
	var sid: = str(_by_room[raw])

	if sessions.has(sid) and str(sessions[sid].get("pw_hash", "")) != "" and str(password) == "":
		return _err("password_required")
	return join_session(player_id, sid, password)


func room_code_locked(player_id: String) -> bool:
	return _room_code_locked(player_id)


func join_friend(player_id: String, friend_public_id: Variant, password: Variant = "") -> Dictionary:
	if typeof(friend_public_id) != TYPE_STRING:
		return _err("not_friends")
	var target: = str(_by_public.get(friend_public_id, ""))

	if target == "" or not are_mutual_friends(player_id, target):
		return _err("not_friends")
	var rec: Dictionary = records[target]
	if not rec.online or rec.session_id == null:
		return _err("friend_not_in_session")
	return join_session(player_id, rec.session_id, password)


func leave_session(player_id: String) -> void :
	if not records.has(player_id) or records[player_id].session_id == null:
		return
	_remove_from_session(player_id)
	_set_core(player_id, {"session_id": null, "last_seen": _now()})




func handle_request(player_id: String, msg: Dictionary) -> Dictionary:
	var kind: = str(msg.get("t", ""))
	if not (kind in REQUEST_TYPES):
		return _reply(kind, _err("bad_request"))
	if not _rate_ok(player_id):
		return _reply(kind, _err("rate_limited"))
	match kind:
		"sess_list":
			return _reply(kind, {"ok": true, "sessions": list_sessions()})
		"sess_create":
			return _reply(kind, create_session(player_id, msg.get("name", ""), msg.get("max_players", DEFAULT_MAX_PLAYERS), msg.get("password", ""), msg.get("private", false)))
		"sess_join":
			if str(msg.get("room_code", "")) != "":
				return _reply(kind, join_room(player_id, msg.get("room_code", ""), msg.get("password", "")))
			return _reply(kind, join_session(player_id, msg.get("session_id", ""), msg.get("password", "")))
		"sess_quick":
			return _reply(kind, quick_join(player_id))
		"sess_quick_play":
			return _reply(kind, quick_join_or_create(player_id))
		"sess_friend":
			return _reply(kind, join_friend(player_id, msg.get("public_id", ""), msg.get("password", "")))
		"sess_leave":
			leave_session(player_id)
			return _reply(kind, {"ok": true})
	return _reply(kind, _err("bad_request"))




func save_store() -> Error:
	if store_path == "" or not _dirty:
		return OK
	var out: = {}
	for pid in records:
		var r: Dictionary = records[pid]
		out[pid] = {"public_id": r.public_id, "online": r.online, "last_seen": r.last_seen, "session_id": r.session_id}
	var tmp: = store_path + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(out))
	f.close()
	var err: = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(store_path))
	if err != OK:
		return err
	_dirty = false
	store_writes += 1
	return OK


func load_store() -> Error:
	if store_path == "" or not FileAccess.file_exists(store_path):
		return ERR_FILE_NOT_FOUND
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(store_path))
	if typeof(data) != TYPE_DICTIONARY:
		return ERR_PARSE_ERROR
	for pid in data:
		var r: Variant = data[pid]
		if typeof(r) != TYPE_DICTIONARY or typeof(r.get("public_id")) != TYPE_STRING:
			continue
		register_player(str(pid), r.public_id)

		records[pid].last_seen = int(r.get("last_seen", 0))
		records[pid].online = false
		records[pid].session_id = null
	_dirty = false
	return OK




func _set_core(player_id: String, fields: Dictionary) -> void :
	var rec: Dictionary = records[player_id]
	var changed: = {}
	for k in fields:
		if rec.get(k) != fields[k] and k != "last_seen":
			changed[k] = fields[k]
	if changed.is_empty():
		return
	if fields.has("last_seen"):
		changed["last_seen"] = fields.last_seen
	for k in changed:
		rec[k] = changed[k]
	_dirty = true
	if core_writer.is_valid():
		core_writer.call(player_id, changed)


func _remove_from_session(player_id: String) -> void :
	var sid: Variant = records[player_id].session_id
	if sid == null or not sessions.has(sid):
		return
	sessions[sid].members.erase(player_id)
	if on_member_left.is_valid():
		on_member_left.call(player_id, sid)
	if sessions[sid].members.is_empty():
		var room: = str(sessions[sid].get("room_code", ""))
		if room != "":
			_by_room.erase(room)
		sessions.erase(sid)
		if on_session_closed.is_valid():
			on_session_closed.call(sid)


func _public_row(sid: String) -> Dictionary:
	var s: Dictionary = sessions[sid]
	return {
		"session_id": sid, 
		"name": s.name, 
		"player_count": s.members.size(), 
		"max_players": s.max_players, 
		"has_password": s.pw_hash != "", 
		"host": host, 
		"port": port, 
	}


func _reply(kind: String, body: Dictionary) -> Dictionary:
	body["t"] = kind
	return body



func _expire_session_pw_fail(player_id: String) -> void :
	var existing: Variant = _pw_fails.get(player_id, {})
	if typeof(existing) != TYPE_DICTIONARY:
		return
	var until: = int((existing as Dictionary).get("lock_until", 0))
	if until > 0 and until <= _now():
		_pw_fails.erase(player_id)


func _session_pw_locked(player_id: String) -> bool:
	_expire_session_pw_fail(player_id)
	var rec: Variant = _pw_fails.get(player_id, {})
	if typeof(rec) != TYPE_DICTIONARY:
		return false
	return int(rec.get("lock_until", 0)) > _now()


func _note_session_pw_fail(player_id: String) -> void :
	_expire_session_pw_fail(player_id)
	var rec: Dictionary = {}
	var existing: Variant = _pw_fails.get(player_id, {})
	if typeof(existing) == TYPE_DICTIONARY:
		rec = (existing as Dictionary).duplicate(true)
	var count: = int(rec.get("count", 0)) + 1
	rec["count"] = count
	if count >= MAX_SESSION_PW_FAILS:
		rec["lock_until"] = _now() + int(pw_lockout_sec)
	_pw_fails[player_id] = rec


func _clear_session_pw_fail(player_id: String) -> void :
	_pw_fails.erase(player_id)


func _err(code: String) -> Dictionary:
	return {"ok": false, "error": code}


func _rate_ok(player_id: String) -> bool:
	var now: = _now()
	var w: Dictionary = _req_window.get(player_id, {"sec": now, "n": 0})
	if w.sec != now:
		w = {"sec": now, "n": 0}
	w.n += 1
	_req_window[player_id] = w
	return w.n <= MAX_REQUESTS_PER_SEC


func _spawn_open_session(player_id: String, p_name: String) -> Dictionary:
	if not records.has(player_id) or not records[player_id].online:
		return _err("unknown_player")
	if sessions.size() >= max_sessions:
		return _err("server_full")
	var sid: = _new_session_id()
	var salt: = Crypto.new().generate_random_bytes(16).hex_encode()
	var room: = _new_room_code()
	sessions[sid] = {
		"name": p_name, 
		"max_players": DEFAULT_MAX_PLAYERS, 
		"salt": salt, 
		"pw_hash": "", 
		"members": [], 
		"created": _now(), 
		"room_code": room, 
		"private": false, 
	}
	_by_room[room] = sid
	return join_session(player_id, sid)


func _valid_room_code(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING or str(v).length() != ROOM_CODE_LEN:
		return false
	for c in str(v):
		if SESSION_ID_ALPHABET.find(c) == -1:
			return false
	return true


func _new_room_code() -> String:
	var crypto: = Crypto.new()
	while true:
		var bytes: = crypto.generate_random_bytes(ROOM_CODE_LEN)
		var code: = ""
		for b in bytes:
			code += SESSION_ID_ALPHABET[b % SESSION_ID_ALPHABET.length()]
		if not _by_room.has(code):
			return code
	return ""


func _expire_code_fail(player_id: String) -> void :
	var existing: Variant = _code_fails.get(player_id, {})
	if typeof(existing) != TYPE_DICTIONARY:
		return
	if int((existing as Dictionary).get("lock_until", 0)) > 0 and int((existing as Dictionary).get("lock_until", 0)) <= _now():
		_code_fails.erase(player_id)


func _room_code_locked(player_id: String) -> bool:
	_expire_code_fail(player_id)
	var rec: Variant = _code_fails.get(player_id, {})
	if typeof(rec) != TYPE_DICTIONARY:
		return false
	return int(rec.get("lock_until", 0)) > _now()


func _note_code_fail(player_id: String) -> void :
	_expire_code_fail(player_id)
	var rec: Dictionary = {}
	var existing: Variant = _code_fails.get(player_id, {})
	if typeof(existing) == TYPE_DICTIONARY:
		rec = (existing as Dictionary).duplicate(true)
	var count: = int(rec.get("count", 0)) + 1
	rec["count"] = count
	if count >= MAX_SESSION_PW_FAILS:
		rec["lock_until"] = _now() + int(code_lockout_sec)
	_code_fails[player_id] = rec


func _clear_code_fail(player_id: String) -> void :
	_code_fails.erase(player_id)


func _valid_session_id(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING or str(v).length() != SESSION_ID_LEN:
		return false
	for c in str(v):
		if SESSION_ID_ALPHABET.find(c) == -1:
			return false
	return true


func _new_session_id() -> String:
	var crypto: = Crypto.new()
	while true:
		var bytes: = crypto.generate_random_bytes(SESSION_ID_LEN)
		var sid: = ""
		for b in bytes:
			sid += SESSION_ID_ALPHABET[b % SESSION_ID_ALPHABET.length()]
		if not sessions.has(sid):
			return sid
	return ""


func _sanitize_name(raw: String) -> String:
	var out: = ""
	for c in raw:
		var code: = c.unicode_at(0)

		if code < 32 or code == 127 or (code >= 8203 and code <= 8207) or (code >= 8234 and code <= 8238) or (code >= 8294 and code <= 8297) or code == 65279:
			out += " "
		else:
			out += c
	while out.find("  ") != -1:
		out = out.replace("  ", " ")
	return out.strip_edges()


func _hash(salt: String, password: String) -> String:
	return (salt + password).sha256_text()
