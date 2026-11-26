class_name LootFlow
extends Node




var game: Node3D
var loot_rng: = RandomNumberGenerator.new()
var open_loot: LootMarker
var bag_open: = false
var bag_keys: Array = []
var loot_area: = ""

func _loot_markers() -> Array:
	return get_tree().get_nodes_in_group("loot")


func _update_loot() -> void :
	var area: = MapLayout.area_at(game.player.position)
	if area != loot_area:
		print("loot: entered %s, cleared ground loot" % area)
		loot_area = area
		_clear_ground_loot()
	if open_loot and ( not is_instance_valid(open_loot) or open_loot.position.distance_to(game.player.position) > 2.5):
		_close_loot()
	for m: LootMarker in _loot_markers():
		if m == open_loot or m.position.distance_to(game.player.position) > 1.6:
			continue
		if m.tier != "pile" and m.is_full(game.run.day):
			m.search_tier = LootTable.search_tier(m.tier, MapLayout.area_at(m.position), Difficulty.loot_tier_bonus(game.run))
			print("loot: searching %s (%s) as %s" % [m.theme, m.tier, m.search_tier])
			var finds: Array
			if m.has_method("roll_prop_contents"):
				finds = m.roll_prop_contents()
			else:
				finds = LootTable.roll(m.search_tier, loot_rng, {"pistol": game.run.pistol_owned, "melee": game.run.melee_owned}, m.theme, int(game.run.day))
			if game.get("world") != null and game.world.get("map_zones") != null:
				finds = game.world.map_zones.hazmat_bonus(m, finds, int(game.run.day))
			m.contents = finds
			m.set_searched(game.run.day)
			if m.tier != "drop" and m.tier != "boss":
				game.run.loot_searched[LootTable.key(m.position)] = game.run.day
			game.audio.play("ui_click", null, -6, 0.05)
		elif m.contents.is_empty():
			continue
		if bag_open:
			return
		open_loot = m
		_show_loot()
		return


func _show_loot() -> void :
	var w: = Carry.weight(game.run)
	var rows: = []
	for f in open_loot.contents:
		var fw: = Carry.find_weight(f)
		rows.append({"text": _find_name(f), "sub": "%s · weight %d" % [f.rarity.capitalize(), fw] + (" · overload" if w + fw > Carry.LIMIT else ""), 
			"color": LootTable.RARITY_COLORS[f.rarity]})
	game.ui.show_loot(_loot_title(open_loot, open_loot.search_tier), rows, "Carrying %d/%d" % [w, Carry.LIMIT], w > Carry.LIMIT)


func _loot_title(m: LootMarker, tier: = "common") -> String:
	if m.tier in ["drop", "boss", "pile"]:
		return {"drop": "Zombie drop", "boss": "Boss drop", "pile": "Dropped items"}[m.tier]
	if m.theme == "stash":
		return "Hidden stash"
	return "Search · hot zone" if tier == "rare" else "Search"


func _close_loot() -> void :
	if is_instance_valid(open_loot) and open_loot.contents.is_empty() and _is_ground_loot(open_loot):
		open_loot.queue_free()
	open_loot = null
	bag_open = false
	game.ui.hide_loot()


func _is_ground_loot(m: LootMarker) -> bool:
	return m.tier in ["drop", "boss", "pile"]



func _clear_ground_loot() -> void :
	if open_loot:
		_close_loot()
	for m: LootMarker in _loot_markers():
		if _is_ground_loot(m):
			m.queue_free()
		else:
			m.contents = []


func _show_bag() -> void :
	if open_loot:
		_close_loot()
	bag_open = true
	bag_keys = _bag_keys(game.run)
	var w: = Carry.weight(game.run)
	var rows: = []
	for k in bag_keys:
		if k.begins_with("off:"):
			var worn_id: String = game.run.worn[k.substr(4)]
			rows.append({"text": LootTable.ITEMS[worn_id].name + " (worn)", "color": Color("9fd8ff"), 
				"sub": "Tap to take off · warmth %d" % LootTable.ITEMS[worn_id].warmth})
			continue
		if k.begins_with("wear:"):
			var wear_id: String = k.substr(5)
			rows.append({"text": "Wear " + LootTable.ITEMS[wear_id].name.to_lower(), "color": Color("9fd8ff"), 
				"sub": "Warmth +%d" % LootTable.ITEMS[wear_id].warmth})
			continue
		var text: String
		var item_name: String = LootTable.ITEMS[k].name
		var kw: = Carry.item_weight(k)
		match k:
			"food", "medicine":
				text = "%s x%d" % [item_name, game.run[k]]
			"ammo":
				text = "Ammo x%d" % game.run.ammo_reserve
			"pistol":
				text = item_name
			_:
				if game.run.items.has(k):
					text = "%s x%d" % [item_name, game.run.items[k]]
				else:
					text = item_name + (" (equipped)" if game.run.melee == k else "")
		if ShopStock.GUNS.has(k):
			text = item_name + (" (equipped)" if game.run.weapon == "pistol" and game.run.get("gun", "pistol") == k else "")
		if k.begins_with("ammo_"):
			text = "%s x%d" % [item_name, game.run.ammo.get(k.trim_prefix("ammo_"), 0)]
		rows.append({"text": text, "sub": "Tap to drop · weight %d" % kw, "color": Color.WHITE})
	if rows.is_empty():
		rows.append({"text": "Nothing to drop", "sub": "", "color": Color("a39785")})
	game.ui.show_loot("Bag", rows, "Carrying %d/%d · warmth %d/%d" % [w, Carry.LIMIT, Clothing.warmth(game.run), Clothing.max_warmth()], 
		w > Carry.LIMIT, true)



func _bag_keys(run: Dictionary) -> Array:
	var keys: = []
	for slot in Clothing.SLOTS:
		if run.get("worn", {}).has(slot):
			keys.append("off:" + slot)
	for id in run.get("items", {}):
		if Clothing.PIECES.has(id) and run.items[id] > 0:
			keys.append("wear:" + id)
	keys.append_array(Carry.droppable(run))
	return keys


func _drop_item(i: int) -> void :
	if i < 0 or i >= bag_keys.size():
		return
	if game.coop and game.coop.role == CoopSession.Role.CLIENT:
		game.ui.toast("The host holds the bag")
		_show_bag()
		return
	var key: String = bag_keys[i]
	if key.begins_with("off:") or key.begins_with("wear:"):
		_change_clothes(key)
		return
	var f: = Carry.take_out(game.run, key)
	if f.is_empty():
		_show_bag()
		return
	var pile: = _pile_near_player()
	pile.contents.append(f)
	print("loot: dropped %s at %s" % [_find_name(f), pile.position])
	game._update_hud()
	_show_bag()


func _change_clothes(key: String) -> void :
	if game.coop and game.coop.role == CoopSession.Role.CLIENT:
		game.ui.toast("The host holds the bag")
		_show_bag()
		return
	if key.begins_with("off:"):
		Clothing.take_off(game.run, key.substr(4))
	else:
		var reason: = Clothing.wear(game.run, key.substr(5))
		if reason != "":
			game.ui.toast(reason)
			return
	game.player.apply_look(Clothing.dressed(game.profile.look, game.run))
	print("loot: %s, warmth %d" % [key, Clothing.warmth(game.run)])
	game.audio.play("rummage", null, -6)
	game._update_hud()
	_show_bag()



func _pile_near_player() -> LootMarker:
	var back: Vector3 = game.player.position - Vector3(sin(game.player.rotation.y), 0, cos(game.player.rotation.y)) * 2.0
	for m: LootMarker in _loot_markers():
		if m.tier == "pile" and m.position.distance_to(back) < 1.5:
			return m
	var box: = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = Vector3(0.5, 0.25, 0.5)
	box.material_override = game._unshaded(Color("8a7a66"))
	box.position = Vector3(back.x, 0.12, back.z)
	box.set_meta("full_scale", 1.0)
	game.world.add_child(box)
	var m: = LootMarker.new()
	m.tier = "pile"
	m.prop = box
	m.position = Vector3(back.x, 0, back.z)
	m.tree_exiting.connect(box.queue_free)
	game.world.add_child(m)
	return m


func _take_loot(i: int) -> void :
	if not is_instance_valid(open_loot) or i >= open_loot.contents.size():
		return
	var f: Dictionary = open_loot.contents.pop_at(i)
	_apply_find(f)
	if game.player and game.player.get("avatar"):
		game.player.avatar.pickup_anim()
	game.ui.toast(_find_name(f), LootTable.RARITY_COLORS[f.rarity])
	if f.rarity in ["rare", "elite"] and game.get("audio") != null:
		game.audio.play("rare_find", null, -6 if f.rarity == "rare" else -2)
	print("loot: took %s [%s] at %s" % [_find_name(f), f.rarity, game.player.position])
	game.profile.save()
	game._update_hud()
	if open_loot.contents.is_empty():
		_close_loot()
	else:
		_show_loot()


func _take_all_loot() -> void :
	while is_instance_valid(open_loot) and not open_loot.contents.is_empty():
		_take_loot(0)


func _find_name(f: Dictionary) -> String:
	var item_name: String = LootTable.ITEMS[f.item].name
	return item_name if f.kind == "weapon" else "+%d %s" % [f.amount, item_name]


func _apply_find(f: Dictionary) -> void :
	if f.item.begins_with("ammo_") and f.kind == "ammo":
		var type: String = f.item.trim_prefix("ammo_")
		game.run.ammo[type] = int(game.run.ammo.get(type, 0)) + int(f.amount)
		return
	if ShopStock.GUNS.has(f.item):
		_apply_gun_find(f)
		return
	match f.item:
		"cash":
			game.profile.coins += f.amount
			if game.bot:
				game.bot.record("loot", f.amount)
		"ammo":
			game.run.ammo_reserve += f.amount
		"scope", "light":
			if not game.run.has("attachments"):
				game.run.attachments = {}
			game.run.attachments[f.item] = true
		"smoke_bomb":
			game.run.smoke_bombs = int(game.run.get("smoke_bombs", 0)) + maxi(1, int(f.amount))
		"cover":
			Carry.add_item(game.run, "cover", maxi(1, int(f.amount)))
		_:
			if f.kind == "weapon":

				game.run.melee_owned.append(f.item)
			else:
				Carry.add_item(game.run, f.item, f.amount)



func _apply_gun_find(f: Dictionary) -> void :
	var run: Dictionary = game.run
	var id: String = f.item
	if not run.has("guns"):
		run.guns = []
	if not run.has("clips"):
		run.clips = {}
	if not run.has("ammo"):
		run.ammo = {}
	var owned: bool = run.get("pistol_owned", false) if id == "pistol" else run.guns.has(id)
	var rounds: = maxi(0, int(f.get("clip", ShopStock.gun_stat(run, id, "clip"))))
	var ammo: String = ShopStock.GUNS[id].ammo
	if owned:
		if ammo == "pistol":
			run.ammo_reserve += rounds
		else:
			run.ammo[ammo] = int(run.ammo.get(ammo, 0)) + rounds
	elif id == "pistol":
		run.pistol_owned = true
		run.ammo_clip = rounds
	else:
		run.guns.append(id)
		run.clips[id] = rounds

	if id == "pistol" and not f.has("clip"):
		run.ammo_reserve += 12
	if run.get("gun", "pistol") != id:
		run.reloading = 0.0
	run.gun = id
	run.weapon = "pistol"


func _maybe_drop_loot(pos: Vector3, boss: = false) -> void :
	if not boss:
		return
	var size: = 0.6 if boss else 0.35
	var box: = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = Vector3.ONE * size
	box.material_override = game._unshaded(LootTable.RARITY_COLORS.elite if boss else LootTable.RARITY_COLORS.uncommon)
	box.position = Vector3(pos.x, size / 2, pos.z)
	box.set_meta("full_scale", 1.0)
	game.world.add_child(box)
	var m: = LootMarker.new()
	m.tier = "boss" if boss else "drop"
	m.prop = box
	m.position = Vector3(pos.x, 0, pos.z)
	m.tree_exiting.connect(box.queue_free)
	game.world.add_child(m)
	print("loot drop at %s" % pos)



static func edible_count(run: Dictionary) -> int:
	return int(run.food) + Carry.count(run, "water")



func _eat() -> void :
	if game.mode != "play":
		return
	if float(game.run.get("hunger", 0.0)) >= 100.0:
		return
	if game.has_method("_coop_consume_ready") and not game._coop_consume_ready():
		return
	var drank: = int(game.run.food) <= 0
	if not _use_one("food", "water"):
		return
	AnimHooks.consumed(game, "drink" if drank else "eat")
	if game.has_method("_coop_arm_consume"):
		game._coop_arm_consume()
	game.audio.play("eat", null, -6)
	game.run.hunger = minf(100, game.run.hunger + 35)
	game.ui.toast("Ate. +35 hunger")
	game._update_hud()


func _use_medicine() -> void :
	if game.mode != "play":
		return
	if float(game.run.get("hp", 0.0)) >= game._max_hp():
		return
	if game.has_method("_coop_consume_ready") and not game._coop_consume_ready():
		return
	if not _use_one("medicine", "bandages"):
		return
	AnimHooks.consumed(game, "med")
	if game.has_method("_coop_arm_consume"):
		game._coop_arm_consume()
	game.run.hp = minf(game._max_hp(), game.run.hp + 40)
	game.ui.toast("Used medicine. +40 health")
	game._update_hud()


func _use_one(field: String, spare: String) -> bool:
	if game.run[field] > 0:
		game.run[field] -= 1
		return true
	if Carry.count(game.run, spare) > 0:
		Carry.take_out(game.run, spare)
		return true
	return false




const REPAIR_RANGE: = 5.0


func _update_barricade(delta: float) -> void :
	var pieces: Array = game.world.barricade_pieces
	var before: = BaseRepair.pieces_standing(BaseRepair.hp(game.run), pieces.size())
	var alive: Array = game.zombies.filter( func(z): return not z.dead)
	BaseRepair.wear(game.run, alive.map( func(z): return z.position), pieces, delta)
	AnimHooks.barricade_bang(game, pieces)
	if BaseRepair.pieces_standing(BaseRepair.hp(game.run), pieces.size()) != before:
		BaseRepair.show_pieces(pieces, BaseRepair.hp(game.run))
		game.audio.play("barricade_break", pieces[0].position, -2)
		print("barricade: %.0f hp" % BaseRepair.hp(game.run))


func _near_barricade() -> bool:
	for p: Node3D in game.world.barricade_pieces:
		if p.position.distance_to(game.player.position) < REPAIR_RANGE:
			return true
	return false



func _barricade_hint() -> String:
	if BaseRepair.hp(game.run) >= BaseRepair.MAX_HP or not _near_barricade():
		return ""
	return "Repair barricade %d/%d" % [roundi(BaseRepair.hp(game.run)), roundi(BaseRepair.MAX_HP)]


func _repair_barricade() -> void :
	var reason: = BaseRepair.repair(game.run)
	if reason != "":
		game.audio.play("denied", null, -4)
		game.ui.toast(reason)
		return
	BaseRepair.show_pieces(game.world.barricade_pieces, BaseRepair.hp(game.run))
	AnimHooks.repaired(game)
	game.audio.play("barricade_hit", game.player.position, -4)
	game.ui.toast("Barricade repaired · %d/%d" % [roundi(BaseRepair.hp(game.run)), roundi(BaseRepair.MAX_HP)])
	print("barricade: repaired to %.0f, items %s" % [BaseRepair.hp(game.run), game.run.items])
	game._update_hud()


func _restore_loot_state() -> void :
	if open_loot:
		_close_loot()
	for m: LootMarker in _loot_markers():
		if _is_ground_loot(m):
			m.queue_free()
	var markers: = _loot_markers().filter( func(m): return not _is_ground_loot(m))
	game.run.loot_searched = LootTable.migrate_keys(game.run.loot_searched, markers.map( func(m): return LootTable.key(m.position)))
	game.player.apply_look(Clothing.dressed(game.profile.look, game.run))
	BaseRepair.show_pieces(game.world.barricade_pieces, BaseRepair.hp(game.run))
	for m: LootMarker in markers:
		m.searched_day = int(game.run.loot_searched.get(LootTable.key(m.position), -1))
		m.contents = []
		m._refresh(game.run.day)
