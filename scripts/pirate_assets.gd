extends RefCounted
## One swap point for the pirate presentation. Empty slots intentionally show nothing.
const DATA := "res://assets/pirate.json"
static var _catalog: Dictionary = {}

static func catalog() -> Dictionary:
	if _catalog.is_empty():
		var result = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if result is Dictionary: _catalog=result
	return _catalog

static func asset(group: String, id: String) -> Resource:
	var path: String = catalog().get(group, {}).get(id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path)

static func line(id: String) -> String:
	return str(catalog().get("dialogue", {}).get(id, ""))

static func color(id: String) -> Color:
	return Color.html(str(catalog().get("palette", {}).get(id, "ffffff")))

static func preview() -> Control:
	var scene := asset("models","title_diorama") as PackedScene
	return scene.instantiate() as Control if scene != null else null



static func picture(group: String, id: String, size: Vector2) -> TextureRect:
	var frame:=TextureRect.new()
	frame.texture=asset(group,id) as Texture2D
	frame.custom_minimum_size=size
	frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return frame


static func cue(parent: Node, id: String) -> AudioStreamPlayer:
	var clip:=asset("sounds",id) as AudioStream
	if clip==null: return null
	var speaker:=AudioStreamPlayer.new()
	speaker.stream=clip
	speaker.volume_db=-10.0
	if AudioServer.get_bus_index("SFX")>=0: speaker.bus="SFX"
	parent.add_child(speaker)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()
	return speaker
