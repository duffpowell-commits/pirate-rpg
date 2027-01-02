extends Control
## Who is winning: you on the left, them on the right, one heart or one plank for each hit they can still take.

const UI = preload("res://scripts/ui.gd")
const HEART := preload("res://assets/salt/ui/ui_heart.png")
const STAVE := preload("res://assets/salt/ui/ui_stave.png")
var ships := false
var you := ["",0,1]
var them := ["",0,1]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_as(at_sea: bool, left: Array, right: Array) -> void:
	visible = true
	custom_minimum_size.y = UI.font_size(19)+36
	if ships == at_sea and you == left and them == right: return
	ships = at_sea
	you = left
	them = right
	queue_redraw()


func _draw() -> void:
	var face := preload("res://scripts/pirate/big.gd").heading()
	var points := UI.font_size(19)
	for i in 2:
		var side: Array = [you,them][i]
		var words := "%s  %d / %d" % side
		var half := size.x*0.5-18.0
		var tall := points
		while tall > 11 and face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,tall).x > half: tall -= 1
		var wide := face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,tall).x
		draw_string(face,Vector2(0.0 if i == 0 else size.x-wide,points),words,HORIZONTAL_ALIGNMENT_LEFT,-1,tall,Color.WHITE if UI.contrast() else Color("edc589"))
		var most: int = maxi(1,side[2])
		var step := minf(30.0,half/most)
		for n in most:
			var x := n*step if i == 0 else size.x-(n+1)*step
			var there: bool = n < int(side[1])
			draw_texture_rect(STAVE if ships else HEART,Rect2(x,points+7.0,minf(step,28.0),26.0),false,Color.WHITE if there else Color(0.35,0.35,0.42,0.55))
	draw_line(Vector2(size.x*0.5,2),Vector2(size.x*0.5,size.y-2),Color(1,1,1,0.2),2.0)
