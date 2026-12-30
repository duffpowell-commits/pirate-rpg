extends CanvasLayer
## Autoload "Subs": captions at the bottom of the screen.
##   Subs.say("Mara: Get down!")   spoken lines (only when the Subtitles setting is on)
##   Subs.cue("[door slams]")      important sounds; also only with Subtitles on
## Lines queue up; each shows for about a second plus a bit per word.

const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")

var _queue: Array[String] = []
var _label: Label
var _bg: PanelContainer
var _left := 0.0
var _blow := ""                        # the wind-up warn() last wrote out
var _owed := 0.0                       # time left on a sound that a warning cut into
var hush := false                      # a card is up: sounds in [brackets] wait behind it, so they never cover its buttons


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = PanelContainer.new()
	_bg.anchor_left = 0.05
	_bg.anchor_right = 0.95
	_bg.anchor_top = 0.78
	_bg.anchor_bottom = 0.78
	_bg.grow_vertical = Control.GROW_DIRECTION_BOTH      # four lines of big text stay on the screen
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.75)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bg.add_theme_stylebox_override("panel", sb if UI.contrast() else Board.cut("board", Vector2(20, 11), 0.94))
	add_child(_bg)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_label)
	_bg.visible = false
	get_tree().scene_changed.connect(clear)


func say(line: String) -> void:
	var s := get_node_or_null("/root/Settings")
	if s != null and not s.get_value("subtitles"):
		return
	_queue.append(line)


func cue(sound: String) -> void:
	say(sound)


## The sound of a blow being wound up. The next one is along before a caption can be read twice, so it doesn't
## wait in line: it takes the place of the last one, and of any sound still showing.
func warn(sound: String) -> void:
	call_off()
	var before := _queue.size()
	cue(sound)
	if _queue.size() == before: return     # captions are off
	_queue.push_front(_queue.pop_back())
	_blow = sound
	_owed = 0.0                            # time owed to a waiting sound isn't this one's
	if _left > 0.0 and _is_sound(_label.text): _left = 0.0


## That blow is over with, or the fight is: stop announcing it.
func call_off() -> void:
	if _blow == "": return
	if _queue.has(_blow):
		_queue.erase(_blow)
		_owed = 0.0                           # only a caption at the head of the line is owed time, and this was it
	elif _label.text == _blow and _left > 0.0:
		_left = 0.0
		_bg.visible = false
	_blow = ""


## For what a player has to know, whether or not captions are on.
func tell(line: String) -> void:
	if not _queue.has(line) and showing() != line: _queue.append(line)


func clear() -> void:
	_queue.clear()
	_blow = ""
	_left = 0.0
	_owed = 0.0
	hush = false
	_bg.visible = false
	_bg.offset_left = 0
	_bg.offset_right = 0


## A scene with controls low on the screen gives captions the clear strip between them, in canvas units.
## A new scene starts with the full width again.
func keep_between(left: float, right: float) -> void:
	var wide := _bg.get_viewport_rect().size.x
	_bg.offset_left = left-wide*_bg.anchor_left
	_bg.offset_right = right-wide*_bg.anchor_right


func showing() -> String:
	return _label.text if _bg.visible else ""


func _process(dt: float) -> void:
	var held := hush and _left > 0.0 and _is_sound(_label.text)
	if _left > 0.0 and not held:
		_left -= dt
		if _left <= 0.0:
			_bg.visible = false
	# Behind a card the sounds keep their place and the time they had left. What a player has to know goes first.
	var next := 0
	while hush and next < _queue.size() and _is_sound(_queue[next]): next += 1
	if next < _queue.size() and (_left <= 0.0 or held):
		var line: String = _queue.pop_at(next)
		if held:
			_queue.push_front(_label.text)
			_owed = _left
		_show(line)
	if _left > 0.0: _bg.visible = not (hush and _is_sound(_label.text))


func _is_sound(line: String) -> bool:
	return line.begins_with("[")


func _show(line: String) -> void:
	_label.text = line
	_label.add_theme_font_size_override("font_size", UI.font_size(22))
	_label.add_theme_color_override("font_color", UI.ink())
	_bg.visible = true
	_left = 1.2 + 0.3 * line.split(" ").size()
	if _owed > 0.0 and _is_sound(line):
		_left = _owed
		_owed = 0.0
