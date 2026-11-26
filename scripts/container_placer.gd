class_name ContainerPlacer








const SAME_SPOT: = 0.75


static func place(world: Node3D) -> Array:
	var spots: Array = world.get_children().filter( func(c): return c is LootMarker and c.tier in ["common", "rare"])
	var slots: Array
	if world.has_method("get_container_slots"):
		slots = world.get_container_slots()
	else:

		slots = spots.map( func(m): return {"pos": m.position, "rot_y": 0.0, "theme": "shelf", "building": "", "room": "outdoors"})
	var placed: = []
	for slot in slots:
		var outdoors: bool = slot.room == "outdoors"
		if slot.theme == "stash" and outdoors:
			continue
		var m: = _take_spot(spots, slot.pos)
		if m == null:
			m = LootMarker.new()
			m.tier = "rare" if MapLayout.area_at(slot.pos) == "radiation" else "common"
			m.position = slot.pos

			m.theme = slot.theme
			world.add_child(m)
		elif m.prop:
			m.prop.get_parent().remove_child(m.prop)
			m.prop.queue_free()
			m.prop = null
		m.set_theme(slot.theme)
		placed.append(m)
		if not outdoors:
			continue
		var prop: = ContainerProps.build(slot.theme)
		prop.position = slot.pos
		prop.rotation.y = slot.rot_y
		prop.set_meta("full_scale", 1.0)
		world.add_child(prop)
		m.prop = prop
	return placed


static func _take_spot(spots: Array, pos: Vector3) -> LootMarker:
	for m: LootMarker in spots:
		if m.position.distance_to(pos) <= SAME_SPOT:
			spots.erase(m)
			return m
	return null
