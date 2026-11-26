extends RefCounted





const BAN_PATH: = "user://moderation_bans.json"
const VOTE_WINDOW_SEC: = 30
const VOTE_COOLDOWN_SEC: = 60
const VOTE_REJOIN_BLOCK_SEC: = 600
const REASON_MAX: = 100

var session: CoopSession

var now_override: = 0
var store_ok: = true
var store_error: = ""
var store_locked: = false

var _bans: Dictionary = {}
var vote_target: = ""
var vote_started_at: = 0
var vote_seated_at_start: = 0
var vote_yes: Dictionary = {}
var vote_initiator: = ""

var _vote_rejoin_until: Dictionary = {}


func setup(s: CoopSession) -> void :
	session = s
	_clear_vote()
	_load()


func now_unix() -> int:
	if now_override > 0:
		return now_override
	return int(Time.get_unix_time_from_system())


static func canonicalize_ip(ip: String) -> String:
	var s: = ip.strip_edges().to_lower()
	if s.begins_with("[") and s.ends_with("]"):
		s = s.substr(1, s.length() - 2)
	if s.begins_with("::ffff:"):
		s = s.substr(7)
	var pct: = s.find("%")
	if pct >= 0:
		s = s.substr(0, pct)
	return s




func _ban_active(rec: Variant) -> bool:
	if typeof(rec) != TYPE_DICTIONARY or not bool(rec.get("banned", false)):
		return false
	var until: = int(rec.get("ban_until", 0))
	return until <= 0 or until > now_unix()


func is_banned(player_id: String, ip: String) -> bool:
	var pid: = player_id.strip_edges().to_lower()
	var cip: = canonicalize_ip(ip)
	if pid != "" and _bans.has(pid) and _ban_active(_bans[pid]):
		return true
	if cip == "":
		return false
	for key in _bans:
		var rec: Variant = _bans[key]
		if not _ban_active(rec):
			continue
		var ips: Variant = rec.get("ban_ips", [])
		if typeof(ips) != TYPE_ARRAY:
			continue
		for raw in ips:
			if canonicalize_ip(str(raw)) == cip:
				return true
	return false


func kick(player_id: String) -> bool:
	if session == null or not session.is_authority():
		return false
	var pid: = player_id.strip_edges().to_lower()
	if pid == "" or not session.drop_player(pid, "kicked"):
		return false
	var rec: = _rec(pid)
	rec["kick_count"] = int(rec.get("kick_count", 0)) + 1
	_bans[pid] = rec
	_save()
	return true



func ban(player_id: String, reason: String = "", minutes: int = 0) -> bool:
	if session == null or not session.is_authority():
		return false
	var pid: = player_id.strip_edges().to_lower()
	if pid == "" or not Profile.is_player_id(pid):
		return false
	var ip: = canonicalize_ip(session.ip_for_player(pid))
	var rec: = _rec(pid)
	rec["banned"] = true
	rec["ban_until"] = now_unix() + minutes * 60 if minutes > 0 else 0
	var clean_reason: = reason.strip_edges()
	if clean_reason.length() > REASON_MAX:
		clean_reason = clean_reason.substr(0, REASON_MAX)
	rec["ban_reason"] = clean_reason
	var ips: Array = rec.get("ban_ips", [])
	if ip != "" and not _ips_has(ips, ip):
		ips.append(ip)
	rec["ban_ips"] = ips
	rec["kick_count"] = int(rec.get("kick_count", 0)) + 1
	_bans[pid] = rec
	_save()
	session.drop_player(pid, "banned")
	return true


func unban(player_id: String) -> bool:
	if session == null or not session.is_authority():
		return false
	var pid: = player_id.strip_edges().to_lower()
	if pid == "" or not _bans.has(pid):
		return false
	var rec: = _rec(pid)
	if not bool(rec.get("banned", false)):
		return false
	rec["banned"] = false
	rec["ban_until"] = 0
	rec["ban_ips"] = []
	_bans[pid] = rec
	_save()
	return true


func ban_until(player_id: String) -> int:
	var pid: = player_id.strip_edges().to_lower()
	if not _bans.has(pid) or not _ban_active(_bans[pid]):
		return -1
	return int(_bans[pid].get("ban_until", 0))


func start_vote(target_player_id: String, initiator_player_id: String) -> bool:
	if session == null or not session.is_authority():
		return false
	tick(0.0)
	var target: = target_player_id.strip_edges().to_lower()
	var initiator: = initiator_player_id.strip_edges().to_lower()
	if not session.is_player_seated(target) or not session.is_player_seated(initiator):
		return false
	if session.is_session_owner(target):
		return false
	if vote_target != "":
		return false
	if session.has_method("same_session_scope") and not session.same_session_scope(target, initiator):
		return false
	var rec: = _rec(target)
	if int(rec.get("vote_kick_cooldown_until", 0)) > now_unix():
		return false
	vote_target = target
	vote_initiator = initiator
	vote_started_at = now_unix()
	if session.has_method("seated_connected_count_in_scope"):
		vote_seated_at_start = int(session.seated_connected_count_in_scope(target))
	else:
		vote_seated_at_start = session.seated_connected_count()
	vote_yes = {}
	vote_yes[initiator] = true
	_maybe_pass_vote()
	return true


func cast_vote(voter_player_id: String, yes: bool) -> bool:
	if session == null or not session.is_authority():
		return false
	tick(0.0)
	if vote_target == "":
		return false
	var voter: = voter_player_id.strip_edges().to_lower()
	if not session.is_player_seated(voter):
		return false
	if session.has_method("same_session_scope") and not session.same_session_scope(voter, vote_target):
		return false
	if yes:
		vote_yes[voter] = true
	else:
		vote_yes.erase(voter)
	_maybe_pass_vote()
	return true


func on_departed(player_id: String) -> void :
	var pid: = player_id.strip_edges().to_lower()
	if pid == "":
		return
	if vote_target == "":
		return
	vote_yes.erase(pid)
	if pid == vote_target:
		_end_vote(false)
		return
	_maybe_pass_vote()


func tick(_delta: float = 0.0) -> void :
	if vote_target == "":
		return
	if now_unix() - vote_started_at >= VOTE_WINDOW_SEC:
		_end_vote(false)


func vote_snapshot() -> Dictionary:
	if vote_target == "":
		return {}

	var pub: = ""
	if session != null and session.has_method("public_id_for_player_id"):
		pub = str(session.call("public_id_for_player_id", vote_target))
	return {
		"target": pub, 
		"yes": vote_yes.size(), 
		"seated": vote_seated_at_start, 
		"ends_at": vote_started_at + VOTE_WINDOW_SEC, 
	}


func vote_rejoin_blocked_until(player_id: String, session_id: String) -> int:
	var pid: = player_id.strip_edges().to_lower()
	var sid: = str(session_id)
	if pid == "" or sid == "" or sid == "<null>":
		return 0
	var row: Variant = _vote_rejoin_until.get(pid, {})
	if typeof(row) != TYPE_DICTIONARY:
		return 0
	return int((row as Dictionary).get(sid, 0))


func is_vote_rejoin_blocked(player_id: String, session_id: String) -> bool:
	return vote_rejoin_blocked_until(player_id, session_id) > now_unix()


func block_vote_rejoin(player_id: String, session_id: String, seconds: int = VOTE_REJOIN_BLOCK_SEC) -> void :
	var pid: = player_id.strip_edges().to_lower()
	var sid: = str(session_id)
	if pid == "" or sid == "" or sid == "<null>":
		return
	var row: Dictionary = {}
	var existing: Variant = _vote_rejoin_until.get(pid, {})
	if typeof(existing) == TYPE_DICTIONARY:
		row = (existing as Dictionary).duplicate(true)
	row[sid] = now_unix() + seconds
	_vote_rejoin_until[pid] = row


func clear_vote_rejoin_block(player_id: String, session_id: String) -> void :
	var pid: = player_id.strip_edges().to_lower()
	var sid: = str(session_id)
	if not _vote_rejoin_until.has(pid):
		return
	var row: Dictionary = _vote_rejoin_until[pid]
	row.erase(sid)
	if row.is_empty():
		_vote_rejoin_until.erase(pid)
	else:
		_vote_rejoin_until[pid] = row


func _maybe_pass_vote() -> void :
	if vote_target == "":
		return
	if vote_yes.size() * 2 > vote_seated_at_start:
		var target: = vote_target
		var sid: = ""
		if session != null and session.sessions != null and session.sessions.has_method("get_record"):
			var rec_sess: Dictionary = session.sessions.get_record(target)
			var raw: Variant = rec_sess.get("session_id", "")
			if raw != null:
				sid = str(raw)
		_end_vote(true)
		if sid != "":
			block_vote_rejoin(target, sid)
		session.drop_player(target, "vote kicked")
		var rec: = _rec(target)
		rec["kick_count"] = int(rec.get("kick_count", 0)) + 1
		_bans[target] = rec
		_save()


func _end_vote(passed: bool) -> void :
	if vote_target != "":
		var rec: = _rec(vote_target)
		rec["vote_kick_cooldown_until"] = now_unix() + VOTE_COOLDOWN_SEC
		_bans[vote_target] = rec
		_save()
	_clear_vote()


func _clear_vote() -> void :
	vote_target = ""
	vote_started_at = 0
	vote_seated_at_start = 0
	vote_yes = {}
	vote_initiator = ""


func _rec(pid: String) -> Dictionary:
	if _bans.has(pid) and typeof(_bans[pid]) == TYPE_DICTIONARY:
		return (_bans[pid] as Dictionary).duplicate(true)
	return {
		"banned": false, 
		"ban_until": 0, 
		"ban_reason": "", 
		"ban_ips": [], 
		"kick_count": 0, 
		"vote_kick_cooldown_until": 0, 
	}


func _ips_has(ips: Array, ip: String) -> bool:
	for raw in ips:
		if canonicalize_ip(str(raw)) == ip:
			return true
	return false


func _parse_ban_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text: = FileAccess.get_file_as_string(path)
	var stripped: = text.strip_edges()
	if not (stripped.begins_with("{") and stripped.ends_with("}") and stripped.find(":") >= 0):
		return null
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


func _load() -> void :
	_bans = {}
	store_ok = true
	store_locked = false
	store_error = ""
	var main_exists: = FileAccess.file_exists(BAN_PATH)
	var bak_exists: = FileAccess.file_exists(BAN_PATH + ".bak")
	if not main_exists and not bak_exists:
		return
	var parsed: Variant = _parse_ban_dict(BAN_PATH)
	if typeof(parsed) != TYPE_DICTIONARY and bak_exists:
		push_warning("moderation: ban file unreadable; falling back to .bak")
		parsed = _parse_ban_dict(BAN_PATH + ".bak")
		if typeof(parsed) == TYPE_DICTIONARY:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(BAN_PATH + ".bak"), ProjectSettings.globalize_path(BAN_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		store_ok = false
		store_locked = true
		store_error = "Moderation ban file and backup are unreadable"
		push_error(store_error)
		return
	_bans = parsed


func _save() -> void :
	if store_locked:
		push_error("moderation: ban file unreadable; refusing to overwrite")
		return
	Profile.write_atomic(BAN_PATH, JSON.stringify(_bans), false)
