extends RefCounted

const AttackRules: = preload("res://scripts/attack_rules.gd")


var game: Node
var prefix: String

func capture(name: String, delay: = 3.0) -> void :
	if DisplayServer.get_name() == "headless":
		return
	await game.get_tree().create_timer(delay).timeout
	await game._take_shot("%s/%s-%s.png" % [game.shot_out, prefix, name], false)

func run(main: Node, label: String) -> void :
	game = main
	prefix = label

	game.get_viewport().gui_disable_input = true
	game._enter_menu()
	await capture("menu")
	game._enter_create()
	await capture("create")
	game.ui.open_settings("menu")
	await capture("settings")
	game._on_start()
	game.debug_god = true
	await capture("hud")
	if label.begins_with("store-lifetime"):
		game.run.day = 16
		await game.get_tree().create_timer(0.5).timeout
		for cycle in 100:
			await game._enter_shop()
			await game.get_tree().create_timer(0.5).timeout
			await game._leave_shop()
			await game.get_tree().create_timer(0.5).timeout
			print("Store transition cycle ", cycle)
		game.get_tree().quit()
		return
	if label.begins_with("equipment"):
		game.profile.coins = 100000
		ShopStock.buy(game.profile, game.run, "rifle")
		game.run.ammo.rifle = 73
		game.run.ammo.shotgun = 23
		game.run.gun = "rifle"
		game.run.weapon = "pistol"
		game.player.position = Vector3(-20, 0, 0)
		game.cam_offset = Vector3(4, 6, 7)
		game.loot._show_bag()
		await capture("ammo-bag")
		game.loot._close_loot()
		var enemy: Zombie = game._spawn_at("brute", game.player.position + Vector3(5, 0, 0))
		enemy.set_meta("nest", true)
		await game.get_tree().create_timer(1.0).timeout
		game._fire_nearest()
		await capture("rifle-hit", 0.05)

		game.profile.settings.damage_numbers = true
		if is_instance_valid(enemy) and not enemy.dead:
			game._headshot(enemy, game._gun_dmg() * AttackRules.HEADSHOT_MULT)
		await capture("headshot", 0.15)
		game.run.grenades = 1
		game.run.molotovs = 1
		await capture("throwable-controls")
		game._clear_zombies()
		game.cycle.start_night()
		game.cycle.t = 60
		game.cycle.running = false
		await game.get_tree().create_timer(2.0).timeout
		var titan: Zombie = game._spawn_at("boss", game.player.position + Vector3(4, 0, 0))
		titan.warn_attack(4.5, 1.5)
		await capture("night-warning", 0.2)
		game.get_tree().quit()
		return
	game._pause()
	await capture("pause")
	game._resume()
	game.loot._show_bag()
	await capture("inventory")
	game.loot._close_loot()
	game.run.radio_found = true
	game.run.day = maxi(game.run.day, Missions.FIRST_DAY)
	game.run.missions = Missions.generate(8, game.mission_rng)
	game._open_board()
	await capture("missions")
	if label != "before":

		game.mission_ui.accept_pressed.emit(1)
		game._open_board()
		await capture("missions-active")
		game.mission_ui.abandon_pressed.emit()
		game._open_board()
		await capture("missions-abandoned")
		if not game.run.mission.is_empty() or not game.mission_ui.is_open():
			push_error("Visual tour lost the abandoned mission board state")
			game.get_tree().quit(1)
			return
		if label.begins_with("missions"):
			game.get_tree().quit()
			return
	game.mission_ui.close()
	await game._enter_shop()
	await capture("shop")
	game._leave_shop()
	await game.get_tree().create_timer(4.0).timeout
	game.player.position = Vector3(-70, 0, -110)
	await capture("neighborhood")
	if label != "before":
		game.player.position = Vector3(-60, 0, -115)
		await capture("home-interior")
		game.player.position = Vector3(-7, 0, 0)
		await capture("wayfinding")
	game.player.position = game.world.get_spawn_point()
	game.cycle.start_night()
	game._on_nightfall()
	await capture("night")
	if label != "before":
		game.cycle.running = false
		game._clear_zombies()
		game.player.position = Vector3(-20, 0, 0)
		game.run.items = {"wood": 6, "scrap": 3}
		game.run.defenses = []
		for x in [-4, 0, 4]:
			game.defenses.place(game.run, game.player.position + Vector3(x, 0, 2))
		game.defenses.rebuild()
		await capture("defenses")
		game.debug_god = false
		game.run.hp = 15
		await capture("low-health")
		game.debug_god = true
		game.run.hp = game._max_hp()
		game.ui.apply_options({"left_handed": true, "reduced_flash": true})
		await capture("left-hand-controls")
		game.ui.apply_options(game.profile.settings)
		game.run.day = 25
		game.run.weather = "snow"
		await capture("winter")
		game.run.day = 16
		game.run.weather = "storm"
		await capture("storm")
		game.run.weather = ""
		game.run.day = 1
		game.light_state = "day"
		game.cycle.start_day()
		game.cycle.t = 60
		game.cam_offset = Vector3(4, 5, 7)
		game.player.position = Vector3(-130, 0, 0)
		game.profile.coins = 100000
		for gun in ["pistol", "shotgun", "rifle"]:
			ShopStock.buy(game.profile, game.run, gun)
			game.run.gun = gun
			game.run.weapon = "pistol"
			game.player.rotation.y = PI / 2
			await capture("weapon-" + gun)
		game._clear_zombies()
		game.mode = "photo"
		game.ui.show_screen("none")
		game.cam_pos = Vector3(-130, 6, 10)
		game.cam_target = Vector3(-130, 1, 0)
		for i in Zombie.TYPES.size():
			var kind: String = Zombie.TYPES.keys()[i]
			var z: Zombie = game._spawn_at(kind, Vector3(-136 + i * 3, 0, -1))
			if kind != "spitter":
				z.warn_attack(4.5 if kind == "boss" else 1.2, 10)
		await capture("enemy-warnings")
		game.zombies[2].take_hit()
		await capture("hit-reaction", 0.05)
		game.mode = "play"
		game.ui.show_screen("play")
		game.cam_offset = Vector3(8, 14, 14)
		game.profile.coins = 1000000
		await capture("goal-complete")
	game.run.difficulty = "nightmare"
	game._die("night")
	await capture("death")
	game.get_tree().quit()
