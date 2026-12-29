extends RefCounted
## Lays out an island from the finished loose pieces. What stands where is data, assets/isles.json:
## [piece, x, z, turn in degrees, size, height], faced toward the landing at turn 0. Every island shares
## the same pieces and pictures, so a new shore is a few lines there and no new art.
const Look = preload("res://scripts/salt/look.gd")
const Weather = preload("res://scripts/salt/weather.gd")
const PLAN := "res://assets/isles.json"
const SHADE = preload("res://shaders/salt/blob.gdshader")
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
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() or HAZE.has(picture) or picture == "ground" or what == "ridge" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var size: float = spot[4] if spot.size() > 4 else 1.0
		piece.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(spot[3] if spot.size() > 3 else 0.0)).scaled_local(Vector3.ONE * size), Vector3(spot[1], spot[5] if spot.size() > 5 else 0.0, spot[2]))
		piece.set_meta("backdrop", HAZE.has(picture))
		piece.set_meta("what", what)
		on.add_child(piece)
		if what == isle.get("landmark", "") and not on.has_node("ArrivalLandmark"):
			piece.name = "ArrivalLandmark"
			piece.set_meta("name", isle["landmark_name"])
	if Look.light(): for cast: Array in isle.get("shade", []): on.add_child(_shade(cast, sun(id)))


## Where the morning sun stands over this shore. A clue that steers by a shadow sets its own.
static func sun(id: String) -> Vector3:
	var own: Array = plan()["isles"].get(id, {}).get("sun", [])
	return Vector3(own[0], own[1], own[2]) if own.size() == 3 else Weather.MOODS["dawn"]["sun"]


## The long shadow a clue steers by, drawn where the light setting casts none: [x, z, width, length] from the foot
## of the thing that throws it, laid the way the sun throws the rest.
static func _shade(cast: Array, light: Vector3) -> MeshInstance3D:
	var away := -Vector3(light.x, 0, light.z).normalized()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(cast[2], cast[3])
	var patch := MeshInstance3D.new()
	patch.mesh = sheet
	var dark := ShaderMaterial.new()
	dark.shader = SHADE
	dark.set_shader_parameter("k", 0.62)
	dark.set_shader_parameter("core", 0.72)
	patch.material_override = dark
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.name = "Shade"
	patch.position = Vector3(cast[0], 0.035, cast[1]) + away * float(cast[3]) * 0.5
	patch.rotation.y = atan2(away.x, away.z)
	patch.set_meta("backdrop", false)
	return patch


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


## Joins the loose pieces that share a picture, so the phone draws a shore in a dozen goes and not sixty.
## The landmark and the far backdrop keep their own nodes: one is looked up by name, the other gets hidden.
static func join(on: Node3D) -> void:
	var piles := {}
	for piece in on.get_children():
		if piece is MeshInstance3D and piece.name != "ArrivalLandmark" and not piece.get_meta("backdrop", true):
			piles.get_or_add([piece.material_override, piece.cast_shadow], []).append(piece)
	for kind: Array in piles:
		var pile: Array = piles[kind]
		if pile.size() < 2: continue
		var one := SurfaceTool.new()
		for piece: MeshInstance3D in pile:
			for surface in piece.mesh.get_surface_count(): one.append_from(piece.mesh, surface, piece.transform)
			piece.free()
		var whole := MeshInstance3D.new()
		whole.mesh = one.commit()
		whole.material_override = kind[0]
		whole.cast_shadow = kind[1]
		whole.set_meta("backdrop", false)
		whole.name = "Joined"
		on.add_child(whole, true)
