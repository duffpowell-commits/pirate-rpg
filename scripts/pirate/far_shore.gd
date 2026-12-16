extends "res://scripts/pirate/nearwater_picture.gd"
## Eight physical shore sets, with important paths left open around the authored landmarks.

func _landmark(prop: Node3D, title: String) -> void:
	prop.name="ArrivalLandmark"
	prop.set_meta("name",title)


func _ready() -> void:
	match style:
		"moorglass":
			shore("lichen")
			_landmark(oval(Vector3(-3.0,1.24,-5.0),Vector3(3.6,2.48,3.6),"signal"),"mooring_lens")
			var lantern:=block(Vector3(-3.0,2.53,-5.0),Vector3(1.94,0.5,1.94),"rail")
			lantern.rotation.y=0.38
			for x in [-4.7,-1.3]:
				block(Vector3(x,1.8,-4.85),Vector3(0.31,3.6,0.45),"gold")
			block(Vector3(3.55,0.46,-4.25),Vector3(1.15,0.92,2.12),"linen")
			oval(Vector3(-5.2,0.32,-5.7),Vector3(0.62,0.32,0.58),"water")
		"spare_lantern":
			shore("terracotta")
			for x in [-5.1,5.2]:
				block(Vector3(x,2.07,-3.2),Vector3(0.24,4.14,0.24),"rail")
			_landmark(block(Vector3(0,3.68,-3.2),Vector3(10.2,0.08,0.09),"hair"),"laundry_pulley")
			for i in 7:
				var cloth:=block(Vector3(-4.2+i*1.4,2.86,-3.22),Vector3(1.12,1.61,0.09),"linen" if i%2==0 else "rival")
				cloth.rotation.y=sin(i)*0.32
			block(Vector3(5.0,0.12,-5.3),Vector3(0.74,0.22,0.64),"gold")
		"ashbell":
			shore("basalt")
			_landmark(block(Vector3(-4.68,1.79,-4.45),Vector3(2.65,3.58,3.18),"rock"),"kiln_toll")
			oval(Vector3(-3.3,1.5,-4.25),Vector3(0.38,1.95,1.82),"terracotta")
			for x in [-2.7,2.6]:
				block(Vector3(x,1.76,-6.8),Vector3(0.22,3.52,0.22),"rail")
			block(Vector3(0,3.50,-6.8),Vector3(5.55,0.3,0.34),"hair")
			oval(Vector3(-0.65,2.82,-6.8),Vector3(1.17,1.24,1.1),"gold")
			oval(Vector3(0.84,2.98,-6.8),Vector3(0.65,0.71,0.64),"rail")
			block(Vector3(-5.2,0.22,-5.4),Vector3(1.1,0.28,0.27),"gold")
		"hushcairn":
			shore("rock")
			_landmark(oval(Vector3(0,1.24,-6.56),Vector3(1.21,2.45,0.73),"linen"),"white_marker")
			for i in 7:
				var x:float=-5.5+i*1.83
				oval(Vector3(x,0.56+0.24*absf(sin(i)), -4.6),Vector3(0.56,1.43,0.37),"linen")
				block(Vector3(x,0.81,-4.38),Vector3(0.19,0.05,0.04),"signal")
			for x in [-5.3,5.4]:
				block(Vector3(x,0.67,-1.45),Vector3(2.12,0.76,1.35),"rail")
		"pigeon_ravel":
			shore("terracotta")
			_landmark(block(Vector3(-4.6,2.2,-5.7),Vector3(2.35,4.4,2.6),"rival"),"red_loft")
			block(Vector3(4.8,1.72,-5.78),Vector3(2.18,3.42,2.62),"rival")
			for x in [-4.54,4.81]:
				for j in 3:
					block(Vector3(x+0.64*(j-1),2.74,-4.35),Vector3(0.31,0.36,0.06),"hair")
			var line:=block(Vector3(0,3.1,-5.85),Vector3(9.8,0.08,0.09),"gold")
			line.rotation.z=-0.15
			block(Vector3(5.0,0.17,-6.2),Vector3(0.78,0.35,0.41),"rival")
		"silk_mud":
			shore("lichen")
			_landmark(block(Vector3(-4.3,1.12,-4.15),Vector3(2.72,2.24,1.84),"linen"),"cloth_rack")
			for z in [-0.4,-2.4,-4.4,-6.4]:
				block(Vector3(4.7,0.045,z),Vector3(6.8,0.09,0.92),"water")
			for i in range(4):
				block(Vector3(2.1,0.1,-0.7-1.36*i),Vector3(0.97,0.185,1.29),"hull")
			block(Vector3(-5.2,0.26,-6.0),Vector3(0.86,0.52,0.48),"terracotta")
		"black_salt":
			shore("basalt")
			for i in 9:
				block(Vector3(4.4,0.14+i*0.16,-7.7+i*0.33),Vector3(3.3,0.24+i*0.3,0.29),"rock")
			_landmark(block(Vector3(3.5,2.40,-7.85),Vector3(3.84,0.31,0.48),"linen"),"upper_white_rail")
			for x in [2.85,4.1,5.35]:
				block(Vector3(x,1.71,-7.48),Vector3(0.24,1.18,0.42),"linen")
			block(Vector3(5.0,0.10,-6.2),Vector3(0.54,0.18,0.81),"terracotta")
		"skelffin":
			shore("lichen")
			for x in [-5,-3,3,5]:
				var rib:=block(Vector3(x,1.37,-5),Vector3(0.3,2.75,0.42),"linen")
				rib.rotation.z=signf(x)*-0.32
			_landmark(block(Vector3(0,2.13,-7),Vector3(0.22,4.26,0.22),"rail"),"empty_berth_flag")
			block(Vector3(-0.82,3.74,-6.92),Vector3(1.56,0.63,0.11),"rival")
			for i in 6:
				block(Vector3(-3.65+i*1.44,0.38,-6.15),Vector3(0.67,0.32,0.7),"terracotta")
