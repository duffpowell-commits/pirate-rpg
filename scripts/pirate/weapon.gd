extends Node3D
## Primitive silhouettes. The catalogue points to each packed scene; swap any one independently.
const Art = preload("res://scripts/pirate_assets.gd")
const Look = preload("res://scripts/salt/look.gd")
@export_enum("duelist","gunner","navigator","tide_witch","surgeon","silver_tongue","rigger") var form := "duelist"


func _ready() -> void:
	var length := 0.83
	var width := 0.085
	var colour := "steel"
	match form:
		"gunner": length = 0.64; width = 0.17; colour = "iron"
		"navigator": length = 1.02; width = 0.12; colour = "steel"
		"tide_witch": length = 0.87; width = 0.12; colour = "tideglass"
		"surgeon": length = 0.57; width = 0.064; colour = "steel"
		"silver_tongue": length = 0.98; width = 0.079; colour = "bone"
		"rigger": length = 1.1; width = 0.20; colour = "iron"
	segment(Vector3(0,0,-length/2),Vector3(0.024,width*0.62,length),colour)
	segment(Vector3(0,0,0.02),Vector3(0.05,0.17,0.035),"bone")
	segment(Vector3(0,0,0.11),Vector3(0.034,0.042,0.17),"leather")
	segment(Vector3(0,0,0.205),Vector3(0.05,0.055,0.04),"bone")
	if form in ["rigger","tide_witch","navigator"]:
		var arc := segment(Vector3(0,0.022,-length-0.055),Vector3(0.022,width*0.55,0.15),colour)
		arc.rotation.x = 0.36
	elif form in ["duelist","silver_tongue"]:
		segment(Vector3(0,-0.075,0.10),Vector3(0.024,0.024,0.17),"bone")


func segment(at: Vector3, extent: Vector3, tone: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = extent
	part.mesh = mesh
	part.material_override = Look.plain(tone)
	add_child(part)
	part.position = at
	return part
