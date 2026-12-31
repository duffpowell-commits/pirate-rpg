extends Node3D
const Art = preload("res://scripts/pirate_assets.gd")
const Look = preload("res://scripts/salt/look.gd")
const Isle = preload("res://scripts/salt/isle.gd")
const Beast = preload("res://scripts/salt/beast.gd")
@export var style := "ship"
@export var furnished := false
@export var room_index := 0
var beast: Node3D


func _ready() -> void:
	match style:
		"ship","cutter","ketch","packet": vessel()
		"wake","drake","lantern","coil": _beast()
		"room": room()
		"knucklemere","caulk","pennies": _shore()


## The finished hulls and beasts (docs/ART_SALT.md), one piece each. "cutter" is the navy's; yours is "ship".
func vessel() -> void:
	carved({"ship":"cutter","cutter":"navy"}.get(style,style),"hull")


## What swims under the salt has bones, so it is a piece of its own.
func _beast() -> void:
	beast=Beast.new()
	beast.kind="ravel" if style=="wake" else style
	add_child(beast)


func carved(id: String, kind: String, more := {"rim":0.22}) -> void:
	var whole: Node3D=(Look.piece("%s_%s.glb" % [kind,id]) as PackedScene).instantiate()
	add_child(whole)
	for piece: MeshInstance3D in whole.find_children("*","MeshInstance3D",true,false):
		piece.material_override=Look.paint("%s_%s" % [id,kind],Color.WHITE,more)
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _shore() -> void:
	Isle.lay(self,style)
	Isle.join(self)


## Seen from the water a shore is only what stands on it, none of the far backdrop.
func from_sea() -> void:
	for piece in get_children(): if piece.get_meta("backdrop",false): piece.hide()


## Below deck: one carved hull cut open, what the room is for, and the thing you buy once it is fitted.
const LIT := ["cabin","cabin_fit","chart","galley","quarters"]          # a window, a lamp or a fire in it
const ROOMS := ["cabin","chart","hold","galley","quarters","bilge"]


func room() -> void:
	var what: String=ROOMS[clampi(room_index,0,5)]
	for part: String in ["shell",what]+([what+"_fit"] if furnished else []):
		carved(part,"room",{"rim":0.22,"glow_from_alpha":1.0 if part in LIT else 0.0})
