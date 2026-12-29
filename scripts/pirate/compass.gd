extends Control
## The brass compass under the menu. Its needle points at what to do next, as the screen shows it:
## up is ahead of you. The words under it say what that is and how far.

const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const PLACE := Vector2(1030,128)      # on the 1280x720 sheet
const SIZE := Vector2(226,230)
const DIAL := 58.0
var heading := 0.0          # clockwise from straight up, in radians
var metres := 0.0
var goal := ""
var here := false           # close enough: the needle gives way to a mark
var _needle := 0.0
var _name: Label
var _far: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("compass")
	visible = false
	_far = _words(20,"#ffd98a",DIAL*2+18,28)
	_name = _words(17,"#fff0ce",DIAL*2+42,SIZE.y-DIAL*2-54)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.max_lines_visible = 2
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _words(points: int, tone: String, top: float, tall: float) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",mini(UI.font_size(points),roundi(points*1.12)))
	l.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color(tone))
	add_child(l)
	l.position = Vector2(8,top)
	l.size = Vector2(SIZE.x-16,tall)
	return l


## `toward` is the way to the goal on the screen: x right, y down. `reach` is close enough.
func aim(what: String, toward: Vector2, reach: float) -> void:
	var first := not visible
	visible = true
	goal = what
	metres = toward.length()
	here = metres <= reach
	if metres > 0.01: heading = atan2(toward.x,-toward.y)
	if first: _needle = heading
	_name.text = what
	_far.text = "You’re here" if here else "%d m" % ceili(metres)
	queue_redraw()


func rest() -> void:
	visible = false


func _process(dt: float) -> void:
	if not visible or is_equal_approx(_needle,heading): return
	_needle = lerp_angle(_needle,heading,minf(dt*12.0,1.0))
	queue_redraw()


func _draw() -> void:
	if UI.contrast():
		draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
		draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE,false,3.0)
	else: draw_style_box(Board.cut("board",Vector2.ZERO,0.94),Rect2(Vector2.ZERO,size))
	var mid := Vector2(size.x*0.5,DIAL+16)
	draw_circle(mid,DIAL,Color("#251a1d"),true,-1,true)
	draw_circle(mid,DIAL-5,Color("#c9a06b"),true,-1,true)
	draw_circle(mid,DIAL-13,Color("#ead2a4"),true,-1,true)
	for i in 8:
		var out := Vector2.from_angle(i*TAU/8.0)
		draw_line(mid+out*(DIAL-(22 if i % 2 == 0 else 17)),mid+out*(DIAL-7),Color("#251a1d"),3.0 if i % 2 == 0 else 1.5,true)
	if here:
		var r := DIAL*0.42
		draw_colored_polygon([mid+Vector2(0,-r),mid+Vector2(r,0),mid+Vector2(0,r),mid+Vector2(-r,0)],Color("#a8322a"))
		return
	var tip := Vector2.from_angle(_needle-PI*0.5)
	var side := tip.orthogonal()
	draw_colored_polygon([mid+tip*(DIAL-9),mid+side*15,mid-side*15],Color("#a8322a"))
	draw_colored_polygon([mid-tip*(DIAL-22),mid-side*11,mid+side*11],Color("#4a3a3c"))
	draw_circle(mid,7,Color("#ebcd83"),true,-1,true)
