extends SubViewportContainer

const Art = preload("res://scripts/pirate_assets.gd")
var camera: Camera3D
var _elapsed := 0.0

func _process(delta: float) -> void:
	if camera == null: return
	_elapsed += delta
	var portrait := size.x < size.y
	var aim := Vector3(0, 3.1, 0) if portrait else Vector3(-2.7, 3.2, 2.1)
	camera.position = Vector3(9.0 + sin(_elapsed * 0.23) * 0.48, 4.1 + sin(_elapsed * 0.31) * 0.13, 12.0 + cos(_elapsed * 0.23) * 0.36)
	camera.look_at(aim)


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(700, 720)
	view.world_3d = World3D.new()
	view.gui_disable_input = true
	add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	camera = Camera3D.new()
	camera.name = "DriftCamera"
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 43.0
	camera.position = Vector3(9, 4.1, 12)
	camera.look_at(Vector3(-2.7, 3.2, 2.1))
	camera.make_current()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var env := world.environment
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var dusk := ProceduralSkyMaterial.new()
	dusk.sky_top_color = Color("253449")
	dusk.sky_horizon_color = Color("d99567")
	dusk.ground_horizon_color = Color("b4785d")
	dusk.ground_bottom_color = Color("263b4a")
	dusk.sky_curve = 0.35
	dusk.ground_curve = 0.4
	env.sky.sky_material = dusk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ca8c7")
	env.ambient_light_energy = 0.62
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffb16d")
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-22, -58, 0)
	stage.add_child(sun)
	_block(stage, Vector3(0,-0.35,0), Vector3(160,0.5,160), Color("31535d"))
	for i in range(-3, 4):
		_block(stage, Vector3(i * 2.5, -0.07, -2.5), Vector3(1.8,0.025,0.09), Color("637b79"))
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
	mat.roughness = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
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
