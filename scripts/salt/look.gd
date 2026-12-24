extends RefCounted
## The locked look, in one place: which set of models this device gets, and the paint they wear.
## FULL is the Android app, LIGHT is the browser and the LOW graphics setting (docs/ART_SALT.md).
const Art = preload("res://scripts/pirate_assets.gd")
const FULL := preload("res://shaders/salt/salt.gdshader")
const LIGHT := preload("res://shaders/salt/salt_light.gdshader")
const PLAIN := preload("res://shaders/salt/salt_plain.gdshader")
static var force := ""                 # tests and pictures can ask for "hi" or "lo"
static var _plain := {}
const BUDGET := 48_000_000
static var _kept := {}                 # finished pieces already opened, so walking on deck doesn't unpack them again
static var _kept_tier := ""


## The browser gets the light set. A phone gets the full one, whatever its graphics setting: only one
## set ships in each build (docs/ART_SALT.md, "Size").
static func tier() -> String:
	if force != "": return "hi" if force == "low" else force
	return "lo" if OS.has_feature("web") else "hi"


## Drawn the cheap way: no light pass, no shadows, and fewer triangles sooner. The browser, and LOW graphics.
static func light() -> bool:
	if force != "": return force != "hi"
	if OS.has_feature("web"): return true
	var tree := Engine.get_main_loop() as SceneTree
	var s: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	return s != null and bool(s.get_value("low_graphics"))


## A finished piece from this device's set. The last ones used stay open, up to BUDGET of pictures, and
## the ones not touched for longest go first. Whatever is on screen holds its own.
static func piece(file: String) -> Resource:
	if _kept_tier != tier():
		_kept.clear()
		_kept_tier = tier()
	var got: Resource = _kept.get(file)
	if got == null: got = load("res://assets/salt/%s/%s" % [_kept_tier, file])
	_kept.erase(file)                  # back in at the end of the line
	_kept[file] = got
	while kept_bytes() > BUDGET: _kept.erase(_kept.keys()[0])
	return got


## Video memory the kept pictures take: one byte a dot, and a third more for the smaller copies.
static func kept_bytes() -> int:
	var sum := 0
	for thing in _kept.values(): if thing is Texture2D: sum += int(thing.get_width() * thing.get_height() * 4.0 / 3.0)
	return sum


static func paint(texture: String, tint := Color.WHITE, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var set_name := tier()
	m.shader = LIGHT if light() else FULL
	for map in ["col", "nao"]:
		m.set_shader_parameter("t_" + map, piece("%s_%s.png" % [texture, map]))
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
