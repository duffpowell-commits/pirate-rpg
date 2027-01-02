extends Control
## HUD root for the voyage scenes. The canvas is 1280x720 on a 16:9 screen and wider on a phone
## (1560x720 at 19.5:9), so nothing may be placed as if the screen were always 1280 across.
## This frame fills the screen, less any notch or rounded corner, and pins what it is given to
## the nearest edge. Cards that outgrow the screen scroll inside it.

const UI = preload("res://scripts/ui.gd")
const SHEET := Vector2(1280,720)
## The bare strip between any two buttons, so one thumb can't land on both. 30 units is about 16 dp on the
## smallest phone held sideways, twice what Android asks for.
const APART := 30.0
## Canvas units kept clear on each side: left, top, right, bottom. Tests set this to fake a notch.
static var pretend := Vector4.ZERO
var _look_again := 0.0
var _shout: Label
var _held: Array = []        # what pin() placed, for _make_room


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fit()


func _process(dt: float) -> void:
	_make_room()
	# Turning the phone end for end moves the notch without changing the window size.
	_look_again -= dt
	if _look_again <= 0:
		_look_again = 0.5
		fit()


func fit() -> void:
	var clear := insets()
	offset_left = clear.x
	offset_top = clear.y
	offset_right = -clear.z
	offset_bottom = -clear.w


static func insets() -> Vector4:
	if pretend != Vector4.ZERO: return pretend
	if not (OS.has_feature("android") or OS.has_feature("ios")): return Vector4.ZERO
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x < 1 or safe.size.x < 1: return Vector4.ZERO
	var tree := Engine.get_main_loop() as SceneTree
	var k := maxf(0.05,tree.root.get_final_transform().get_scale().x)
	return Vector4(maxf(0,safe.position.x),maxf(0,safe.position.y),
		maxf(0,window.x-safe.end.x),maxf(0,window.y-safe.end.y))/k


## Place `node` where it sits on the 1280x720 sheet, held to its own side and its own top or bottom.
## `down` holds it to the bottom however high it sits, for a button that belongs with others down there.
func pin(node: Control, at: Vector2, extent: Vector2, down := false) -> void:
	if node.get_parent() == null: add_child(node)
	var right := at.x >= SHEET.x*0.5
	var low := down or at.y >= SHEET.y*0.635
	node.anchor_left = 1.0 if right else 0.0
	node.anchor_right = node.anchor_left
	node.anchor_top = 1.0 if low else 0.0
	node.anchor_bottom = node.anchor_top
	node.offset_left = at.x-(SHEET.x if right else 0.0)
	node.offset_top = at.y-(SHEET.y if low else 0.0)
	node.offset_right = node.offset_left+extent.x
	node.offset_bottom = node.offset_top+extent.y
	node.set_meta("slot",Rect2(at,extent))
	_held.append(node)
	if not node.minimum_size_changed.is_connected(_make_room): node.minimum_size_changed.connect(_make_room)
	_make_room.call_deferred()
	# Big text makes a button wider than its slot. It grows into the screen, not off it.
	if right: node.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if low: node.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Big text again: a wide button shoves the ones beside it along and a tall one the rows behind it, always
## APART, and the words at top left give up the width.
func _make_room() -> void:
	if not is_inside_tree(): return
	var placed: Array[Rect2] = []
	var row: Array[Control] = []
	_held = _held.filter(func(node): return is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent() == self)
	for node in _held:
		if node is Button and node.visible: row.append(node)
	# Nearest its own edge of the screen first, then from the right.
	row.sort_custom(func(a,b):
		var one: Rect2 = a.get_meta("slot")
		var two: Rect2 = b.get_meta("slot")
		var far := [SHEET.y-one.end.y if a.anchor_top > 0.5 else one.position.y,SHEET.y-two.end.y if b.anchor_top > 0.5 else two.position.y]
		return far[0] < far[1] if absf(far[0]-far[1]) > 8.0 else one.end.x > two.end.x)
	for b in row:
		if b.anchor_left < 0.5: continue
		var slot: Rect2 = b.get_meta("slot")
		var need := b.get_combined_minimum_size()
		var tall := maxf(slot.size.y,need.y)
		var wide := maxf(slot.size.x,need.x)
		var top := size.y+slot.end.y-SHEET.y-tall if b.anchor_top > 0.5 else slot.position.y
		var right := size.x+slot.end.x-SHEET.x
		for other in placed:
			var beside := minf(top+tall,other.end.y)-maxf(top,other.position.y)
			if beside > tall*0.4 and right > other.position.x-APART and right-wide < other.end.x: right = other.position.x-APART
		for other in placed:
			if right <= other.position.x or right-wide >= other.end.x: continue
			if b.anchor_top > 0.5 and other.position.y > size.y*0.5: top = minf(top,other.position.y-APART-tall)
			elif b.anchor_top < 0.5 and other.position.y < size.y*0.5: top = maxf(top,other.end.y+APART)
		placed.append(Rect2(right-wide,top,wide,tall))
		b.offset_right = right-size.x
		b.offset_left = b.offset_right-wide
		b.offset_top = top-size.y*b.anchor_top
		b.offset_bottom = b.offset_top+tall
	for words in _held:
		if words is Button or not words is PanelContainer: continue
		var slot: Rect2 = words.get_meta("slot")
		var edge := slot.end.x
		for other in placed:
			if other.position.y < words.position.y+words.size.y: edge = minf(edge,other.position.x-14.0)
		words.offset_right = maxf(edge,slot.position.x+420.0)
	_keep_clear()


## The warning goes under the words instead of across them, and captions stay between the stick and
## the buttons, where no thumb is.
func _keep_clear() -> void:
	var under := 182.0
	var left := size.x*0.05
	var right := size.x*0.95
	for node in _held:
		if not node.is_visible_in_tree(): continue
		if node is PanelContainer and node.anchor_top < 0.5: under = maxf(under,node.position.y+node.size.y+8.0)
		elif node.anchor_top > 0.5 and node.anchor_left > 0.5: right = minf(right,node.position.x-12.0)
		elif node.anchor_top > 0.5: left = maxf(left,node.position.x+node.size.x+12.0)
	if is_instance_valid(_shout) and not _shout.is_queued_for_deletion():
		_shout.offset_top = under
		# In the middle, unless the compass or a button hangs down that far: then in the middle of what is left.
		var tall := _shout.get_combined_minimum_size()
		var stop := size.x
		for node in _held:
			if (node is Button or node.is_in_group("compass")) and node.is_visible_in_tree() and node.anchor_left > 0.5 and node.position.y < under+tall.y and node.position.y+node.size.y > under: stop = minf(stop,node.position.x-12.0)
		var middle := size.x*0.5
		if middle+tall.x*0.5 > stop: middle = maxf(stop-tall.x*0.5,tall.x*0.5+8.0)
		_shout.offset_left = middle-size.x*0.5-tall.x*0.5
		_shout.offset_right = _shout.offset_left+tall.x
	var subs := get_node_or_null("/root/Subs")
	if subs != null:
		subs.keep_between(global_position.x+left,global_position.x+right)
		subs.hush = get_children().any(func(n): return n is PanelContainer and not _held.has(n) and n.is_visible_in_tree() and not n.is_queued_for_deletion())


## The four sword buttons, in the same place in every duel: ATTACK in the corner where the right thumb
## rests, the two answers beside it on the thumb's own curve, and tricks out of the way above.
func duel_pad(attack: Button, parry: Button, dodge: Button, tricks: Button) -> void:
	for pair in [[attack,Vector2(1088,530)],[dodge,Vector2(932,572)],[parry,Vector2(932,416)],[tricks,Vector2(1109,374)]]:
		pin(pair[0],pair[1],Vector2.ONE*pair[0].across,true)
	on_touch([attack,parry,dodge])


## Fight buttons go off as the thumb lands. A warning is about 0.6 s, too short to spend part of it
## waiting for the thumb to lift. Everything else keeps the usual lift, so a stray touch can slide off.
func on_touch(buttons: Array) -> void:
	for b in buttons: b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS


## The one thing to do this second, big enough to catch from the corner of an eye. "" hides it.
func shout(words: String) -> void:
	if not is_instance_valid(_shout) or _shout.is_queued_for_deletion():
		if words.is_empty(): return
		_shout = UI.label("",42)
		_shout.name = "Shout"
		_shout.autowrap_mode = TextServer.AUTOWRAP_OFF
		_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shout.add_theme_color_override("font_outline_color",Color("16131f"))
		_shout.add_theme_constant_override("outline_size",14)
		add_child(_shout)
		_shout.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_shout.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shout.visible = not words.is_empty()
	if _shout.text == words: return
	_shout.text = words
	var tone := "good" if words.begins_with("OPEN") else ("warn" if words.begins_with("PARRY") else ("info" if words.begins_with("DODGE") else "bad"))
	_shout.add_theme_color_override("font_color",UI.key(tone).lightened(0.25))


## Dim everything, notch strip included.
func shade(tint: Color) -> ColorRect:
	var veil := ColorRect.new()
	veil.color = tint
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,-400)
	return veil
