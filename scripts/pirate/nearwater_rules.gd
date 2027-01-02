extends RefCounted
## Core Nearwater shamelessly uses readable ship-relative directions; drawn UI and bot share it.
const Art = preload("res://scripts/pirate_assets.gd")
const Voyage = preload("res://scripts/pirate/voyage.gd")
const Planks = preload("res://scripts/salt/planks.gd")
const SAVE_VERSION := 6
const PORTS := 12
const FIRST_REGION_END := 4
const DOCK_DISTANCE := 4.0
const WALK_REACH := 2.1
const SEA_MESSAGE_LIMIT := 2.4
## The choice card repeats this one, so a lost boarding is read there and not behind it.
const LOST_BOARDING := "You lost the sword fight. Their ship still can’t move, so you can choose again."
var data: Dictionary = Art.catalog().get("voyage",{}).get("nearwater",{})
var harbours: Array[Vector2] = []
var boat := Vector2(0,-1)
var yaw := PI
var speed := 0.0
var last_port := 0
var port := -1
var foot := Vector2(0,2.4)
var visited: Array[int] = []
var stories: Array[int] = [0,0,0,0,0,0,0,0,0,0,0,0]
var island_steps: Dictionary = {}
var shore_digs: Array[int] = []
var past_mates: Dictionary = {}
var crew_trust: Dictionary = {}
var mate := ""
var bounty := 0
var favours: Dictionary = {}
var shore_rolls: Dictionary = {}
var signature_rolls: Dictionary = {}
var chart_aids: Dictionary = {}
var fitting_guard := 0
var salt := RandomNumberGenerator.new()
var crew: Array[String] = []
var reputation := 0
var silver := 0
var transferred := 0
var paid := 0
var class_choice := 0
var origin_choice := 0
var hull := 8
var max_hull := 8
var guns_wait := 0.0
var enemy_wait := 0.0
var battle := ""
var capture := ""
var boarding := false
var board_state: Dictionary = {}
var hull_kind := 0
var owns_hulls: Array[int] = [0]
var upgrades: Array[int] = []
var contract := ""
var curse := ""
var cure_done: Array[String] = []
var contracts_done: Array[String] = []
var last_side := ""
var tide := 0.0
var clue_rubbed := false
var room := -1
var room_foot := Vector2(0,2.55)
var wave_wait := 0.0
var calm_left := 0.0
var calm_debt := false
var battle_hp := 0
var fleet_done := false
var monster_done := false
var target := Vector2.ZERO
var prize := false
var brace := false
var hold_upgraded := false
var line := ""
var line_left := 0.0
var joined: Dictionary = {}
var quarrels: Array[String] = []
var crew_news: Array[Dictionary] = []
var spoken_standing := ""
var foe_yaw := 0.0
var aim_spot := Vector2.ZERO
var volley_live := false
var volley_set := false

func _init() -> void:
	salt.randomize()
	for harbour in data.get("ports",[]):
		harbours.append(point(harbour["at"]))


static func point(entry: Array) -> Vector2:
	return Vector2(float(entry[0]),float(entry[1]))


func open(role: int, origin: int = 0, posted: int = 0) -> void:
	sync_bounty(posted)
	origin_choice=clampi(origin,0,4)
	class_choice = clampi(role,0,6)
	boat = harbours[0]+Vector2(0,-1.4)
	yaw = PI


## One price on one poster: the deck and the sea share it, and it only goes up.
func sync_bounty(posted: int) -> void:
	bounty=maxi(bounty,posted)


func standing() -> String:
	var mark:=int(data["standing"]["mark"])
	return "loved" if reputation>=mark else ("feared" if reputation<=-mark else "")


func standing_line() -> String:
	var name:=standing()
	return str(data["standing"]["plain"]) if name.is_empty() else str(data["standing"][name]["line"])


## Every change of name goes through here, so ports and crew always get to react to it.
func change_name(by: int) -> void:
	reputation+=by
	var now:=standing()
	if now!=spoken_standing:
		spoken_standing=now
		crew_news.append({"who":"","kind":"standing","line":str(data["standing"]["turn"][now])})
	crew_react()


## A captain with a name pays a different price for the same plank.
func price(base: int) -> int:
	var name:=standing()
	if base<=0 or name.is_empty(): return base
	return maxi(1,base+int(data["standing"][name]["price"]))


func earn_deed(deed: String) -> void:
	bounty+=int(data["bounty"][deed])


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
		return "You can’t land here yet. Finish helping the people at "+str(port_data(which-1)["name"])+" first."
	if which==4 and not complete(): return "You can’t land here yet. Fit the hull brace at Caulk Key and dig up the treasure at Three Pennies first."
	for id in data["watch"]:
		var watch: Dictionary=data["watch"][id]
		if int(watch["gate"])==which and not contracts_done.has(id): return str(watch["name"])+" is in the way. Beat it first."
	if which==2 and not fleet_done:
		return str(data["notices"]["fleet_block"])
	if which==3 and not monster_done:
		return str(data["notices"]["wake_block"])
	return ""


func arrive(which: int) -> bool:
	if which<0 or which>=PORTS or port>=0 or battle!="" or capture!="" or boat.distance_to(harbours[which])>DOCK_DISTANCE or not route_lock(which).is_empty():
		return false
	port=which
	last_port=which
	if upgrades.has(3): hull=mini(max_hull,hull+1)
	if which>=4: hull=maxi(hull,mini(max_hull,7))
	foot=Vector2(0,2.4)
	speed=0
	if not visited.has(which):
		visited.append(which)
	notice(str(port_data(which)["entry"]))
	crew_react()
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
	notice("Push up to sail. Push left or right to turn.")
	return true


func steer(dt: float, turn: float, throttle: float) -> void:
	if port>=0 or boarding or room>=0: return
	var elapsed := clampf(dt,0,0.085)
	line_left=maxf(0,line_left-elapsed)
	guns_wait=maxf(0,guns_wait-elapsed)
	tide=fmod(tide+elapsed,14.0)
	if capture!="":
		speed=0
		return
	var body: Dictionary = data["hulls"][hull_kind]
	var shore_weather := storm()
	calm_left=maxf(0,calm_left-elapsed)
	if shore_weather.is_empty(): calm_debt=false
	var weather: Dictionary={} if calm_left>0 else shore_weather
	var rocking := 0.79 if weather.get("kind","")=="gust" and not upgrades.has(1) else 1.0
	var controls := float(body["turn"]) * (0.63 if curse=="ebb_thread" else 1.0)*rocking
	yaw=wrapf(yaw+clampf(turn,-1,1)*elapsed*controls,-PI,PI)
	var top := float(body["speed"]) * (0.70 if battle!="" else 1.0)
	if curse=="wake_shadow": top=maxf(top-2.8,2.0)
	speed=move_toward(speed,clampf(throttle,-0.35,1)*top,elapsed*8.0)
	boat+=Vector2(sin(yaw),cos(yaw))*speed*elapsed
	if not weather.is_empty():
		boat+=point(weather["wind"])*elapsed*(0.48 if upgrades.has(1) else 1.0)
		if weather["kind"]=="swell" and absf(speed)>6.5 and not upgrades.has(5):
			wave_wait+=elapsed
			if wave_wait>=4.0:
				wave_wait=0
				hull=maxi(1,hull-1)
				notice("A big wave took 1 ship health. Slow down.")
		else: wave_wait=0
	else: wave_wait=0
	var bounds:Array=data["sea_bounds"]
	boat=Vector2(clampf(boat.x,float(bounds[0]),float(bounds[1])),clampf(boat.y,float(bounds[2]),float(bounds[3])))
	if battle=="":
		if stories[1]>=3 and not fleet_done and boat.distance_to(point(data["fleet"]["at"]))<18:
			begin("fleet")
		elif stories[2]>=3 and not monster_done and boat.distance_to(point(data["monster"]["at"]))<18:
			begin("monster")
		elif _local_watch()!="":
			begin(_local_watch())
		elif not contract.is_empty():
			var active: Dictionary = data["contracts"][contract]
			if active["category"] in ["ship","monster"] and boat.distance_to(point(active["at"]))<18:
				begin(contract)
		return
	_foe_sails(elapsed)
	enemy_wait-=elapsed
	if enemy_wait<=volley_warning() and not volley_set:
		# They lay the guns on where you will be if nothing changes. Turn, brake or make sail.
		volley_set=true
		volley_live=boat.distance_to(target)<float(opponent().get("reach",24.0))
		aim_spot=boat+Vector2(sin(yaw),cos(yaw))*speed*maxf(enemy_wait,0)
	if enemy_wait<=0:
		enemy_wait+=foe_cadence()
		volley_set=false
		if volley_live: _volley_lands()
		volley_live=false
		if hull==0:
			battle=""
			boat=harbours[last_port]+Vector2(0,-1.4)
			hull=max_hull
			speed=0
			notice("You lost that fight. You were towed back to the last harbour and your ship was repaired.")


func volley_warning() -> float:
	return 1.34 if battle=="monster" else float(data["sea_fight"]["warning"])


## Seconds of warning are on the clock and the guns are laid on aim_spot.
func volley_incoming() -> bool:
	return battle!="" and volley_set and volley_live


func _volley_lands() -> void:
	var rules:Dictionary=data["sea_fight"]
	if boat.distance_to(aim_spot)>float(rules["splash"]):
		notice("It came up behind you and missed." if seabeast() else "They missed. Their shots hit the water behind you.")
		return
	if fitting_guard>0:
		fitting_guard-=1
		notice("Your ship was protected from that hit.")
		return
	# A ship at rest is an easy mark.
	var planks:=int(rules["rest_planks"]) if absf(speed)<float(rules["rest_speed"]) else 1
	hull=maxi(0,hull-planks)
	if planks>1: notice("You were sitting still, so it hit hard. You lose %d ship health." % planks)
	else: notice("It hit you. You lose 1 ship health." if seabeast() else "They hit you. You lose 1 ship health.")


## Every foe holds the distance that suits it and circles there.
func _foe_sails(elapsed: float) -> void:
	var foe:=opponent()
	var gap:=boat-target
	var far:=gap.length()
	if far<0.1: return
	var toward:=gap/far
	var push:=clampf((far-float(foe.get("hold",13.0)))/4.0,-1.0,1.0)
	var course:=(toward*push+toward.orthogonal()*(1.0-0.55*absf(push))).limit_length()
	var bounds:Array=data["sea_bounds"]
	target+=course*float(foe.get("pace",2.5))*elapsed
	target=Vector2(clampf(target.x,float(bounds[0]),float(bounds[1])),clampf(target.y,float(bounds[2]),float(bounds[3])))
	if course.length()>0.05: foe_yaw=lerp_angle(foe_yaw,atan2(course.x,course.y),minf(elapsed*2.4,1.0))


func _local_watch() -> String:
	for id in data["watch"]:
		var w:Dictionary=data["watch"][id]
		var gate:=int(w["gate"])
		if stories[gate-1]>=3 and not contracts_done.has(id) and boat.distance_to(point(w["at"]))<19.0:
			return id
	return ""


func opponent(id: String = "") -> Dictionary:
	var which := battle if id.is_empty() else id
	if data["watch"].has(which): return data["watch"][which]
	if which in ["fleet","monster"]: return data[which]
	return data["contracts"].get(which,{})


## How many steps your bounty is past what this hunter was sent for. 0 is an ordinary crew.
func heat(id: String = "") -> int:
	var foe:=opponent(id)
	if not foe.has("expects"): return 0
	var over:=bounty-int(foe["expects"])
	var steps:=0
	for mark in data["bounty"]["heat_steps"]: steps+=int(over>=int(mark))
	return steps


func foe_plates(id: String = "") -> int:
	var foe:=opponent(id)
	var plates:=int(foe["hp"])+heat(id)
	var name:=standing()
	if not name.is_empty() and foe.has("side"): plates+=int(data["standing"][name][str(foe["side"])+"_plates"])
	return maxi(int(data["sea_fight"]["min_plates"]),plates)


func foe_cadence(id: String = "") -> float:
	return float(opponent(id)["cadence"])*(1.0-float(data["bounty"]["heat_cadence"])*heat(id))


## Who meets you on their deck, and how much extra guard your price has bought them.
func foe_captain() -> Dictionary:
	return {"style":str(opponent(capture).get("captain","watcher")),"guard":heat(capture)}


func begin(kind: String) -> void:
	var active := opponent(kind)
	battle=kind
	target=point(active["at"])
	battle_hp=foe_plates()
	enemy_wait=float(active.get("first",active["cadence"]))
	volley_set=false
	volley_live=false
	foe_yaw=atan2(boat.x-target.x,boat.y-target.y)
	last_side=""
	notice(str(active["label"]) if heat()==0 else "Your bounty brought a tougher enemy, with %d health. %s" % [battle_hp,active["label"]])


func seabeast() -> bool:
	return battle=="monster" or opponent().get("category","")=="monster"


func aim_side() -> String:
	if battle=="" or boat.distance_to(target)>float(data["sea_fight"]["gun_range"]) or boat.distance_to(target)<2.4:
		return ""
	var dir := (target-boat).normalized()
	var rx := Vector2(-cos(yaw),sin(yaw))
	var side := dir.dot(rx)
	if absf(side)<0.82:
		return ""
	return "starboard" if side>0 else "port"


func surfaced() -> bool:
	return battle!="monster" or enemy_wait>1.34


func vulnerability(side: String) -> String:
	if not surfaced(): return "It’s underwater. Wait for it to come up."
	var pattern: String = opponent().get("pattern","any")
	if pattern=="range_band" and (boat.distance_to(target)<8 or boat.distance_to(target)>20): return "That did nothing. Stay between 8 and 20 m away."
	if pattern=="far" and boat.distance_to(target)<13.0: return "That did nothing. Get more than 13 m away."
	if pattern=="near" and boat.distance_to(target)>14.0: return "That did nothing. Get within 14 m."
	if pattern=="alternate" and side==last_side: return "That did nothing. Fire from your other side."
	return ""


func fire(side: String) -> bool:
	if battle=="" or guns_wait>0 or side=="" or aim_side()!=side:
		return false
	guns_wait=(0.86 if class_choice==1 else 1.03)*float(data["hulls"][hull_kind]["guns"])*(0.85 if upgrades.has(4) else 1.0)+(0.28 if curse=="glass_debt" else 0.0)
	var block:=vulnerability(side)
	if not block.is_empty():
		notice(block)
		return false
	last_side=side
	battle_hp-=1
	notice("You hit it!" if seabeast() else "You hit them!")
	if battle_hp<=0:
		var old:=battle
		var beast:=seabeast()
		battle=""
		if beast:
			if old=="monster":
				monster_done=true
				earn_deed("monster")
				notice(str(data["notices"]["wake_win"]))
			elif not contracts_done.has(old):
				contracts_done.append(old)
				silver+=3+job_pay(old)
				earn_deed("monster")
				contract=""
				notice("You beat it, and find some silver in the water.")
		else:
			capture=old
			notice("Their ship can’t move. Choose what to do with it.")
	return true


func resolve_capture(method: String) -> bool:
	if capture.is_empty() or boarding or method not in ["sink","rob","board"]:
		return false
	if method=="board":
		boarding=true
		return true
	return finish_capture(method)


func end_boarding(won: bool) -> bool:
	if not boarding: return false
	boarding=false
	board_state.clear()
	if not won:
		notice(LOST_BOARDING)
		return false
	return finish_capture("board")


func finish_capture(method: String) -> bool:
	if capture.is_empty(): return false
	var won:=capture
	capture=""
	if won=="fleet":
		fleet_done=true
		brace=true
	else:
		contracts_done.append(won)
		if data["watch"].has(won): earn_deed("watch")
		silver+=job_pay(won)
		if contract==won: contract=""
	earn_deed(method)
	match method:
		"sink":
			change_name(-2)
			notice("Their ship sinks. People will fear you more.")
		"rob":
			var haul:=rob_haul()
			silver+=haul
			notice("You rob them and get %d silver." % haul)
		"board":
			silver+=4
			change_name(1)
			notice("You won the sword fight. You get 4 silver, and people respect it.")
	return true


func rob_haul() -> int:
	return 2+(int(data["standing"][standing()]["rob"]) if not standing().is_empty() else 0)


## Bigger jobs pay more, but the wharf only offers them to a captain with a price.
func job_pay(id: String) -> int:
	return int(data["contracts"].get(id,data["watch"].get(id,{})).get("pay",0))


func job_open(id: String) -> bool:
	return bounty>=int(data["contracts"].get(id,{}).get("fame",0))


func buy_hull(which: int) -> bool:
	if which<0 or which>=data["hulls"].size() or port<0 or battle!="" or capture!="" or boarding:
		return false
	var body: Dictionary = data["hulls"][which]
	if not owns_hulls.has(which):
		var cost:=price(int(body["cost"]))
		if ship_purse()<cost: return false
		paid+=cost
		owns_hulls.append(which)
	hull_kind=which
	max_hull=int(body["hp"])+(2 if hold_upgraded else 0)+(2 if upgrades.has(2) else 0)
	hull=max_hull
	return true


func fit_room(which: int) -> bool:
	if which<0 or which>=data["rooms"].size() or capture!="" or battle!="" or upgrades.has(which):
		return false
	var cost := price(int(data["rooms"][which]["cost"]))
	if ship_purse()<cost: return false
	paid+=cost
	upgrades.append(which)
	if which==2:
		max_hull+=2
		hull+=2
	return true


func accept_contract(id: String) -> bool:
	if battle!="" or capture!="" or boarding or not data["contracts"].has(id) or contracts_done.has(id) or cure_done.has(id):
		return false
	if not curse.is_empty() and data["contracts"][id]["category"]=="curse": return false
	if not job_open(id): return false
	contract=id
	clue_rubbed=false
	var kind: Dictionary = data["contracts"][id]
	if kind["category"]=="curse": curse=id
	notice(str(kind["label"]))
	return true


func cleanse_point() -> Vector2:
	return Vector2.ZERO if curse.is_empty() else point(data["contracts"][curse]["at"])


func cleanse() -> bool:
	if curse.is_empty() or boat.distance_to(cleanse_point())>DOCK_DISTANCE or absf(speed)>1.2 or battle!="":
		return false
	if curse=="wake_shadow" and absf(wrapf(yaw-PI,-PI,PI))>0.60: return false
	cure_done.append(curse)
	if contract==curse: contract=""
	curse=""
	silver+=2
	notice("The curse is broken. Your ship is back to normal. +2 silver.")
	return true


func hunt_point() -> Vector2:
	if contract.is_empty() or data["contracts"][contract]["category"]!="hunt": return Vector2.ZERO
	var hunt: Dictionary = data["contracts"][contract]
	return point(hunt["via"]) if hunt["pattern"]=="two" and not clue_rubbed else point(hunt["at"])


func recover_hunt() -> bool:
	if contract.is_empty() or data["contracts"][contract]["category"]!="hunt" or boat.distance_to(hunt_point())>DOCK_DISTANCE or absf(speed)>1.4:
		return false
	var hunt: Dictionary = data["contracts"][contract]
	match hunt["pattern"]:
		"north":
			if absf(wrapf(yaw-PI,-PI,PI))>0.68:
				notice("Turn your ship to point north first.")
				return false
		"tide":
			if tide>5.0:
				notice("Wait here until the tide is low.")
				return false
		"two":
			if not clue_rubbed:
				clue_rubbed=true
				notice("You found the clue. Now follow the compass to the second marker.")
				return true
	silver+=int(hunt["reward"])
	contracts_done.append(contract)
	contract=""
	notice("You found it! The silver is in your ship’s purse.")
	return true


func ship_purse() -> int:
	return maxi(0,silver-transferred-paid)


func knot_tide() -> bool:
	if class_choice!=3 or port>=0 or calm_debt or boarding or battle!="" or not capture.is_empty() or absf(speed)>3.5 or storm().is_empty(): return false
	calm_left=6.0
	calm_debt=true
	notice(str(data["rites"]["name"])+" · the water is calm for six seconds")
	return true


func storm() -> Dictionary:
	for cell: Dictionary in data["storms"]:
		if boat.distance_to(point(cell["at"]))<=float(cell["radius"]): return cell
	return {}


func take_room(index: int) -> bool:
	if index<0 or index>=data["rooms"].size() or battle!="" or capture!="" or boarding: return false
	room=index
	room_foot=Vector2(0,2.55)
	return true


func walk_room(dt: float, direction: Vector2) -> void:
	room_foot+=direction.limit_length()*clampf(dt,0.0,0.085)*3.6
	room_foot=Vector2(clampf(room_foot.x,-2.15,2.15),clampf(room_foot.y,-2.4,3.0))


func walk(dt: float, direction: Vector2) -> void:
	if port<0: return
	foot+=direction.limit_length()*4.4*clampf(dt,0,0.08)
	foot=_on_shore(Vector2(clampf(foot.x,-7.7,7.7),clampf(foot.y,-8.8,6.4)))
	line_left=maxf(0,line_left-dt)


## Tinwake Cut is the same carved quay the first chapter walks, so it has the same edges here.
func _on_shore(at: Vector2) -> Vector2:
	return Planks.keep(at,Art.catalog()["voyage"]["world"].get("port_walk",[])) if port==0 else at


func marker() -> Vector2:
	if port<=0: return Vector2(0,-1)
	if stories[port]<3:
		return point(port_data(port)["spots"][stories[port]])
	if can_dig_port():
		return point(port_data(port)["dig"]["at"])
	if port==3 and not prize:
		return point(data["treasure"]["at"])
	return Vector2(0,4.9)


func in_reach(mark: Vector2) -> bool:
	return foot.distance_to(mark)<WALK_REACH


func story(beat: int, reply: String) -> bool:
	if port<=0 or beat!=stories[port] or beat>=3 or not in_reach(marker()):
		return false
	var shore:=port_data(port)
	if beat==1 and shore.has("sequence"):
		var answers:Array=shore["sequence"]
		var picked:=int(island_steps.get(str(port),0))
		if picked>=answers.size() or reply!=answers[picked]:
			notice("That’s not the right one. Read the note again.")
			return false
		island_steps[str(port)]=picked+1
		if picked+1<answers.size(): return true
	elif (beat==0 and reply!="hear") or (beat==1 and reply!="find") or (beat==2 and reply not in ["share","keep"]):
		return false
	stories[port]+=1
	notice(str(shore["lines"][beat]))
	if beat==2:
		if reply=="keep": silver+=2
		var sailor:=str(shore.get("guest",""))
		if not sailor.is_empty() and not past_mates.has(sailor):
			crew.append(sailor)
			crew_trust[sailor]=0
			# They sign on knowing the captain you are today. Only a change from here costs you.
			joined[sailor]=reputation+(1 if reply=="share" else -1)
			if bounty>=int(mate_profile(sailor).get("fame",999999)):
				favours[sailor+"::seasoned"]=true
				_tell(sailor,"seasoned",str(data["drift"]["seasoned"]) % sailor)
		var posted:Dictionary=data["bounty"]
		bounty=maxi(bounty+int(posted["story"].get(str(port),posted["story_other"])),int(posted["floor"].get(str(port),0)))
		change_name(1 if reply=="share" else -1)
	return true


func choose_mate(who: String) -> bool:
	if who=="":
		mate=""
		return true
	if not crew.has(who) or past_mates.has(who): return false
	mate=who
	return true


func mate_profile(who: String) -> Dictionary:
	return data["mates"].get(who,{})


func mate_bonus(skill: String) -> int:
	if not crew.has(mate): return 0
	var details:=mate_profile(mate)
	return mate_worth(mate) if details.get("skill","") == skill else 0


func mate_worth(who: String) -> int:
	return int(mate_profile(who).get("bonus",0))+int(favours.has(who+"::seasoned"))


## How far your name has moved against this mate since they signed on, less the trust you earned.
func drift(who: String) -> int:
	return int(mate_profile(who).get("lean",0))*(int(joined.get(who,0))-reputation)-int(data["drift"]["trust"])*int(crew_trust.get(who,0))


## First they argue. If it gets worse and nobody settled it, they go, and the hard ones turn on you.
func crew_react() -> void:
	for who in crew.duplicate():
		var gap:=drift(who)
		if gap>=int(data["drift"]["leave"]) and quarrels.has(who):
			lose_mate(who,"turned" if int(mate_profile(who).get("lean",0))<0 else "conflict")
		elif gap>=int(data["drift"]["argue"]) and not quarrels.has(who):
			quarrels.append(who)
			_tell(who,"argue",str(mate_profile(who).get("argues",data["drift"]["warn"] % who)))
		elif gap<int(data["drift"]["argue"]):
			quarrels.erase(who)


func _tell(who: String, kind: String, words: String) -> void:
	crew_news.append({"who":who,"kind":kind,"line":words})


func can_hear_out(who: String) -> bool:
	return crew.has(who) and quarrels.has(who) and not favours.has(who+"::crew")


## "crew" hears a mate out, once each. "fleet" overrules them, and they walk.
func support_mate(who:String, decision:String) -> bool:
	if not crew.has(who) or battle!="" or decision not in ["crew","fleet"]: return false
	if decision=="fleet": return lose_mate(who,"conflict")
	if not can_hear_out(who): return false
	crew_trust[who]=int(crew_trust.get(who,0))+1
	favours[who+"::crew"]=true
	if drift(who)<int(data["drift"]["argue"]): quarrels.erase(who)
	notice(str(data["drift"]["heard"]) % who)
	return true


func lose_mate(who:String, reason:String) -> bool:
	if not crew.has(who) or reason not in ["release","conflict","turned"]: return false
	var profile:=mate_profile(who)
	past_mates[who]={"reason":reason,"line":profile["fate_ashore"] if reason=="release" else profile["leaves"]}
	crew.erase(who)
	quarrels.erase(who)
	if mate==who: mate=""
	var after:=str(data["drift"]["left"]) % who
	if reason=="turned":
		var stolen:=mini(int(data["drift"]["theft"]),ship_purse())
		paid+=stolen
		bounty+=int(data["drift"]["theft_bounty"])
		after=str(data["drift"]["turned"]) % [who,stolen]
	if reason!="release": _tell(who,reason,"“%s” %s" % [profile["leaves"],after])
	notice(str(past_mates[who]["line"]))
	return true


func travel_to(which: int) -> bool:
	if port<0 or room>=0 or which==port or not visited.has(which) or battle!="" or capture!="": return false
	var saved:=port
	var prior_boat:=boat
	port=-1
	boat=harbours[which]+Vector2(0,-2)
	if arrive(which): return true
	port=saved
	boat=prior_boat
	return false


func can_dig_port() -> bool:
	return port>=4 and stories[port]>=3 and port_data(port).has("dig") and not shore_digs.has(port)


func dig_far() -> bool:
	if not can_dig_port() or not in_reach(point(port_data(port)["dig"]["at"])): return false
	shore_digs.append(port)
	silver+=int(port_data(port)["dig"]["reward"])
	notice("You dug up the treasure. The silver is in your ship’s purse.")
	return true


static func winning_pairs(need:int, bonus:int) -> int:
	var count:=0
	for a in range(1,7):
		for b in range(1,7): count+=int(a+b+bonus>=need)
	return count


func faction_reaction() -> Dictionary:
	if port<1: return {}
	for row in data.get("factions",[]):
		if int(row["origin"])!=origin_choice: continue
		for candidate in row["ports"]:
			if int(candidate)==port: return row
	return {}


## What sort of deal a port offers goes by the person you meet there. The first screens ask this too.
static func deal_kind(book:Dictionary, which:int) -> String:
	return str(book["mates"].get(str(book["ports"][which].get("guest","")),{}).get("skill","talk"))


static func deal_stat(kind:String) -> int:
	return int({"climb":1,"talk":3,"sneak":1,"fight":0}.get(kind,3))


func shore_facts(stats:Array) -> Dictionary:
	var reaction:=faction_reaction()
	if (port<4 and reaction.is_empty()) or room>=0 or not in_reach(Vector2.ZERO) or stats.size()<6 or shore_rolls.has(str(port)): return {}
	var kind:=deal_kind(data,port)
	var stat:=deal_stat(kind)
	var delta:=int(reaction.get("delta",0))
	var name:=standing()
	var known:=int(data["standing"][name]["parley"].get(kind,0)) if not name.is_empty() else 0
	var target:=9+(port%3)+delta+known
	var own:=int(stats[stat])
	var help:=mate_bonus(kind)
	var price:=mini(2,ship_purse())
	return {"kind":kind,"stat":stat,"bonus":own,"crew":help,"target":target,"pairs":winning_pairs(target,own+help),"cost":price,"origin_effect":delta,"standing_effect":known,"faction":reaction.get("line","")}


func roll_shore(stats:Array) -> Dictionary:
	var shown:=shore_facts(stats)
	if shown.is_empty(): return {}
	var a:=salt.randi_range(1,6)
	var b:=salt.randi_range(1,6)
	var total:=a+b+int(shown["bonus"])+int(shown["crew"])
	var passed:=total>=int(shown["target"])
	var cost:=0 if passed else int(shown["cost"])
	var paid_result:Dictionary={"dice":[a,b],"total":total,"target":shown["target"],"passed":passed,"cost":cost}
	shore_rolls[str(port)]=paid_result
	paid+=cost
	if passed:
		silver+=3
		earn_deed("parley")
	return paid_result


func signature_here() -> Dictionary:
	if port<=0 or room>=0 or not data.has("signatures"): return {}
	for card in data["signatures"][class_choice]:
		if int(card["port"])==port and not signature_rolls.has(str(card["id"])): return card
	return {}


func signature_facts(stats:Array) -> Dictionary:
	var d:=signature_here()
	if d.is_empty() or stats.size()<6 or not in_reach(point(d["at"])): return {}
	var stat:=int(d["stat"])
	var own:=int(stats[stat])
	var assist:=mate_bonus(str(d["kind"]))
	return {"id":d["id"],"name":d["name"],"kind":d["kind"],"line":d["line"],"stat":stat,"bonus":own,
		"crew":assist,"target":d["target"],"pairs":winning_pairs(int(d["target"]),own+assist),"cost":mini(1,ship_purse()),"effect":d["effect"]}


func roll_signature(stats:Array) -> Dictionary:
	var shown:=signature_facts(stats)
	if shown.is_empty(): return {}
	var result:=Voyage.sample_check(shown,salt)
	result["cost"]=0 if result["passed"] else int(shown["cost"])
	paid+=int(result["cost"])
	signature_rolls[str(shown["id"])]=result.duplicate(true)
	if result["passed"]:
		match shown["effect"]:
			"coin": silver+=3
			"repair": hull=mini(hull+2,max_hull)
			"guard": fitting_guard=mini(fitting_guard+1,2)
			"clue": chart_aids[str(port)]=str(shown["name"])
			"love": change_name(1)
			"fear": change_name(-1)
			"bounty": bounty+=25
			"crew":
				if crew.has(mate): crew_trust[mate]=int(crew_trust.get(mate,0))+1
				else: silver+=1
		notice(str(data["signature_effects"][shown["effect"]]))
	return result


func world_complete() -> bool:
	if not complete() or visited.size()!=PORTS: return false
	for i in range(FIRST_REGION_END,PORTS):
		if stories[i]<3: return false
	for id in data["watch"]:
		if not contracts_done.has(id): return false
	return true


func upgrade_hold() -> bool:
	if port!=2 or stories[2]<3 or not brace or hold_upgraded:
		return false
	hold_upgraded=true
	max_hull=int(data["hulls"][hull_kind]["hp"])+2+(2 if upgrades.has(2) else 0)
	hull=max_hull
	notice("The brace is on. Your ship has 2 more health.")
	return true


func dig() -> bool:
	if port!=3 or stories[3]<3 or prize or not in_reach(point(data["treasure"]["at"])):
		return false
	prize=true
	silver+=8
	notice(str(data["notices"]["treasure_found"]))
	return true


func complete() -> bool:
	return visited.has(0) and visited.has(1) and visited.has(2) and visited.has(3) and stories[1]==3 and stories[2]==3 and stories[3]==3 and fleet_done and monster_done and prize and hold_upgraded


func notice(words: String) -> void:
	line=words
	line_left=7.5


func snapshot() -> Dictionary:
	return {"nearwater":SAVE_VERSION,"role":class_choice,"origin":origin_choice,"boat":[boat.x,boat.y],"foot":[foot.x,foot.y],
		"yaw":yaw,"speed":speed,"last_port":last_port,"port":port,"stories":stories.duplicate(),"visited":visited.duplicate(),
		"signature_rolls":signature_rolls.duplicate(true),"chart_aids":chart_aids.duplicate(true),"fitting_guard":fitting_guard,"bounty":bounty,"shore_rolls":shore_rolls.duplicate(true),"shore_rng":str(salt.state),"island_steps":island_steps.duplicate(true),"shore_digs":shore_digs.duplicate(),"past_mates":past_mates.duplicate(true),"crew_trust":crew_trust.duplicate(true),"active_mate":mate,"favours":favours.duplicate(true),
		"rep":reputation,"silver":silver,"transferred":transferred,"paid":paid,"crew":crew.duplicate(),"hull":hull,"max_hull":max_hull,"guns_wait":guns_wait,"enemy_wait":enemy_wait,
		"joined":joined.duplicate(),"quarrels":quarrels.duplicate(),"crew_news":crew_news.duplicate(true),"spoken_standing":spoken_standing,
		"foe_yaw":foe_yaw,"aim_spot":[aim_spot.x,aim_spot.y],"volley_live":volley_live,"volley_set":volley_set,
		"battle":battle,"battle_hp":battle_hp,"target":[target.x,target.y],"fleet":fleet_done,"monster":monster_done,
		"capture":capture,"boarding":boarding,"board_state":board_state.duplicate(true),"room":room,"room_foot":[room_foot.x,room_foot.y],"wave_wait":wave_wait,"calm_time":calm_left,"calm_debt":calm_debt,"hull_kind":hull_kind,
		"hull_owned":owns_hulls.duplicate(),"upgrades":upgrades.duplicate(),"contract":contract,"curse":curse,"cured":cure_done.duplicate(),
		"contracts_done":contracts_done.duplicate(),"last_side":last_side,"tide":tide,"rubbing":clue_rubbed,
		"brace":brace,"hold":hold_upgraded,"prize":prize,"line":line,"line_left":line_left}


func restore(raw: Variant) -> bool:
	if not raw is Dictionary or int(raw.get("nearwater",0)) not in [1,2,3,4,5,SAVE_VERSION]:
		return false
	if raw.get("boat",[]).size()!=2 or raw.get("foot",[]).size()!=2 or raw.get("stories",[]).size() not in [FIRST_REGION_END,PORTS] or raw.get("target",[]).size()!=2:
		return false
	port=clampi(int(raw.get("port",-1)),-1,PORTS-1)
	last_port=clampi(int(raw.get("last_port",0)),0,PORTS-1)
	class_choice=clampi(int(raw.get("role",0)),0,6)
	origin_choice=clampi(int(raw.get("origin",0)),0,4)
	boat=point(raw["boat"])
	foot=_on_shore(point(raw["foot"]))
	yaw=float(raw.get("yaw",PI))
	speed=float(raw.get("speed",0))
	for i in PORTS:
		stories[i]=clampi(int(raw["stories"][i]),0,3) if i<raw["stories"].size() else 0
	visited.clear()
	for item in raw.get("visited",[]):
		var place:=int(item)
		if place>=0 and place<PORTS and not visited.has(place):
			visited.append(place)
	reputation=int(raw.get("rep",0))
	bounty=int(raw.get("bounty",0))
	# Versions 1 and 2 kept no price at sea, but a finished chapter had earned its poster.
	for chapter in data["bounty"]["floor"]:
		if stories[int(chapter)]>=3: bounty=maxi(bounty,int(data["bounty"]["floor"][chapter]))
	shore_rolls=raw.get("shore_rolls",{})
	signature_rolls=raw.get("signature_rolls",{})
	chart_aids=raw.get("chart_aids",{})
	fitting_guard=clampi(int(raw.get("fitting_guard",0)),0,2)
	var rng_state:=str(raw.get("shore_rng",""))
	if rng_state.is_valid_int(): salt.state=int(rng_state)
	island_steps=raw.get("island_steps",{})
	past_mates=raw.get("past_mates",{})
	crew_trust=raw.get("crew_trust",{})
	favours=raw.get("favours",{})
	mate=str(raw.get("active_mate",""))
	shore_digs.clear()
	for dug in raw.get("shore_digs",[]): shore_digs.append(int(dug))
	silver=int(raw.get("silver",0))
	transferred=int(raw.get("transferred",0))
	paid=maxi(0,int(raw.get("paid",0)))
	crew.clear()
	for member in raw.get("crew",[]):
		crew.append(str(member))
	hull=int(raw.get("hull",8))
	max_hull=int(raw.get("max_hull",8))
	guns_wait=float(raw.get("guns_wait",0))
	enemy_wait=float(raw.get("enemy_wait",0))
	battle=str(raw.get("battle",""))
	if battle not in ["","fleet","monster"] and not data["contracts"].has(battle) and not data["watch"].has(battle): battle=""
	capture=str(raw.get("capture",""))
	boarding=bool(raw.get("boarding",false))
	board_state=raw.get("board_state",{})
	room=clampi(int(raw.get("room",-1)),-1,5)
	room_foot=point(raw.get("room_foot",[0,2.55]))
	wave_wait=float(raw.get("wave_wait",0))
	calm_left=float(raw.get("calm_time",0))
	calm_debt=bool(raw.get("calm_debt",false))
	hull_kind=clampi(int(raw.get("hull_kind",0)),0,2)
	owns_hulls.clear()
	for owned in raw.get("hull_owned",[0]): owns_hulls.append(int(owned))
	upgrades.clear()
	for fitting in raw.get("upgrades",[]): upgrades.append(int(fitting))
	contract=str(raw.get("contract",""))
	if not data["contracts"].has(contract): contract=""
	curse=str(raw.get("curse",""))
	if not data["contracts"].has(curse): curse=""
	cure_done.clear()
	for cleared in raw.get("cured",[]): cure_done.append(str(cleared))
	contracts_done.clear()
	for cleared in raw.get("contracts_done",[]): contracts_done.append(str(cleared))
	last_side=str(raw.get("last_side",""))
	tide=float(raw.get("tide",0))
	clue_rubbed=bool(raw.get("rubbing",false))
	battle_hp=int(raw.get("battle_hp",0))
	target=point(raw["target"])
	fleet_done=bool(raw.get("fleet",false))
	monster_done=bool(raw.get("monster",false))
	prize=bool(raw.get("prize",false))
	brace=bool(raw.get("brace",false))
	hold_upgraded=bool(raw.get("hold",false))
	line=str(raw.get("line",""))
	line_left=float(raw.get("line_left",0))
	foe_yaw=float(raw.get("foe_yaw",0))
	aim_spot=point(raw.get("aim_spot",[0,0]))
	volley_live=bool(raw.get("volley_live",false))
	volley_set=bool(raw.get("volley_set",false))
	joined.clear()
	quarrels.clear()
	crew_news.clear()
	# Saves from before version 6 never recorded this: nobody holds the past against you.
	for who in crew: joined[who]=int(raw.get("joined",{}).get(who,reputation))
	for who in raw.get("quarrels",[]):
		if crew.has(str(who)): quarrels.append(str(who))
	for row in raw.get("crew_news",[]):
		if row is Dictionary and row.has("line") and row.has("who") and row.has("kind"): crew_news.append(row)
	spoken_standing=str(raw.get("spoken_standing",standing()))
	return true
