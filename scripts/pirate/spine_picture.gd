extends Node3D
## Replace any packed scene in the catalogue to change a staging piece without editing the voyage.
const Art = preload("res://scripts/pirate_assets.gd")
const Look = preload("res://scripts/salt/look.gd")
@export_enum("port","deck","sailor","marker") var kind := "port"
var blade: Node3D


func _ready() -> void:
	match kind:
		"port": _port()
		"deck": _deck()
		"sailor": _sailor()
		"marker": _marker()


func _port() -> void:
	box(Vector3(0,-0.2,0), Vector3(23,0.4,28), "sand")
	box(Vector3(0,-0.5,-14), Vector3(90,0.3,14), "water")
	for i in range(-5,6):
		box(Vector3(i*2.0,0,-7.8),Vector3(1.85,0.12,4.2),"hull")
		box(Vector3(i*2.0,0.7,-10.1),Vector3(0.34,1.4,0.34),"rail")
	for x in [-8.6,8.6]:
		for z in [-3.6,2.4,7.0]:
			box(Vector3(x,1.5,z),Vector3(3.2,3.0,2.8),"rock")
			var canopy = box(Vector3(x,3.05,z),Vector3(3.9,0.23,3.35),"rail")
			canopy.rotation.z = deg_to_rad(signf(x)*12.0)
			box(Vector3(x-signf(x)*1.58,1.6,z),Vector3(0.03,0.7,1.12),"gold")
	for x in [-3.8,3.8]:
		box(Vector3(x,1.75,-5.8),Vector3(0.25,3.5,0.25),"rail")
	box(Vector3(0,3.5,-5.8),Vector3(8.0,0.25,0.25),"rail")
	for i in range(-4,5):
		var flag = box(Vector3(i*0.82,3.16,-5.8),Vector3(0.56,0.46,0.07),"sail" if i%2 else "rival")
		flag.rotation.z = 0.20 if i%2 else -0.14
	box(Vector3(-2.8,0.4,-1.3),Vector3(0.9,0.8,0.9),"hull")
	box(Vector3(2.7,0.4,-2.1),Vector3(0.9,0.8,0.9),"hull")


func _deck() -> void:
	box(Vector3(0,-1.38,0),Vector3(140,0.2,140),"water")
	box(Vector3(0,-0.84,0),Vector3(8.9,1.25,21.5),"rail")
	for i in range(-10,11):
		box(Vector3(0,-0.06,i),Vector3(8.65,0.22,0.97),"hull")
	for x in [-4.45,4.45]:
		box(Vector3(x,0.74,0),Vector3(0.2,0.17,21),"rail")
		for z in range(-10,11,2):
			box(Vector3(x,0.42,z),Vector3(0.20,0.84,0.20),"outline")
	for z in [-8.2]:
		box(Vector3(0,3.0,z),Vector3(0.40,6.0,0.40),"rail")
		var sail = box(Vector3(0,4.8,z-0.55),Vector3(5.8,2.15,0.17),"sail")
		sail.rotation.x = deg_to_rad(-9)
		box(Vector3(0,6.0,z-0.65),Vector3(6.4,0.18,0.18),"hull")
	for x in [-2.7,2.7]:
		box(Vector3(x,0.3,3.0),Vector3(1.03,0.7,1.26),"sand")


func _sailor() -> void:
	shape(CapsuleMesh.new(),Vector3(0,1.04,0),Vector3(0.68,0.78,0.47),"coat")
	shape(SphereMesh.new(),Vector3(0,1.64,0),Vector3(0.59,0.60,0.57),"face")
	shape(SphereMesh.new(),Vector3(0,1.84,-0.03),Vector3(0.83,0.21,0.67),"hair")
	shape(SphereMesh.new(),Vector3(0,1.95,-0.03),Vector3(0.65,0.31,0.51),"hair")
	for x in [-0.19,0.19]:
		shape(CapsuleMesh.new(),Vector3(x,0.42,0),Vector3(0.26,0.69,0.26),"rock")
		box(Vector3(x,0.10,0.06),Vector3(0.27,0.18,0.44),"hair")
		shape(CapsuleMesh.new(),Vector3(x*2.1,0.97,0),Vector3(0.23,0.61,0.23),"coat")
	shape(SphereMesh.new(),Vector3(-0.13,1.65,0.27),Vector3(0.065,0.065,0.03),"outline")
	shape(SphereMesh.new(),Vector3(0.13,1.65,0.27),Vector3(0.065,0.065,0.03),"outline")
	blade = box(Vector3(0.48,0.86,-0.26),Vector3(0.095,0.10,0.82),"sail")
	box(Vector3(0.48,0.86,0.11),Vector3(0.23,0.12,0.08),"gold")


func box(at: Vector3, extent: Vector3, tone: String) -> Node3D:
	return shape(BoxMesh.new(),at,extent,tone)


func shape(mesh: PrimitiveMesh, at: Vector3, extent: Vector3, tone: String) -> Node3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.scale = extent
	item.position = at
	item.material_override = Look.plain(tone)
	item.set_meta("tone",tone)
	add_child(item)
	return item


func _marker() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.84
	ring.outer_radius = 1.06
	var band := shape(ring,Vector3(0,0.095,0),Vector3.ONE,"gold") as MeshInstance3D
	# A mark has to read before anything carved does, so it keeps its own glow.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Art.color("gold")
	paint.emission_enabled = true
	paint.emission = Art.color("gold")
	paint.emission_energy_multiplier = 0.35
	band.material_override = paint
