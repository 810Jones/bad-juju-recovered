
class_name DuskOutlook
extends Object


static func report(run: Dictionary, player_count: = 1, weather: = "") -> Dictionary:
	var day: = int(run.get("day", 1))
	var w: = str(weather) if weather != "" else str(run.get("weather", ""))
	return {
		"forecast": NightSpawner.forecast(day), 
		"theme": NightSpawner.theme_of(day), 
		"elites": NightSpawner.elite_count(day), 
		"queued": NightSpawner.new().wave(day, w, player_count).size(), 
		"fuel": RadMachine.fuel_left(run), 
		"burn_per_sec": RadMachine.burn_per_sec(run), 
		"fuel_seconds": RadMachine.fuel_seconds(run), 
		"tank_lasts_night": RadMachine.tank_lasts_night(run), 
	}
