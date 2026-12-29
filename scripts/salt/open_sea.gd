extends MeshInstance3D
## The sea between the ports. One sheet that follows the boat; the waves stay where they are in the
## world, so nothing slides. height() is the same sum as shaders/salt/sea_open.gdshader.
const Look = preload("res://scripts/salt/look.gd")
const WATER := preload("res://shaders/salt/sea_open.gdshader")
const LEVEL := -0.12
const SPAN := 236.0
var clock := 0.0
var still := false
var _paint := ShaderMaterial.new()
var _cell := 2.0


func _ready() -> void:
	var sheet := PlaneMesh.new()
	var cuts := 60 if Look.light() else 112
	sheet.size = Vector2(SPAN, SPAN)
	sheet.subdivide_width = cuts
	sheet.subdivide_depth = cuts
	_cell = SPAN / float(cuts + 1)
	mesh = sheet
	_paint.shader = WATER
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0


func _process(dt: float) -> void:
	if still: return
	clock += dt
	_paint.set_shader_parameter("clock", clock)


## Where the boat is, which way it points, and how hard it is going (0 to 1).
func follow(boat: Vector2, yaw: float, way: float, girth: float) -> void:
	position = Vector3(snappedf(boat.x, _cell), LEVEL, snappedf(boat.y, _cell))
	_paint.set_shader_parameter("hull", Vector4(boat.x, boat.y, sin(yaw), cos(yaw)))
	_paint.set_shader_parameter("way", clampf(way, 0.0, 1.0))
	_paint.set_shader_parameter("girth", girth)


## A pale shape under the water at `spot`; `near` 0 is gone, 1 is just under the surface.
func haunt(spot: Vector2, near: float) -> void:
	_paint.set_shader_parameter("below", Vector4(spot.x, spot.y, 3.4, near))


func height(p: Vector2) -> float:
	return 0.17 * sin(p.x * 0.35 + p.y * 0.18 + clock * 0.9) + 0.12 * sin(p.y * 0.47 - p.x * 0.22 + clock * 1.1) + 0.05 * sin(p.x * 0.8 + p.y * 0.6 - clock * 1.4)


## Sit a hull on the water: how high it rides and how it leans. The rules only ever know the flat position.
func float_on(hull: Node3D, boat: Vector2, yaw: float, draft := 0.0) -> void:
	var ahead := Vector2(sin(yaw), cos(yaw))
	var beam := Vector2(cos(yaw), -sin(yaw))
	var rise := height(boat + ahead * 2.6) - height(boat - ahead * 2.6)
	var list := height(boat + beam * 1.2) - height(boat - beam * 1.2)
	hull.position = Vector3(boat.x, height(boat) * 0.8 + draft, boat.y)
	hull.rotation = Vector3(-atan2(rise, 5.2), yaw, atan2(list, 2.4) * 0.8)
