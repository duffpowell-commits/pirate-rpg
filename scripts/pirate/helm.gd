extends Control
## Ship fights: your ship from above with its bow up, and the enemy where they are around it. Guns fire
## straight out from the sides, so the enemy has to be inside a bright wedge. The gun on that side then lights up.
## It is the compass while the fight is on, so it tells the same things in the same words.

const UI = preload("res://scripts/ui.gd")
const SHIP := preload("res://assets/salt/ui/ui_helm_ship.png")
const Board = preload("res://scripts/salt/board.gd")
const PLACE := Vector2(931,474)       # on the 1280x720 sheet, between the two guns
const SIZE := Vector2(180,224)
const DIAL := 88.0
const WEDGE := 0.609                  # how far off square a gun still bears: acos(0.82), from the rules
var heading := 0.0                    # clockwise from the bow, in radians, like the compass
var metres := 0.0
var goal := ""
var here := false
var reach := 22.0
var side := ""
var sunk := false
var shot := Vector2.INF               # where their volley will land, in metres from you, bow up
var _far: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("compass")
	visible = false
	_far = Label.new()
	_far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_far.add_theme_font_size_override("font_size",mini(UI.font_size(19),22))
	_far.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color("ffe9b8"))
	_far.add_theme_color_override("font_outline_color",Color("1c141a"))
	_far.add_theme_constant_override("outline_size",8)
	add_child(_far)
	_far.position = Vector2(-30,0)
	_far.size = Vector2(SIZE.x+60,30)


func aim(what: String, toward: Vector2, range_of: float, bears: String, under: bool, lands: Vector2) -> void:
	visible = true
	goal = what
	metres = toward.length()
	if metres > 0.01: heading = atan2(toward.x,-toward.y)
	reach = range_of
	side = bears
	sunk = under
	shot = lands
	_far.text = "Underwater" if under else ("%d m · too far" % ceili(metres) if metres > range_of else "%d m" % ceili(metres))
	queue_redraw()


func rest() -> void:
	visible = false


func _draw() -> void:
	var mid := Vector2(SIZE.x*0.5,SIZE.y-DIAL-4.0)
	draw_circle(mid,DIAL,Color.BLACK if UI.contrast() else Color(0.10,0.15,0.22,0.86),true,-1,true)
	if not UI.contrast(): draw_texture_rect(Board.RING,Rect2(mid-Vector2.ONE*DIAL*1.06,Vector2.ONE*DIAL*2.12),false)
	else: draw_arc(mid,DIAL,0,TAU,64,Color.WHITE,3.0,true)
	for s in [-1.0,1.0]:
		var bears: bool = side == ("port" if s < 0.0 else "starboard") and not sunk
		var fan := PackedVector2Array([mid])
		for i in 13: fan.append(mid+Vector2.from_angle((0.0 if s > 0.0 else PI)+lerpf(-WEDGE,WEDGE,i/12.0))*(DIAL-9.0))
		draw_colored_polygon(fan,Color(1.0,0.76,0.25,0.92) if bears else Color(0.86,0.80,0.62,0.30))
	draw_texture_rect(SHIP,Rect2(mid-Vector2(43,43),Vector2(86,86)),false)
	if shot != Vector2.INF:
		var x := mid+(shot/reach*(DIAL-12.0)).limit_length(DIAL-14.0)
		for a in [PI*0.25,PI*0.75]: draw_line(x-Vector2.from_angle(a)*11.0,x+Vector2.from_angle(a)*11.0,UI.key("bad"),5.0,true)
		draw_arc(x,15.0,0,TAU,24,UI.key("bad"),3.0,true)
	# Out of range they ride on the rim. Inside it, as close as they really are, but never under your own ship.
	var at := mid+Vector2.from_angle(heading-PI*0.5)*clampf(metres/reach*(DIAL-10.0),40.0,DIAL-6.0)
	var tone := Color(0.55,0.72,0.9) if sunk else UI.key("bad")
	draw_circle(at,15.0,Color("1c141a"),true,-1,true)
	draw_circle(at,12.0,tone,not sunk,-1.0 if not sunk else 4.0,true)
	if not sunk:                     # a little pennant, so it isn't only a colour
		draw_colored_polygon([at+Vector2(-4,-7),at+Vector2(7,-2),at+Vector2(-4,3)],Color.WHITE)
		draw_line(at+Vector2(-4,-8),at+Vector2(-4,8),Color.WHITE,2.5,true)
