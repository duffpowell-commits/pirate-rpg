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
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("save failed: %s" % FileAccess.get_open_error())
		return false
	var words := JSON.stringify(data)
	_put(f, words)
	f.flush()
	var wrote := f.get_error() == OK
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	# A full disk can take the words and keep none of them, so look before trusting it.
	if not wrote or FileAccess.get_file_as_string(tmp) != words:
		push_warning("save failed: the disk didn't keep it")
		DirAccess.remove_absolute(abs_tmp)
		return false
	return DirAccess.rename_absolute(abs_tmp, ProjectSettings.globalize_path(path)) == OK


## On its own so a test can play a disk that runs out.
func _put(f: FileAccess, words: String) -> void:
	f.store_string(words)


## The saved state, or {} if there's none (or it's unreadable). If the real file is gone or damaged, a
## finished temp file beside it is the same voyage, a moment newer.
func read() -> Dictionary:
	for file in [path, path + ".tmp"]:
		var j := JSON.new()
		if FileAccess.file_exists(file) and j.parse(FileAccess.get_file_as_string(file)) == OK and typeof(j.data) == TYPE_DICTIONARY:
			return _migrate(j.data)
	return {}


func clear() -> void:
	for file in [path, path + ".tmp"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


## Move a save this build can't read out of the way instead of writing over it.
func set_aside() -> void:
	for file in [path, path + ".tmp"]:
		if FileAccess.file_exists(file): DirAccess.rename_absolute(ProjectSettings.globalize_path(file), ProjectSettings.globalize_path(path + ".kept"))


## Old saves keep loading: bump VERSION and upgrade here when the save format changes.
func _migrate(d: Dictionary) -> Dictionary:
	return d
