class_name MapLayout
extends RefCounted






const GROUND_SIZE: = 900.0
const ROAD_WIDTH: = 10.0


const SAFE_RECT: = Rect2(-260, -200, 240, 260)
const HOUSE_SCALE: = 2.4



const STORE_ROAD: = Rect2(-20, -8, 200, 16)


const STORE_JUNCTION: = Rect2(-20, -24, 50, 48)
const STORE_LOT_RADIUS: = 30.0

const ROAD_MOUTH: = Vector3(-24, 0, 0)

const ZONES: = {
	"base": {"center": Vector3(-200, 0, 0), "radius": 34}, 
	"suburb_a": {"center": Vector3(-70, 0, -110), "radius": 60}, 
	"crossroads": {"center": Vector3(0, 0, 0), "radius": 40}, 
	"suburb_b": {"center": Vector3(70, 0, 110), "radius": 60}, 
	"radiation": {"center": Vector3(170, 0, -150), "radius": 60}, 
	"shop": {"center": Vector3(205, 0, 0), "radius": 30}, 
	"overview": {"center": Vector3(-140, 0, -70), "radius": 160}, 
}




const WAREHOUSE: = Vector3(-114, 0, 46)

const WAREHOUSE_RECT: = Rect2(-112, 36, 30, 20)



const POCKETS: = [
	{"center": Vector3(-150, 0, -60), "radius": 10, "loot": [[-4, 3], [5, -4]]}, 
	{"center": Vector3(-104, 0, 24), "radius": 9, "loot": [[0, -3]]}, 
	{"center": Vector3(-40, 0, -40), "radius": 10, "loot": [[3, 4], [-4, -3]]}, 
]



static func area_at(pos: Vector3) -> String:
	if in_pocket(pos):
		return "radiation"
	for z in ZONES:
		if z != "overview" and Vector2(pos.x, pos.z).distance_to(Vector2(ZONES[z].center.x, ZONES[z].center.z)) <= ZONES[z].radius:
			return z
	return "streets"


static func in_pocket(pos: Vector3) -> bool:
	for p in POCKETS:
		if Vector2(pos.x, pos.z).distance_to(Vector2(p.center.x, p.center.z)) <= p.radius:
			return true
	return false



static func pocket_loot() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in POCKETS:
		for l in p.loot:
			out.append(Vector3(p.center.x + l[0], 0, p.center.z + l[1]))
	return out




static func street_lot_open(p: Vector2) -> bool:
	if SAFE_RECT.grow(9).has_point(p) and not SAFE_RECT.grow(-9).has_point(p):
		return false
	for zn in ["base", "shop", "crossroads", "radiation"]:
		var z: Dictionary = ZONES[zn]
		if Vector2(z.center.x, z.center.z).distance_to(p) < z.radius + 6:
			return false
	for k in POCKETS:
		if Vector2(k.center.x, k.center.z).distance_to(p) < k.radius + 8:
			return false
	for r in ROADS:
		if Geometry2D.get_closest_point_to_segment(p, r[0], r[1]).distance_to(p) < ROAD_WIDTH / 2 + 9:
			return false
	for rect in building_rects() + [WAREHOUSE_RECT]:
		if rect.grow(9).has_point(p):
			return false
	return true



const ROADS: = [
	[Vector2(-166, 0), Vector2(190, 0)], 
	[Vector2(-120, -180), Vector2(-120, 180)], 
	[Vector2(0, -180), Vector2(0, 180)], 
	[Vector2(120, -180), Vector2(120, 180)], 
	[Vector2(-120, -180), Vector2(120, -180)], 
	[Vector2(-120, 180), Vector2(120, 180)], 
	[Vector2(120, -180), Vector2(190, -180)], 
]


const STREET_LOTS: = [
	{"from": Vector2(-100, -22), "to": Vector2(100, -22), "rot": 0.0, "step": 15}, 
	{"from": Vector2(-100, 22), "to": Vector2(100, 22), "rot": PI, "step": 15}, 
	{"from": Vector2(-142, -160), "to": Vector2(-142, 160), "rot": PI / 2, "step": 16}, 
	{"from": Vector2(-98, -160), "to": Vector2(-98, 160), "rot": - PI / 2, "step": 16}, 
	{"from": Vector2(-22, -160), "to": Vector2(-22, 160), "rot": PI / 2, "step": 16}, 
	{"from": Vector2(22, -160), "to": Vector2(22, 160), "rot": - PI / 2, "step": 16}, 
	{"from": Vector2(98, -160), "to": Vector2(98, 160), "rot": PI / 2, "step": 16}, 
	{"from": Vector2(142, -160), "to": Vector2(142, 160), "rot": - PI / 2, "step": 16}, 
]
const TOWN_MODELS: = [
	"1Story_Mat", "1Story_GableRoof_Mat", "1Story_RoundRoof_Mat", "1Story_Sign_Mat", 
	"2Story_Mat", "2Story_2_Mat", "2Story_Balcony_Mat", "2Story_Columns_Mat", "2Story_GableRoof_Mat", 
	"2Story_RoundRoof_Mat", "2Story_Sign_Mat", "2Story_Slim_Mat", "2Story_Stairs_Mat", "2Story_Wide_Mat", 
	"3Story_Balcony_Mat", "3Story_Slim_Mat", "3Story_Small_Mat", "4Story_Mat", "4Story_Center_Mat", 
]

const RUINS: = [
	["2Story_Mat", -30, -25, 0.4], ["3Story_Small_Mat", 25, -30, -0.6], ["2Story_Slim_Mat", -25, 28, 2.4], ["1Story_Mat", 30, 25, 3.5], 
]


const LOOT: = {
	"suburb_a": [[-40, -30], [10, -35], [45, -20], [-35, 25], [15, 30], [50, 22], [-20, 0], [30, 5]], 
	"suburb_b": [[-45, -30], [-10, -35], [30, -30], [50, -20], [-40, 30], [-5, 35], [35, 30], [50, 25], [-20, 0], [15, 0]], 
	"crossroads": [[-18, -14], [18, -14], [-18, 14], [18, 14], [0, -28], [0, 28]], 
	"radiation": [[-20, -20], [20, -20], [-20, 20], [20, 20], [0, -40], [0, 40], [-45, 0], [45, 0]], 
}




const BUILDINGS: = {

	"suburb_a": [["home", 10, -5, 0.0], ["cottage", -2, -30, 0.0], ["duplex", 10, 50, 0.0], ["home", 25, -25, - PI / 2], ["cottage", -8, 25, 0.0], 
		["home", -30, -50, 0.0], ["cottage", 34, -55, 0.0], ["duplex", -25, 10, 0.0]], 


	"streets": [["grocery", -148, -150, PI / 2], ["pharmacy", -142, -120, PI / 2], ["hardware", -143, -90, PI / 2], 
		["gas_station", -147, -30, PI / 2], ["garage", -142, 28, PI / 2], 
		["home", -200, -70, 0.0], ["cottage", -230, -95, 0.0], ["duplex", -200, -110, 0.0], ["home", -175, -130, - PI / 2], 
		["home", -200, -170, PI], ["duplex", -70, 30, 0.0], ["home", -45, 30, PI], ["home", -95, -20, 0.0], ["cottage", -70, -22, 0.0]], 
}



static func zone_center(zone: String) -> Vector3:
	return ZONES[zone]["center"] if ZONES.has(zone) else Vector3.ZERO




static func building_rect(zone: String, b: Array, with_lot: = true) -> Rect2:
	var c: = zone_center(zone)
	var plan: Dictionary = BuildingPlans.PLANS[b[0]]
	var size: Vector2 = plan.size
	var lot: Rect2 = plan.get("lot", Rect2( - size / 2, size)) if with_lot else Rect2( - size / 2, size)

	var t: = Transform2D( - float(b[3]), Vector2(c.x + b[1], c.z + b[2]))
	var out: = Rect2(t * lot.position, Vector2.ZERO)
	for k in [Vector2(lot.end.x, lot.position.y), Vector2(lot.position.x, lot.end.y), lot.end]:
		out = out.expand(t * k)
	return out


static func building_rects(with_lot: = true) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for zone in BUILDINGS:
		for b in BUILDINGS[zone]:
			out.append(building_rect(zone, b, with_lot))
	return out


const WRECKS: = {
	"suburb_a": [["cars/sedan", -20, -12, 2.3], ["cars/suv", 25, 10, 0.4]], 
	"suburb_b": [["cars/taxi", -30, -10, 1.3], ["cars/van", 15, 12, -0.9], ["cars/sedan", 40, -8, 2.8]], 
	"crossroads": [["cars/police", -10, -8, 0.5], ["cars/ambulance", 12, 6, -0.35]], 
}

const FIRES: = {
	"suburb_b": [[15, 12, 1.6]], 
	"crossroads": [[-10, -8, 1.2]], 
}


const WOODS_STEP: = 30.0
