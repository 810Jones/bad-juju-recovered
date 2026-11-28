class_name NightBoard
extends RefCounted
# Local best-run table. Google Play leaderboard ids in Services are blank, so scores stay on this device.


const PATH: = "user://leaderboard.json"
const DIFFICULTIES: Array[String] = ["normal", "hard", "nightmare"]
const LABELS: = {"normal": "Normal", "hard": "Hard", "nightmare": "Nightmare"}


static func submit(player_name: String, difficulty: String, nights: int) -> void:
	var diff: = difficulty if DIFFICULTIES.has(difficulty) else "normal"
	var who: = player_name.strip_edges()
	if who == "":
		who = "You"
	var rows: Array = _load()
	var kept: Array = []
	var replaced: = false
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str(row.get("name", "")) == who and str(row.get("difficulty", "")) == diff:
			if int(row.get("nights", 0)) >= nights:
				kept.append(row)
			else:
				kept.append({"name": who, "difficulty": diff, "nights": nights, "date": _today(), "local": true})
			replaced = true
		else:
			kept.append(row)
	if not replaced:
		kept.append({"name": who, "difficulty": diff, "nights": nights, "date": _today(), "local": true})
	_save(kept)


static func rows_for(difficulty: String, sample: bool) -> Array:
	var diff: = difficulty if DIFFICULTIES.has(difficulty) else "normal"
	var src: Array = _sample(diff) if sample else _load()
	var list: Array = []
	for row in src:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("difficulty", "")) == diff:
			list.append(row)
	list.sort_custom(func(a, b):
		var na: = int(a.get("nights", 0))
		var nb: = int(b.get("nights", 0))
		if na != nb:
			return na > nb
		return str(a.get("date", "")) < str(b.get("date", ""))
	)
	var ranked: Array = []
	for i in list.size():
		var row: Dictionary = list[i]
		row["rank"] = i + 1
		ranked.append(row)
	return ranked


static func self_check() -> bool:
	var raw: Array = [
		{"name": "Ada", "difficulty": "normal", "nights": 2, "date": "2026-11-01"},
		{"name": "Ada", "difficulty": "hard", "nights": 9, "date": "2026-11-02"},
		{"name": "Bo", "difficulty": "normal", "nights": 4, "date": "2026-11-03"},
	]
	var normal: Array = []
	for row in raw:
		if str(row.difficulty) == "normal":
			normal.append(row)
	normal.sort_custom(func(a, b): return int(a.nights) > int(b.nights))
	if str(normal[0].name) != "Bo" or int(normal[0].nights) != 4:
		return false
	if not DIFFICULTIES.has("nightmare"):
		return false
	return rows_for("nightmare", true).size() == 2


static func _sample(difficulty: String) -> Array:
	var all: Array = [
		{"name": "Mara", "difficulty": "normal", "nights": 11, "date": "2026-11-02", "local": false},
		{"name": "You", "difficulty": "normal", "nights": 7, "date": "2026-11-18", "local": true},
		{"name": "Ellis", "difficulty": "normal", "nights": 4, "date": "2026-10-30", "local": false},
		{"name": "Mara", "difficulty": "hard", "nights": 6, "date": "2026-11-09", "local": false},
		{"name": "You", "difficulty": "hard", "nights": 3, "date": "2026-11-12", "local": true},
		{"name": "Ellis", "difficulty": "nightmare", "nights": 2, "date": "2026-11-21", "local": false},
		{"name": "You", "difficulty": "nightmare", "nights": 1, "date": "2026-11-22", "local": true},
	]
	return all.filter(func(row): return str(row.difficulty) == difficulty)


static func _load() -> Array:
	if not FileAccess.file_exists(PATH):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var rows: Variant = parsed.get("rows", [])
	return rows if typeof(rows) == TYPE_ARRAY else []


static func _save(rows: Array) -> void:
	var f: = FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"rows": rows}))


static func _today() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]
