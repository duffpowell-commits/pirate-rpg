extends Node3D
## One of the game's places, laid out from the finished carved pieces (assets/salt/<tier>/<place>.glb).
const Look = preload("res://scripts/salt/look.gd")
## Pieces that sit far off fade into the sky's haze: colour, near, far, how much.
const HAZE := {"wave6": ["8f9ca4", 14.0, 46.0, 0.30], "cliffs": ["c3bfc4", 16.0, 74.0, 0.74]}
@export var place := "port"


func _ready() -> void:
	var set_piece: Node3D = (load("res://assets/salt/%s/%s.glb" % [Look.tier(), place]) as PackedScene).instantiate()
	add_child(set_piece)
	for piece: MeshInstance3D in set_piece.find_children("*", "MeshInstance3D", true, false):
		var id := str(piece.name)
		var more := {"rim": 0.22}
		if id == "harb": more["glow_from_alpha"] = 1.0
		if HAZE.has(id):
			var h: Array = HAZE[id]
			more.merge({"hz": Color.html(h[0]), "hz0": h[1], "hz1": h[2], "hzm": h[3]})
		piece.material_override = Look.paint(id, Color.WHITE, more)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() or HAZE.has(id) or id in ["quay6", "deck6"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Seen small from the water: only the buildings and the quay, none of the far backdrop.
func from_sea() -> void:
	if get_child_count() > 0: (get_child(0) as Node3D).position.z = 7.0     # clear of a moored hull
	for piece in find_children("*", "MeshInstance3D", true, false): if HAZE.has(str(piece.name)): piece.hide()
