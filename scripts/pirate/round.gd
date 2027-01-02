extends Button
## A round control for a fight: a picture of what it does, its word, and a few words on when to use it.
## The one to press this second lights up gold. A fight button that isn't ready fills round its rim as it comes back.

const UI = preload("res://scripts/ui.gd")
const Big = preload("res://scripts/pirate/big.gd")
const Board = preload("res://scripts/salt/board.gd")
const LIT := preload("res://assets/salt/ui/ui_round_lit.png")
const DOWN := preload("res://assets/salt/ui/ui_round_down.png")
const DEAD := preload("res://assets/salt/ui/ui_round_dead.png")
const ICONS := {
	"sword": preload("res://assets/salt/ui/ui_icon_sword.png"),
	"shield": preload("res://assets/salt/ui/ui_icon_shield.png"),
	"boot": preload("res://assets/salt/ui/ui_icon_boot.png"),
	"spark": preload("res://assets/salt/ui/ui_icon_spark.png"),
	"cannon": preload("res://assets/salt/ui/ui_icon_cannon.png")}
var across := 126.0
var picture: Texture2D
var mirrored := false
var spelled := 20            # the size its word is drawn at
var lit := false: set = _light
var _when: Label
var _most := 0.0             # the longest wait seen since it was last ready, so the rim knows what full is
var _left := 0.0


static func make(words: String, icon: String, on_press: Callable, when: String, wide: float) -> Button:
	var b: Button = (load("res://scripts/pirate/round.gd") as GDScript).new()
	b.across = wide
	b.picture = ICONS[icon]
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2.ONE*wide
	b.pressed.connect(func():
		var a: Node = b.get_node_or_null("/root/Audio")
		if a != null: a.sfx("click")
		on_press.call())
	b._dress()
	b.say(when)
	return b


func _dress() -> void:
	# Words have to stay inside the rim, so big text grows only as far as the disc is wide there.
	var face := Big.heading()
	var points := UI.font_size(roundi(across*0.158))
	while points > 12 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x > across*0.80: points -= 1
	spelled = points
	add_theme_font_size_override("font_size",8)          # the engine draws its text under this script's picture, so the word is drawn in _draw
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]: add_theme_color_override(state,Color.TRANSPARENT)
	_when = Label.new()
	_when.name = "Why"
	_when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_when.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color("ffe9b8"))
	_when.add_theme_color_override("font_outline_color",Color("1c141a"))
	_when.add_theme_constant_override("outline_size",6)
	add_child(_when)


## The few words under its name. Big.explain comes here too.
func say(words: String) -> void:
	if _when.text == words and _when.size.x > 1.0: return
	_when.text = words
	var face := ThemeDB.fallback_font
	var points := mini(UI.font_size(roundi(across*0.125)),roundi(across*0.14))
	while points > 9 and face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x > across*0.69: points -= 1
	_when.add_theme_font_size_override("font_size",points)
	_when.position = Vector2(0,across*0.675)
	_when.size = Vector2(across,across*0.16)


## Seconds until it can be used again.
func wait(seconds: float) -> void:
	if is_equal_approx(seconds,_left): return
	_most = maxf(_most,seconds) if seconds > 0.0 else 0.0
	_left = maxf(0.0,seconds)
	queue_redraw()


func _light(on: bool) -> void:
	if lit == on: return
	lit = on
	queue_redraw()


## Only the disc answers a thumb, not the corners of its square.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size*0.5) <= across*0.53


func _draw() -> void:
	var mid := size*0.5
	var r := across*0.5
	var down := get_draw_mode() in [DRAW_PRESSED,DRAW_HOVER_PRESSED]
	if lit and not disabled:
		var mark := Color.WHITE if UI.contrast() else UI.key("warn").lightened(0.35)
		for side in [-1,1]:
			var x: float = mid.x+side*(r+2)
			draw_colored_polygon([Vector2(x,mid.y),Vector2(x+side*10,mid.y-8),Vector2(x+side*10,mid.y+8)],mark)
	if UI.contrast():
		draw_circle(mid,r,Color("333333") if down else Color.BLACK,true,-1,true)
		draw_arc(mid,r-4.0,0,TAU,64,Color.WHITE if not disabled else Color("8a8a8a"),8.0 if lit else 3.0,true)
	elif disabled or down or lit:
		draw_texture_rect(DEAD if disabled else (DOWN if down else LIT),Rect2(mid-Vector2.ONE*r,Vector2.ONE*across),false)
	else:
		# The same bound navy ring as the stick and helm.
		draw_texture_rect(Board.RING,Rect2(mid-Vector2.ONE*r,Vector2.ONE*across),false)
	var wide := across*0.43
	var box := Rect2(mid.x-wide*0.5,mid.y-r*0.82,wide,wide)
	if mirrored: box.size.x = -wide           # a negative width draws it the other way round
	draw_texture_rect(picture,box,false,Color(1,1,1,0.5) if disabled else Color.WHITE)
	var face := Big.heading()
	var at := Vector2(mid.x-face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,spelled).x*0.5,mid.y-r+across*0.655)
	draw_string_outline(face,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,spelled,8,Color("1c141a"))
	draw_string(face,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,spelled,Color(0.78,0.76,0.74) if disabled else (Color.WHITE if UI.contrast() else Color("fff3dc")))
	if _left > 0.0 and _most > 0.0:
		draw_arc(mid,r*0.905,-PI*0.5,-PI*0.5+TAU*(1.0-_left/_most),64,Color.WHITE if UI.contrast() else UI.key("warn"),across*0.05,true)
