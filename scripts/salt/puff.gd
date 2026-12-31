extends CPUParticles3D
## One short burst: gun smoke, spray, or splinters. Only a picture; it hits nothing and frees itself.
##   Puff.burst(realm, where, way, "smoke")
const PAINT := preload("res://shaders/salt/puff.gdshader")
const Look = preload("res://scripts/salt/look.gd")
## how many, seconds, speed, spread, pull down, size at least and most, colours
const KINDS := {
	"smoke": [11, 0.95, 3.2, 26.0, -0.35, 0.30, 0.62, ["efe6d6", "cfc6bb"]], "flash": [4, 0.13, 5.0, 14.0, 0.0, 0.22, 0.40, ["ffc873", "f08a3c"]],
	"silt": [30, 0.62, 2.0, 180.0, 1.6, 0.03, 0.09, ["c2b795", "9d9478"]],
	"spray": [34, 0.74, 6.0, 19.0, 11.0, 0.06, 0.17, ["f3f1ea", "dfe6e4", "b9cdd2"]], "splinters": [14, 0.75, 4.6, 48.0, 9.8, 0.06, 0.15, ["8a5a3a", "d8c6a4", "4a3a34"]],
	"chips": [10, 0.42, 3.0, 62.0, 6.0, 0.035, 0.085, ["efe2c6", "c9a06a"]]}
static var _paint: ShaderMaterial


static func burst(on: Node, at: Vector3, way: Vector3, kind: String, size := 1.0) -> void:
	if not is_instance_valid(on) or not on.is_inside_tree(): return
	var it := new()
	it._shape(kind, way, size)
	on.add_child(it)
	it.global_position = at
	it.emitting = true


func _shape(kind: String, way: Vector3, size: float) -> void:
	var k: Array = KINDS[kind]
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = PAINT
	if kind in ["splinters", "chips"]:
		var bit := BoxMesh.new()
		bit.size = Vector3(0.5, 0.35, 1.8)
		mesh = bit
	elif kind == "spray":              # drops drawn out along the way they fly
		var drop := SphereMesh.new()
		drop.radius = 0.42
		drop.height = 3.2
		drop.radial_segments = 6
		drop.rings = 3
		mesh = drop
		particle_flag_align_y = true
	else:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 1.7
		ball.radial_segments = 8
		ball.rings = 4
		mesh = ball
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one_shot = true
	explosiveness = 0.94
	amount = maxi(3, int(k[0] * (0.6 if Look.light() else 1.0)))
	lifetime = k[1]
	direction = way.normalized() if way.length() > 0.01 else Vector3.UP
	spread = k[3]
	gravity = Vector3(0.0, -k[4], 0.0)
	initial_velocity_min = k[2] * 0.35 * size
	initial_velocity_max = k[2] * size
	if kind in ["smoke", "silt"]:
		damping_min = 2.6
		damping_max = 3.6
	scale_amount_min = k[5] * size
	scale_amount_max = k[6] * size
	if kind != "spray":
		angle_min = -180.0
		angle_max = 180.0
	var fade := Curve.new()            # nothing here is see-through: it swells and then it's gone
	fade.add_point(Vector2(0.0, 0.35 if kind == "smoke" else 0.9))
	fade.add_point(Vector2(0.35, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	scale_amount_curve = fade
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.offsets = PackedFloat32Array(range(k[7].size()).map(func(i): return i / float(k[7].size())))
	tones.colors = PackedColorArray(k[7].map(func(c): return Color.html(c).srgb_to_linear()))
	color_initial_ramp = tones
	finished.connect(queue_free)
