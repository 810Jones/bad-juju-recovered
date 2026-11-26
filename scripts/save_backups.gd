class_name SaveBackups
extends RefCounted




const DEFAULT_ROOT: = "user://backups"
const DEFAULT_STAMP: = "user://backups/.stamp"
const DEFAULT_KEEP: = 3


const SERVER_SUBDIR: = ".server"
const SERVER_FILES: = [
	"user://players.json", 
	"user://moderation_bans.json", 
	"user://coop_secret_verifiers.json", 
	"user://coop_server_salt", 
]

static var backups_root: = DEFAULT_ROOT
static var stamp_path: = DEFAULT_STAMP
static var keep_count: = DEFAULT_KEEP


static func reset_paths() -> void :
	backups_root = DEFAULT_ROOT
	stamp_path = DEFAULT_STAMP
	keep_count = DEFAULT_KEEP


static func config_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


static func run_path_for_profile(profile_path: String) -> String:
	if profile_path.ends_with("profile.json"):
		return profile_path.substr(0, profile_path.length() - "profile.json".length()) + "run.json"
	return "user://run.json"


static func player_files(profile_path: String) -> PackedStringArray:
	return PackedStringArray([
		profile_path, 
		profile_path + ".install_secret", 
		run_path_for_profile(profile_path), 
		run_path_for_profile(profile_path) + ".bak", 
		profile_path + ".bak", 
	])




static func quarantine_pair(file: String, now_unix: int = -1) -> int:
	var unix: = now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	if unix < 0:
		unix = 0
	var moved: = false

	while FileAccess.file_exists(file + ".broken-%d" % unix) or FileAccess.file_exists(file + ".bak.broken-%d" % unix):
		unix += 1
	for src in [file, file + ".bak"]:
		var source: = str(src)
		if not FileAccess.file_exists(source):
			continue
		var dest: String = "%s.broken-%d" % [source, unix]
		var err: = DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(dest))
		if err != OK:
			push_error("Could not quarantine %s: %s" % [src, error_string(err)])
			continue
		moved = true
	return unix if moved else 0


static func snapshot_player_files(profile_path: String, current_version: String = "") -> String:

	var stamp: = stamp_path
	if profile_path.get_file() != "profile.json":
		stamp = stamp_path + "." + _safe_label(profile_path.get_file().get_basename())
	var saved: = stamp_path
	stamp_path = stamp
	var out: = snapshot_if_updated(player_files(profile_path), current_version)
	stamp_path = saved
	return out


static func snapshot_server_files(current_version: String = "") -> String:
	var saved_root: = backups_root
	var saved_stamp: = stamp_path
	backups_root = saved_root.rstrip("/") + "/" + SERVER_SUBDIR
	stamp_path = backups_root + "/.stamp"
	var out: = snapshot_if_updated(PackedStringArray(SERVER_FILES), current_version)
	backups_root = saved_root
	stamp_path = saved_stamp
	return out





static func snapshot_if_updated(files: PackedStringArray, current_version: String = "") -> String:
	var current: = current_version if current_version != "" else config_version()
	if current.strip_edges() == "":
		current = "0"
	var previous: = _read_stamp()
	if previous == current:
		return ""
	var existing: PackedStringArray = PackedStringArray()
	for f in files:
		if FileAccess.file_exists(f):
			existing.append(f)
	var dest: = ""
	if not existing.is_empty():
		var old_label: = previous if previous != "" else "unknown"
		dest = _make_backup_dir(old_label)
		if dest != "":
			_copy_files(existing, dest)
			_write_manifest(dest, old_label, current, existing)
			_prune_backups()
	_write_stamp(current)
	return dest


static func list_backup_dirs() -> PackedStringArray:
	_ensure_root()
	var items: Array = []
	var da: = DirAccess.open(backups_root)
	if da == null:
		return PackedStringArray()
	da.list_dir_begin()
	var name: = da.get_next()
	while name != "":
		if da.current_is_dir() and not name.begins_with("."):
			var dir: = backups_root.rstrip("/") + "/" + name
			items.append({"dir": dir, "name": name, "created": _backup_created(dir)})
		name = da.get_next()
	da.list_dir_end()

	items.sort_custom( func(a, b):
		if int(a.created) == int(b.created):
			return str(a.name) < str(b.name)
		return int(a.created) < int(b.created)
	)
	var out: = PackedStringArray()
	for item in items:
		out.append(str(item.dir))
	return out


static func last_backup_dir() -> String:
	var dirs: = list_backup_dirs()
	if dirs.is_empty():
		return ""
	return dirs[dirs.size() - 1]




static func restore_last_backup() -> Dictionary:
	var dir: = last_backup_dir()
	if dir == "":
		return {"ok": false, "dir": "", "reason": "none", "restored": PackedStringArray()}
	var manifest: = _read_manifest(dir)
	var entries: Array = manifest.get("files", [])
	if entries.is_empty():

		var da: = DirAccess.open(dir)
		if da == null:
			return {"ok": false, "dir": dir, "reason": "open", "restored": PackedStringArray()}
		da.list_dir_begin()
		var name: = da.get_next()
		while name != "":
			if not da.current_is_dir() and name != "manifest.json" and not name.begins_with("."):
				entries.append({"src": name, "dest": "user://" + name})
			name = da.get_next()
		da.list_dir_end()
	var restored: = PackedStringArray()
	for entry in entries:
		var rel: = ""
		var dest: = ""
		if typeof(entry) == TYPE_DICTIONARY:
			rel = str(entry.get("src", ""))
			dest = str(entry.get("dest", ""))
		elif typeof(entry) == TYPE_ARRAY and entry.size() >= 2:
			rel = str(entry[0])
			dest = str(entry[1])
		if rel == "" or dest == "":
			continue

		if not dest.begins_with("user://") or dest.find("..") >= 0 or rel.find("/") >= 0 or rel.find("\\") >= 0 or rel.find("..") >= 0:
			push_warning("Skipping unsafe restore entry %s" % dest)
			continue
		var src: = dir + "/" + rel
		if not FileAccess.file_exists(src):
			continue
		if FileAccess.file_exists(dest):
			var bak_err: = DirAccess.copy_absolute(ProjectSettings.globalize_path(dest), ProjectSettings.globalize_path(dest + ".bak"))
			if bak_err != OK:
				push_error("Could not back up %s before restore: %s" % [dest, error_string(bak_err)])
		var err: = DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(dest))
		if err != OK:
			push_error("Could not restore %s: %s" % [dest, error_string(err)])
			continue
		restored.append(dest)
	if restored.is_empty():
		return {"ok": false, "dir": dir, "reason": "empty", "restored": restored}
	return {"ok": true, "dir": dir, "reason": "", "restored": restored, "dir_name": dir.get_file()}


static func _ensure_root() -> void :
	var abs: = ProjectSettings.globalize_path(backups_root)
	if not DirAccess.dir_exists_absolute(abs):
		DirAccess.make_dir_recursive_absolute(abs)


static func _read_stamp() -> String:
	if not FileAccess.file_exists(stamp_path):
		return ""
	var text: = FileAccess.get_file_as_string(stamp_path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		return str(parsed.get("version", "")).strip_edges()
	return text.strip_edges()


static func _write_stamp(version: String) -> void :
	_ensure_root()
	Profile.write_atomic(stamp_path, JSON.stringify({"version": version}), false)


static func _safe_label(label: String) -> String:
	var out: = ""
	for ch in label.strip_edges():
		var ok: = (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "." or ch == "-" or ch == "_"
		out += ch if ok else "_"
	return out if out != "" else "unknown"


static func _make_backup_dir(old_label: String) -> String:
	_ensure_root()
	var date: = Time.get_date_string_from_system()
	var base: = "%s-%s" % [_safe_label(old_label), date]
	var dest: = backups_root.rstrip("/") + "/" + base
	var n: = 2
	while DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dest)):
		dest = backups_root.rstrip("/") + "/" + base + "-" + str(n)
		n += 1
	var err: = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	if err != OK:
		push_error("Could not create backup dir %s: %s" % [dest, error_string(err)])
		return ""
	return dest


static func _copy_files(files: PackedStringArray, dest_dir: String) -> void :
	for f in files:
		if not FileAccess.file_exists(f):
			continue
		var dest: = dest_dir + "/" + f.get_file()

		if FileAccess.file_exists(dest):
			dest = dest_dir + "/" + f.get_file() + ".dup"
		var err: = DirAccess.copy_absolute(ProjectSettings.globalize_path(f), ProjectSettings.globalize_path(dest))
		if err != OK:
			push_error("Could not copy %s into backup: %s" % [f, error_string(err)])


static func _write_manifest(dest_dir: String, old_label: String, current: String, files: PackedStringArray) -> void :
	var entries: Array = []
	for f in files:
		entries.append({"src": f.get_file(), "dest": f})
	var body: = {
		"from_version": old_label, 
		"to_version": current, 
		"date": Time.get_date_string_from_system(), 
		"created": _unique_created(), 
		"files": entries, 
	}
	Profile.write_atomic(dest_dir + "/manifest.json", JSON.stringify(body), false)


static func _backup_created(dir: String) -> int:
	var manifest: = _read_manifest(dir)
	if manifest.has("created"):
		return int(manifest.created)
	if FileAccess.file_exists(dir + "/manifest.json"):
		return int(FileAccess.get_modified_time(ProjectSettings.globalize_path(dir + "/manifest.json")))
	return 0


static func _unique_created() -> int:
	var now: = int(Time.get_unix_time_from_system())
	var best: = now
	var da: = DirAccess.open(backups_root)
	if da == null:
		return now
	da.list_dir_begin()
	var name: = da.get_next()
	while name != "":
		if da.current_is_dir() and not name.begins_with("."):
			var created: = _backup_created(backups_root.rstrip("/") + "/" + name)
			if created >= best:
				best = created + 1
		name = da.get_next()
	da.list_dir_end()
	return best


static func _read_manifest(dir: String) -> Dictionary:
	var path: = dir + "/manifest.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _prune_backups() -> void :
	var dirs: = list_backup_dirs()
	if dirs.size() <= keep_count:
		return
	var drop: = dirs.slice(0, dirs.size() - keep_count)
	for d in drop:
		_remove_dir(d)


static func _remove_dir(path: String) -> void :
	var abs: = ProjectSettings.globalize_path(path)
	var da: = DirAccess.open(path)
	if da == null:
		return
	da.list_dir_begin()
	var name: = da.get_next()
	var files: Array[String] = []
	var subs: Array[String] = []
	while name != "":
		if name != "." and name != "..":
			if da.current_is_dir():
				subs.append(path + "/" + name)
			else:
				files.append(path + "/" + name)
		name = da.get_next()
	da.list_dir_end()
	for sub in subs:
		_remove_dir(sub)
	for f in files:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	DirAccess.remove_absolute(abs)
