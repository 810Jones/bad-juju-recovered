class_name HudLive
extends RefCounted

const Progression = preload("res://scripts/progression.gd")



const DUSK_FRAC: = 0.85
const TOWN_BANNER: = "Town fund reached. $1,000,000 is in. The streets are still yours."
const REFUEL_HINT: = "Refuel the machine — the tank will not last the night"


static func objectives(run: Dictionary, tracker: = "", sites_ready: = false) -> Array:
	var items: Array = []
	if typeof(run) != TYPE_DICTIONARY or run.is_empty():
		return items
	var mission = run.get("mission", {})
	if typeof(mission) == TYPE_DICTIONARY and not mission.is_empty():
		var title: = Missions.title(mission)
		var detail: String = Missions.detail(mission)
		items.append({
			"id": "job", 
			"title": title, 
			"detail": detail, 
			"progress": tracker, 
			"done": false, 
		})
	# Village/hospital/factory key hunts stay off the panel until the village is
	# actually unlocked and built. Day 2 used to flag the region while the player
	# was still sealed in the forest, so "Mercy General" / "Halvorsen" showed ungiven.
	if sites_ready and Expansions.is_unlocked(EnvMissions.SITE_UNLOCK_REGION):
		for site in EnvLayout.KEYS:
			if EnvMissions.has_key(run, site):
				continue
			var k: Dictionary = EnvLayout.KEYS[site]
			var site_title: String = str(EnvLayout.SITES[site].title) if EnvLayout.SITES.has(site) else site
			items.append({
				"id": "briefing_%s" % site, 
				"title": "%s: find the %s" % [site_title, k.title], 
				"detail": "Search %s." % k.hint, 
				"progress": "Not found", 
				"done": false, 
			})
	return items


static func contains_mock(items: Array) -> bool:
	for it in items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		for key in ["title", "detail", "progress"]:
			if str(it.get(key, "")).findn("MOCK") >= 0:
				return true
	return false


static func level_up_data(level: int, max_hp: float, extra: Variant = null, profile: Object = null) -> Dictionary:
	var rewards: Array = [{
		"name": "Max health %d" % int(max_hp), 
		"detail": "Your health is refilled.", 
	}]
	if typeof(extra) == TYPE_DICTIONARY and not extra.is_empty():
		rewards.append(extra)
	elif typeof(extra) == TYPE_ARRAY:
		for r in extra:
			if typeof(r) == TYPE_DICTIONARY:
				rewards.append(r)
	elif typeof(extra) == TYPE_STRING and str(extra) != "":
		rewards.append({"name": str(extra), "detail": ""})
	if profile and profile.has_method("level_reward"):
		var granted = profile.call("level_reward", level)
		if typeof(granted) == TYPE_DICTIONARY and not granted.is_empty():
			rewards.append(granted)
		elif typeof(granted) == TYPE_STRING and str(granted) != "":
			rewards.append({"name": str(granted), "detail": ""})
	return {
		"level": level, 
		"title": "", 
		"body": "You reached level %d." % level, 
		"rewards": rewards, 
	}


static func check_town_fund(profile: Profile, ui: Node) -> bool:
	if profile == null:
		return false
	var cash: = int(profile.coins)
	if cash < Progression.TARGET:
		return false
	if bool(profile.goal_banner_shown):
		return false
	profile.goal_banner_shown = true
	if ui and ui.has_method("flash_banner"):
		ui.flash_banner(TOWN_BANNER)
	return true


static func is_dusk(cycle: Node) -> bool:
	if cycle == null:
		return false
	if str(cycle.get("phase")) != "day":
		return false
	return float(cycle.frac()) >= DUSK_FRAC


static func tank_lasts_night(fuel: float, burn_per_sec: float, night_s: float = DayNightCycle.NIGHT_SECONDS) -> bool:
	if burn_per_sec <= 0.0:
		return true
	return fuel >= burn_per_sec * night_s


static func outlook(day: int, fuel: float, burn_per_sec: float, night_s: float, cycle: Node) -> Dictionary:
	var show: = is_dusk(cycle)
	var lasts: = tank_lasts_night(fuel, burn_per_sec, night_s)
	var seconds: = (fuel / burn_per_sec) if burn_per_sec > 0.0 else fuel
	var tank_txt: = "Machine fuel · %.0f s (night is %.0f s)" % [seconds, night_s]
	return {
		"visible": show, 
		"forecast": NightSpawner.forecast(day), 
		"fuel_text": tank_txt, 
		"refuel_hint": REFUEL_HINT if show and not lasts else "", 
	}


static func sync(game: Node) -> void :
	if game == null:
		return
	var ui = game.get("ui")
	var audio = game.get("audio")
	var run = game.get("run")
	var profile = game.get("profile")
	var cycle = game.get("cycle")
	if typeof(run) != TYPE_DICTIONARY or run.is_empty():
		if audio and audio.objective_panel and audio.objective_panel.has_method("set_objectives"):
			audio.objective_panel.set_objectives([])
		if ui and ui.has_method("set_outlook"):
			ui.set_outlook({"visible": false, "forecast": "", "fuel_text": "", "refuel_hint": ""})
		return
	var tracker: = ""
	var mission_ui = game.get("mission_ui")
	if mission_ui and mission_ui.has_method("tracker_text"):
		tracker = str(mission_ui.tracker_text())
	elif mission_ui and mission_ui.get("tracker"):
		tracker = str(mission_ui.tracker.text) if mission_ui.tracker else ""
	if audio and audio.objective_panel and audio.objective_panel.has_method("set_objectives"):
		var village: Node = game.get("world")
		var sites_ready: = village != null and not bool(village.get("forest_only")) and village.get_node_or_null("VillageGrounds") != null
		var items: = objectives(run, tracker, sites_ready)
		if not contains_mock(items):
			audio.objective_panel.set_heading("Objectives")
			audio.objective_panel.set_objectives(items)
	if profile and ui:
		check_town_fund(profile, ui)
	if ui and ui.has_method("set_outlook") and cycle:
		var machine = game.get("machine")
		var fuel: = 0.0
		var burn: = 1.0
		if machine and machine.has_method("burn"):
			burn = float(machine.burn())
			if typeof(run.get("machine", null)) == TYPE_DICTIONARY:
				fuel = float(run.machine.get("fuel", 0.0))
		ui.set_outlook(outlook(int(run.get("day", 1)), fuel, burn, DayNightCycle.NIGHT_SECONDS, cycle))
	if ui and ui.has_method("set_interact_prompt") and game.has_method("_interact_text"):
		ui.set_interact_prompt(str(game.call("_interact_text")))
