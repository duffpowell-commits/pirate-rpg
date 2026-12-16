extends RefCounted
## One swap point for the pirate presentation. Empty slots intentionally show nothing.
const DATA := "res://assets/pirate.json"
static var _catalog: Dictionary = {}

static func catalog() -> Dictionary:
	if _catalog.is_empty():
		var result = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if result is Dictionary: _catalog=result
	return _catalog

static func asset(group: String, id: String) -> Resource:
	var path: String = catalog().get(group, {}).get(id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path)

static func line(id: String) -> String:
	return str(catalog().get("dialogue", {}).get(id, ""))

static func color(id: String) -> Color:
	return Color.html(str(catalog().get("palette", {}).get(id, "ffffff")))

static func preview() -> Control:
	var scene := asset("models","title_diorama") as PackedScene
	return scene.instantiate() as Control if scene != null else null
