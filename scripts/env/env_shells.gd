class_name EnvShells
extends RefCounted






const DOOR_CLEAR: = 5.0


static func dress(root: Node3D, site: String, r: Rect2, h: float) -> void :
	var node: = Node3D.new()
	node.name = "Shell_" + site
	root.add_child(node)
	var door: Vector3 = EnvLayout.SITES[site].door if EnvLayout.SITES.has(site) else Vector3(r.get_center().x, 0, r.end.y + 1.5)
	var front: = r.end.y
	var roof: = h + 0.4

	var ac: Array = []
	for k in int(r.size.x / 18.0):
		ac.append([Vector3(r.position.x + 9.0 + k * 18.0, roof, r.get_center().y - r.size.y * 0.2), 0.0])
	EnvDressing.scatter(node, "industrial/detail-tank", ac, 1.8, EnvAssets.box(Vector3(2.0, 1.2, 1.4), Color("7a7d7a")), "RoofGear", Color(0.75, 0.75, 0.72), false, EnvAssets.FAR)
	EnvDressing.scatter(node, "commercial/detail-awning-wide", [[Vector3(door.x, 3.0, front + 0.6), 0.0]], 7.0, 
		EnvAssets.box(Vector3(7.0, 0.2, 1.4), Color("5a2a24")), "DoorAwning", Color(0.8, 0.75, 0.72), true, EnvAssets.MID)
	match site:
		"hospital":
			_vehicles(node, "car/ambulance", [door + Vector3(-12.0, 0, 4.5), door + Vector3(12.0, 0, 4.5)], PI / 2)
			var panels: Array = []
			for k in 6:
				panels.append([Vector3(r.position.x + 8.0 + k * 5.0, roof, r.position.y + 8.0), 0.0])
			EnvDressing.scatter(node, "industrial/solar-panel-flat", panels, 3.6, EnvAssets.box(Vector3(3.4, 0.2, 2.0), Color("1f2a3a")), "SolarPanels", Color.WHITE, true, EnvAssets.FAR)

			var pad: = MeshInstance3D.new()
			var cm: = CylinderMesh.new()
			cm.top_radius = 6.0
			cm.bottom_radius = 6.0
			cm.height = 0.05
			cm.radial_segments = 24
			cm.material = EnvAssets.flat(Color("bdb6a0"))
			pad.mesh = cm
			pad.position = Vector3(r.end.x - 12.0, roof + 0.03, r.get_center().y)
			node.add_child(pad)
			var hl: = Label3D.new()
			hl.text = "H"
			hl.font_size = 600
			hl.pixel_size = 0.01
			hl.modulate = Color("b3261e")
			hl.rotation = Vector3( - PI / 2, 0, 0)
			hl.position = pad.position + Vector3(0, 0.05, 0)
			node.add_child(hl)
			_cones(node, door, 6)
		"factory":
			EnvDressing.scatter(node, "industrial/chimney-large", [[Vector3(r.end.x - 8.0, roof, r.position.y + 8.0), 0.0]], 12.0, 
				EnvAssets.cyl(1.4, 12.0, Color("6b3f22")), "Chimney", Color(0.7, 0.6, 0.55), false, EnvAssets.FAR)
			EnvDressing.scatter(node, "industrial/chimney-medium", [[Vector3(r.end.x - 16.0, roof, r.position.y + 8.0), 0.0]], 8.0, 
				EnvAssets.cyl(1.0, 8.0, Color("6b3f22")), "ChimneySmall", Color(0.7, 0.6, 0.55), false, EnvAssets.FAR)
			var tanks: Array = [[Vector3(r.end.x + 6.0, 0, r.position.y + 9.0), 0.0], [Vector3(r.end.x + 6.0, 0, r.position.y + 21.0), 0.0]]
			EnvDressing.scatter(node, "industrial/detail-tank-large", tanks, 7.0, EnvAssets.cyl(2.5, 7.0, Color("8a8f86")), "Tanks", Color(0.7, 0.7, 0.66), false, EnvAssets.FAR, true)
			var boxes: Array = []
			for k in 3:
				boxes.append([Vector3(r.position.x - 5.5, 0, r.position.y + 7.0 + k * 9.0), PI / 2 + 0.05 * k])
			EnvDressing.scatter(node, "industrial/shipping-container-a", boxes.slice(0, 2), 6.1, EnvAssets.box(Vector3(2.4, 2.6, 6.1), Color("7a3a24")), "Containers", RUST_SOFT, true, EnvAssets.FAR, true)
			EnvDressing.scatter(node, "industrial/shipping-container-b", boxes.slice(2), 6.1, EnvAssets.box(Vector3(2.4, 2.6, 6.1), Color("2a4a6a")), "ContainersB", RUST_SOFT, true, EnvAssets.FAR, true)
			_vehicles(node, "car/truck", [door + Vector3(-14.0, 0, 5.0)], PI / 2)
			_vehicles(node, "car/delivery", [door + Vector3(13.0, 0, 5.0)], - PI / 2)
			var yard: Array = []
			for k in 5:
				yard.append([Vector3(door.x + 7.0 + (k % 3) * 1.6, 0, front + 2.0 + int(k / 3) * 1.6), 0.1 * k])
			EnvDressing.scatter(node, "urban/pallet", yard, 1.2, EnvAssets.box(Vector3(1.2, 0.15, 1.0), Color("7a6040")), "Pallets", Color(0.8, 0.75, 0.7), true)
			var drums: Array = []
			for k in 6:
				drums.append([Vector3(door.x - 8.0 - (k % 3) * 0.9, 0, front + 1.2 + int(k / 3) * 0.9), k * 0.7])
			EnvDressing.scatter(node, "survival/barrel", drums, 1.0, EnvAssets.cyl(0.35, 1.0, Color("2a4a6a")), "Drums", Color(0.6, 0.62, 0.7))
		"police":
			_vehicles(node, "car/police", [door + Vector3(-10.0, 0, 5.0), door + Vector3(-15.0, 0, 5.0), door + Vector3(11.0, 0, 5.5)], PI / 2)
			var barrier: Array = []
			for k in 4:
				barrier.append([door + Vector3(-6.0 + k * 4.0, 0, 11.0), 0.0])
			EnvDressing.scatter(node, "roads/construction-barrier", barrier, 2.4, EnvAssets.box(Vector3(2.4, 1.0, 0.3), Color("b8962e")), "Barriers", Color.WHITE, true, EnvAssets.MID)
			EnvDressing.scatter(node, "roads/construction-light", [[door + Vector3(-8.0, 0, 9.0), 0.0], [door + Vector3(8.0, 0, 9.0), 0.0]], 1.4, 
				EnvAssets.box(Vector3(0.3, 1.4, 0.3), Color("b8962e")), "BarrierLights", Color.WHITE, false, EnvAssets.MID)
		"mall":
			var umbrellas: Array = []
			for k in 4:
				umbrellas.append([door + Vector3(-22.0 + k * 6.0 + (12.0 if k > 1 else 0.0), 0, 2.5), 0.0])
			EnvDressing.scatter(node, "commercial/detail-parasol-a", umbrellas, 2.8, EnvAssets.cyl(1.2, 0.1, Color("8a2a20")), "Parasols", Color(0.75, 0.72, 0.7), false, EnvAssets.MID)
			EnvDressing.scatter(node, "urban/detail-bench", [[door + Vector3(-9.0, 0, 1.6), 0.0], [door + Vector3(9.0, 0, 1.6), 0.0]], 1.8, 
				EnvAssets.box(Vector3(1.8, 0.5, 0.5), Color("5a4a3a")), "Benches", Color(0.75, 0.72, 0.7), true)
			EnvDressing.scatter(node, "car/garbage-truck", [[Vector3(r.end.x + 7.0, 0, r.get_center().y), 0.2]], 7.0, 
				EnvAssets.box(Vector3(2.4, 3.0, 7.0), Color("2f4a3a")), "GarbageTruck", EnvDressing.RUST, true, EnvAssets.MID, true)
		"bowling":
			_vehicles(node, "car/sedan", [door + Vector3(-10.0, 0, 6.0), door + Vector3(12.0, 0, 7.0)], PI / 2 + 0.3)
			EnvDressing.scatter(node, "urban/detail-dumpster-closed", [[Vector3(r.position.x - 2.5, 0, r.position.y + 10.0), PI / 2]], 1.6, 
				EnvAssets.box(Vector3(2.0, 1.4, 1.2), Color("2f4a3a")), "Dumpster", Color(0.8, 0.8, 0.8), false, EnvAssets.NEAR, true)
		"aquarium":
			EnvDressing.scatter(node, "urban/detail-bench", [[door + Vector3(-8.0, 0, 3.0), 0.0], [door + Vector3(8.0, 0, 3.0), 0.0], [door + Vector3(-14.0, 0, 3.0), 0.0]], 1.8, 
				EnvAssets.box(Vector3(1.8, 0.5, 0.5), Color("5a4a3a")), "Benches", Color(0.75, 0.72, 0.7), true)
			EnvDressing.scatter(node, "commercial/detail-parasol-a", [[door + Vector3(14.0, 0, 4.0), 0.0], [door + Vector3(19.0, 0, 4.0), 0.0]], 2.8, 
				EnvAssets.cyl(1.2, 0.1, Color("2a5a7a")), "Parasols", Color(0.7, 0.75, 0.8), false, EnvAssets.MID)
	node.set_meta("site", site)


const RUST_SOFT: = Color(0.7, 0.6, 0.55)


static func _vehicles(node: Node3D, key: String, spots: Array, rot: float) -> void :
	var items: Array = []
	for p in spots:
		items.append([p, rot])
	EnvDressing.scatter(node, key, items, 4.8, EnvAssets.box(Vector3(2.0, 1.6, 4.8), Color("d6d2c6")), "Vehicles_" + key.get_file(), 
		Color(0.8, 0.78, 0.75), true, EnvAssets.MID, true)


static func _cones(node: Node3D, door: Vector3, n: int) -> void :
	var items: Array = []
	for k in n:
		items.append([door + Vector3(-7.5 + k * 3.0, 0, 8.5), k * 0.4])
	EnvDressing.scatter(node, "car/cone", items, 0.6, EnvAssets.cyl(0.15, 0.6, Color("c8641e")), "Cones", Color.WHITE)
