extends Node3D
## Sun, sky and sea for a scene, in the locked look. Weather.new("dawn") and add it; the sky follows
## the camera. "sea" can be turned off where the scene brings its own water.
const Look = preload("res://scripts/salt/look.gd")
const SKY := preload("res://shaders/salt/sky.gdshader")
const SEA := preload("res://shaders/salt/sea.gdshader")
const MOODS := {
	# Below deck there is no weather: the same morning sun through the cut side, and the dark of the hold around it.
	"below": {
		"sun": Vector3(-3.4, 5.2, 3.2), "tint": "ffe4c6", "power": 1.0, "back": "171d2c", "sheet": "sea_calm",
		"sky": {"top": "171d2c", "midc": "171d2c", "hor": "171d2c", "mh": 0.4, "sund": Vector3(0.3, 0.1, -1.0), "suns": 2.0, "glowc": "171d2c", "glow": 0.0, "gp": 4.0, "cl": "191f2f", "cs": "151b29", "camt": 0.60, "csoft": 0.3, "cscale": Vector2(1.5, 8.0), "ctop": 0.95, "seed": 2.4, "drift": 0.0},
		"sea": {}},
	"storm": {
		"sun": Vector3(-3.6, 4.4, 3.6), "tint": "fff0dc", "power": 1.08, "back": "56677f", "sheet": "sea_storm",
		"sky": {"top": "27324c", "midc": "56677f", "hor": "e3d6bd", "mh": 0.20, "sund": Vector3(0.3, 0.1, -1.0), "suns": 2.0, "glowc": "e8d8b8", "glow": 0.10, "gp": 4.0, "cl": "8496a4", "cs": "3a4760", "camt": 0.44, "csoft": 0.10, "cscale": Vector2(1.5, 8.0), "ctop": 0.95, "seed": 2.4, "drift": 0.010},
		"sea": {"deep": "243048", "midc": "3c526c", "lite": "7d95a3", "foam": "ded6c4", "hz": "a9aeac", "hz0": 22.0, "hz1": 85.0, "hard": 0.45, "foamt": 0.74, "lines": 0.35, "swell": 0.34, "swell_pace": 0.9}},
	"dawn": {
		"sun": Vector3(3.4, 3.6, 3.8), "tint": "ffe0c4", "power": 0.92, "back": "93a3b8", "sheet": "sea_calm",
		"sky": {"top": "4f6488", "midc": "93a3b8", "hor": "f4d9bf", "mh": 0.26, "sund": Vector3(0.75, 0.12, -1.0), "sunc": "fff0d8", "suns": 2.0, "glowc": "ffb890", "glow": 0.34, "gp": 5.0, "cl": "f0dcd0", "cs": "8c98b0", "camt": 0.50, "csoft": 0.12, "cscale": Vector2(1.4, 9.0), "ctop": 0.8, "seed": 6.2, "drift": 0.004},
		"sea": {"deep": "33465e", "midc": "4f6a80", "lite": "8ea5b0", "foam": "eadfd2", "hz": "d8c8ba", "hz0": 16.0, "hz1": 85.0, "hard": 0.4, "foamt": 0.92, "glint": 0.5, "sunc": "ffd0a8", "sund": Vector3(0.75, 0.16, -1.0), "swell": 0.07, "swell_pace": 0.7}}}
var mood := "dawn"
var with_sea := true
var sun: DirectionalLight3D
var _sky: MeshInstance3D


func _init(which := "dawn", sea := true) -> void:
	mood = which
	with_sea = sea


func _ready() -> void:
	var m: Dictionary = MOODS[mood]
	sun = DirectionalLight3D.new()
	sun.light_color = Color.html(m["tint"])
	sun.light_energy = m["power"]
	sun.shadow_enabled = not Look.light()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 1.4
	add_child(sun)
	shine(m["sun"])
	RenderingServer.global_shader_parameter_set("salt_sun_tint", Color.html(m["tint"]) * float(m["power"]))
	var air := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.html(m["back"])
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bfc6d2")
	env.ambient_light_energy = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.environment = env
	add_child(air)
	_sky = _sheet("sky", SKY, m["sky"])
	if with_sea: _sheet(m["sheet"], SEA, m["sea"])


## Stand the sun somewhere else. The light setting works the same sun out in its own shader, with no light pass.
func shine(from: Vector3) -> void:
	sun.look_at_from_position(from, Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("salt_sun", from.normalized())


func _sheet(file: String, shader: Shader, paint: Dictionary) -> MeshInstance3D:
	var root: Node3D = (Look.piece(file + ".glb") as PackedScene).instantiate()
	add_child(root)
	var piece: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in paint: m.set_shader_parameter(k, Color.html(paint[k]) if paint[k] is String else paint[k])
	piece.material_override = m
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


func _process(_dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye != null and _sky != null: _sky.global_position = eye.global_position
