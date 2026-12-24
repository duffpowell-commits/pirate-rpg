extends RefCounted
## The locked look, in one place: which set of models this device gets, and the paint they wear.
## FULL is the Android app, LIGHT is the browser and the LOW graphics setting (docs/ART_SALT.md).
const Art = preload("res://scripts/pirate_assets.gd")
const FULL := preload("res://shaders/salt/salt.gdshader")
const LIGHT := preload("res://shaders/salt/salt_light.gdshader")
const PLAIN := preload("res://shaders/salt/salt_plain.gdshader")
static var force := ""                 # tests and pictures can ask for "hi" or "lo"
static var _plain := {}


static func tier() -> String:
	if force != "": return force
	if OS.has_feature("web"): return "lo"
	var tree := Engine.get_main_loop() as SceneTree
	var s: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	return "lo" if s != null and bool(s.get_value("low_graphics")) else "hi"


static func light() -> bool:
	return tier() == "lo"


static func paint(texture: String, tint := Color.WHITE, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var set_name := tier()
	m.shader = LIGHT if set_name == "lo" else FULL
	for map in ["col", "nao"]:
		m.set_shader_parameter("t_" + map, load("res://assets/salt/%s/%s_%s.png" % [set_name, texture, map]))
	m.set_shader_parameter("tint", tint)
	for k in more: m.set_shader_parameter(k, more[k])
	return m


## The same light on a piece that has no carved model yet, so old and new sit in one picture.
static func plain(tone: String, wood := true) -> ShaderMaterial:
	var id := "%s%s" % [tone, wood]
	if not _plain.has(id):
		var m := ShaderMaterial.new()
		m.shader = PLAIN
		m.set_shader_parameter("albedo", Art.color(tone))
		m.set_shader_parameter("grain", 1.0 if wood else 0.35)
		m.set_shader_parameter("hzm", 1.0 if tone == "water" and not wood else 0.0)
		_plain[id] = m
	return _plain[id]
