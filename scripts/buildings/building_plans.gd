class_name BuildingPlans
extends RefCounted




















const PLANS: = {


	"home": {
		"kind": "home", 
		"size": Vector2(14, 10), 
		"height": 2.7, 
		"siding": "siding", 
		"rooms": [
			{"name": "living", "rect": Rect2(-7, 0, 7, 5), "floor": "floor_wood", "wall": "wall_living"}, 
			{"name": "kitchen", "rect": Rect2(0, 0, 7, 5), "floor": "floor_tile", "wall": "wall_kitchen"}, 
			{"name": "bedroom", "rect": Rect2(-7, -5, 6, 5), "floor": "floor_carpet", "wall": "wall_bedroom"}, 
			{"name": "bathroom", "rect": Rect2(-1, -5, 3, 5), "floor": "floor_bath", "wall": "wall_bathroom"}, 
			{"name": "utility", "rect": Rect2(2, -5, 5, 5), "floor": "floor_concrete", "wall": "wall_utility"}, 
		], 
		"walls": [
			{"a": Vector2(-7, 5), "b": Vector2(7, 5), "open": [["window_boarded", -5.0, 1.8], ["door", -1.2, 1.5], ["window", 3.5, 2.0]]}, 
			{"a": Vector2(-7, -5), "b": Vector2(7, -5), "open": [["window", -4.0, 1.6], ["window", 0.5, 0.8], ["door", 4.5, 1.5]]}, 
			{"a": Vector2(-7, -5), "b": Vector2(-7, 5), "open": [["window", -2.5, 1.4], ["window", 3.8, 1.6]]}, 
			{"a": Vector2(7, -5), "b": Vector2(7, 5), "open": [["window_boarded", -2.5, 1.2], ["window", 2.5, 1.6]]}, 
			{"a": Vector2(-7, 0), "b": Vector2(7, 0), "open": [["door", -6.0, 1.3], ["door", 5.2, 1.3]]}, 
			{"a": Vector2(0, 0), "b": Vector2(0, 5), "open": [["arch", 2.8, 2.0]]}, 
			{"a": Vector2(-1, -5), "b": Vector2(-1, 0), "open": [["door", -1.2, 1.1]]}, 
			{"a": Vector2(2, -5), "b": Vector2(2, 0), "open": []}, 
		], 
		"furniture": [
			["rug", -3.6, 2.2, 0.0], ["tv_stand", -3.6, 0.38, 0.0], ["couch", -3.6, 3.9, PI], 
			["coffee_table", -3.6, 2.2, 0.0], ["armchair", -6.2, 2.4, PI / 2], ["bookshelf", -6.72, 1.2, PI / 2], 
			["boxes", -0.7, 0.5, 0.3], 
			["counter_sink", 1.95, 0.42, 0.0], ["stove", 2.95, 0.42, 0.0], ["counter", 3.95, 0.42, 0.0], 
			["upper_cabinets", 0.75, 0.28, 0.0], ["upper_cabinets", 3.95, 0.28, 0.0], 
			["table", 4.0, 3.1, 0.0], ["chair", 3.5, 2.45, PI], ["chair", 4.5, 3.75, 0.2], ["chair", 3.4, 3.8, -0.3], 
			["chair_fallen", 5.3, 2.4, 1.1], 
			["bed", -4.0, -3.8, 0.0], ["nightstand", -5.3, -4.7, 0.0], ["chair", -3.0, -1.3, 0.0], 
			["tub", 0.5, -4.5, 0.0], ["toilet", 1.56, -2.7, - PI / 2], ["vanity", 1.62, -0.9, - PI / 2], 
			["workbench", 2.47, -2.3, PI / 2], ["washer", 2.5, -4.55, 0.0], ["washer", 3.2, -4.55, 0.0], 
			["boxes", 6.2, -3.4, 1.2], 
		], 
		"slots": [
			["cabinet", 0.75, 0.34, 0.0, "kitchen"], ["fridge", 6.45, 0.48, 0.0, "kitchen"], 
			["dresser", -6.55, -2.0, PI / 2, "bedroom"], ["desk", -3.0, -0.48, PI, "bedroom"], 
			["stash", -1.7, -4.3, 0.2, "bedroom"], ["cabinet", 0.9, -0.32, PI, "bathroom"], 
			["toolbox", 2.5, -2.3, PI / 2, "utility", 0.97], ["shelf", 6.65, -1.2, - PI / 2, "utility"], 
			["gun_locker", 6.4, -4.6, 0.0, "utility"], 
		], 
		"hiders": [[4.6, -2.6, "utility"], [-5.5, -3.2, "bedroom"]], 
	}, 



	"cottage": {
		"kind": "home", 
		"size": Vector2(12, 9), 
		"height": 2.7, 
		"siding": "siding_blue", 
		"rooms": [
			{"name": "living", "rect": Rect2(-6, 0, 7, 4.5), "floor": "floor_wood", "wall": "wall_living"}, 
			{"name": "kitchen", "rect": Rect2(1, 0, 5, 4.5), "floor": "floor_tile", "wall": "wall_kitchen"}, 
			{"name": "bedroom", "rect": Rect2(-6, -4.5, 5, 4.5), "floor": "floor_carpet", "wall": "wall_bedroom"}, 
			{"name": "bathroom", "rect": Rect2(-1, -4.5, 3, 4.5), "floor": "floor_bath", "wall": "wall_bathroom"}, 
			{"name": "back_bedroom", "rect": Rect2(2, -4.5, 4, 4.5), "floor": "floor_wood", "wall": "wall_bedroom"}, 
		], 
		"walls": [
			{"a": Vector2(-6, 4.5), "b": Vector2(6, 4.5), "open": [["window", -4.5, 1.6], ["door", -1.5, 1.4], ["window", 3.5, 1.6]]}, 
			{"a": Vector2(-6, -4.5), "b": Vector2(6, -4.5), "open": [["window", -3.5, 1.4], ["window", 0.5, 0.7], ["window_boarded", 4.0, 1.2]]}, 
			{"a": Vector2(-6, -4.5), "b": Vector2(-6, 4.5), "open": [["window", -2.2, 1.2]]}, 
			{"a": Vector2(6, -4.5), "b": Vector2(6, 4.5), "open": [["door", -2.2, 1.3], ["window", 2.2, 1.4]]}, 
			{"a": Vector2(-6, 0), "b": Vector2(6, 0), "open": [["door", -4.5, 1.2], ["door", 4.0, 1.2]]}, 
			{"a": Vector2(1, 0), "b": Vector2(1, 4.5), "open": [["arch", 2.5, 1.8]]}, 
			{"a": Vector2(-1, -4.5), "b": Vector2(-1, 0), "open": [["door", -1.0, 1.0]]}, 
			{"a": Vector2(2, -4.5), "b": Vector2(2, 0), "open": []}, 
		], 
		"furniture": [
			["rug", -3.5, 2.0, 0.0], ["couch", -3.5, 3.6, PI], ["tv_stand", -2.9, 0.35, 0.0], 
			["coffee_table", -3.5, 2.0, 0.0], ["armchair", -5.4, 2.2, PI / 2], 
			["counter_sink", 2.2, 0.42, 0.0], ["stove", 3.2, 0.42, 0.0], ["upper_cabinets", 2.2, 0.28, 0.0], 
			["table", 3.8, 2.8, 0.0], ["chair", 3.3, 2.0, 0.0], ["chair", 4.3, 3.6, PI], ["chair_fallen", 4.9, 1.7, 0.8], 
			["bed", -3.8, -3.3, 0.0], ["nightstand", -5.0, -4.15, 0.0], 
			["tub", 0.5, -4.0, 0.0], ["toilet", 1.56, -2.4, - PI / 2], ["vanity", 1.62, -1.1, - PI / 2], 
			["bed", 4.0, -3.3, 0.0], ["boxes", 5.3, -3.9, 0.4], 
		], 
		"slots": [
			["fridge", 5.5, 0.46, 0.0, "kitchen"], ["cabinet", 5.5, 4.08, PI, "kitchen"], 
			["dresser", -5.55, -1.3, PI / 2, "bedroom"], ["stash", -2.0, -1.8, 0.4, "bedroom"], 
			["shelf", 2.3, -1.3, PI / 2, "back_bedroom", 0.04, "bookshelf"], 
		], 
		"hiders": [[4.8, -1.4, "back_bedroom"], [0.3, -2.3, "bathroom"]], 
	}, 


	"duplex": {
		"kind": "home", 
		"size": Vector2(16, 10), 
		"height": 2.7, 
		"siding": "siding_yellow", 
		"rooms": [
			{"name": "living_a", "rect": Rect2(-8, 0, 8, 5), "floor": "floor_wood", "wall": "wall_living"}, 
			{"name": "bedroom_a", "rect": Rect2(-8, -5, 5, 5), "floor": "floor_carpet", "wall": "wall_bedroom"}, 
			{"name": "bath_a", "rect": Rect2(-3, -5, 3, 5), "floor": "floor_bath", "wall": "wall_bathroom"}, 
			{"name": "living_b", "rect": Rect2(0, 0, 8, 5), "floor": "floor_tile", "wall": "wall_kitchen"}, 
			{"name": "bedroom_b", "rect": Rect2(3, -5, 5, 5), "floor": "floor_wood", "wall": "wall_bedroom"}, 
			{"name": "bath_b", "rect": Rect2(0, -5, 3, 5), "floor": "floor_bath", "wall": "wall_bathroom"}, 
		], 
		"walls": [
			{"a": Vector2(-8, 5), "b": Vector2(8, 5), "open": [["window", -5.5, 2.0], ["door", -2.0, 1.4], ["door", 2.0, 1.4], ["window", 5.5, 2.0]]}, 
			{"a": Vector2(-8, -5), "b": Vector2(8, -5), "open": [["door", -6.5, 1.2], ["window", -4.2, 1.4], ["window", -1.5, 0.7], 
				["window", 1.5, 0.7], ["window_boarded", 4.2, 1.4], ["door", 6.5, 1.2]]}, 
			{"a": Vector2(-8, -5), "b": Vector2(-8, 5), "open": [["window", -2.5, 1.2], ["window", 2.5, 1.4]]}, 
			{"a": Vector2(8, -5), "b": Vector2(8, 5), "open": [["window", -2.5, 1.2], ["window", 2.5, 1.4]]}, 
			{"a": Vector2(0, -5), "b": Vector2(0, 5), "open": []}, 
			{"a": Vector2(-8, 0), "b": Vector2(8, 0), "open": [["door", -6.0, 1.2], ["door", -1.5, 1.0], ["door", 1.5, 1.0], ["door", 6.0, 1.2]]}, 
			{"a": Vector2(-3, -5), "b": Vector2(-3, 0), "open": []}, 
			{"a": Vector2(3, -5), "b": Vector2(3, 0), "open": []}, 
		], 
		"furniture": [
			["counter_sink", -0.42, 1.2, - PI / 2], ["stove", -0.42, 2.2, - PI / 2], ["upper_cabinets", -0.28, 1.2, - PI / 2], 
			["rug", -5.0, 2.2, 0.0], ["couch", -5.0, 3.9, PI], ["tv_stand", -5.0, 0.35, 0.0], ["coffee_table", -5.0, 2.2, 0.0], 
			["table", -2.8, 3.0, 0.0], ["chair", -2.8, 2.3, 0.0], ["chair", -2.3, 3.8, PI], 
			["bed", -4.6, -3.8, 0.0], ["nightstand", -3.55, -4.6, 0.0], 
			["tub", -1.5, -4.5, 0.0], ["toilet", -0.44, -2.8, - PI / 2], ["vanity", -2.62, -1.4, PI / 2], 
			["counter_sink", 0.42, 1.2, PI / 2], ["stove", 0.42, 2.2, PI / 2], ["upper_cabinets", 0.28, 1.2, PI / 2], 
			["couch", 5.0, 3.9, PI], ["tv_stand", 5.0, 0.35, 0.0], ["coffee_table", 5.0, 2.2, 0.0], 
			["table", 2.8, 3.0, 0.0], ["chair", 2.8, 2.3, 0.0], ["chair_fallen", 2.2, 3.9, 2.0], 
			["bed", 4.6, -3.8, 0.0], ["nightstand", 3.55, -4.6, 0.0], 
			["tub", 1.5, -4.5, 0.0], ["toilet", 0.44, -2.8, PI / 2], ["vanity", 2.62, -1.4, - PI / 2], 
		], 
		"slots": [
			["fridge", -0.46, 3.1, - PI / 2, "living_a"], ["dresser", -7.55, -1.0, PI / 2, "bedroom_a"], 
			["fridge", 0.46, 3.1, PI / 2, "living_b"], ["dresser", 7.55, -1.0, - PI / 2, "bedroom_b"], 
			["stash", 4.5, -1.6, 0.3, "bedroom_b"], ["cabinet", 0.6, -0.32, PI, "bath_b"], 
		], 
		"hiders": [[-6.3, -2.8, "bedroom_a"], [6.3, -2.8, "bedroom_b"]], 
	}, 


	"grocery": {
		"kind": "store", 
		"size": Vector2(18, 14), 
		"height": 3.4, 
		"siding": "brick", 
		"roof": "flat", 
		"sign": ["Grocery", 0.0], 
		"lot": Rect2(-9, -7, 18, 24), 
		"pads": [[0.0, 12.0, 18.0, 10.0, "asphalt"]], 
		"rooms": [
			{"name": "sales", "rect": Rect2(-9, -2, 18, 9), "floor": "floor_lino", "wall": "wall_store"}, 
			{"name": "storeroom", "rect": Rect2(-9, -7, 12, 5), "floor": "floor_concrete", "wall": "wall_utility"}, 
			{"name": "office", "rect": Rect2(3, -7, 6, 5), "floor": "floor_carpet", "wall": "wall_store"}, 
		], 
		"walls": [
			{"a": Vector2(-9, 7), "b": Vector2(9, 7), "open": [["shopfront", -5.5, 4.0], ["arch", 0.0, 2.4], ["shopfront", 5.5, 4.0]]}, 
			{"a": Vector2(-9, -7), "b": Vector2(9, -7), "open": [["door", -4.0, 1.6], ["window", 6.0, 1.2]]}, 
			{"a": Vector2(-9, -7), "b": Vector2(-9, 7), "open": [["window_boarded", 3.0, 1.6]]}, 
			{"a": Vector2(9, -7), "b": Vector2(9, 7), "open": [["window", -4.5, 1.2]]}, 
			{"a": Vector2(-9, -2), "b": Vector2(9, -2), "open": [["door", -2.0, 1.8], ["door", 6.0, 1.1]]}, 
			{"a": Vector2(3, -7), "b": Vector2(3, -2), "open": []}, 
		], 
		"furniture": [
			["checkout", -3.5, 4.6, 0.0], ["checkout", 3.5, 4.6, 0.0], 
			["gondola", -6.0, 1.2, PI / 2], ["gondola", -3.0, 1.2, PI / 2], ["gondola", 3.0, 1.2, PI / 2], ["gondola", 6.0, 1.2, PI / 2], 
			["cooler", -8.48, 3.0, PI / 2], ["cooler", -8.48, 5.3, PI / 2], 
			["pallet_stack", -7.3, -5.6, 0.0], ["pallet_stack", -7.3, -3.6, 0.2], ["boxes", 1.8, -3.2, 0.5], 
			["chair", 6.0, -5.7, PI], 
		], 
		"slots": [
			["fridge", -8.0, -1.52, 0.0, "sales"], ["fridge", -7.1, -1.52, 0.0, "sales"], ["fridge", -6.2, -1.52, 0.0, "sales"], 
			["shelf", 8.6, 1.2, - PI / 2, "sales"], ["shelf", 8.6, 3.0, - PI / 2, "sales"], 
			["shelf", 0.0, -6.5, 0.0, "storeroom"], ["shelf", 1.8, -6.5, 0.0, "storeroom"], 
			["desk", 6.0, -6.46, 0.0, "office"], ["cabinet", 8.6, -3.2, - PI / 2, "office"], 
		], 
		"hiders": [[-4.5, -4.6, "storeroom"], [5.0, -4.0, "office"]], 
	}, 


	"pharmacy": {
		"kind": "store", 
		"size": Vector2(14, 10), 
		"height": 3.4, 
		"siding": "block", 
		"roof": "flat", 
		"sign": ["Pharmacy", -1.0], 
		"lot": Rect2(-7, -5, 14, 16), 
		"pads": [[0.0, 8.0, 14.0, 6.0, "asphalt"]], 
		"rooms": [
			{"name": "sales", "rect": Rect2(-7, -1, 14, 6), "floor": "floor_lino", "wall": "wall_store"}, 
			{"name": "dispensary", "rect": Rect2(-7, -5, 8, 4), "floor": "floor_lino", "wall": "wall_bathroom"}, 
			{"name": "office", "rect": Rect2(1, -5, 6, 4), "floor": "floor_carpet", "wall": "wall_store"}, 
		], 
		"walls": [
			{"a": Vector2(-7, 5), "b": Vector2(7, 5), "open": [["shopfront", -4.0, 3.4], ["arch", 1.5, 2.0], ["shopfront", 5.0, 2.4]]}, 
			{"a": Vector2(-7, -5), "b": Vector2(7, -5), "open": [["window_boarded", -3.0, 1.2], ["door", 4.0, 1.3]]}, 
			{"a": Vector2(-7, -5), "b": Vector2(-7, 5), "open": []}, 
			{"a": Vector2(7, -5), "b": Vector2(7, 5), "open": [["window", -3.0, 1.0]]}, 
			{"a": Vector2(-7, -1), "b": Vector2(7, -1), "open": [["arch", -5.5, 1.4], ["door", 5.0, 1.1]]}, 
			{"a": Vector2(1, -5), "b": Vector2(1, -1), "open": [["door", -3.0, 1.0]]}, 
		], 
		"furniture": [
			["store_counter", -2.2, 0.2, 0.0], ["gondola", -3.5, 2.9, 0.0], ["gondola", 1.5, 2.9, 0.0], 
			["boxes", -6.2, 4.2, 0.3], ["table", -3.0, -2.8, 0.0], ["chair", 5.6, -3.7, PI], 
		], 
		"slots": [
			["cabinet", -5.5, -4.68, 0.0, "dispensary"], ["cabinet", -4.7, -4.68, 0.0, "dispensary"], 
			["cabinet", -1.5, -4.68, 0.0, "dispensary"], ["shelf", -6.6, -2.6, PI / 2, "dispensary"], 
			["shelf", 6.6, 1.5, - PI / 2, "sales"], 
			["desk", 5.6, -4.46, 0.0, "office"], ["cabinet", 1.32, -1.8, PI / 2, "office"], 
		], 
		"hiders": [[-5.4, -2.6, "dispensary"], [3.2, -3.2, "office"]], 
	}, 


	"hardware": {
		"kind": "store", 
		"size": Vector2(16, 12), 
		"height": 3.4, 
		"siding": "block_green", 
		"roof": "flat", 
		"sign": ["Hardware", 0.0], 
		"lot": Rect2(-8, -6, 16, 18), 
		"pads": [[0.0, 9.0, 16.0, 6.0, "asphalt"]], 
		"rooms": [
			{"name": "sales", "rect": Rect2(-8, -1, 16, 7), "floor": "floor_concrete", "wall": "wall_store"}, 
			{"name": "stock", "rect": Rect2(-8, -6, 10, 5), "floor": "floor_concrete", "wall": "wall_utility"}, 
			{"name": "office", "rect": Rect2(2, -6, 6, 5), "floor": "floor_lino", "wall": "wall_store"}, 
		], 
		"walls": [
			{"a": Vector2(-8, 6), "b": Vector2(8, 6), "open": [["shopfront", -5.0, 3.0], ["arch", 0.0, 2.2], ["shopfront", 5.0, 3.0]]}, 
			{"a": Vector2(-8, -6), "b": Vector2(8, -6), "open": [["door", -3.0, 2.0], ["window", 5.0, 1.2]]}, 
			{"a": Vector2(-8, -6), "b": Vector2(-8, 6), "open": []}, 
			{"a": Vector2(8, -6), "b": Vector2(8, 6), "open": [["window", -3.5, 1.0]]}, 
			{"a": Vector2(-8, -1), "b": Vector2(8, -1), "open": [["door", -5.0, 1.8], ["door", 5.0, 1.1]]}, 
			{"a": Vector2(2, -6), "b": Vector2(2, -1), "open": []}, 
		], 
		"furniture": [
			["store_counter", 4.0, 4.5, 0.0], ["gondola", -4.5, 2.2, PI / 2], ["gondola", -1.8, 2.2, PI / 2], 
			["gondola", 5.5, 1.6, PI / 2], ["workbench", 6.5, -0.48, 0.0], 
			["pallet_stack", -6.5, -4.6, 0.0], ["pallet_stack", -6.6, -2.4, 0.3], ["metal_shelf", 0.5, -5.55, 0.0], 
			["chair", 5.0, -4.7, PI], 
		], 
		"slots": [
			["toolbox", 6.1, -0.48, 0.0, "sales", 0.97], ["toolbox", 6.9, -0.48, 0.0, "sales", 0.97], 
			["shelf", -7.6, 1.0, PI / 2, "sales"], ["shelf", -7.6, 2.6, PI / 2, "sales"], ["shelf", -7.6, 4.2, PI / 2, "sales"], 
			["shelf", 1.6, -3.5, - PI / 2, "stock"], ["toolbox", -1.0, -4.0, 0.5, "stock"], 
			["desk", 5.0, -5.46, 0.0, "office"], ["gun_locker", 7.55, -2.3, - PI / 2, "office"], 
			["cabinet", 2.3, -4.5, PI / 2, "office"], 
		], 
		"hiders": [[-3.5, -3.0, "stock"], [4.0, -3.0, "office"]], 
	}, 


	"gas_station": {
		"kind": "industrial", 
		"size": Vector2(16, 8), 
		"height": 3.2, 
		"siding": "block", 
		"roof": "flat", 
		"sign": ["Gas and food", -3.0], 
		"lot": Rect2(-8, -4, 16, 20), 
		"pads": [[0.0, 10.0, 16.0, 12.0, "floor_concrete"]], 
		"rooms": [
			{"name": "shop", "rect": Rect2(-8, -1, 10, 5), "floor": "floor_lino", "wall": "wall_store"}, 
			{"name": "storeroom", "rect": Rect2(-8, -4, 6, 3), "floor": "floor_concrete", "wall": "wall_utility"}, 
			{"name": "restroom", "rect": Rect2(-2, -4, 4, 3), "floor": "floor_bath", "wall": "wall_bathroom"}, 
			{"name": "bay", "rect": Rect2(2, -4, 6, 8), "floor": "floor_concrete", "wall": "wall_utility"}, 
		], 
		"walls": [
			{"a": Vector2(-8, 4), "b": Vector2(8, 4), "open": [["shopfront", -5.5, 3.0], ["arch", -1.5, 1.8], ["bay", 5.0, 3.6]]}, 
			{"a": Vector2(-8, -4), "b": Vector2(8, -4), "open": [["door", -5.0, 1.2], ["window", 0.0, 0.6], ["window", 5.5, 1.2]]}, 
			{"a": Vector2(-8, -4), "b": Vector2(-8, 4), "open": [["window", 1.5, 1.4]]}, 
			{"a": Vector2(8, -4), "b": Vector2(8, 4), "open": [["window", 0.0, 1.4]]}, 
			{"a": Vector2(-8, -1), "b": Vector2(2, -1), "open": [["door", -5.0, 1.1], ["door", 0.5, 1.1]]}, 
			{"a": Vector2(2, -4), "b": Vector2(2, 4), "open": [["door", 1.5, 1.2]]}, 
			{"a": Vector2(-2, -4), "b": Vector2(-2, -1), "open": []}, 
		], 
		"furniture": [
			["store_counter", 0.6, 2.2, PI / 2], ["gondola", -4.5, 1.6, 0.0], ["boxes", -7.0, -2.2, 0.0], 
			["toilet", 0.5, -3.45, 0.0], ["vanity", -1.62, -2.5, PI / 2], 
			["car", 5.0, -0.6, 0.0], ["workbench", 7.55, -1.0, - PI / 2], ["oil_drums", 7.2, 2.8, 0.0], ["tire_stack", 2.7, 3.3, 0.0], 
			["canopy", 0.0, 10.5, 0.0], ["pillar", -5.8, 8.0, 0.0], ["pillar", 5.8, 8.0, 0.0], ["pillar", -5.8, 13.0, 0.0], 
			["pillar", 5.8, 13.0, 0.0], ["gas_pump", -2.5, 10.5, 0.0], ["gas_pump", 2.5, 10.5, 0.0], 
		], 
		"slots": [
			["fridge", -7.54, 0.0, PI / 2, "shop"], ["fridge", -7.54, 3.1, PI / 2, "shop"], 
			["cabinet", -2.32, -2.5, - PI / 2, "storeroom"], ["shelf", -3.4, -3.58, 0.0, "storeroom"], 
			["toolbox", 7.55, -1.4, - PI / 2, "bay", 0.97], ["toolbox", 2.6, -3.2, PI / 2, "bay"], 
			["shelf", 5.0, -3.58, 0.0, "bay"], 
		], 
		"hiders": [[-4.8, -2.5, "storeroom"], [3.1, 0.8, "bay"]], 
	}, 


	"garage": {
		"kind": "industrial", 
		"size": Vector2(16, 12), 
		"height": 3.6, 
		"siding": "metal_siding", 
		"roof": "flat", 
		"sign": ["Auto repair", 4.8], 
		"lot": Rect2(-8, -6, 16, 19), 
		"pads": [[-1.0, 9.5, 12.0, 7.0, "floor_concrete"]], 
		"rooms": [
			{"name": "bay", "rect": Rect2(-8, -6, 11, 12), "floor": "floor_concrete", "wall": "wall_utility"}, 
			{"name": "office", "rect": Rect2(3, 0, 5, 6), "floor": "floor_lino", "wall": "wall_store"}, 
			{"name": "parts", "rect": Rect2(3, -6, 5, 6), "floor": "floor_concrete", "wall": "wall_utility"}, 
		], 
		"walls": [
			{"a": Vector2(-8, 6), "b": Vector2(8, 6), "open": [["bay", -5.5, 3.6], ["bay", -1.0, 3.6], ["door", 5.5, 1.2], ["window", 7.3, 0.8]]}, 
			{"a": Vector2(-8, -6), "b": Vector2(8, -6), "open": [["door", -6.0, 1.3], ["window", 5.5, 1.2]]}, 
			{"a": Vector2(-8, -6), "b": Vector2(-8, 6), "open": [["window_boarded", 0.0, 1.6]]}, 
			{"a": Vector2(8, -6), "b": Vector2(8, 6), "open": [["window", 3.0, 1.4]]}, 
			{"a": Vector2(3, -6), "b": Vector2(3, 6), "open": [["door", -3.0, 1.2], ["door", 3.0, 1.0]]}, 
			{"a": Vector2(3, 0), "b": Vector2(8, 0), "open": []}, 
		], 
		"furniture": [
			["car", -5.5, 0.8, 0.0], ["car", -1.0, -0.5, 0.1], ["workbench", -3.0, -5.52, 0.0], 
			["tire_stack", -7.4, -4.5, 0.0], ["tire_stack", -7.4, -3.7, 0.0], ["oil_drums", 2.2, 4.8, 0.0], 
			["armchair", 3.9, 5.2, PI], ["chair", 6.0, 1.2, PI], 
			["metal_shelf", 5.0, -0.35, PI], ["boxes", 4.2, -5.3, 0.0], 
		], 
		"slots": [
			["toolbox", -3.4, -5.52, 0.0, "bay", 0.97], ["toolbox", -2.6, -5.52, 0.0, "bay", 0.97], 
			["toolbox", 1.5, -5.4, 0.0, "bay"], 
			["desk", 6.0, 0.46, 0.0, "office"], ["cabinet", 7.6, 1.8, - PI / 2, "office"], 
			["shelf", 7.6, -2.0, - PI / 2, "parts"], ["shelf", 7.6, -3.6, - PI / 2, "parts"], 
		], 
		"hiders": [[5.5, -3.0, "parts"], [-3.2, 2.5, "bay"]], 
	}, 
}
