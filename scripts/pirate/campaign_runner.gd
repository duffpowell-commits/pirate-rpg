extends RefCounted
## The release gate uses the same public rules as the native controller, from a clean creator.
## There are no crafted saves, forced phase assignments or special late-game completion calls.
const Voyage=preload("res://scripts/pirate/voyage.gd")
const Sea=preload("res://scripts/pirate/nearwater_rules.gd")
const Finale=preload("res://scripts/pirate/finale_rules.gd")


func verify_full_campaign() -> Array:
	var records:Array=[]
	for attempt in range(20):
		records.append(play(7230+attempt,attempt%7,attempt%5,attempt%2==1,["words","water","steel"][attempt%3]))
	for class_id in range(7):
		records.append(play(8100+class_id,class_id,(class_id+2)%5,class_id%2==0,["steel","words","water"][class_id%3]))
	return records


func play(seed:int, role:int, origin:int, feared:bool, branch:String) -> Dictionary:
	var captain:=Voyage.new()
	var log:Dictionary={"seed":seed,"class":role,"origin":origin,"ports":[],"trace":[],"route":branch}
	var points:Array=[0,0,0,0,0,0]
	points[(role+2)%6]=2
	points[(origin+role+3)%6]+=1
	if not captain.create(origin,role,points,seed): return _failed(log,"creator")
	log["trace"].append("creator")
	if not captain.act("brief") or not captain.pick_check(["talk","sneak","climb"][seed%3],seed%2==0): return _failed(log,"first revealed odds")
	var facts:=captain.preview()
	var dice:=captain.roll()
	if facts.is_empty() or dice.get("dice",[]).size()!=2 or dice.get("target",-1)!=facts["target"]:
		return _failed(log,"first honest dice")
	log["trace"].append("opening_dice_shown")
	var rival:="watcher" if seed%2==0 else "breaker"
	if not captain.set_rival(rival) or not captain.act("challenge"): return _failed(log,"start actual quay swordfight")
	for clock in range(1800):
		if captain.step!="fight": break
		captain.fight_tick(1.0/60,1.07)
		if captain.sword_telegraph(): captain.parry()
		captain.swing(1.07)
	if captain.step!="charter" or not captain.act("charter") or not captain.act("cast_off"):
		return _failed(log,"earn the charter in the live rules")
	log["trace"].append("charter_earned")

	var sea:=Sea.new()
	sea.open(role,origin)
	if not sea.arrive(0): return _failed(log,"Tinwake mooring")
	log["ports"].append(str(sea.port_data(0)["name"]))
	for island in range(1,12):
		if not sea.cast_off() or not _sail(sea,island) or not sea.arrive(island):
			return _failed(log,"sail, clear blockade and land %d" % island)
		log["ports"].append(str(sea.port_data(island)["name"]))
		var place:=sea.port_data(island)
		for stage in range(3):
			if not _take_steps(sea): return _failed(log,"walk to scene %d:%d" % [island,stage])
			if stage==1 and place.has("sequence"):
				for action in place["sequence"]:
					if not sea.story(1,action): return _failed(log,"real physical objective %d:%s" % [island,action])
			else:
				var action: String="hear" if stage==0 else ("find" if stage==1 else ("keep" if feared else "share"))
				if not sea.story(stage,action): return _failed(log,"commit shore choice %d:%d" % [island,stage])
		if island==2:
			if not _walk_to(sea,Vector2(0,4.9)) or not sea.upgrade_hold(): return _failed(log,"physically fit the matching hull brace")
		if island==3:
			if not _walk_to(sea,Sea.point(sea.data["treasure"]["at"])) or not sea.dig(): return _failed(log,"actual original copper cache")
			log["trace"].append("nearwater_cutter_wake_brace_cache")
		if island==7:
			log["trace"].append("far_sound_rival_harbors")
		if island==11:
			log["trace"].append("morrow_navy_hunter_harbors")
	if not sea.world_complete() or sea.visited.size()!=12: return _failed(log,"full drawn-world gates")
	log["trace"].append("last_watch")
	var chapters:=Finale.new()
	if not chapters.begin(sea,captain.snapshot()) or not chapters.pick(branch): return _failed(log,"enter Last Watch legitimately")
	for action in chapters.storybook["routes"][branch]["actions"]:
		for clock in range(275):
			var gap:=chapters.marker()-chapters.foot
			if gap.length()<0.52: break
			chapters.walk(1.0/60,gap.normalized())
		if not chapters.interact(action): return _failed(log,"actual Navy action "+str(action))
		log["trace"].append(str(action))
	if branch=="steel":
		for clock in range(1900):
			if chapters.stage!="duel": break
			chapters.fight_tick(1.0/60,1.07)
			if chapters.duel.sword_telegraph(): chapters.parry()
			chapters.strike(1.07)
		log["trace"].append("live_navy_duel")
	if chapters.stage!="ending" or not chapters.review_credits() or chapters.stage!="final_credits" or not chapters.trace.has(Finale.MILESTONE_CREDITS):
		return _failed(log,"ordinary true ending and credits")
	log["navy"]=chapters.navy_result
	log["ending"]=chapters.final_id
	log["marker"]=Finale.MILESTONE_CREDITS
	log["fates"]=chapters.fates().size()
	log["ok"]=true
	print("PIRATE WHOLE CAMPAIGN · seed=%d · class=%d · origin=%d · navy=%s · ending=%s · marker=%s" % [seed,role,origin,log["navy"],log["ending"],log["marker"]])
	return log


func _take_steps(sea:Sea) -> bool:
	return _walk_to(sea,sea.marker())


func _walk_to(sea:Sea, goal:Vector2) -> bool:
	for frame in range(340):
		var distance:=goal-sea.foot
		if distance.length()<0.55: return true
		sea.walk(1.0/60,distance.normalized())
	return sea.in_reach(goal)


func _sail(sea:Sea,island:int) -> bool:
	for tick in range(4300):
		var near:=sea.harbours[island]-sea.boat
		if near.length()<2.6 and sea.battle=="" and sea.capture=="": return true
		if sea.capture!="":
			if not sea.resolve_capture("rob"): return false
		elif sea.battle!="":
			var angle:=atan2(sea.target.x-sea.boat.x,sea.target.y-sea.boat.y)
			var turn:=wrapf(angle-PI/2-sea.yaw,-PI,PI)
			sea.steer(1.0/60,clampf(turn*2,-1,1),0.0)
			if sea.surfaced(): sea.fire("port")
		else:
			var turn:=wrapf(atan2(near.x,near.y)-sea.yaw,-PI,PI)
			sea.steer(1.0/60,clampf(turn*2,-1,1),1.0 if absf(turn)<0.48 else 0.0)
	return false


func _failed(log:Dictionary, detail:String) -> Dictionary:
	log["ok"]=false
	log["at"]=detail
	return log
