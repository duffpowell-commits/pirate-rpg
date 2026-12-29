extends Node3D
## The ring that says stand here. Swap its packed scene in the catalogue to change it without editing the voyage.
const Look = preload("res://scripts/salt/look.gd")


## Dyed rope held down by whale teeth. A mark has to read before anything else does, so the rope
## keeps a little light of its own.
func _ready() -> void:
	var whole: Node3D = (Look.piece("room_mark.glb") as PackedScene).instantiate()
	add_child(whole)
	for piece: MeshInstance3D in whole.find_children("*","MeshInstance3D",true,false):
		piece.material_override = Look.paint("mark_room",Color.WHITE,{"rim":0.22,"glow_from_alpha":1.0})
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
