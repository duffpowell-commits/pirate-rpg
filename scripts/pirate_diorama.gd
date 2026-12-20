extends SubViewportContainer
## A title-only live hero ship. Fit its actual projected bounds to the space
## reserved by the title UI, independent of physical phone aspect.

const SHIP = preload("res://assets/title_ship/Ship_Large.gltf")
const ATLAS = preload("res://assets/title_ship/Atlas_Pirate.png")
const FINISH = preload("res://assets/title_ship/ship_finish.gdshader")
const SEA = preload("res://assets/title_ship/dusk_sea.gdshader")

var camera: Camera3D
var _view: SubViewport
var _ship_points: Array[Vector3] = []
var _center := Vector3.ZERO
var _elapsed := 0.0
var _frame := Rect2(0.50, 0.055, 0.47, 0.72)

func set_ship_frame(frame: Rect2) -> void:
	_frame = frame
	if camera != null: _fit_camera()

func _process(delta: float) -> void:
	if camera == null: return
	_elapsed += delta
	_fit_camera()

func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(700, 720)
	_view.world_3d = World3D.new()
	_view.gui_disable_input = true
	add_child(_view)
	var stage := Node3D.new()
	_view.add_child(stage)

	var ship := SHIP.instantiate() as Node3D
	ship.name = "TitleShip"
	stage.add_child(ship)
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	finish.set_shader_parameter("atlas", ATLAS)
	var bounds := AABB()
	var found := false
	for node in ship.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.material_override = finish
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	# The entire hero silhouette is conservatively fitted using all AABB corners.
	_center = bounds.get_center()
	for corner in range(8):
		_ship_points.append(bounds.get_endpoint(corner))

	camera = Camera3D.new()
	camera.name = "DriftCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 42.0
	camera.near = 0.15
	camera.far = 380.0
	stage.add_child(camera)
	camera.make_current()

	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var env := world.environment
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var dusk := ProceduralSkyMaterial.new()
	dusk.sky_top_color = Color("182c48")
	dusk.sky_horizon_color = Color("e8ad7e")
	dusk.ground_horizon_color = Color("ba836c")
	dusk.ground_bottom_color = Color("263b4a")
	dusk.sky_curve = 0.26
	dusk.ground_curve = 0.45
	dusk.sun_angle_max = 12.0
	dusk.sun_curve = 0.14
	env.sky.sky_material = dusk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a0b4ce")
	env.ambient_light_energy = 0.58
	stage.add_child(world)

	# Warm face light, cool rim, and low amber sunset. One shadowed key only.
	_light(stage, Vector3(-12, 16, 16), Color("ffd3a0"), 1.65, true)
	_light(stage, Vector3(7, 9, -15), Color("99bde8"), 0.78, false)
	_light(stage, Vector3(8, 3, -18), Color("ffad63"), 0.65, false)

	var sea := MeshInstance3D.new()
	sea.name = "DuskSea"
	var plane := PlaneMesh.new()
	plane.size = Vector2(330, 330)
	sea.mesh = plane
	sea.position.y = -0.55
	var water := ShaderMaterial.new()
	water.shader = SEA
	sea.material_override = water
	stage.add_child(sea)
	_fit_camera()

func _light(stage: Node3D, at: Vector3, color: Color, energy: float, key: bool) -> void:
	var light := DirectionalLight3D.new()
	light.light_color = color
	light.light_energy = energy
	# Only the low amber sunset contributes a sky disc, not the two fill lights.
	if key or color == Color("99bde8"):
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	light.shadow_enabled = key and not bool(get_node("/root/Settings").get_value("low_graphics"))
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 65.0
	stage.add_child(light)
	light.position = at
	light.look_at(Vector3.ZERO)

func _fit_camera() -> void:
	if _ship_points.is_empty(): return
	# Broadside/three-quarter view: bow, sails, deck detail and the full stern read.
	var direction := Vector3(-0.38 + sin(_elapsed * 0.23) * 0.035,
		0.23 + sin(_elapsed * 0.31) * 0.012, 1.0).normalized()
	camera.position = _center + direction * 40.0
	camera.look_at(_center)
	var basis := camera.global_transform.basis
	var aspect := maxf(0.1, size.x / maxf(1.0, size.y))
	var tan_half := tan(deg_to_rad(camera.fov * 0.5))
	var projected: Array[Vector3] = []
	for point in _ship_points:
		projected.append(basis.inverse() * (point - _center))
	# Find the nearest perspective camera whose complete ship AABB fits the slot.
	# The interval is in camera-local shift units, solved for every corner and
	# both axes. A safety margin accommodates rounding of the reduced viewport.
	var slot := _frame.grow(-0.008)
	var low := 12.0
	var high := 140.0
	for i in range(14):
		var mid := (low + high) * 0.5
		var limits := _shift_limits(projected, mid, slot, aspect, tan_half)
		if limits.x <= limits.y and limits.z <= limits.w:
			high = mid
		else:
			low = mid
	var distance := high + 0.15
	var limits := _shift_limits(projected, distance, slot, aspect, tan_half)
	var shift := Vector2((limits.x + limits.y) * 0.5, (limits.z + limits.w) * 0.5)
	camera.global_position = _center + basis.z * distance + basis.x * shift.x + basis.y * shift.y

func _shift_limits(points: Array[Vector3], distance: float, slot: Rect2, aspect: float, tan_half: float) -> Vector4:
	var limits := Vector4(-INF, INF, -INF, INF)
	for p in points:
		var half_h := maxf(0.1, distance - p.z) * tan_half
		var half_w := half_h * aspect
		limits.x = maxf(limits.x, p.x - (slot.end.x * 2.0 - 1.0) * half_w)
		limits.y = minf(limits.y, p.x - (slot.position.x * 2.0 - 1.0) * half_w)
		limits.z = maxf(limits.z, p.y - (1.0 - slot.position.y * 2.0) * half_h)
		limits.w = minf(limits.w, p.y - (1.0 - slot.end.y * 2.0) * half_h)
	return limits

## Normalized actual renderer camera projection, used by the drawn phone test.
func ship_screen_bounds() -> Rect2:
	var rect := Rect2()
	var viewport_size := Vector2(_view.size)
	for i in range(_ship_points.size()):
		var p := camera.unproject_position(_ship_points[i]) / viewport_size
		if i == 0:
			rect = Rect2(p, Vector2.ZERO)
		else:
			rect = rect.expand(p)
	return rect
