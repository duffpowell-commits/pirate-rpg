extends Node3D
const Art = preload("res://scripts/pirate_assets.gd")
const Look = preload("res://scripts/salt/look.gd")
@export var style := "ship"
@export var furnished := false
@export var room_index := 0


func _ready() -> void:
	match style:
		"ship","cutter","ketch","packet": vessel()
		"wake": carved("ravel","beast")
		"drake","lantern","coil": carved(style,"beast")
		"room": room()
		"knucklemere": knucklemere()
		"caulk": caulk()
		"pennies": pennies()


## The finished hulls and beasts (docs/ART_SALT.md), one piece each. "cutter" is the navy's; yours is "ship".
func vessel() -> void:
	carved({"ship":"cutter","cutter":"navy"}.get(style,style),"hull")


func carved(id: String, kind: String) -> void:
	var whole: Node3D=(Look.piece("%s_%s.glb" % [kind,id]) as PackedScene).instantiate()
	add_child(whole)
	for piece: MeshInstance3D in whole.find_children("*","MeshInstance3D",true,false):
		piece.material_override=Look.paint("%s_%s" % [id,kind],Color.WHITE,{"rim":0.22})
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Seen from the water a shore leaves its own flat sea behind; the open one runs right up to it.
func from_sea() -> void:
	for piece in get_children():
		if piece is MeshInstance3D and piece.scale.x>40.0: piece.hide()


func room() -> void:
	var accents:=["terracotta","signal","rock","rival","lichen","water"]
	var trim:String=accents[clampi(room_index,0,5)]
	for i in range(-4,5):
		block(Vector3(0,-0.08,i*0.83),Vector3(5.3,0.19,0.80),"hull")
	for x in [-2.8,2.8]:
		block(Vector3(x,0.7,0),Vector3(0.18,1.55,6.91),"rail")
		for z in [-2.72,-0.91,1.02]:
			block(Vector3(x*0.95,0.86,z),Vector3(0.25,1.7,0.14),trim)
	block(Vector3(0,0.82,-3.42),Vector3(5.6,1.8,0.17),"rail")
	var fitting:=Vector3(0,0,-2.0)
	match room_index:
		0:
			block(Vector3(-1.72,0.53,-1.34),Vector3(1.1,1.06,1.2),"terracotta")
			block(Vector3(-1.72,1.05,-1.34),Vector3(1.37,0.12,1.41),"gold")
			block(Vector3(1.79,0.91,-1.46),Vector3(0.7,1.85,1.31),"rail")
			if furnished: oval(fitting+Vector3(0,1.32,-0.89),Vector3(0.49,0.60,0.31),"gold")
		1:
			block(Vector3(-1.52,0.54,-1.91),Vector3(1.2,1.06,1.6),"rock")
			block(Vector3(-1.52,1.08,-1.91),Vector3(1.25,0.056,1.42),"linen")
			for i in 4:
				block(Vector3(-1.55+i*0.23,1.12,-1.89),Vector3(0.038,0.04,1.07),"signal").rotation.y=i*0.22
			if furnished: block(fitting+Vector3(0,0.34,-0.45),Vector3(1.27,0.68,0.31),"signal")
		2:
			for i in 4:
				block(Vector3((-1 if i%2==0 else 1)*1.83,0.31,-2.1+i*0.89),Vector3(1.06,0.63,0.75),"rock")
			if furnished:
				for x in [-0.85,0.85]: block(fitting+Vector3(x,0.95,-1.21),Vector3(0.31,1.83,0.22),"gold").rotation.z=x*0.45
		3:
			block(Vector3(1.77,0.59,-1.77),Vector3(1.07,1.18,1.48),"basalt")
			oval(Vector3(1.77,1.21,-1.77),Vector3(0.65,0.27,0.65),"gold")
			block(Vector3(-1.76,0.51,-1.02),Vector3(1.17,1.03,1.72),"terracotta")
			if furnished: block(fitting+Vector3(0,0.55,-0.48),Vector3(0.97,1.10,0.64),"rival")
		4:
			for x in [-1.83,1.83]:
				for h in [0.26,0.94]:
					block(Vector3(x,h,-1.31),Vector3(0.95,0.40,2.41),"lichen")
					block(Vector3(x,h+0.21,-2.17),Vector3(0.91,0.27,0.49),"linen")
			if furnished: block(fitting+Vector3(0,0.51,-0.48),Vector3(1.10,1.02,0.34),"gold")
		5:
			block(Vector3(0,0.019,-1.43),Vector3(1.75,0.050,3.14),"water")
			for x in [-0.84,0.82]:
				block(Vector3(x,0.07,-1.43),Vector3(0.14,0.12,3.14),"rail")
			if furnished:
				for i in 6: block(Vector3(0,0.08,-2.91+i*0.48),Vector3(1.50,0.12,0.12),"gold")
				block(fitting+Vector3(0,0.49,-0.93),Vector3(0.36,0.98,0.42),"rock")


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
	piece.material_override = Look.plain(tone)
	add_child(piece)
	return piece
