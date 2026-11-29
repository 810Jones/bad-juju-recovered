extends RefCounted

# One-line HUD hint by priority. radio_live is false in the forest-only build.
static func hint(run: Dictionary, tutorial_done: bool, phase: String, radio_live: = true) -> String:
	if float(run.get("hp", 100)) < 30:
		return "Low health. Use medicine and move away from the crowd."
	if float(run.get("hunger", 100)) < 30:
		return "Eat food or drink water. Search a kitchen before you starve."
	if Carry.weight(run) > Carry.LIMIT:
		return "Your bag is too heavy. Drop spare gear or sell valuables."
	if int(run.get("day", 1)) >= 25 and Clothing.warmth(run) < 4:
		return "Cold drains health. Wear warm clothes and shelter by a fire."
	if not run.get("bag", {}).is_empty():
		return "Recover your gear at the blue map marker."
	if radio_live and not run.get("radio_found", false) and int(run.get("day", 1)) >= 3:
		return "Find the radio marked on your map to unlock paid jobs."
	if not run.get("mission", {}).is_empty():
		return "Follow the amber marker. Your radio shows the job's progress."
	if radio_live and run.get("radio_found", false):
		return "Open the radio for paid jobs. New offers arrive each dawn."
	if phase == "night":
		return "Night gas closes in. Stay at camp or the spawn grove."
	if not tutorial_done:
		return "Walk to containers to search. Stay inside the green line."
	return "Eat before dark and keep the camp walls patched."
