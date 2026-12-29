extends Control
## One pointer owns the joystick until release. A second finger can tap Attack.
const PLACE := Vector2(24,484)      # on the 1280x720 sheet
const EXTENT := Vector2(214,214)
var axis := Vector2.ZERO
var _touch := -2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_touch = -2
		axis = Vector2.ZERO
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch == -2 and get_global_rect().has_point(event.position):
			_touch = event.index
			aim_at(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _touch == event.index:
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _touch == event.index:
		aim_at(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed and _touch == -2 and get_global_rect().has_point(event.position):
			_touch = -1
			aim_at(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _touch == -1:
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _touch == -1:
		aim_at(event.position)


func aim_at(point: Vector2) -> void:
	axis = ((point - get_global_rect().get_center()) / (size.x * 0.36)).limit_length()
	queue_redraw()


func cancel() -> void:
	_touch = -2
	axis = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size / 2
	var radius := size.x * 0.44
	draw_circle(center,radius,Color("#211f33b0"),true,-1,true)
	draw_arc(center,radius,0,TAU,48,Color("#f5cb79"),3,true)
	draw_circle(center+axis*radius*0.60,radius*0.32,Color("#f4d7a8"),true,-1,true)
