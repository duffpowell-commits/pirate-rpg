extends RefCounted
const Art=preload("res://scripts/pirate_assets.gd")
const Voyage=preload("res://scripts/pirate/voyage.gd")
const VERSION:=1
const MILESTONE_CREDITS:="three_waters_actual_navy_credits"

var storybook:Dictionary=Art.catalog()["voyage"].get("finale",{})
var stage:="unopened"
var route:=""
var navy_result:=""
var final_id:=""
var reputation:=0
var bounty:=0
var foot:=Vector2(0,3.9)
var rival_foot:=Vector2(0,-2.0)
var stage_step:=0
var trace:Array[String]=[]
var rosters:Dictionary={}
var crew_trust:Dictionary={}
var captain:Dictionary={}
var duel:=Voyage.new()


func begin(sea:RefCounted, captain_state:Dictionary) -> bool:
	if stage!="unopened" or sea.port!=11 or not sea.world_complete() or captain_state.is_empty():
		return false
	if not duel.restore(captain_state): return false
	captain=captain_state.duplicate(true)
	reputation=sea.reputation
	bounty=sea.bounty
	crew_trust=sea.crew_trust.duplicate(true)
	for sailor in sea.data["mates"]:
		var record:Dictionary=sea.data["mates"][sailor]
		if sea.past_mates.has(sailor):
			rosters[sailor]={"status":"departed","text":sea.past_mates[sailor]["line"]}
		elif sea.crew.has(sailor):
			rosters[sailor]={"status":"aboard","text":record["fate_aboard"]}
		else:
			rosters[sailor]={"status":"ashore","text":record["fate_ashore"]}
	stage="war_choice"
	trace.append("skelffin_last_watch")
	return true


func pick(which:String) -> bool:
	if stage!="war_choice" or not storybook["routes"].has(which): return false
	route=which
	stage="objectives"
	stage_step=0
	trace.append("choose_"+which)
	return true


func marker() -> Vector2:
	if stage!="objectives": return Vector2.ZERO
	var order:Array=storybook["routes"][route]["points"]
	var at:Array=order[stage_step]
	return Vector2(float(at[0]),float(at[1]))


func walk(dt:float, toward:Vector2) -> void:
	if stage not in ["objectives","duel"]: return
	foot+=toward.limit_length()*4.0*clampf(dt,0,0.08)
	foot=Vector2(clampf(foot.x,-4.4,4.4),clampf(foot.y,-6.9,4.9))


func current_action() -> String:
	if stage!="objectives": return ""
	return str(storybook["routes"][route]["actions"][stage_step])


func interact(action:String) -> bool:
	if stage!="objectives" or action!=current_action() or foot.distance_to(marker())>1.64:
		return false
	trace.append(action)
	stage_step+=1
	var acts:Array=storybook["routes"][route]["actions"]
	if stage_step<acts.size(): return true
	if route=="steel":
		duel=Voyage.new()
		if not duel.restore(captain): return false
		duel.step="challenge"
		duel.set_rival("high_seal")
		duel.act("challenge")
		rival_foot=Vector2(0,-5.9)
		stage="duel"
		trace.append("commodore_duel_live")
		return true
	return resolve()


func fight_tick(dt:float, distance:float) -> void:
	if stage!="duel": return
	duel.fight_tick(dt,distance)
	if duel.step=="challenge":
		stage="objectives"
		stage_step=storybook["routes"][route]["actions"].size()-1
		trace.append("duel_defeat_return_to_mark")


func parry() -> bool:
	return stage=="duel" and duel.parry()


func dodge() -> float:
	return duel.dodge() if stage=="duel" else 0.0


func strike(reach:float) -> bool:
	if stage!="duel": return false
	var hit:=duel.swing(reach)
	if duel.step=="charter": resolve()
	return hit


func trick(index:int) -> Dictionary:
	if stage!="duel": return {}
	var rolled:=duel.use_trick(index)
	if duel.step=="charter": resolve()
	return rolled


func resolve() -> bool:
	if route.is_empty() or not navy_result.is_empty(): return false
	var evidence:Array=storybook["routes"][route]["actions"]
	if stage_step<evidence.size(): return false
	for action in evidence:
		if not trace.has(action): return false
	if route=="steel" and (stage!="duel" or duel.step!="charter"): return false
	if route!="steel" and stage!="objectives": return false
	navy_result=str(storybook["routes"][route]["result"])
	trace.append("navy_resolved_"+navy_result)
	final_id=navy_result+("_feared" if reputation<0 else "_loved")
	if not storybook["ends"].has(final_id): return false
	stage="ending"
	bounty=maxi(1000,bounty)
	return true


func fates() -> Dictionary:
	if not stage in ["ending","final_credits"]: return {}
	var epilogue:Dictionary={}
	for name in rosters:
		var member:Dictionary=rosters[name]
		var line:=str(member["text"])
		if member["status"]=="aboard":
			match navy_result:
				"charter": line+=" A witness list names the people they answer to."
				"crossing": line+=" Their next watch runs the free channel."
				"yield": line+=" They carry testimony from the Commodore's pier."
		epilogue[name]=line
	return epilogue


func review_credits() -> bool:
	if stage!="ending" or navy_result.is_empty() or final_id.is_empty() or not trace.has("navy_resolved_"+navy_result): return false
	stage="final_credits"
	trace.append(MILESTONE_CREDITS)
	return true


func snapshot() -> Dictionary:
	return {"finale":VERSION,"stage":stage,"route":route,"navy":navy_result,"ending":final_id,"reputation":reputation,"bounty":bounty,
		"foot":[foot.x,foot.y],"rival_foot":[rival_foot.x,rival_foot.y],"stage_step":stage_step,"trace":trace.duplicate(),
		"rosters":rosters.duplicate(true),"trust":crew_trust.duplicate(true),"captain":captain.duplicate(true),"duel":duel.snapshot()}


func restore(raw:Variant) -> bool:
	if not raw is Dictionary or int(raw.get("finale",0))!=VERSION: return false
	var checked:=str(raw.get("stage",""))
	if checked not in ["war_choice","objectives","duel","ending","final_credits"]: return false
	stage=checked
	route=str(raw.get("route",""))
	if stage!="war_choice" and not storybook["routes"].has(route): return false
	captain=raw.get("captain",{})
	if not duel.restore(raw.get("duel",captain)): return false
	navy_result=str(raw.get("navy",""))
	final_id=str(raw.get("ending",""))
	reputation=int(raw.get("reputation",0))
	bounty=int(raw.get("bounty",0))
	var feet:Array=raw.get("foot",[0,3.9])
	foot=Vector2(float(feet[0]),float(feet[1]))
	var opponent_pos:Array=raw.get("rival_foot",[0,-2.0])
	rival_foot=Vector2(float(opponent_pos[0]),float(opponent_pos[1]))
	stage_step=int(raw.get("stage_step",0))
	if stage=="objectives" and (stage_step<0 or stage_step>=storybook["routes"][route]["actions"].size()): return false
	trace.clear()
	for row in raw.get("trace",[]): trace.append(str(row))
	rosters=raw.get("rosters",{})
	crew_trust=raw.get("trust",{})
	if stage in ["ending","final_credits"] and (not trace.has("navy_resolved_"+navy_result) or not storybook["ends"].has(final_id)): return false
	if stage=="final_credits" and not trace.has(MILESTONE_CREDITS): return false
	return true
