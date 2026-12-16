extends RefCounted
## Core Nearwater shamelessly uses readable ship-relative directions; drawn UI and bot share it.
const Art = preload("res://scripts/pirate_assets.gd")
const SAVE_VERSION := 1
const PORTS := 4
const DOCK_DISTANCE := 4.0
const WALK_REACH := 2.1
const SEA_MESSAGE_LIMIT := 2.4
var data: Dictionary = Art.catalog().get("voyage",{}).get("nearwater",{})
var harbours: Array[Vector2] = []
var boat := Vector2(0,-1)
var yaw := PI
var speed := 0.0
var last_port := 0
var port := -1
var foot := Vector2(0,2.4)
var visited: Array[int] = []
var stories: Array[int] = [0,0,0,0]
var crew: Array[String] = []
var reputation := 0
var silver := 0
var transferred := 0
var class_choice := 0
var hull := 8
var max_hull := 8
var guns_wait := 0.0
var enemy_wait := 0.0
var battle := ""
var battle_hp := 0
var fleet_done := false
var monster_done := false
var target := Vector2.ZERO
var prize := false
var brace := false
var hold_upgraded := false
var line := ""
var line_left := 0.0


func _init() -> void:
	for harbour in data.get("ports",[]):
		harbours.append(point(harbour["at"]))


static func point(entry: Array) -> Vector2:
	return Vector2(float(entry[0]),float(entry[1]))


func open(role: int) -> void:
	class_choice = clampi(role,0,6)
	boat = harbours[0]+Vector2(0,-1.4)
	yaw = PI


func desired_port() -> int:
	for i in range(1,PORTS):
		if not visited.has(i) or stories[i]<3:
			return i
	return last_port


func port_data(which: int) -> Dictionary:
	return data["ports"][which]


func route_lock(which: int) -> String:
	if which<=0:
		return ""
	if which>1 and stories[which-1]<3:
		return "First finish the welcome at "+str(port_data(which-1)["name"])+"."
	if which==2 and not fleet_done:
		return str(data["notices"]["fleet_block"])
	if which==3 and not monster_done:
		return str(data["notices"]["wake_block"])
	return ""


func arrive(which: int) -> bool:
	if which<0 or which>=PORTS or port>=0 or battle!="" or boat.distance_to(harbours[which])>DOCK_DISTANCE or not route_lock(which).is_empty():
		return false
	port=which
	last_port=which
	foot=Vector2(0,2.4)
	speed=0
	if not visited.has(which):
		visited.append(which)
	notice(str(port_data(which)["entry"]))
	return true


func cast_off() -> bool:
	if port<0:
		return false
	var next := desired_port()
	var direction := (harbours[next]-harbours[port]).normalized()
	if direction.is_zero_approx():
		direction=Vector2(0,-1)
	boat=harbours[port]+direction*2.1
	yaw=atan2(direction.x,direction.y)
	port=-1
	speed=0
	notice("Push up to sail. Steer until your bow points toward the next harbour.")
	return true


func steer(dt: float, turn: float, throttle: float) -> void:
	if port>=0: return
	var elapsed := clampf(dt,0,0.085)
	line_left=maxf(0,line_left-elapsed)
	guns_wait=maxf(0,guns_wait-elapsed)
	yaw=wrapf(yaw+clampf(turn,-1,1)*elapsed*1.65,-PI,PI)
	var top := 7.4 if battle!="" else 10.6
	speed=move_toward(speed,clampf(throttle,-0.35,1)*top,elapsed*8.0)
	boat+=Vector2(sin(yaw),cos(yaw))*speed*elapsed
	boat=Vector2(clampf(boat.x,-48,48),clampf(boat.y,-106,13))
	if battle=="":
		if stories[1]>=3 and not fleet_done and boat.distance_to(point(data["fleet"]["at"]))<18:
			begin("fleet")
		elif stories[2]>=3 and not monster_done and boat.distance_to(point(data["monster"]["at"]))<18:
			begin("monster")
		return
	enemy_wait-=elapsed
	if enemy_wait<=0:
		enemy_wait+=float(data[battle]["cadence"])
		if boat.distance_to(target)<19:
			hull=maxi(0,hull-1)
			notice("A wave struck the hull." if battle=="monster" else "The cutter tore a plank.")
		if hull==0:
			battle=""
			boat=harbours[last_port]+Vector2(0,-1.4)
			hull=max_hull
			speed=0
			reputation-=1
			notice("Towed back to the last harbour. The crew patched the hull.")


func begin(kind: String) -> void:
	battle=kind
	target=point(data[kind]["at"])
	battle_hp=int(data[kind]["hp"])
	enemy_wait=float(data[kind]["cadence"])
	notice(str(data[kind]["label"]))


func aim_side() -> String:
	if battle=="" or boat.distance_to(target)>28.0 or boat.distance_to(target)<2.4:
		return ""
	var dir := (target-boat).normalized()
	var rx := Vector2(-cos(yaw),sin(yaw))
	var side := dir.dot(rx)
	if absf(side)<0.82:
		return ""
	return "starboard" if side>0 else "port"


func surfaced() -> bool:
	return battle!="monster" or enemy_wait>1.34


func fire(side: String) -> bool:
	if battle=="" or guns_wait>0 or side=="" or aim_side()!=side:
		return false
	guns_wait=0.86 if class_choice==1 else 1.03
	if not surfaced():
		notice("The shot crossed empty foam. Wait for the wake.")
		return false
	battle_hp-=1
	notice("Broadside struck the hull." if battle=="fleet" else "Broadside scattered the wake.")
	if battle_hp<=0:
		if battle=="fleet":
			fleet_done=true
			brace=true
			silver+=2
			notice(str(data["notices"]["fleet_win"]))
		else:
			monster_done=true
			notice(str(data["notices"]["wake_win"]))
		battle=""
	return true


func walk(dt: float, direction: Vector2) -> void:
	if port<0: return
	foot+=direction.limit_length()*4.4*clampf(dt,0,0.08)
	foot=Vector2(clampf(foot.x,-7.7,7.7),clampf(foot.y,-8.8,6.4))
	line_left=maxf(0,line_left-dt)


func marker() -> Vector2:
	if port<=0: return Vector2(0,-1)
	if stories[port]<3:
		return point(port_data(port)["spots"][stories[port]])
	if port==3 and not prize:
		return point(data["treasure"]["at"])
	return Vector2(0,4.9)


func in_reach(mark: Vector2) -> bool:
	return foot.distance_to(mark)<WALK_REACH


func story(beat: int, reply: String) -> bool:
	if port<=0 or beat!=stories[port] or beat>=3 or not in_reach(marker()):
		return false
	if (beat==0 and reply!="hear") or (beat==1 and reply!="find") or (beat==2 and reply not in ["share","keep"]):
		return false
	stories[port]+=1
	notice(str(port_data(port)["lines"][beat]))
	if beat==2:
		reputation+=1 if reply=="share" else -1
		if reply=="keep": silver+=2
		crew.append(str(port_data(port)["guest"]))
	return true


func upgrade_hold() -> bool:
	if port!=2 or stories[2]<3 or not brace or hold_upgraded:
		return false
	hold_upgraded=true
	max_hull=10
	hull=max_hull
	notice("The brace is fitted. Your hold and hull take two more points of strain.")
	return true


func dig() -> bool:
	if port!=3 or stories[3]<3 or prize or not in_reach(point(data["treasure"]["at"])):
		return false
	prize=true
	silver+=8
	notice(str(data["notices"]["treasure_found"]))
	return true


func complete() -> bool:
	return visited.size()==4 and stories[1]==3 and stories[2]==3 and stories[3]==3 and fleet_done and monster_done and prize and hold_upgraded


func notice(words: String) -> void:
	line=words
	line_left=7.5


func snapshot() -> Dictionary:
	return {"nearwater":SAVE_VERSION,"role":class_choice,"boat":[boat.x,boat.y],"foot":[foot.x,foot.y],
		"yaw":yaw,"speed":speed,"last_port":last_port,"port":port,"stories":stories.duplicate(),"visited":visited.duplicate(),
		"rep":reputation,"silver":silver,"transferred":transferred,"crew":crew.duplicate(),"hull":hull,"max_hull":max_hull,"guns_wait":guns_wait,"enemy_wait":enemy_wait,
		"battle":battle,"battle_hp":battle_hp,"target":[target.x,target.y],"fleet":fleet_done,"monster":monster_done,
		"brace":brace,"hold":hold_upgraded,"prize":prize,"line":line,"line_left":line_left}


func restore(raw: Variant) -> bool:
	if not raw is Dictionary or int(raw.get("nearwater",0))!=SAVE_VERSION:
		return false
	if raw.get("boat",[]).size()!=2 or raw.get("foot",[]).size()!=2 or raw.get("stories",[]).size()!=PORTS or raw.get("target",[]).size()!=2:
		return false
	port=clampi(int(raw.get("port",-1)),-1,3)
	last_port=clampi(int(raw.get("last_port",0)),0,3)
	class_choice=clampi(int(raw.get("role",0)),0,6)
	boat=point(raw["boat"])
	foot=point(raw["foot"])
	yaw=float(raw.get("yaw",PI))
	speed=float(raw.get("speed",0))
	for i in PORTS:
		stories[i]=clampi(int(raw["stories"][i]),0,3)
	visited.clear()
	for item in raw.get("visited",[]):
		var place:=int(item)
		if place>=0 and place<4 and not visited.has(place):
			visited.append(place)
	reputation=int(raw.get("rep",0))
	silver=int(raw.get("silver",0))
	transferred=int(raw.get("transferred",0))
	crew.clear()
	for member in raw.get("crew",[]):
		crew.append(str(member))
	hull=int(raw.get("hull",8))
	max_hull=int(raw.get("max_hull",8))
	guns_wait=float(raw.get("guns_wait",0))
	enemy_wait=float(raw.get("enemy_wait",0))
	battle=str(raw.get("battle",""))
	if battle not in ["","fleet","monster"]: battle=""
	battle_hp=int(raw.get("battle_hp",0))
	target=point(raw["target"])
	fleet_done=bool(raw.get("fleet",false))
	monster_done=bool(raw.get("monster",false))
	prize=bool(raw.get("prize",false))
	brace=bool(raw.get("brace",false))
	hold_upgraded=bool(raw.get("hold",false))
	line=str(raw.get("line",""))
	line_left=float(raw.get("line_left",0))
	return true
