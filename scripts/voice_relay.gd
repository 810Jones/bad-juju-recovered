class_name VoiceRelay
extends RefCounted











const MAGIC: = 86
const HEADER_BYTES: = 4
const MAX_FRAME_BYTES: = 400
const MAX_FRAMES_PER_SEC: = 50
const MAX_MUTED: = 64
const MAX_PUBLIC_ID_LEN: = 32
const SLOT_PREFIX_BYTES: = 4
const _MUTED_KEY: = "muted"
const _BLOCKED_KEY: = "blocked"





static func public_id_of(players: Dictionary, slot: int) -> String:
	if not players.has(slot) or typeof(players[slot]) != TYPE_DICTIONARY:
		return ""
	return str(players[slot].get("public_id", ""))



static func private_id_of(players: Dictionary, slot: int) -> String:
	if not players.has(slot) or typeof(players[slot]) != TYPE_DICTIONARY:
		return ""
	return str(players[slot].get("player_id", ""))



static func slot_for_public_id(players: Dictionary, pub: String) -> int:
	if pub == "" or pub.length() > MAX_PUBLIC_ID_LEN:
		return 0
	for key in players:
		if public_id_of(players, int(key)) == pub:
			return int(key)
	return 0


static func _slot_for_private_id(players: Dictionary, pid: String) -> int:
	if pid == "":
		return 0
	for key in players:
		if private_id_of(players, int(key)) == pid:
			return int(key)
	return 0




static func frame_ok(packet: PackedByteArray) -> bool:
	return packet.size() > HEADER_BYTES and packet.size() <= MAX_FRAME_BYTES and packet[0] == MAGIC



static func rate_take(table: Dictionary, key: int, now: float) -> bool:
	var rec: Dictionary = table.get(key, {"tokens": float(MAX_FRAMES_PER_SEC), "t": now})
	var elapsed: = maxf(0.0, now - float(rec.get("t", now)))
	var tokens: = minf(float(MAX_FRAMES_PER_SEC), float(rec.get("tokens", 0.0)) + elapsed * MAX_FRAMES_PER_SEC)
	var ok: = tokens >= 1.0
	if ok:
		tokens -= 1.0
	table[key] = {"tokens": tokens, "t": now}
	return ok


static func _live(rec: Variant) -> bool:
	if typeof(rec) != TYPE_DICTIONARY:
		return false
	return rec.get("connected", false) == true and rec.get("online", false) == true


static func _session_of(rec: Dictionary) -> String:
	var s: Variant = rec.get("session_id", null)
	return "" if s == null else str(s)


static func can_speak(players: Dictionary, slot: int) -> bool:
	if slot == 0 or not players.has(slot):
		return false
	var rec: Variant = players[slot]
	return _live(rec) and _session_of(rec) != ""


static func recipients(players: Dictionary, sender: int) -> Array[int]:
	var out: Array[int] = []
	if not can_speak(players, sender):
		return out
	var sess: = _session_of(players[sender])
	var pid: = private_id_of(players, sender)
	for key in players:
		var slot: = int(key)
		if slot == sender:
			continue
		var rec: Variant = players[key]
		if not _live(rec) or _session_of(rec) != sess:
			continue
		if pid != "" and pid in muted_of(players, slot):
			continue
		if blocks(players, slot, sender) or blocks(players, sender, slot):
			continue
		out.append(slot)
	out.sort()
	return out





static func blocked_of(players: Dictionary, slot: int) -> Array:
	if not players.has(slot) or typeof(players[slot]) != TYPE_DICTIONARY:
		return []
	var b: Variant = players[slot].get(_BLOCKED_KEY, [])
	if typeof(b) != TYPE_ARRAY:
		return []
	return (b as Array).duplicate()



static func blocks(players: Dictionary, a: int, b: int) -> bool:
	var pid: = private_id_of(players, b)
	return pid != "" and pid in blocked_of(players, a)





static func muted_of(players: Dictionary, slot: int) -> Array:
	if not players.has(slot) or typeof(players[slot]) != TYPE_DICTIONARY:
		return []
	var m: Variant = players[slot].get(_MUTED_KEY, [])
	if typeof(m) != TYPE_ARRAY:
		return []
	return (m as Array).duplicate()



static func muted_public_ids(players: Dictionary, slot: int) -> Array:
	var out: = []
	for pid in muted_of(players, slot):
		var s: = _slot_for_private_id(players, str(pid))
		var pub: = public_id_of(players, s)
		if pub != "":
			out.append(pub)
	return out




static func apply_mute(players: Dictionary, slot: int, msg: Dictionary) -> bool:
	if slot == 0 or not players.has(slot) or not _live(players[slot]):
		return false
	var target_v: Variant = msg.get("target", null)
	var on_v: Variant = msg.get("on", null)
	if typeof(target_v) != TYPE_STRING or typeof(on_v) != TYPE_BOOL:
		return false
	var tslot: = slot_for_public_id(players, str(target_v))
	if tslot == 0 or tslot == slot:
		return false
	var target: = private_id_of(players, tslot)
	if target == "" or target == private_id_of(players, slot):
		return false
	var list: = muted_of(players, slot)
	if on_v:
		if target in list:
			return true
		if list.size() >= MAX_MUTED:
			return false
		list.append(target)
	else:
		list.erase(target)
	players[slot][_MUTED_KEY] = list
	return true






static func stamp(slot: int, pub: String, frame: PackedByteArray) -> PackedByteArray:
	var id_bytes: = pub.to_ascii_buffer()
	if id_bytes.size() > MAX_PUBLIC_ID_LEN:
		id_bytes = PackedByteArray()
	var out: = PackedByteArray()
	out.resize(SLOT_PREFIX_BYTES)
	out.encode_s32(0, slot)
	out.append(id_bytes.size())
	out.append_array(id_bytes)
	out.append_array(frame)
	return out


static func unstamp(relayed: PackedByteArray) -> Dictionary:
	if relayed.size() <= SLOT_PREFIX_BYTES + 1:
		return {"ok": false}
	var n: = int(relayed[SLOT_PREFIX_BYTES])
	var at: = SLOT_PREFIX_BYTES + 1 + n
	if n > MAX_PUBLIC_ID_LEN or relayed.size() <= at + HEADER_BYTES or relayed[at] != MAGIC:
		return {"ok": false}
	return {
		"ok": true, 
		"slot": relayed.decode_s32(0), 
		"public_id": relayed.slice(SLOT_PREFIX_BYTES + 1, at).get_string_from_ascii(), 
		"frame": relayed.slice(at), 
	}
