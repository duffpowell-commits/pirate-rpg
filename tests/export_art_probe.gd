extends SceneTree
## Runs inside a finished build (tools/test_export_art.sh) and counts the locked look it carries:
## -- <checkout> <hi or lo>. The checkout says what there should be; the build says what there is.
const SETS := ["hi", "lo"]
var _bad := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var want: String = args[1]
	for set_name: String in SETS:
		var files := _art(args[0], set_name)
		_check(files.size() > 20, "the checkout has a %s set to compare with (%d files)" % [set_name, files.size()])
		var here := 0
		for file: String in files:
			var path := "res://assets/salt/%s/%s" % [set_name, file]
			if set_name == want:
				if _opens(path): here += 1
				else: _check(false, "%s is missing or does not open" % path)
			else:
				# What a player downloads is the imported copy, named after its path. Look for both.
				var left := []
				if ResourceLoader.exists(path) or FileAccess.file_exists(path + ".import") or FileAccess.file_exists(path + ".remap"): left.append(path)
				for copy in _copies: if copy.begins_with("%s-%s" % [file, path.md5_text()]): left.append(copy)
				if not left.is_empty(): _check(false, "this build still carries %s" % ", ".join(left))
				here += left.size()
		if set_name == want: _check(here == files.size(), "all %d files of the %s set are in the build and open" % [files.size(), set_name])
		else: _check(here == 0, "none of the %d files of the %s set are" % [files.size(), set_name])
	for shared in ["res://assets/salt/clips.res", "res://assets/pirate.json"]:
		_check(ResourceLoader.exists(shared) or FileAccess.file_exists(shared), "%s is in both" % shared)
	print("EXPORT ART PASS" if _bad == 0 else "EXPORT ART FAIL: %d" % _bad)
	quit(0 if _bad == 0 else 1)


var _copies := DirAccess.get_files_at("res://.godot/imported")


func _art(checkout: String, set_name: String) -> Array:
	return Array(DirAccess.get_files_at("%s/assets/salt/%s" % [checkout, set_name])).filter(func(f: String): return f.ends_with(".glb") or f.ends_with(".png"))


func _opens(path: String) -> bool:
	if not ResourceLoader.exists(path): return false
	var thing := load(path)
	if thing is Texture2D: return thing.get_width() > 0
	if not thing is PackedScene: return false
	var model: Node = thing.instantiate()
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var whole := not meshes.is_empty() and meshes.all(func(m: MeshInstance3D): return m.mesh != null)
	model.free()
	return whole


func _check(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	if not good: _bad += 1
