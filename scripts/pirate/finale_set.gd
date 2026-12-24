extends "res://scripts/pirate/nearwater_picture.gd"

func _ready() -> void:
	block(Vector3(0,-0.61,0),Vector3(140,0.17,140),"water")
	for i in range(-8,7):
		block(Vector3(0,-0.13,float(i)),Vector3(10.2,0.27,0.96),"hull")
	for side in [-1,1]:
		for z in [-7.45,-4.6,-1.5,1.9,4.9]:
			block(Vector3(5.4*side,0.58,z),Vector3(0.27,1.15,0.28),"rail")
		block(Vector3(5.4*side,0.96,-0.96),Vector3(0.18,0.25,13.1),"rail")
	block(Vector3(0,1.18,-8.24),Vector3(10.2,2.36,0.22),"basalt")
	for x in [-4.6,4.6]:
		block(Vector3(x,2.2,-7.6),Vector3(0.38,4.38,0.38),"rival")
		oval(Vector3(x,4.4,-7.6),Vector3(0.46,0.55,0.47),"gold")
	block(Vector3(0,4.15,-7.6),Vector3(9.27,0.27,0.43),"hair")
	for i in 11:
		var tag:=block(Vector3(i*0.72-3.6,3.83,-7.6),Vector3(0.46,0.66,0.1),"linen" if i%3!=0 else "signal")
		tag.rotation.z=0.12*sin(i)
	block(Vector3(5.0,0.72,-2.65),Vector3(1.27,1.43,0.81),"signal")
	block(Vector3(-5.0,0.46,-3.46),Vector3(1.12,0.92,2.3),"rival")
	oval(Vector3(-4.65,0.29,0.0),Vector3(0.72,0.59,0.72),"gold")
