extends SubViewportContainer

const Art = preload("res://scripts/pirate_assets.gd")

func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(700, 720)
	view.world_3d = World3D.new()
	view.gui_disable_input = true
	add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.position = Vector3(9, 6, 9)
	camera.look_at(Vector3(0, 1.7, 0))
	camera.make_current()
	_block(stage, Vector3(0,-0.35,0), Vector3(160,0.5,160), Art.color("sea"))
	for i in range(-3, 4):
		_block(stage, Vector3(i * 2.5, -0.07, -2.5), Vector3(1.8,0.025,0.09), Art.color("sea").lightened(0.20))
	for part in [
		[Vector3(0,0.50,0), Vector3(2.6,0.8,5.0),"hull"],
		[Vector3(0,0.95,0), Vector3(2.5,0.20,5.0),"sail"],
		[Vector3(0,0.92,-2.9), Vector3(1.4,0.22,0.95),"hull"],
		[Vector3(0,2.5,0), Vector3(0.24,3.7,0.24),"hull"],
		[Vector3(0,3.2,-0.20), Vector3(3.30,2.05,0.18),"sail"],
		[Vector3(0.60,4.55,0), Vector3(1.14,0.36,0.10),"hull"]
	]:
		_block(stage, part[0], part[1], Art.color(part[2]), true)

func _block(parent: Node3D, at: Vector3, dimensions: Vector3, fill: Color, ink := false) -> void:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	node.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = fill
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	parent.add_child(node)
	node.position = at
	if ink:
		var edge := MeshInstance3D.new()
		var rim := BoxMesh.new()
		rim.size = dimensions + Vector3.ONE * 0.075
		edge.mesh = rim
		var outline := StandardMaterial3D.new()
		outline.albedo_color = Art.color("outline")
		outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outline.cull_mode = BaseMaterial3D.CULL_FRONT
		edge.material_override = outline
		node.add_child(edge)
