extends Node
## Autoload "Save": the run in progress, one JSON file. Games call Save.write(state) at every
## checkpoint and the game scene calls it again on pause and when the phone sends the app to
## the background (a call, a notification, the home button). Title shows CONTINUE when
## Save.exists(). GAME OVER calls Save.clear().
##
## Writes go to a temp file first, are read back, and then take the real one's place in a single step.
## A kill or a full disk at any moment leaves either the old save or the new one, never neither.

const VERSION := 1
var path := "user://run.json"


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp")


func write(state: Dictionary) -> bool:
	var data := state.duplicate(true)
	data["_version"] = VERSION
	data["_saved_at"] = Time.get_unix_time_from_system()
	var tmp := path + ".tmp"
	# After a kill the temp file can be the only good copy, so it takes the real name before that name is used again.
	if _parse(path).is_empty() and not _parse(tmp).is_empty():
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) != OK: return false
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("save failed: %s" % FileAccess.get_open_error())
		return false
	var bytes := JSON.stringify(data).to_utf8_buffer()
	var stored := f.store_buffer(bytes)
	f.flush()
	var error := f.get_error()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_path := ProjectSettings.globalize_path(path)
	# Buffered writes can report OK even when flush leaves a short file.
	if not stored or error != OK or FileAccess.get_file_as_bytes(tmp) != bytes:
		DirAccess.remove_absolute(abs_tmp)
		return false
	return DirAccess.rename_absolute(abs_tmp, abs_path) == OK


## The saved state, or {} if there's none (or it's unreadable). If the real file is gone or damaged, a
## finished temp file beside it is the same voyage, a moment newer.
func read() -> Dictionary:
	for file in [path, path + ".tmp"]:
		var found := _parse(file)
		if not found.is_empty(): return _migrate(found)
	return {}


func _parse(file: String) -> Dictionary:
	var j := JSON.new()
	if FileAccess.file_exists(file) and j.parse(FileAccess.get_file_as_string(file)) == OK and typeof(j.data) == TYPE_DICTIONARY:
		return j.data
	return {}


func clear() -> void:
	for file in [path, path + ".tmp"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


## Move a save this build can't read out of the way instead of writing over it. False if it couldn't be moved.
func set_aside() -> bool:
	return keep_aside([path])


## Several saves that belong together, all or none. Each set gets names of its own (.kept, .kept2, .kept3), so
## doing it twice never replaces what was kept the first time.
static func keep_aside(paths: Array) -> bool:
	var end := ".kept"
	var n := 1
	while paths.any(func(one): return FileAccess.file_exists(one + end) or FileAccess.file_exists(one + end + ".tmp")):
		n += 1
		end = ".kept%d" % n
	var moved := []
	for one in paths:
		for part in ["", ".tmp"]:
			if not FileAccess.file_exists(one + part): continue
			var from := ProjectSettings.globalize_path(one + part)
			var to := ProjectSettings.globalize_path(one + end + part)
			if DirAccess.rename_absolute(from, to) != OK:
				for pair in moved: DirAccess.rename_absolute(pair[1], pair[0])
				return false
			moved.append([from, to])
	return true


## Old saves keep loading: bump VERSION and upgrade here when the save format changes.
func _migrate(d: Dictionary) -> Dictionary:
	return d
