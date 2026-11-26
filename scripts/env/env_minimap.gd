class_name EnvMinimap
extends RefCounted







const PAD: = 6.0
const REGION_COLORS: = {
	"forest": Color(0.13, 0.2, 0.12), "village": Color(0.25, 0.21, 0.14), "swamp": Color(0.14, 0.19, 0.16), 
	"town": Color(0.22, 0.19, 0.14), "mall": Color(0.24, 0.23, 0.22), "bowling": Color(0.22, 0.17, 0.2), 
	"aquarium": Color(0.15, 0.2, 0.24), 
}
const C_SITE: = Color(0.95, 0.95, 0.95)
const C_SITE_LOCKED: = Color(0.55, 0.55, 0.55)

static var _rev: = -1
static var _bounds: = Rect2()
static var _edges: Array = []
static var _homes: Array[Rect2] = []


static func _refresh() -> void :
	if _rev == Expansions.revision:
		return
	_rev = Expansions.revision
	var r: Rect2 = MapLayout.SAFE_RECT
	for name in Expansions.unlocked:
		r = r.merge(Expansions.REGIONS[name])
	_bounds = r.grow(PAD)
	_edges = RadiationGate.runs()
	if _homes.is_empty():
		for e in EnvLayout.village_entries():
			_homes.append(EnvLayout.entry_rect(e))



static func bounds() -> Rect2:
	_refresh()
	return _bounds



static func region_fills() -> Array:
	var out: = []
	for name in Expansions.unlocked:
		out.append({"rect": Expansions.REGIONS[name], "color": REGION_COLORS[name], "region": name})
	return out



static func edges() -> Array:
	_refresh()
	return _edges



static func home_rects() -> Array[Rect2]:
	_refresh()
	return _homes if Expansions.is_unlocked("village") else ([] as Array[Rect2])




static func site_icons(run: Dictionary) -> Array:
	var out: = []
	for s in EnvLayout.SITES:
		var region: String = EnvLayout.SITES[s].get("region", EnvMissions.SITE_UNLOCK_REGION)
		if not Expansions.is_unlocked(region):
			continue
		out.append({"site": s, "pos": EnvLayout.SITES[s].door, "open": not run.is_empty() and EnvMissions.can_enter(run, s)})
	return out
