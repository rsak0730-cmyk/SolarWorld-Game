class_name SaveSystem
extends RefCounted
## Versioned save data with safe writes, backup and corruption recovery.

const SAVE_VERSION: int = 3
const DEFAULT_PATH: String = "user://solarworld_save.json"


static func _backup_path(path: String) -> String:
	return path + ".bak"


static func _tmp_path(path: String) -> String:
	return path + ".tmp"


static func save_data(data: Dictionary, path: String = DEFAULT_PATH) -> bool:
	## Writes to a temp file, checks it, keeps a backup, then swaps it in.
	var payload: Dictionary = data.duplicate(true)
	payload["version"] = SAVE_VERSION
	var text: String = JSON.stringify(payload)
	var tmp: String = _tmp_path(path)
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if not validate_text(FileAccess.get_file_as_string(tmp)):
		return false
	if FileAccess.file_exists(path):
		var old_text: String = FileAccess.get_file_as_string(path)
		if validate_text(old_text):
			var b: FileAccess = FileAccess.open(_backup_path(path), FileAccess.WRITE)
			if b != null:
				b.store_string(old_text)
				b.close()
	var dir: DirAccess = DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	var err: Error = dir.rename(tmp.get_file(), path.get_file())
	return err == OK


static func validate_text(text: String) -> bool:
	if text.strip_edges() == "":
		return false
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if int(d.get("version", 0)) < 1:
		return false
	return true


static func load_data(path: String = DEFAULT_PATH) -> Dictionary:
	## Loads the main save. Falls back to the backup on missing or bad data.
	for candidate in [path, _backup_path(path)]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if typeof(parsed) == TYPE_DICTIONARY and int(parsed.get("version", 0)) >= 1:
			return migrate(parsed)
	return {}


static func migrate(data: Dictionary) -> Dictionary:
	## Brings older save data up to the current version.
	var out: Dictionary = data.duplicate(true)
	var v: int = int(out.get("version", 1))
	if v < 2:
		# v1 had no weather field.
		if not out.has("weather"):
			out["weather"] = {"raining": false, "wind": 0.4}
		out["version"] = 2
		v = 2
	if v < 3:
		# v2 had one island and no animals or NPC quest states.
		if not out.has("current_island"):
			out["current_island"] = "home"
		if not out.has("animals"):
			out["animals"] = []
		if not out.has("npcs"):
			out["npcs"] = {}
		out["version"] = 3
	return out


static func delete_save(path: String = DEFAULT_PATH) -> void:
	for p in [path, _backup_path(path), _tmp_path(path)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
