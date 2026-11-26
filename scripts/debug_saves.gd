extends RefCounted


static func resolve(args: PackedStringArray) -> Dictionary:
	if args.is_empty():
		return {"profile": "user://profile.json", "run": "user://run.json", "isolated": false, "name": ""}
	var name: = "debug"
	for arg in args:
		if arg.begins_with("--save="):
			name = ""
			for character in arg.substr(7):
				if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":
					name += character
			if name.is_empty():
				name = "debug"
	return {"profile": "user://%s_profile.json" % name, "run": "user://%s_run.json" % name, "isolated": true, "name": name}
