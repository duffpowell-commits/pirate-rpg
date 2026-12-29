extends SubViewportContainer
## A title-only live hero ship. Fit its actual projected bounds to the space
## reserved by the title UI, independent of physical phone aspect.

const Look = preload("res://scripts/salt/look.gd")
const Weather = preload("res://scripts/salt/weather.gd")
const OpenSea = preload("res://scripts/salt/open_sea.gd")
const HULL := "packet"                 # the biggest of the three you can sail

const HEADING := -1.15                 # her bow to the left, toward the sign
var camera: Camera3D
var _view: SubViewport
var _ship_points: Array[Vector3] = []
var _center := Vector3.ZERO
var _ship: Node3D
var _sea: OpenSea
var _elapsed := 0.0
var _frame := Rect2(0.50, 0.055, 0.47, 0.72)

func set_ship_frame(frame: Rect2) -> void:
	_frame = frame
	if camera != null: _fit_camera()

func _process(delta: float) -> void:
	if camera == null: return
	_elapsed += delta
	var ride := _sea.height(Vector2.ZERO)
	_ship.position.y = ride * 0.8
	_ship.rotation = Vector3(sin(_elapsed * 0.61) * 0.018, HEADING, sin(_elapsed * 0.83 + 0.6) * 0.030)
	_fit_camera()

func _ready() -> void:
	stretch_shrink = 2 if Look.light() else 1
	_view = SubViewport.new()
	_view.msaa_3d = Viewport.MSAA_DISABLED if Look.light() else Viewport.MSAA_2X
	_view.size = Vector2i(700, 720)
	_view.world_3d = World3D.new()
	_view.gui_disable_input = true
	add_child(_view)
	var stage := Node3D.new()
	_view.add_child(stage)

	stage.add_child(Weather.new("dawn", false))
	_sea = OpenSea.new()
	stage.add_child(_sea)
	_sea.follow(Vector2.ZERO, HEADING, 0.30, 1.25)
	_ship = (Look.piece("hull_%s.glb" % HULL) as PackedScene).instantiate()
	_ship.name = "TitleShip"
	stage.add_child(_ship)
	_ship.rotation.y = HEADING
	for mesh: MeshInstance3D in _ship.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = Look.paint("%s_hull" % HULL, Color.WHITE, {"rim": 0.22})
		# The whole ship is fitted by the corners of its own box, with a little room for the sea to lift it.
		var box := mesh.get_aabb().grow(0.12)
		for corner in range(8): _ship_points.append(mesh.global_transform * box.get_endpoint(corner))
	var bounds := AABB(_ship_points[0], Vector3.ZERO)
	for point in _ship_points: bounds = bounds.expand(point)
	_center = bounds.get_center()

	camera = Camera3D.new()
	camera.name = "DriftCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 42.0
	camera.near = 0.15
	camera.far = 380.0
	stage.add_child(camera)
	camera.make_current()
	_fit_camera()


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
