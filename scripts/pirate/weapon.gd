extends Node3D
## Primitive silhouettes. The catalogue points to each packed scene; swap any one independently.
const Art = preload("res://scripts/pirate_assets.gd")
@export_enum("duelist","gunner","navigator","tide_witch","surgeon","silver_tongue","rigger") var form := "duelist"


func _ready() -> void:
	var length := 0.83
	var width := 0.085
	var colour := "sail"
	match form:
		"gunner": length = 0.64; width = 0.17; colour = "rock"
		"navigator": length = 1.02; width = 0.12; colour = "sail"
		"tide_witch": length = 0.87; width = 0.12; colour = "npc"
		"surgeon": length = 0.57; width = 0.064; colour = "sail"
		"silver_tongue": length = 0.98; width = 0.079; colour = "gold"
		"rigger": length = 1.1; width = 0.20; colour = "rock"
	segment(Vector3(0,0,-length/2),Vector3(width,0.065,length),colour)
	segment(Vector3(0,0,0.13),Vector3(0.32,0.09,0.07),"gold")
	segment(Vector3(0,0,0.24),Vector3(0.10,0.10,0.23),"hair")
	if form in ["rigger","tide_witch","navigator"]:
		var arc := segment(Vector3(-0.053,0,-length-0.035),Vector3(width,0.059,0.17),colour)
		arc.rotation.y = 0.36
	elif form in ["duelist","silver_tongue"]:
		segment(Vector3(0.12,0,0.2),Vector3(0.075,0.12,0.29),"gold")


func segment(at: Vector3, extent: Vector3, tone: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = extent
	part.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Art.color(tone)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	part.material_override = mat
	add_child(part)
	part.position = at
	return part
