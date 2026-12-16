extends Node3D
const Art = preload("res://scripts/pirate_assets.gd")
@export_enum("ship","cutter","wake","knucklemere","caulk","pennies") var style := "ship"


func _ready() -> void:
	match style:
		"ship","cutter": vessel()
		"wake": wake()
		"knucklemere": knucklemere()
		"caulk": caulk()
		"pennies": pennies()


func vessel() -> void:
	var hull := "rail" if style=="ship" else "basalt"
	block(Vector3(0,0.36,0),Vector3(2.2,0.74,5.4),hull)
	oval(Vector3(0,0.29,2.65),Vector3(2.19,0.71,1.9),hull)
	oval(Vector3(0,0.27,-2.65),Vector3(2.18,0.62,1.66),hull)
	block(Vector3(0,0.77,0),Vector3(2.02,0.17,5.9),"hull")
	for side in [-1,1]:
		block(Vector3(side*1.06,0.95,0),Vector3(0.13,0.23,5.5),"hair")
		for i in [-1,1]: block(Vector3(side*1.13,0.78,i*1.15),Vector3(0.7,0.18,0.24),"rock")
	block(Vector3(0,2.32,0),Vector3(0.18,3.2,0.18),"hair")
	var canvas := block(Vector3(0,2.65,-0.47),Vector3(2.7,1.46,0.18),"sail" if style=="ship" else "rival")
	canvas.rotation.x = 0.11
	block(Vector3(0,3.44,-0.42),Vector3(3.1,0.13,0.15),"hair")
	block(Vector3(0.25,3.96,0),Vector3(0.58,0.25,0.09),"gold")


func wake() -> void:
	for i in 5:
		oval(Vector3(0,0.25,i*0.79-1.56),Vector3(0.59+i*0.36,0.46,0.91),"lichen")
	oval(Vector3(0,0.34,2.3),Vector3(2.34,0.65,2.33),"water")
	for x in [-0.61,0.61]:
		oval(Vector3(x,0.63,3.04),Vector3(0.2,0.19,0.27),"gold")


func shore(tone: String) -> void:
	block(Vector3(0,-0.20,-1),Vector3(17,0.39,21),tone)
	block(Vector3(0,-0.48,0),Vector3(85,0.32,85),"water")
	for i in range(-3,4):
		block(Vector3(i*1.3,0.014,6.4),Vector3(1.24,0.10,1.9),"hull")


func knucklemere() -> void:
	shore("lichen")
	block(Vector3(-4.9,1.65,-4.8),Vector3(3.2,3.3,4.1),"basalt")
	var canopy := block(Vector3(-4.9,3.53,-4.8),Vector3(3.8,0.31,4.9),"rail")
	canopy.rotation.z=-0.26
	oval(Vector3(-2.9,1.05,-5.4),Vector3(0.5,3.5,3.5),"hull")
	for k in 8:
		var a:=k*TAU/8.0
		block(Vector3(-2.61,1.05+sin(a)*1.48,-5.4+cos(a)*1.48),Vector3(0.25,0.22,0.22),"gold")
	for z in [-7,-3,3]:
		block(Vector3(5.4,1.0,z),Vector3(2.2,2.0,2.3),"linen")
	block(Vector3(3.02,0.7,-4),Vector3(0.66,1.4,0.65),"hull")
	block(Vector3(0.1,2.3,-6.8),Vector3(8.3,0.19,0.22),"rock")


func caulk() -> void:
	shore("terracotta")
	for x in [-6,6]:
		for z in [-7,-3,1]:
			block(Vector3(x,1.5,z),Vector3(0.21,3.0,0.22),"hair")
		var roof:=block(Vector3(x,2.96,-3.4),Vector3(3.58,0.26,9.0),"rival")
		roof.rotation.z=signf(x)*0.18
	oval(Vector3(-4.0,0.42,-3),Vector3(2.6,0.85,3.0),"hull")
	block(Vector3(2.2,1.08,-5.2),Vector3(2.18,2.16,0.27),"linen")
	for i in 4:
		block(Vector3(2.2,0.30+i*0.43,-5.02),Vector3(1.9,0.09,0.07),"gold")


func pennies() -> void:
	shore("basalt")
	for i in 5:
		block(Vector3(-3.0,0.10+i*0.07,-2.3-i*0.35),Vector3(2.9,0.19+i*0.1,0.32),"linen")
	for p in [Vector3(-5.1,0.84,-5.7),Vector3(-3.1,1.17,-4.3),Vector3(4.8,1.45,-5.28)]:
		oval(p,Vector3(0.75,p.y*2,0.61),"linen")
		oval(p+Vector3(0,0,-0.31),Vector3(0.41,0.41,0.11),"signal")
	for i in range(5):
		block(Vector3(2.0+i*0.59,0.09,-7.0),Vector3(0.31,0.18,0.35),"lichen")


func block(at: Vector3, extent: Vector3, tone: String) -> Node3D:
	return shape(BoxMesh.new(),at,extent,tone)


func oval(at: Vector3, extent: Vector3, tone: String) -> Node3D:
	return shape(SphereMesh.new(),at,extent,tone)


func shape(mesh: PrimitiveMesh, at: Vector3, extent: Vector3, tone: String) -> Node3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.scale=extent
	piece.position=at
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Art.color(tone)
	mat.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
	piece.material_override=mat
	add_child(piece)
	return piece
