class_name SettingsFile
extends RefCounted
# Reads and writes the options the settings screen changes.


const PATH: = "user://settings.cfg"


static func load_into(settings: Dictionary) -> void:
	var cf: = ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	if not cf.has_section("game"):
		return
	for k in cf.get_section_keys("game"):
		settings[k] = cf.get_value("game", k)


static func save_from(settings: Dictionary) -> void:
	var cf: = ConfigFile.new()
	for k in settings:
		var v: Variant = settings[k]
		var kind: = typeof(v)
		if kind != TYPE_BOOL and kind != TYPE_INT and kind != TYPE_FLOAT and kind != TYPE_STRING and kind != TYPE_DICTIONARY and kind != TYPE_ARRAY:
			continue
		cf.set_value("game", str(k), v)
	cf.save(PATH)
