class_name AnimNet
extends RefCounted















const STANCES: = ["none", "pistol", "rifle", "melee"]

const EVENTS: = ["", "fire", "reload", "throw", "swing", "swing_heavy", "hurt", "jump", "land", "emote", "die", "revive", "draw", "down", 
	"eat", "drink", "med", "gasp", "repair", "refuel", "panel", "vault", "climb_out"]
const ZCLIPS: = ["walk", "walk_b", "walk_c", "run", "idle", "attack", "attack_b", "kick", "headbutt", "scream", "hit", 
	"hit_b", "standup", "transition", "death", "death_b", "death_c", "bang", "crawl", "bite", 
	"wade", "swim", "climb_window", "door_break", "spit", "grab", "shove"]

const ZLOOPS: = ["walk", "walk_b", "walk_c", "run", "idle", "crawl", "wade", "swim"]
const EV_KEEP: = 6


static func pack_player(st: Dictionary) -> int:
	var a: = int(st.get("state", 0)) & 15
	var dir: = int(round(wrapf(float(st.get("dir", 0.0)), 0.0, TAU) / TAU * 256.0)) & 255
	a |= dir << 4
	a |= (clampi(int(round(float(st.get("speed", 0.0)) / 0.25)), 0, 31)) << 12
	a |= (clampi(int(st.get("emote", 0)), 0, 7)) << 17
	a |= (maxi(0, STANCES.find(str(st.get("stance", "none"))))) << 20
	a |= (1 if st.get("aiming", false) else 0) << 22
	a |= (1 if st.get("sprint", false) else 0) << 23
	a |= (clampi(int(round(float(st.get("revive", 0.0)) * 15.0)), 0, 15)) << 24
	a |= (clampi(int(st.get("death", 0)), 0, 3)) << 28
	a |= (1 if st.get("injured", false) else 0) << 30
	a |= (1 if st.get("carrying", false) else 0) << 31
	a |= (1 if st.get("dragging", false) else 0) << 32
	return a


static func unpack_player(a: int) -> Dictionary:
	return {
		"state": a & 15, 
		"dir": float((a >> 4) & 255) / 256.0 * TAU, 
		"speed": float((a >> 12) & 31) * 0.25, 
		"emote": (a >> 17) & 7, 
		"stance": STANCES[(a >> 20) & 3], 
		"aiming": ((a >> 22) & 1) == 1, 
		"sprint": ((a >> 23) & 1) == 1, 
		"revive": float((a >> 24) & 15) / 15.0, 
		"death": (a >> 28) & 3, 
		"injured": ((a >> 30) & 1) == 1, 
		"carrying": ((a >> 31) & 1) == 1, 
		"dragging": ((a >> 32) & 1) == 1, 
	}


static func pack_zombie(clip: String, variant: int, rate: float, seq: int) -> PackedByteArray:
	var b: = PackedByteArray()
	b.resize(3)
	b[0] = (maxi(0, ZCLIPS.find(clip)) & 31) | ((variant & 7) << 5)
	b[1] = clampi(int(round(rate * 32.0)), 0, 255)
	b[2] = seq & 255
	return b


static func unpack_zombie(b: PackedByteArray, at: = 0) -> Dictionary:
	if b.size() < at + 3:
		return {}
	return {"clip": ZCLIPS[mini(b[at] & 31, ZCLIPS.size() - 1)], "variant": b[at] >> 5, "rate": float(b[at + 1]) / 32.0, "seq": b[at + 2]}


static func event_code(name: String) -> int:
	return maxi(0, EVENTS.find(name))


static func event_name(code: int) -> String:
	var c: = code & 255
	return EVENTS[c] if c < EVENTS.size() else ""



static func push_event(ring: PackedInt32Array, seq: int, code: int) -> PackedInt32Array:
	ring.append(seq)
	ring.append(code)
	while ring.size() > EV_KEEP * 2:
		ring = ring.slice(2)
	return ring



static func new_events(ring: PackedInt32Array, last_seq: int) -> Array:
	var out: = []
	for i in range(0, ring.size() - 1, 2):
		if ring[i] > last_seq:
			out.append([ring[i], ring[i + 1]])
	return out


static func bytes_of(v: Variant) -> int:
	return var_to_bytes(v).size()
