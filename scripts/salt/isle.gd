extends RefCounted
## Lays out an island from the finished loose pieces. What stands where is data, assets/isles.json:
## [piece, x, z, turn in degrees, size, height], faced toward the landing at turn 0. Every island shares
## the same pieces and pictures, so a new shore is a few lines there and no new art.
const Look = preload("res://scripts/salt/look.gd")
const PLAN := "res://assets/isles.json"
const HAZE := {"cliffs": ["c3bfc4", 16.0, 74.0, 0.74]}
static var _plan := {}


static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	return _plan


## Puts the island under "on". Its landmark, when it has one, is the node ArrivalLandmark.
static func lay(on: Node3D, id: String) -> void:
	var book := plan()
	var isle: Dictionary = book["isles"][id]
	var ground := Color.html(isle.get("ground", "ffffff"))
	var paints := {}
	for spot: Array in book["shore"] + isle["pieces"]:
		var what: String = spot[0]
		var home: String = book["pieces"][what]
		var file: Node3D = (Look.piece(home + ".glb") as PackedScene).instantiate()
		var piece := _find(file, what)
		var picture := str(piece.name).get_slice("__", 1)
		file.remove_child(piece)
		file.free()
		if not paints.has(picture): paints[picture] = _paint(picture, ground if picture == "ground" else Color.WHITE)
		piece.owner = null
		piece.name = what
		piece.material_override = paints[picture]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() or HAZE.has(picture) or picture == "ground" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var size: float = spot[4] if spot.size() > 4 else 1.0
		var flip := Vector3(-size, size, size) if size < 0.0 else Vector3(size, size, size)
		piece.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(spot[3] if spot.size() > 3 else 0.0)).scaled_local(flip), Vector3(spot[1], spot[5] if spot.size() > 5 else 0.0, spot[2]))
		piece.set_meta("backdrop", HAZE.has(picture))
		on.add_child(piece)
		if what == isle.get("landmark", "") and not on.has_node("ArrivalLandmark"):
			piece.name = "ArrivalLandmark"
			piece.set_meta("name", isle["landmark_name"])


static func _find(file: Node3D, what: String) -> MeshInstance3D:
	for child in file.get_children(): if str(child.name).begins_with(what + "__"): return child
	return null


static func _paint(picture: String, tint: Color) -> ShaderMaterial:
	var more := {"rim": 0.22}
	if picture == "harb" or picture == "isle_b": more["glow_from_alpha"] = 1.0
	if HAZE.has(picture):
		var h: Array = HAZE[picture]
		more.merge({"hz": Color.html(h[0]), "hz0": h[1], "hz1": h[2], "hzm": h[3]})
	return Look.paint(picture, tint, more)
