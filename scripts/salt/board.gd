extends StyleBox
## A panel or a button in the locked look: carved timber and bone, painted by tools/salt/boards.py.
## The pictures are twice their size on screen, so a corner is `edge` units of screen and 2 * edge dots.
const Board = preload("res://scripts/salt/board.gd")
const SCALE := 2.0
const PICTURES := {
	"board": preload("res://assets/salt/ui/ui_board.png"),
	"plank": preload("res://assets/salt/ui/ui_plank.png"),
	"plank_over": preload("res://assets/salt/ui/ui_plank_over.png"),
	"plank_down": preload("res://assets/salt/ui/ui_plank_down.png"),
	"plank_dead": preload("res://assets/salt/ui/ui_plank_dead.png")}
const RING := preload("res://assets/salt/ui/ui_ring.png")
const KNOB := preload("res://assets/salt/ui/ui_knob.png")
const SEA := preload("res://assets/salt/ui/ui_sea.png")
var picture: Texture2D
var edge := 24.0
var tint := Color.WHITE


## `room` is how far the words stay from the edge: left and right, then top and bottom.
static func cut(which: String, room: Vector2, clear := 1.0) -> StyleBox:
	var s := Board.new()
	s.picture = PICTURES[which]
	s.edge = 50.0 if which == "board" else 26.0
	s.tint = Color(1, 1, 1, clear)
	s.content_margin_left = room.x
	s.content_margin_right = room.x
	s.content_margin_top = room.y
	s.content_margin_bottom = room.y
	return s


func _draw(on: RID, rect: Rect2) -> void:
	var whole := picture.get_size()
	# A small box takes the corners down with it, so two corners always fit. The middle stretches along the grain.
	var e := minf(edge, minf(rect.size.x, rect.size.y) * 0.5)
	var t := edge * SCALE
	var xs := [rect.position.x, rect.position.x + e, rect.end.x - e, rect.end.x]
	var ys := [rect.position.y, rect.position.y + e, rect.end.y - e, rect.end.y]
	var us := [[0.0, t], [t, whole.x - 2 * t], [whole.x - t, t]]
	var vs := [[0.0, t], [t, whole.y - 2 * t], [whole.y - t, t]]
	for j in 3:
		for i in 3:
			var at := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if at.size.x > 0.01 and at.size.y > 0.01:
				RenderingServer.canvas_item_add_texture_rect_region(on, at, picture.get_rid(), Rect2(us[i][0], vs[j][0], us[i][1], vs[j][1]), tint)
