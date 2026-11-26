class_name Season
extends RefCounted






const LOOP: = ["spring", "summer", "fall", "winter"]
const DAYS_PER_SEASON: = 8
const EXTREME_DAY: = 7


static func _loop_index(day: int) -> int:
	return posmod(maxi(day, 1) - 1, LOOP.size() * DAYS_PER_SEASON)


static func name_for(day: int) -> String:
	return LOOP[_loop_index(day) / DAYS_PER_SEASON]



static func season_day(day: int) -> int:
	return _loop_index(day) % DAYS_PER_SEASON + 1


static func is_extreme(day: int) -> bool:
	return season_day(day) == EXTREME_DAY


static func is_transition(day: int) -> bool:
	return season_day(day) == DAYS_PER_SEASON


static func is_first_day(day: int) -> bool:
	return season_day(day) == 1


static func next_season(day: int) -> String:
	return LOOP[(LOOP.find(name_for(day)) + 1) % LOOP.size()]



static func season_at(day: int, phase: String, frac: float) -> String:
	if is_transition(day) and progress(phase, frac) >= 0.5:
		return next_season(day)
	return name_for(day)


static func tree_season(day: int, phase: String, frac: float) -> String:
	return season_at(day, phase, frac)


static func title(day: int, phase: String) -> String:
	var season: = name_for(day)
	var what: = "night" if phase == "night" else "day"
	if is_transition(day):
		return "Late %s, %s %d" % [season, what, day]
	return "%s, %s %d" % [season.capitalize(), what, day]




static func apply(run: Dictionary) -> void :
	var day: int = run.get("day", 1)
	run.season = name_for(day)
	run.extreme = is_extreme(day)





const DAY_SECONDS: = {"spring": 240.0, "summer": 300.0, "fall": 210.0, "winter": 180.0}
const SUN_PEAK: = {"spring": 43.0, "summer": 52.0, "fall": 34.0, "winter": 20.0}



const LIGHT_TINTS: = {
	"spring": {
		"day": {"sky": Color("829796"), "sun": 1.1, "sun_color": Color("ffe4c4"), "ambient_color": Color("b7cdd7")}, 
		"dusk": {"sun_color": Color("ffa070")}, 
	}, 
	"summer": {
		"day": {"sky": Color("b1a68e"), "sun": 1.75, "sun_color": Color("ffe6bc"), "ambient": 0.74, "exposure": 1.05, "ambient_color": Color("dcd0b8")}, 
		"dusk": {"sky": Color("3a2c2a"), "sun_color": Color("ff8236")}, 
	}, 
	"fall": {
		"day": {"sky": Color("7a7266"), "sun": 1.1, "sun_color": Color("ffd0a0"), "ambient": 0.64, "ambient_color": Color("c8bba6")}, 
		"dusk": {"sun_color": Color("ff8a4a")}, 
		"night": {"sky": Color("0d0e12")}, 
	}, 
	"winter": {
		"day": {"sky": Color("9ca3ab"), "sun": 0.95, "sun_color": Color("dde8f6"), "ambient": 0.85, "ambient_color": Color("c6d0dc")}, 
		"dusk": {"sky": Color("262b36"), "sun_color": Color("e0a080")}, 
		"night": {"sky": Color("0a0e17"), "sun_color": Color("9fb8e8"), "ambient_color": Color("8898b8")}, 
	}, 
}


static func day_seconds(season: String) -> float:
	return DAY_SECONDS[season]


static func sun_peak(season: String) -> float:
	return SUN_PEAK[season]




static func lights_at(day: int, phase: String, frac: float) -> Dictionary:
	var season: = name_for(day)
	if not is_transition(day):
		return lights(season)
	var w: = progress(phase, clampf(frac, 0.0, 1.0))
	var a: = lights(season)
	var b: = lights(next_season(day))
	var out: = {}
	for key in a:
		var L: = {}
		for k in a[key]:
			L[k] = a[key][k].lerp(b[key][k], w) if a[key][k] is Color else lerpf(a[key][k], b[key][k], w)
		out[key] = L
	return out


static func lights(season: String) -> Dictionary:
	var out: = {}
	for phase in WeatherFx.LIGHTS:
		var L: Dictionary = WeatherFx.LIGHTS[phase].duplicate()
		L.merge(LIGHT_TINTS[season].get(phase, {}), true)
		out[phase] = L
	return out



static func progress(phase: String, frac: float) -> float:
	return 0.7 * frac if phase == "day" else 0.7 + 0.3 * frac



static func ground_cover(day: int, phase: String, frac: float) -> Dictionary:
	var f: = clampf(frac, 0.0, 1.0)
	var p: = progress(phase, f)
	var sd: = season_day(day)
	if sd < DAYS_PER_SEASON:
		return _cover(name_for(day), sd, phase, f, p)


	if p < 0.5:
		var old: = _cover(name_for(day), EXTREME_DAY, "night", 1.0, 1.0)
		return {"kind": old.kind, "amount": old.amount * (1.0 - 2.0 * p)}
	var fresh: = _cover(next_season(day), 1, "day", 0.0, 0.0)
	return {"kind": fresh.kind, "amount": fresh.amount * (2.0 * p - 1.0)}


static func _cover(season: String, sd: int, phase: String, frac: float, p: float) -> Dictionary:
	match season:
		"spring":
			if sd == EXTREME_DAY:
				if phase == "night":

					return {"kind": "puddles", "amount": minf(1.0, 0.7 + frac)}
				return {"kind": "puddles", "amount": 0.55 + 0.2 * p}
			return {"kind": "puddles", "amount": 0.2 + 0.07 * (sd - 1 + p)}
		"summer":
			return {"kind": "dust", "amount": 0.2 + 0.03 * (sd - 1)}
		"fall":
			return {"kind": "leaves", "amount": 0.25 + 0.045 * (sd - 1)}

	return {"kind": "snow", "amount": minf(1.0, 0.08 + 0.13 * (sd - 1 + p))}






static func _p(kind: String, level: float, stage: String, storm: = false, wind: = 0.0) -> Dictionary:
	return {"kind": kind, "level": level, "stage": stage, "storm": storm, "wind": wind}





static func precip(day: int, phase: String, frac: float) -> Dictionary:
	var p: = progress(phase, clampf(frac, 0.0, 1.0))
	var sd: = season_day(day)
	if sd < DAYS_PER_SEASON:
		return _weather(name_for(day), sd, p)
	return _weather(name_for(day) if p < 0.5 else next_season(day), 1, p)


static func _weather(season: String, sd: int, p: float) -> Dictionary:
	var night: = p >= 0.7
	match season:
		"spring":
			match sd:
				1:
					return _p("rain", 0.3, "rain") if night else _p("rain", 0.2, "light rain")
				2:
					if p < 0.3:
						return _p("", 0.0, "clear")
					return _p("rain", 0.3, "rain") if night else _p("rain", 0.25, "light rain")
				3:
					return _p("rain", 0.45, "rain", false, 0.1) if night else _p("rain", 0.4, "rain", false, 0.1)
				4:
					if night:
						return _p("rain", 0.55, "rain", false, 0.25)
					return _p("rain", 0.4, "rain", false, 0.1) if p < 0.5 else _p("rain", 0.5, "rain", false, 0.2)
				5:
					if night:
						return _p("rain", 0.75, "thunderstorm", true, 0.35)
					return _p("rain", 0.45, "rain", false, 0.15) if p < 0.45 else _p("rain", 0.6, "rain", false, 0.25)
				6:
					if p < 0.3:
						return _p("rain", 0.5, "rain", false, 0.2)
					return _p("rain", 0.85, "thunderstorm", true, 0.45) if night else _p("rain", 0.8, "thunderstorm", true, 0.4)
			if p < 0.2:
				return _p("rain", 0.25, "light rain")
			if p < 0.45:
				return _p("rain", 0.5, "rain", false, 0.2)
			if p < 0.7:
				return _p("rain", 0.8, "thunderstorm", true, 0.4)
			return _p("rain", 1.0, "flood", true, 0.5)
		"summer":
			match sd:
				1, 2:
					return _p("", 0.0, "warm")
				4:

					if p >= 0.6 and p < 0.85:
						return _p("rain", 0.6, "thunderstorm", true, 0.4)
					return _p("", 0.0, "heat") if p < 0.6 else _p("", 0.0, "warm")
				3, 5, 6:
					return _p("", 0.0, "heat")
			if p < 0.5:
				return _p("", 0.0, "heat")
			if p < 0.7:
				return _p("rain", 0.9, "severe thunderstorm", true, 0.6)
			return _p("rain", 1.0, "severe thunderstorm", true, 0.7)
		"fall":
			match sd:
				1:
					return _p("", 0.0, "mist") if p < 0.35 else _p("", 0.0, "clear")
				2, 6:
					if p < 0.35:
						return _p("", 0.0, "mist")
					if night:
						return _p("rain", 0.12, "fog")
					return _p("rain", 0.2 if sd == 2 else 0.55, "rain", false, 0.1 if sd == 2 else 0.3)
				3:
					return _p("rain", 0.3, "drizzle") if night else _p("rain", 0.25, "drizzle")
				4:
					return _p("rain", 0.4, "rain", false, 0.2) if night else _p("rain", 0.45, "rain", false, 0.2)
				5:
					return _p("rain", 0.7, "thunderstorm", true, 0.4) if night else _p("rain", 0.4, "rain", false, 0.2)
			if p < 0.25:
				return _p("rain", 0.3, "drizzle")
			if p < 0.5:
				return _p("rain", 0.55, "rain", false, 0.3)
			if p < 0.7:
				return _p("rain", 0.8, "thunderstorm", true, 0.5)
			return _p("rain", 1.0, "thunderstorm", true, 0.6)
	match sd:
		1:
			return _p("snow", 0.2, "flurries", false, 0.1) if night else _p("snow", 0.15, "flurries", false, 0.1)
		2:
			return _p("snow", 0.3, "light snow", false, 0.15) if night else _p("snow", 0.25, "light snow", false, 0.1)
		3:
			return _p("snow", 0.4, "snow", false, 0.2)
		4:
			return _p("snow", 0.6, "heavy snow", false, 0.4) if night else _p("snow", 0.25, "light snow", false, 0.1)
		5:
			return _p("snow", 0.5, "snow", false, 0.3) if night else _p("snow", 0.45, "snow", false, 0.25)
		6:
			return _p("snow", 0.75, "heavy snow", false, 0.6) if night else _p("snow", 0.65, "heavy snow", false, 0.5)
	if p < 0.25:
		return _p("snow", 0.45, "snow", false, 0.2)
	if p < 0.5:
		return _p("snow", 0.7, "heavy snow", false, 0.5)
	return _p("snow", 1.0, "blizzard", false, 1.0)



static func night_weather(day: int) -> String:
	var night: = precip(day, "night", 0.5)
	if night.storm:
		return "storm"
	if night.stage == "blizzard":
		return "blizzard"
	if night.stage == "fog":
		return "fog"
	return ""






static func visibility(day: int, phase: String, frac: float) -> float:
	var w: = precip(day, phase, frac)
	match w.stage:
		"blizzard":
			return 0.06
		"heat":
			return 0.72 if phase == "day" else 1.0
		"mist":
			return 0.5
		"fog":
			return 0.3
	var v: = 1.0
	if w.kind == "rain":
		v -= 0.3 * w.level + (0.15 if w.storm else 0.0)
	elif w.kind == "snow":
		v -= 0.55 * w.level

	if season_at(day, phase, frac) == "fall":
		v *= 0.7
	return clampf(v, 0.0, 1.0)
