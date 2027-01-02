extends Node3D
const Art = preload("res://scripts/pirate_assets.gd")
const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const Rules = preload("res://scripts/pirate/nearwater_rules.gd")
const StateFile = preload("res://scripts/save_game.gd")
const StuckSave = preload("res://scripts/pirate/stuck_save.gd")
const Finale = preload("res://scripts/pirate/finale.gd")
const Voyage = preload("res://scripts/pirate/voyage.gd")
const Stick = preload("res://scripts/pirate/spine_stick.gd")
const SafeFrame = preload("res://scripts/pirate/safe_frame.gd")
const Card = preload("res://scripts/pirate/card.gd")
const Big = preload("res://scripts/pirate/big.gd")
const Compass = preload("res://scripts/pirate/compass.gd")
const Round = preload("res://scripts/pirate/round.gd")
const Helm = preload("res://scripts/pirate/helm.gd")
const Score = preload("res://scripts/pirate/score.gd")
const Talk = preload("res://scripts/pirate/talk.gd")
const Deal = preload("res://scripts/pirate/deal.gd")
const Duel=preload("res://scripts/salt/duel.gd")
const Weather=preload("res://scripts/salt/weather.gd")
const Gunnery=preload("res://scripts/salt/gunnery.gd")
const OpenSea = preload("res://scripts/salt/open_sea.gd")
const Isle = preload("res://scripts/salt/isle.gd")
const Look=preload("res://scripts/salt/look.gd")
const PRIZE := {"sink":preload("res://assets/salt/ui/ui_icon_sinking.png"),"rob":preload("res://assets/salt/ui/ui_icon_sack.png"),"board":preload("res://assets/salt/ui/ui_icon_crossed.png")}
const SAVE := "user://pirate_nearwater_v1.json"
var logbook = Rules.new()
var camera: Camera3D
var realm: Node3D
var driver: Node3D
var target_model: Node3D
var open_sea: MeshInstance3D
var foe_draft := 0.0
var foe_plates_seen := 0               # so a monster flinches when a broadside goes home
var beaten: Node3D                     # a monster you beat, rolling over on its way down
var marker: Node3D
var guest: Node3D
var canvas: Control
var stick: Control
var place: Label
var task: Label
var aside: Label
var port_fire: Button
var starboard_fire: Button
var dock: Button
var action: Button
var boat_button: Button
var compass: Control
var slate: Control                     # the words at the top
var helm: Control                      # the same job as the compass, for a fight at sea
var score: Control                     # both sides' health, in a fight
var face: TextureRect                  # whoever is speaking in the words at the top
var dim: ColorRect
var panel: Control
var save_left := 1.0
var guns: Node3D                       # smoke, shot and spray while ships fight
var beast_turn:=0.0                    # 1 when a beast has its head round to you
var wreck_at:=Vector3.INF              # where the ship you chose to sink is going down
var beast_down:=false                  # your last shot beat what target_model shows
var laid:=false                        # their next volley is already in the air
var curtain:=0.0                       # seconds left to watch a sword fight that is already over
var last_battle := ""
var side_job: Node3D
var job_button: Button
var board := Voyage.new()
var board_enemy: Node3D
var bout: RefCounted
var sight:=Vector3.ZERO
var board_dodge := Vector3.ZERO
var board_swing: Button
var board_trick: Button
var board_guard: Button
var board_dash: Button
var pause := false
var sea_sights: Dictionary = {}
var shore_parley: Button
var captain_sheet:Array=[]
var signature_button:Button
var class_ring:Node3D
var splash_mark:Node3D


## Harbours walked so far, for the chart on the deck.
static func landed() -> Array:
	var file:=StateFile.new()
	file.path=SAVE
	var found: Array=file.read().get("visited",[]).map(func(p): return int(p))
	file.free()
	return found


static func wipe_new_voyage() -> void:
	Finale.wipe()
	var d:=StateFile.new()
	d.path=SAVE
	d.clear()
	d.free()


@onready var follow := preload("res://scripts/pirate/return_cut.gd").new()


func _ready() -> void:
	add_child(follow)
	var shelf:=StateFile.new()
	shelf.path=SAVE
	var raw:=shelf.read()
	shelf.free()
	var took:bool=logbook.restore(raw)
	if StuckSave.caught(self,SAVE,raw,took): return
	if not took:
		var role:=int(get_tree().root.get_meta("nearwater_role",0))
		logbook.open(role,int(get_tree().root.get_meta("nearwater_origin",0)))
		logbook.arrive(0)
	elif not raw.has("origin"):
		logbook.origin_choice=clampi(int(get_tree().root.get_meta("nearwater_origin",0)),0,4)
	logbook.sync_bounty(_posted_bounty())
	realm=Node3D.new()
	add_child(realm)
	camera=Camera3D.new()
	camera.fov=55
	camera.current=true
	camera.far=700.0                      # the painted sky sits 300 m out
	add_child(camera)
	var layer:=CanvasLayer.new()
	add_child(layer)
	canvas=SafeFrame.new()
	canvas.theme=UI.theme()
	layer.add_child(canvas)
	captain_sheet=_captain_stats()
	_scene()


func at(p: Vector2) -> Vector3:
	return Vector3(p.x,0,p.y)


func instantiate(key: String,p: Vector3, extras: Dictionary={}) -> Node3D:
	var packed:=Art.asset("models",key) as PackedScene
	var a: Node3D=packed.instantiate() if packed!=null else Node3D.new()
	for key_name in extras:
		if key_name in a: a.set(key_name,extras[key_name])
	realm.add_child(a)
	a.position=p
	return a


func _scene() -> void:
	curtain=0.0
	wreck_at=Vector3.INF
	for child in realm.get_children():
		realm.remove_child(child)
		child.queue_free()
	target_model=null
	beaten=null
	splash_mark=null
	side_job=null
	class_ring=null
	sea_sights.clear()
	board_enemy=null
	bout=null
	last_battle=""
	# The open water and the rooms below deck have no sheet of sea behind them; everywhere else does.
	var air:=Weather.new("storm" if logbook.boarding else "below" if logbook.room>=0 else "dawn",(logbook.boarding or logbook.port>=0) and logbook.room<0)
	realm.add_child(air)
	if logbook.boarding:
		_board_intro()
	elif logbook.room>=0:
		instantiate("nearwater_room",Vector3.ZERO,{"room_index":logbook.room,"furnished":logbook.upgrades.has(logbook.room)})
		driver=instantiate("voyage_hero",at(logbook.room_foot))
		_dress_captain()
		driver.rotation.y=PI
		marker=instantiate("voyage_marker",Vector3(0,0,-1.40))
	elif logbook.port<0:
		open_sea=OpenSea.new()
		realm.add_child(open_sea)
		guns=Gunnery.new()
		realm.add_child(guns)
		laid=false
		_sync_coasts()
		for storm: Dictionary in logbook.data["storms"]:
			for i in 4:
				var a:=i*TAU/4.0+0.38
				var crest:=instantiate("voyage_marker",at(Rules.point(storm["at"])+Vector2(sin(a),cos(a))*float(storm["radius"])))
				crest.scale=Vector3(1.26,0.44,1.26)
		var body: Dictionary=logbook.data["hulls"][logbook.hull_kind]
		driver=instantiate(body["art"],at(logbook.boat))
		driver.scale=Vector3.ONE*float(body["silhouette"])
		_ride()
		driver.rotation.y=logbook.yaw
		marker=null
		guest=null
	else:
		var world: Dictionary=logbook.port_data(logbook.port)
		var shore: Node3D=instantiate(str(world["art"]),Vector3.ZERO)
		if logbook.port>0: air.shine(Isle.sun(shore.style))
		driver=instantiate("voyage_hero",at(logbook.foot))
		_dress_captain()
		driver.rotation.y=PI
		marker=instantiate("voyage_marker",at(logbook.marker()))
		var rope:=instantiate("voyage_marker",Vector3(0,0.02,5.05))
		rope.scale=Vector3(0.7,0.4,0.7)
		guest=instantiate("voyage_hero",Vector3(0,0,-0.85)) if logbook.port>0 else null
		if guest!=null:
			guest.rotation.y=0.0
			var who:Dictionary=logbook.port_data(logbook.port)
			Duel.wear(guest,Duel.look_for(str(who.get("speaker",who.get("guest","")))))
		var opportunity:Dictionary=logbook.signature_here()
		if not opportunity.is_empty():
			class_ring=instantiate("voyage_marker",at(Rules.point(opportunity["at"])))
			class_ring.scale=Vector3(0.63,0.73,0.63)
	_camera(1.0)
	_hud()
	if not logbook.capture.is_empty() and not logbook.boarding: _capture_card()


func label(value: String, h: int, c: String="#fff0d0") -> Label:
	var l:=UI.label(value,h,Color(c))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l


func plate(pos: Vector2, extent: Vector2, opacity:float) -> PanelContainer:
	var pad:=PanelContainer.new()
	pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pad.add_theme_stylebox_override("panel",_plate_look(opacity))
	canvas.pin(pad,pos,extent)
	return pad


func _plate_look(opacity:float) -> StyleBox:
	if not UI.contrast(): return Board.cut("board",Vector2(20,15),opacity)
	var s:=StyleBoxFlat.new()
	s.bg_color=Color(0.09,0.08,0.14,opacity)
	s.border_color=Color("#b98f65")
	s.set_border_width_all(2)
	s.set_corner_radius_all(9)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=10
	s.content_margin_bottom=10
	return s


func button(value:String, at_screen:Vector2, extent:Vector2, action_cb:Callable) -> Button:
	var b:=Big.button(value,action_cb)
	canvas.pin(b,at_screen,extent)
	return b


func _hud() -> void:
	for c in canvas.get_children():
		canvas.remove_child(c)
		c.queue_free()
	panel=null
	dim=null
	var at_sea:bool=logbook.port<0 and logbook.room<0 and not logbook.boarding
	var header:=plate(Vector2(24,18),Vector2(724,120) if at_sea else Vector2(866,148),0.94)
	slate=header
	var across:=HBoxContainer.new()
	across.add_theme_constant_override("separation",16)
	header.add_child(across)
	var who:=_speaker()
	face=Art.picture("portraits",Talk.picture_of(who,""),Vector2(104,104))
	face.hide()
	across.add_child(face)
	var words:=VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	across.add_child(words)
	score=Score.new()
	score.hide()
	words.add_child(score)
	place=label("",22,"#edc589")
	task=label("",23)
	aside=label("",20,"#edc589")
	words.add_child(place)
	if at_sea:
		# Keep the destination above the steering hint. Let unusually long
		# jobs, storms and large text grow the board to fit.
		words.add_theme_constant_override("separation",1)
		for line in [place,task,aside]: line.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		place.add_theme_font_size_override("font_size",UI.font_size(20))
		task.add_theme_font_size_override("font_size",UI.font_size(19))
		aside.add_theme_font_size_override("font_size",UI.font_size(24))
		aside.add_theme_font_override("font",Big.heading())
		aside.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color("ffda94"))
		place.add_theme_color_override("font_color",UI.ink())
		words.add_child(aside)
		words.add_child(task)
	else:
		words.add_child(task)
		words.add_child(aside)
	shore_parley=null
	signature_button=null
	job_button=null
	port_fire=null
	starboard_fire=null
	dock=null
	helm=null
	action=null
	boat_button=null
	compass=Compass.new()
	canvas.pin(compass,Compass.PLACE,Compass.SIZE)
	if not logbook.boarding and logbook.room<0: Big.navigation(button("MAP",Vector2(924,18),Vector2(151,84),_world_chart))
	Big.navigation(button("MENU",Vector2(1105,18),Vector2(151,84),_menu))
	stick=Stick.new()
	canvas.pin(stick,Stick.PLACE,Stick.EXTENT)
	if logbook.boarding:
		board_guard=Round.make("PARRY","shield",_board_parry,"quick cut",126)
		board_dash=Round.make("DODGE","boot",_board_evade,"heavy blow",126)
		board_swing=Round.make("ATTACK","sword",_board_cut,"wait for it",168)
		board_trick=Round.make("TRICKS","spark",_board_tricks,"4 left",126)
		canvas.duel_pad(board_swing,board_guard,board_dash,board_trick)
	elif logbook.room>=0:
		action=_gold("BUILD IT",_room_fit)
		Big.explain(button("LEAVE THE ROOM",Vector2(900,460),Vector2(356,104),_room_leave),"Go back to your ship")
	elif logbook.port<0:
		# One gun each side of your ship, as they are on the water.
		helm=Helm.new()
		canvas.pin(helm,Helm.PLACE,Helm.SIZE)
		port_fire=Round.make("FIRE LEFT","cannon",func():_fire("port"),"",140)
		port_fire.mirrored=true
		starboard_fire=Round.make("FIRE RIGHT","cannon",func():_fire("starboard"),"",140)
		canvas.pin(port_fire,Vector2(786,536),Vector2(140,140))
		canvas.pin(starboard_fire,Vector2(1116,536),Vector2(140,140))
		canvas.on_touch([port_fire,starboard_fire])
		dock=Big.navigation(Big.main(button("LAND",Vector2(924,602),Vector2(332,96),_dock)))
		job_button=Big.navigation(button("SEA JOBS",Vector2(924,476),Vector2(332,96),_jobs))
	else:
		action=_gold("LOOK AROUND",_land)
		boat_button=button("LEAVE PORT",Vector2(900,460),Vector2(356,104),_cast)
		if logbook.port>=4 or not logbook.faction_reaction().is_empty():
			shore_parley=button("MAKE A DEAL",Vector2(642,594),Vector2(228,104),_show_shore_check)
		if logbook.port>0 and not logbook.signature_here().is_empty():
			signature_button=button("CLASS SKILL",Vector2(642,460),Vector2(228,104),_show_signature)
			Big.explain(signature_button,"Only a %s can do this" % str(Art.catalog()["voyage"]["classes"][logbook.class_choice]).to_lower())
	_update()


## The big gold button at the bottom right: the thing to do next.
func _gold(words:String, on_press:Callable) -> Button:
	var b:=Big.main(Big.button(words,on_press))
	canvas.pin(b,Vector2(900,594),Vector2(356,104))
	return b


## The harbour the story wants next. The rules won't open Far Sound until the first four islands are
## finished, so until then this sends you back for whatever is missing.
func _next_port() -> int:
	if logbook.world_complete(): return Rules.PORTS-1
	if logbook.stories[1]>=3 and logbook.stories[2]>=3 and logbook.stories[3]>=3 and not logbook.complete():
		if not logbook.hold_upgraded: return 2
		if not logbook.prize: return 3
	return logbook.desired_port()


## What to do next on foot: where it is, what it is, and how close is close enough. {} when there is nowhere to go.
## A dig is a riddle, so the compass leaves it to you, except the one the story needs and any you earned a clue to.
func _shore_goal() -> Dictionary:
	var id:int=logbook.port
	var d:Dictionary=logbook.port_data(id)
	if id>0 and logbook.stories[id]<3: return {"at":logbook.marker(),"what":str(d["labels"][logbook.stories[id]]),"reach":Rules.WALK_REACH}
	if id==2 and not logbook.hold_upgraded: return {"at":Vector2(0,4.9),"what":"Fit the hull brace","reach":Rules.WALK_REACH}
	if id==3 and not logbook.prize: return {"at":Rules.point(logbook.data["treasure"]["at"]),"what":"Dig up the treasure","reach":Rules.WALK_REACH}
	if logbook.can_dig_port() and logbook.chart_aids.has(str(id)): return {"at":Rules.point(d["dig"]["at"]),"what":"Dig up the treasure","reach":Rules.WALK_REACH}
	if logbook.world_complete() and id==Rules.PORTS-1: return {}
	return {"at":Vector2(0,5.05),"what":"Sail to %s" % logbook.port_data(_next_port())["name"],"reach":2.6}


## What to do next at sea, in the same shape: the foe, then a cure or a job you took, then the next harbour.
func _sea_goal() -> Dictionary:
	if not logbook.capture.is_empty(): return {}
	if logbook.battle!="": return {"at":logbook.target,"what":str(logbook.opponent()["name"]),"reach":0.0}
	var job:=_job_point()
	if not job.is_empty(): return {"at":job["at"],"what":str(job["name"]),"reach":Rules.DOCK_DISTANCE}
	var bar:=_in_the_way(_next_port())
	if not bar.is_empty(): return {"at":Rules.point(bar["at"]),"what":str(bar["name"]),"reach":0.0}
	return {"at":logbook.harbours[_next_port()],"what":str(logbook.port_data(_next_port())["name"]),"reach":Rules.DOCK_DISTANCE}


## The fight that has to be won before this harbour opens, or {}. The rules start it once you are near enough,
## so a captain who sails round it needs showing where it is, not that they have arrived.
func _in_the_way(which:int) -> Dictionary:
	if which==2 and not logbook.fleet_done: return logbook.data["fleet"]
	if which==3 and not logbook.monster_done: return logbook.data["monster"]
	for id in logbook.data["watch"]:
		if int(logbook.data["watch"][id]["gate"])==which and not logbook.contracts_done.has(id): return logbook.data["watch"][id]
	return {}


## A place on the water as you see it from behind your ship: up is dead ahead, right is to starboard.
func _bow_up(spot: Vector2) -> Vector2:
	var gap:Vector2=spot-logbook.boat
	var turn:=wrapf(atan2(gap.x,gap.y)-logbook.yaw,-PI,PI)
	return Vector2(-sin(turn),-cos(turn))*gap.length()


func _sea_destination() -> int:
	var pick:=0
	var best:=9999.0
	for i in logbook.harbours.size():
		var cost:float=logbook.boat.distance_to(logbook.harbours[i])
		if cost<best:
			best=cost
			pick=i
	return pick


## Who the words on this shore belong to.
func _speaker() -> String:
	if logbook.port<1: return ""
	var d:Dictionary=logbook.port_data(logbook.port)
	return str(d.get("speaker",d.get("guest","")))


## Both sides' health instead of the line about where you are.
func _tally(at_sea: bool, you: Array, them: Array) -> void:
	place.hide()
	score.show_as(at_sea,you,them)


func _update() -> void:
	if not (logbook.boarding or logbook.battle!="" or (curtain>0.0 and is_instance_valid(board_enemy))):
		score.hide()
		place.show()
	if is_instance_valid(helm) and logbook.battle=="": helm.rest()
	if curtain>0.0:                    # nothing left to do in this fight but watch it end
		if board!=null and is_instance_valid(board_enemy):
			place.text="YOUR HEALTH %d   ·   THEIR CAPTAIN 0" % board.vigour if board.step=="charter" else "YOUR HEALTH 0"
			var won:=board.step=="charter"
			_tally(false,["YOU",board.vigour if won else 0,maxi(6,score.you[2])],[score.them[0],0 if won else score.them[1],score.them[2]])
			task.text=board.exchange
			aside.text=""
			canvas.shout("")
			Big.rest([board_guard,board_dash,board_swing,board_trick])
		elif is_instance_valid(dock):  # a ship going down, theirs or yours
			compass.rest()
			canvas.shout("")
			job_button.hide()
			if wreck_at==Vector3.INF:  # yours. The rules have already repaired you, so the words wait for the harbour
				place.text="YOUR SHIP 0 / %d" % logbook.max_hull
				task.text=""
				aside.text=""
			Big.rest([port_fire,starboard_fire,dock])
		return
	if logbook.boarding:
		compass.rest()
		place.text="YOUR HEALTH %d   ·   THEIR CAPTAIN %d" % [board.vigour,board.rival_vigour]
		var captain:String=board.rival_profile()["name"]
		_tally(false,["YOU",board.vigour,maxi(7 if logbook.upgrades.has(0) else 6,board.vigour)],[captain.to_upper(),board.rival_vigour,maxi(int(board.rival_profile()["vigour"])+int(logbook.foe_captain()["guard"]),board.rival_vigour)])
		canvas.shout(board.cue())
		task.text=board.exchange if not board.exchange.is_empty() else "Attacks bounce off until you %s." % board.rival_profile()["teach"]
		var gap := driver.position.distance_to(board_enemy.position)
		aside.text=follow.instruction(board,gap)
		board_guard.disabled=not board.sword_telegraph() or board.answer_due()!="parry" or board.parry_wait>0
		board_dash.disabled=board.evade_wait>0
		board_swing.disabled=board.swing_wait>0 or board.closing>0
		board_trick.disabled=board.tricks_spent.size()>=4 or board.closing>0
		Big.explain(board_swing,follow.hint(board,gap))
		Big.explain(board_trick,"%d left" % (4-board.tricks_spent.size()))
		board_swing.lit=board.rival_open()
		board_guard.lit=not board_guard.disabled
		board_dash.lit=board.sword_telegraph() and board.answer_due()=="dodge"
		board_swing.wait(board.swing_wait)
		board_guard.wait(board.parry_wait)
		board_dash.wait(board.evade_wait)
		return
	if logbook.room>=0:
		var r: Dictionary=logbook.data["rooms"][logbook.room]
		var fitted: bool=logbook.upgrades.has(logbook.room)
		var cost:int=logbook.price(int(r["cost"]))
		var ring:Vector2=Vector2(0,-1.40)-logbook.room_foot
		place.text="%s   ·   You have %d silver" % [r["name"],logbook.ship_purse()]
		task.text=r["hint"]
		aside.text="Done! This room is finished." if fitted else "Goal: Walk to the gold ring to build the %s." % str(r["fitting"]).to_lower()
		if fitted: compass.rest()
		else: compass.aim("Build the "+str(r["fitting"]).to_lower(),ring,1.75)
		action.text="FINISHED" if fitted else "BUILD · %d SILVER" % cost
		action.disabled=fitted or ring.length()>1.75 or logbook.ship_purse()<cost
		Big.explain(action,"Already built" if fitted else ("You need %d more silver" % (cost-logbook.ship_purse()) if logbook.ship_purse()<cost else ("Walk to the gold ring" if ring.length()>1.75 else "Build it now")))
		return
	if logbook.port<0:
		var goal:=_sea_goal()
		if goal.is_empty(): compass.rest()
		else:
			var way:=_bow_up(goal["at"])
			if logbook.battle=="": compass.aim(goal["what"],way,goal["reach"])
			else:
				compass.rest()
				helm.aim(goal["what"],way,float(logbook.data["sea_fight"]["gun_range"]),logbook.aim_side(),not logbook.surfaced(),_bow_up(logbook.aim_spot) if logbook.volley_incoming() else Vector2.INF)
		var fighting:bool=logbook.battle!=""
		var side:String=logbook.aim_side()
		for pair in [[port_fire,"port"],[starboard_fire,"starboard"]]:
			pair[0].visible=fighting
			pair[0].disabled=side!=pair[1] or logbook.guns_wait>0 or not logbook.surfaced()
			Big.explain(pair[0],"loading" if logbook.guns_wait>0 else ("under water" if not logbook.surfaced() else ("fire!" if side==pair[1] else "not lined up")))
			pair[0].lit=fighting and not pair[0].disabled
			pair[0].wait(logbook.guns_wait)
		var close_int:=_sea_destination()
		var distance:float=logbook.boat.distance_to(logbook.harbours[close_int])
		var barred:String=logbook.route_lock(close_int) if distance<=Rules.DOCK_DISTANCE else ""
		dock.visible=not fighting
		dock.disabled=distance>Rules.DOCK_DISTANCE or not barred.is_empty() or fighting or not logbook.capture.is_empty()
		dock.text="LAND" if distance>Rules.DOCK_DISTANCE else "LAND "+str(logbook.port_data(close_int)["name"]).to_upper().split(" ")[0]
		Big.explain(dock,"Get close to a harbour first" if distance>Rules.DOCK_DISTANCE else ("Not yet" if dock.disabled else "Go ashore on this island"))
		var words:String=logbook.line if logbook.line_left>0 else ""
		if fighting:
			job_button.visible=false
			var foe: Dictionary=logbook.opponent()
			canvas.shout("%s · TURN OR BRAKE" % ("IT’S DIVING" if logbook.seabeast() else "INCOMING") if logbook.volley_incoming() else "")
			place.text="YOUR SHIP %d / %d   ·   %s %d / %d" % [logbook.hull,logbook.max_hull,str(foe["name"]).to_upper(),logbook.battle_hp,maxi(logbook.battle_hp,logbook.foe_plates())]
			_tally(true,["YOUR SHIP",logbook.hull,logbook.max_hull],[str(foe["name"]).to_upper(),logbook.battle_hp,maxi(logbook.battle_hp,logbook.foe_plates())])
			task.text=words if not words.is_empty() else str(foe["label"])
			# Once it's up, no line may still tell you to wait for it. The one below says what to do.
			if logbook.battle=="monster" and logbook.surfaced() and task.text.contains("Wait for it to come up"): task.text=""
			var gap:float=logbook.boat.distance_to(logbook.target)
			aside.text="It’s underwater. Wait for it to come up." if not logbook.surfaced() else ("Too far away. Get closer." if gap>float(logbook.data["sea_fight"]["gun_range"]) else \
				("Turn until it’s straight out to your left or right." if side=="" else "Lined up! Press FIRE %s." % ("LEFT" if side=="port" else "RIGHT")))
			return
		canvas.shout("")
		if not logbook.capture.is_empty():       # their ship is stopped; the card is up as soon as your last shot lands
			dock.disabled=true
			job_button.visible=false
			if place.text.is_empty(): place.text="YOUR SHIP %d / %d" % [logbook.hull,logbook.max_hull]
			task.text=words if panel==null else ""   # the card says it; behind the card it would be cut in half
			aside.text=""
			return
		var job:=_job_point()
		var storm: Dictionary=logbook.storm()
		var zone:int=int(logbook.port_data(_next_port()).get("region",0))
		place.text="%s   ·   Ship health %d / %d   ·   Silver %d" % [str(logbook.data["sectors"][zone]),logbook.hull,logbook.max_hull,logbook.ship_purse()]
		task.text=words if not words.is_empty() else (str(logbook.data["contracts"][logbook.curse if not logbook.curse.is_empty() else logbook.contract]["label"]) if not job.is_empty() else "Push up to sail. Steer left or right.")
		if not barred.is_empty(): aside.text=barred
		elif logbook.calm_left>0.0: aside.text="The water is calm for %.1f more seconds." % logbook.calm_left
		elif not storm.is_empty(): aside.text="Storm! "+str(storm["text"])
		elif not job.is_empty():
			var tide:=" The tide is %s." % ("low now" if logbook.tide<=5.0 else "high") if logbook.contract=="brine_packet" and logbook.curse.is_empty() else ""
			aside.text="Goal: %s %s. Follow the compass.%s" % [{"curse":"Break the curse:","hunt":"Find"}.get(str(job["category"]),"Go after"),job["name"],tide]
		else:
			var bar:=_in_the_way(_next_port())
			aside.text=("Goal: Sail to %s. Follow the compass." % logbook.port_data(_next_port())["name"]) if bar.is_empty() else "Goal: Beat %s to reach %s. Follow the compass." % [bar["name"],logbook.port_data(_next_port())["name"]]
		# This button only shows up when the spot you are on gives it something to do.
		var ready: bool=not job.is_empty() and str(job["verb"])!="SEA JOBS" and logbook.boat.distance_to(job["at"])<=Rules.DOCK_DISTANCE
		var calm: bool=not ready and not storm.is_empty() and logbook.class_choice==3 and not logbook.calm_debt
		job_button.visible=ready or calm
		job_button.text=str(job["verb"]) if ready else (str(logbook.data["rites"]["name"]) if calm else "SEA JOBS")
		Big.explain(job_button,("Stop the ship first" if absf(logbook.speed)>1.2 else "You’re in the right place") if ready else ("Slow down first" if absf(logbook.speed)>3.5 else "Six seconds of still water"))
		return
	var id:int=logbook.port
	var beat:int=logbook.stories[id]
	var port:Dictionary=logbook.port_data(id)
	var fame:String=logbook.standing()
	var next:=_shore_goal()
	place.text="%s   ·   Ship health %d / %d   ·   Silver %d   ·   Bounty %d%s" % [port["name"],logbook.hull,logbook.max_hull,logbook.ship_purse(),logbook.bounty,"" if fame.is_empty() else "   ·   "+fame.capitalize()]
	task.text=logbook.line if logbook.line_left>0 else str(port["entry"])
	# While somebody is speaking, their face and name stand beside the words.
	var speaking:bool=logbook.line_left>0 and logbook.line.contains("“") and port.get("lines",[]).has(logbook.line) and not _speaker().is_empty()
	face.visible=speaking and Talk.has_face(_speaker())
	if speaking: place.text=_speaker().to_upper()
	aside.text="You’ve finished here."
	var there:=false
	if next.is_empty(): compass.rest()
	else:
		var way:Vector2=next["at"]-logbook.foot
		there=way.length()<float(next["reach"])
		compass.aim(next["what"],way,next["reach"])
		aside.text="Goal: %s." % next["what"]
		if not there: aside.text+=" Follow the compass%s." % (" to the gold ring" if beat<3 or id==0 else "")
	var away:=str(logbook.port_data(_next_port())["name"])
	boat_button.disabled=logbook.foot.distance_to(Vector2(0,5.05))>2.6
	Big.explain(boat_button,"Your ship is at the dock ring" if boat_button.disabled else ("Go back to sea" if _next_port()==id else "Sail to "+away))
	action.visible=true
	# Worked out first and set once. A button switched off and on again drops the finger that is on it.
	var shut:=not there
	if id>0 and beat<3:
		action.text=str(port["labels"][beat]).to_upper()
		Big.explain(action,str(port["whys"][beat]))
	elif id==2 and not logbook.hold_upgraded:
		action.text="FIT THE HULL BRACE"
		Big.explain(action,"Your ship gets 2 more health")
	elif id==3 and not logbook.prize:
		action.text="DIG FOR TREASURE"
		Big.explain(action,"Dig right here" if there else "Get closer to the spot")
		task.text=logbook.line if logbook.line_left>0 else str(logbook.data["treasure"]["label"])
	elif logbook.can_dig_port():
		var on_it:bool=logbook.in_reach(Rules.point(port["dig"]["at"]))
		shut=not on_it
		action.text="DIG FOR TREASURE"
		Big.explain(action,"Dig right here" if on_it else "Follow the clue, if you like")
		task.text="There’s treasure here. "+str(port["dig"]["clue"])
	elif logbook.world_complete() and id==11:
		shut=false
		action.text="FACE THE NAVY"
		Big.explain(action,"Start the end of the story")
	elif logbook.complete() and id<4:
		shut=false
		action.text="FINISH THIS AREA"
		Big.explain(action,"See how you did")
	else: action.visible=false
	action.disabled=shut
	marker.position=at(logbook.marker())
	marker.visible=id!=0 and not (id==3 and beat>=3 and not logbook.prize) and not logbook.can_dig_port()
	# These two only show up where you can use them.
	if is_instance_valid(shore_parley):
		var deal:Dictionary=logbook.shore_facts(captain_sheet)
		shore_parley.visible=not deal.is_empty()
		shore_parley.disabled=deal.is_empty()
		if not deal.is_empty(): Big.explain(shore_parley,"%s: 3 silver" % Big.chance(deal))
	if is_instance_valid(signature_button):
		signature_button.disabled=logbook.signature_facts(captain_sheet).is_empty()
		signature_button.visible=not signature_button.disabled


func _physics_process(dt:float) -> void:
	# The hulls stop under a card, so the water they sit on stops with them.
	if is_instance_valid(open_sea): open_sea.still=panel!=null or pause
	if is_instance_valid(guns): guns.set_physics_process(panel==null and not pause)
	if stick==null or panel!=null or pause:
		return
	if curtain>0.0:                    # the sword fight is over and saved; watch how it ends, then on with it
		curtain-=dt
		if wreck_at!=Vector3.INF:      # the ship you sank: your own holds still and you turn to look
			_ride()
			_sink_on(dt)
			_camera(minf(dt*5.0,1))
			if curtain<=0.0: wreck_at=Vector3.INF
			return
		if is_instance_valid(beaten): _sink_on(dt)
		else: _camera(minf(dt*9.0,1))
		if curtain<=0.0: _scene()
		return
	if _crew_word(): return
	var axis:Vector2=stick.axis
	if axis.is_zero_approx(): axis=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if logbook.boarding:
		_board_tick(dt,axis)
		_camera(minf(dt*9.0,1))
	elif logbook.room>=0:
		logbook.walk_room(dt,axis)
		driver.position=at(logbook.room_foot)
		if axis.length()>0.05: driver.rotation.y=lerp_angle(driver.rotation.y,atan2(axis.x,axis.y),minf(dt*12,1))
		_camera(minf(dt*7.4,1))
	elif logbook.port<0:
		var fight:String=logbook.battle
		var was:=[logbook.boat,logbook.yaw,logbook.volley_live,logbook.aim_spot]
		if logbook.capture.is_empty(): logbook.steer(dt,-axis.x,-axis.y)
		# Only steering ever lands a volley, and only in the fight it was fired in: a new fight just clears it.
		var landed:bool=was[2] and not logbook.volley_live and fight!="" and logbook.battle==fight
		if fight!="" and logbook.battle=="" and logbook.capture.is_empty() and logbook.battle_hp>0:
			_lose_ship(was)
			return
		_ride()
		if is_instance_valid(target_model):
			if logbook.battle==last_battle: _their_guns(landed,was[3])
			else:                      # you stopped them first, so whatever they had in the air never comes down
				guns.hush(target_model)
				laid=false
		_sync_coasts()
		var active: String=logbook.capture if not logbook.capture.is_empty() else logbook.battle
		if last_battle!=active:
			if is_instance_valid(target_model):
				# Beaten is beaten, even if the next fight has already started on the same tick.
				if (beast_down or (active=="" and logbook.battle_hp<=0)) and target_model.get("beast")!=null: _let_sink(target_model)
				else: target_model.queue_free()
				target_model=null
			if active!="":
				var enemy_art: String=logbook.opponent(active).get("art","nearwater_monster" if logbook.seabeast() else "nearwater_enemy")
				target_model=instantiate(enemy_art,at(logbook.target))
				foe_draft=0.0 if logbook.surfaced() else -1.9
				foe_plates_seen=logbook.battle_hp
			else: open_sea.haunt(logbook.target,0.0)
			last_battle=active
			beast_down=false
			_save()
		if is_instance_valid(target_model):
			# A beast that can't be hit is out of sight, all but its pale wake.
			# Both change on the very frame the rules do, so what you see is always what you can hit.
			var caught: bool=not logbook.capture.is_empty()
			var shows: bool=caught or logbook.surfaced()
			if shows: foe_draft=lerpf(maxf(foe_draft,-0.5),-0.28 if caught else 0.0,minf(dt*7.0,1.0))
			else: foe_draft=-1.9
			target_model.visible=shows
			open_sea.float_on(target_model,logbook.target,logbook.foe_yaw,foe_draft)
			guns.lean(target_model)
			_face_you(dt)
			open_sea.haunt(logbook.target,0.0 if shows else 1.0)
			_stir(shows)
		_sink_on(dt)
		_sync_splash()
		_sync_job_mark()
		if not logbook.capture.is_empty() and guns.busy<=0.0: _capture_card()
	else:
		logbook.walk(dt,axis)
		driver.position=at(logbook.foot)
		if axis.length()>0.05:
			driver.rotation.y=lerp_angle(driver.rotation.y,atan2(axis.x,axis.y),minf(dt*12,1))
		if is_instance_valid(guest): guest.attend(driver,logbook.line if logbook.line_left>0 else "")
	_camera(minf(dt*7.4,1))
	_update()
	save_left-=dt
	if save_left<=0:
		_save()
		save_left=1.25


## A monster rears back while its blow is on the way, lets go when it lands, and flinches at a hit.
func _stir(shows: bool) -> void:
	var beast: Node3D=target_model.get("beast")
	if beast==null: return
	if logbook.battle_hp<foe_plates_seen: guns._after(guns.busy,func(): if is_instance_valid(beast): beast.hurt())
	foe_plates_seen=logbook.battle_hp
	beast.drive(shows,1.0-logbook.enemy_wait/logbook.volley_warning() if logbook.volley_incoming() else -1.0)


## Whatever it was doing, it turns its head to you to strike. Only the picture turns, on the spot.
func _face_you(dt: float) -> void:
	var beast: Node3D=target_model.get("beast")
	if beast==null: return
	beast_turn=move_toward(beast_turn,1.0 if beast.doing in ["rear","snap"] or (beast.doing=="rise" and beast.kind=="ravel") else 0.0,dt*(4.0 if beast.kind!="ravel" else 60.0))
	var way: Vector2=logbook.boat-logbook.target
	target_model.rotation.y=lerp_angle(logbook.foe_yaw,atan2(way.x,way.y),smoothstep(0.0,1.0,beast_turn))


## Beaten, it stays in the picture just long enough to go under. The fight is over the moment the rules say so.
func _let_sink(what: Node3D) -> void:
	if is_instance_valid(beaten): beaten.queue_free()
	beaten=what
	beaten.visible=true


func _sink_on(dt: float) -> void:
	if not is_instance_valid(beaten): return
	var beast: Node3D=beaten.get("beast")
	if beast!=null and guns.busy>0.0:  # the shot that beat it is still in the air
		beast.drive(true)
		return
	if beast!=null and beast.drowned==0.0: guns.splash(beaten.position,1.5)
	if not (beast.sink() if beast!=null else guns.founder(beaten,dt)): return
	beaten.queue_free()
	beaten=null


## Their volley leaves in time to land when the rules say it lands. A beast has no guns; it only makes a splash.
func _their_guns(landed: bool, spot: Vector2) -> void:
	var beast: bool=target_model.get("beast")!=null
	if logbook.volley_incoming():
		if not laid and not beast and logbook.enemy_wait<=0.46:
			laid=true
			var mark:=at(logbook.aim_spot)
			guns.broadside(target_model,mark,maxf(logbook.enemy_wait,0.1),func(_where): pass,1.0)
		return
	if landed:
		var home: bool=logbook.boat.distance_to(spot)<=float(logbook.data["sea_fight"]["splash"])
		if home:
			for n in 3: guns.strike(driver,driver.position+driver.global_basis.z.normalized()*(n-1)*0.9+Vector3.UP*0.6,target_model.position,not beast or n==1)
			guns.rock(driver,-guns._side(driver,target_model.position)*0.5)
		else:
			for n in 3: guns.splash(at(spot)+Vector3((n-1)*1.1,0,(n%2)*0.9),1.5)
	laid=false


## Your ship has gone down. The rules have you back in harbour already; watch her go first.
func _lose_ship(was: Array) -> void:
	var body: Dictionary=logbook.data["hulls"][logbook.hull_kind]
	var wreck: Node3D=instantiate(body["art"],Vector3.ZERO)
	wreck.scale=Vector3.ONE*float(body["silhouette"])
	open_sea.float_on(wreck,was[0],was[1])
	for n in 3: guns.strike(wreck,wreck.position+Vector3((n-1)*0.7,0.6,0),wreck.position+Vector3(4,0,0))
	_let_sink(wreck)
	driver.hide()
	open_sea.follow(was[0],was[1],0.0,0.0)
	if is_instance_valid(splash_mark): splash_mark.hide()
	stick.cancel()
	_save()
	curtain=Gunnery.GO_DOWN
	_update()


## A ring on the water where the next volley will land. Be somewhere else.
func _sync_splash() -> void:
	if not is_instance_valid(splash_mark):
		splash_mark=instantiate("voyage_marker",Vector3.ZERO)
		splash_mark.scale=Vector3(2.6,1.5,2.6)
	splash_mark.visible=logbook.volley_incoming()
	splash_mark.position=at(logbook.aim_spot)


## The hull rides the swell. Only the picture moves: the rules keep their own flat position.
func _ride() -> void:
	var body: Dictionary=logbook.data["hulls"][logbook.hull_kind]
	open_sea.float_on(driver,logbook.boat,logbook.yaw)
	guns.lean(driver)
	open_sea.follow(logbook.boat,logbook.yaw,absf(logbook.speed)/float(body["speed"]),float(body["silhouette"]))


func _camera(blend:float) -> void:
	var pos:=driver.position
	var ocean: bool=logbook.port<0 and not logbook.boarding and logbook.room<0
	if ocean: pos.y=0.0
	var dir:=Vector3(sin(logbook.yaw),0,cos(logbook.yaw)) if ocean else Vector3(0,0,-1)
	var eye:=pos-dir*(9.0 if ocean else 6.4)+Vector3(0,6.5 if ocean else 4.3,0)
	var look:=pos+dir*2.1+Vector3(0,0.8,0)
	if ocean and wreck_at!=Vector3.INF:
		var away:=(pos-wreck_at)*Vector3(1,0,1)
		away=away.normalized() if away.length()>0.5 else -dir
		eye=pos+away*5.5+away.cross(Vector3.UP)*3.2+Vector3(0,5.2,0)
		look=wreck_at.lerp(pos,0.25)+Vector3(0,0.6,0)
	if bout!=null:
		eye=bout.eye()
		look=bout.look()
	camera.position=camera.position.lerp(eye,blend if bout==null else blend*0.45)
	sight=look if blend>=1.0 else sight.lerp(look,minf(1.0,blend*1.6))
	camera.look_at(sight)


## Paused, or reading a card: nothing under it may act, however it was pressed.
func _held() -> bool:
	return pause or panel!=null or curtain>0.0


## On-screen buttons whose action a card also offers. The button waits for the card; the card doesn't.
func _deck_button() -> void:
	if not _held(): _deck()


func _crew_button() -> void:
	if not _held(): _crew_book()


func _dock() -> void:
	if _held(): return
	if logbook.arrive(_sea_destination()):
		_save()
		_scene()


func _cast() -> void:
	if _held(): return
	if logbook.foot.distance_to(Vector2(0,5.05))<=2.6 and logbook.cast_off():
		_save()
		_scene()


func _fire(side:String) -> void:
	if _held(): return
	var finish:=at(logbook.target)+Vector3(0,0.55,0)
	var loaded: bool=logbook.guns_wait<=0
	var hit: bool=logbook.fire(side)
	if hit and logbook.battle_hp<=0: beast_down=true
	if hit:
		Art.cue(self,"broadside")
		get_node("/root/Subs").cue("[Cannons fire]")
	if loaded and logbook.guns_wait>0 and is_instance_valid(target_model):
		var foe:=target_model
		var hide: bool=foe.get("beast")!=null
		var short:=finish.lerp(driver.position,0.22)       # it did nothing, so it falls short of them
		guns.broadside(driver,finish if hit else short,Gunnery.FLIGHT,func(where: Vector3):
			if hit: guns.strike(foe,where,driver.position if is_instance_valid(driver) else where,not hide)
			else: guns.splash(where))
	_save()
	_update()


func _land() -> void:
	if _held(): return
	var port:int=logbook.port
	var beat:int=logbook.stories[port]
	if port>0 and beat<3:
		if beat==2:
			if logbook.in_reach(logbook.marker()): _choice()
		elif beat==1 and logbook.port_data(port).has("sequence"):
			_shore_detail()
		elif logbook.story(beat,"hear" if beat==0 else "find"):
			_save()
	elif port==2 and not logbook.hold_upgraded:
		if logbook.upgrade_hold(): _save()
	elif port==3 and not logbook.prize:
		if logbook.dig(): _save()
	elif logbook.can_dig_port():
		if logbook.dig_far(): _save()
	elif logbook.world_complete() and port==11:
		_last_watch_note()
	elif logbook.complete() and port<4:
		_finish()
	else:
		_log()
	_update()


func _modal(title:String, description:String) -> VBoxContainer:
	_close()
	stick.cancel()
	dim=canvas.shade(Color(0.03,0.03,0.06,0.48))
	panel=Card.new(Vector2(870,464),_plate_look(0.98),24)
	canvas.add_child(panel)
	var col:VBoxContainer=panel.column
	col.add_child(label(title,35,"#edc589"))
	col.add_child(label(description,23))
	return col


## Someone to talk to, along the bottom, with the place still in sight behind them.
func _conversation(who: String, heading: String, says: String) -> VBoxContainer:
	_close()
	stick.cancel()
	dim=canvas.shade(Color(0.03,0.03,0.06,0.22))
	slate.hide()                       # the same person is talking to you below
	panel=Talk.new(who,"",_plate_look(0.98))
	canvas.add_child(panel)
	if not heading.is_empty(): panel.column.add_child(Talk.line(heading,27,"#edc589"))
	panel.column.add_child(Talk.line(says,23))
	return panel.column


## ROLL and the way out, side by side under the table.
func _deal_foot(roll: Callable, how: String, no: String) -> void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",24)
	panel.foot.add_child(row)
	row.add_child(Big.button(no,_close,"You can come back later"))
	row.add_child(Big.main(Big.button("ROLL THE DICE",roll,how)))
	for b in row.get_children(): b.size_flags_horizontal=Control.SIZE_EXPAND_FILL


func _coins(n: int) -> Array:
	return ["%d silver" % n if n>0 else "Nothing",n]


func _close() -> void:
	if is_instance_valid(panel): panel.queue_free()
	if is_instance_valid(dim): dim.queue_free()
	panel=null
	dim=null
	if is_instance_valid(slate): slate.show()


func _choice() -> void:
	var d:Dictionary=logbook.port_data(logbook.port)
	var sheet:=_conversation(_speaker(),"",str(d["lines"][2]))
	for decision in ["share","keep"]:
		var v := str(d[decision])
		var tag := "  ·  LOVED +1" if decision=="share" else "  ·  FEARED +1 / 2 silver"
		sheet.add_child(Big.button(v,func():
			logbook.story(2,decision)
			_close()
			_save(),"People will love you more" if decision=="share" else "You get 2 silver, and people will fear you more"))
	panel.foot.add_child(Big.button("NOT YET",_close,"Think about it first"))


func _log() -> void:
	if _held(): return
	var text: PackedStringArray=[]
	for i in 4:
		var p:Dictionary=logbook.port_data(i)
		text.append("%s  %s" % ["◊" if logbook.visited.has(i) else "–",p["name"]])
	var sheet:=_modal("SHIP LOG","  /  ".join(text))
	sheet.add_child(label("Islands visited: %d of 12  ·  Bounty: %d  ·  Extra treasure: %d of 6" % [logbook.visited.size(),logbook.bounty,logbook.shore_digs.size()],21,"#edc589"))
	sheet.add_child(label("Crew: %s" % ("nobody yet" if logbook.crew.is_empty() else ", ".join(logbook.crew)),22))
	sheet.add_child(label(logbook.standing_line(),21))
	sheet.add_child(label("Silver: %d   ·   Hull brace: %s   ·   Iven’s treasure: %s" % [logbook.ship_purse(),"fitted" if logbook.hold_upgraded else "not yet","found" if logbook.prize else "not yet"],22))
	if logbook.port==3 and not logbook.prize:
		sheet.add_child(label(str(logbook.data["treasure"]["label"]),21,"#edc589"))
	panel.foot.add_child(Big.button("CLOSE LOG",_close))


func _finish() -> void:
	var note:=_modal(str(logbook.data["name"]).to_upper()+" FINISHED","You helped four harbours, made three friends, found the treasure and won two fights at sea. To keep going, press LEAVE PORT at the dock and sail on to Far Sound.")
	note.add_child(Big.button(str(logbook.data["notices"]["return_deck"]).to_upper(),_deck,"See the map and bank your silver"))
	panel.foot.add_child(Big.button("STAY HERE",_close))


func _deck() -> void:
	if pause: return
	if logbook.boarding or logbook.room>=0 or logbook.battle!="" or not logbook.capture.is_empty(): return
	if logbook.ship_purse()<=0: _go_deck(false); return
	var sheet:=_modal("GO TO THE MAIN DECK","You have %d silver on the ship. You can only spend it at the shipyard while it’s on the ship." % logbook.ship_purse())
	sheet.add_child(Big.button("LEAVE IT ON THE SHIP",func():_go_deck(false),"Spend it on ships and rooms later"))
	sheet.add_child(Big.button("TURN IT INTO COIN",func():_go_deck(true),"You can’t spend it at the shipyard after that"))
	panel.foot.add_child(Big.button("STAY HERE",_close))


func _go_deck(carry: bool) -> void:
	var vessel_file:=StateFile.new()
	vessel_file.path="user://pirate_voyage_v1.json"
	var before:=vessel_file.read()
	# A voyage this build can't read is left alone. The deck tells the player.
	if Voyage.opens(before):
		var old_total:=int(before.get("nearwater_silver",0))
		var net:int=logbook.silver-logbook.paid if carry else old_total
		var award:=maxi(0,net-old_total)
		before["nearwater_silver"]=maxi(net,old_total)
		before["coin"]=int(before.get("coin",0))+award
		logbook.sync_bounty(int(before.get("bounty",0)))
		before["bounty"]=logbook.bounty
		before["active_scene"]="spine"
		if vessel_file.write(before) and carry:
			logbook.transferred=maxi(net,old_total)
	vessel_file.free()
	_save()
	get_node("/root/Loader").go("res://scenes/pirate/spine.tscn")


func _save() -> void:
	if logbook.boarding and is_instance_valid(board_enemy):
		logbook.board_state={"state":board.snapshot(),"hero":[driver.position.x,driver.position.z],"foe":[board_enemy.position.x,board_enemy.position.z],"dash":[board_dodge.x,board_dodge.z]}
	var file:=StateFile.new()
	file.path=SAVE
	if not file.write(logbook.snapshot()): StuckSave.missed(self)
	file.free()


func _notification(what:int) -> void:
	if realm==null: return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
		_pause_help.call_deferred()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_save()
		_back.call_deferred()


## Android Back: shut the card you are reading, else pause. A crippled ship's card can't be shut
## without a choice, so there it pauses, and the choice comes back after.
func _back() -> void:
	if panel!=null and (pause or logbook.capture.is_empty()):
		pause=false
		_close()
	else: _pause_help()


## The price on your head as the deck last had it.
func _posted_bounty() -> int:
	var s:=StateFile.new()
	s.path="user://pirate_voyage_v1.json"
	var posted:=int(s.read().get("bounty",0))
	s.free()
	return posted


## News from the crew or the quay waits for a quiet moment, then gets a card of its own.
func _crew_word() -> bool:
	if logbook.crew_news.is_empty() or logbook.battle!="" or logbook.capture!="" or logbook.boarding or logbook.room>=0: return false
	var word:Dictionary=logbook.crew_news.pop_front()
	var who:=str(word["who"])
	_save()
	if who.is_empty():
		var talk:=_modal("PEOPLE ARE TALKING",str(word["line"]))
		panel.want.y=0
		talk.add_child(label(logbook.standing_line(),21,"#edc589"))
		panel.foot.add_child(Big.button("CARRY ON",_close))
		return true
	var title:String={"argue":"%s IS UNHAPPY","seasoned":"%s JOINS YOUR CREW","conflict":"%s IS LEAVING","turned":"%s HAS TURNED ON YOU"}.get(str(word["kind"]),"%s") % who.to_upper()
	var sheet:=_conversation(who,title,str(word["line"]))
	if word["kind"]=="argue":
		sheet.add_child(Talk.line(str(logbook.data["drift"]["warn"]) % who,20,"#edc589"))
		if logbook.can_hear_out(who):
			sheet.add_child(Big.button("TALK IT OUT",func():
				logbook.support_mate(who,"crew")
				_close()
				_save(),"They’ll trust you more and stay longer"))
		sheet.add_child(Big.button("IGNORE IT",_close,"If things get worse, they may leave"))
	else: panel.foot.add_child(Big.button("CARRY ON",_close))
	return true


## Everything that isn't needed this second, each with a line on what it's for.
func _menu() -> void:
	if _held(): return
	_pause_help()
	if logbook.boarding or logbook.room>=0 or logbook.battle!="" or not logbook.capture.is_empty(): return
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",26)
	grid.add_theme_constant_override("v_separation",24)
	panel.column.add_child(grid)
	panel.column.move_child(grid,2)
	for row in [["SHIPYARD","Buy a bigger ship or build rooms",_shipyard],["SEA JOBS","Hunts, treasure and curses for silver",_job_list],
		["CREW","See who’s aboard and who’s unhappy",_crew_book],["SHIP LOG","See how far you’ve got",_log],["MAIN DECK","See your poster and bank silver",_deck]]:
		var pick:=Big.button(row[0],func():
			pause=false
			_close()
			row[2].call(),row[1])
		pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(pick)
	if not logbook.signature_here().is_empty():
		panel.column.add_child(label("There’s a class skill to use on this island. Look for the small gold ring.",19,"#edc589"))


func _shipyard() -> void:
	if _held(): return
	if logbook.battle!="" or not logbook.capture.is_empty(): return
	var sheet:=_wide("SHIPYARD","You have %d silver to spend." % logbook.ship_purse())
	if not logbook.standing().is_empty(): sheet.add_child(label("Prices are 1 silver %s because people %s you." % (["lower","love"] if logbook.price(5)<5 else ["higher","fear"]),20))
	sheet.add_child(label("SHIPS (you have to be in a harbour)",23,"#edc589"))
	for i in logbook.data["hulls"].size():
		var boat: Dictionary=logbook.data["hulls"][i]
		var status: String="you’re sailing it" if logbook.hull_kind==i else ("you own it" if logbook.owns_hulls.has(i) else "costs %d silver" % logbook.price(int(boat["cost"])))
		var item:=Big.button(str(boat["name"]),func():
			if logbook.buy_hull(i): _save(); _scene(),"%d ship health  ·  %s  ·  %s" % [int(boat["hp"]),["fast, turns quickly","slower, reloads faster","slowest, reloads fastest"][i],status])
		item.disabled=logbook.port<0 or logbook.hull_kind==i or (not logbook.owns_hulls.has(i) and logbook.ship_purse()<logbook.price(int(boat["cost"])))
		sheet.add_child(item)
	sheet.add_child(label("ROOMS (go inside to build them)",23,"#edc589"))
	for i in logbook.data["rooms"].size():
		var r: Dictionary=logbook.data["rooms"][i]
		sheet.add_child(Big.button(str(r["name"]),func():
			if logbook.take_room(i): _save(); _scene(),"Already built" if logbook.upgrades.has(i) else str(r["hint"])))


func _room_leave() -> void:
	if _held(): return
	logbook.room=-1
	_save()
	_scene()


func _room_fit() -> void:
	if _held(): return
	if logbook.room_foot.distance_to(Vector2(0,-1.4))<=1.75 and logbook.fit_room(logbook.room):
		Art.cue(self,"fit")
		get_node("/root/Subs").cue("[Room finished]")
		_save()
		_scene()


func _wide(title: String, description: String) -> VBoxContainer:
	var items:=_modal(title,description)
	panel.want=Vector2(940,560)
	panel.foot.add_child(Big.button("BACK",_close))
	return items


func _job_point() -> Dictionary:
	if not logbook.curse.is_empty():
		return {"at":logbook.cleanse_point(),"name":logbook.data["contracts"][logbook.curse]["name"],"verb":"BREAK THE CURSE","category":"curse"}
	if logbook.contract.is_empty(): return {}
	var d: Dictionary=logbook.data["contracts"][logbook.contract]
	return {"at":logbook.hunt_point() if d["category"]=="hunt" else Rules.point(d["at"]),"name":d["name"],
		"verb":"PICK IT UP" if d["category"]=="hunt" else "SEA JOBS","category":d["category"]}


func _sync_job_mark() -> void:
	var d:=_job_point()
	if d.is_empty():
		if is_instance_valid(side_job): side_job.queue_free()
		side_job=null
		return
	if not is_instance_valid(side_job):
		side_job=instantiate("voyage_marker",Vector3.ZERO)
		side_job.scale=Vector3(2.05,2.45,2.05)
	side_job.position=at(d["at"])


func _jobs() -> void:
	if _held(): return
	if logbook.battle!="" or not logbook.capture.is_empty(): return
	if logbook.port<0 and job_button.text==str(logbook.data["rites"]["name"]):
		if not logbook.knot_tide(): logbook.notice("You’re going too fast. Let go of the stick and slow down.")
		_save()
		return
	if logbook.port<0 and job_button.text=="BREAK THE CURSE":
		if not logbook.cleanse(): logbook.notice("Stop inside the ring first."+(" Then point your ship north." if logbook.curse=="wake_shadow" else ""))
		_save()
		return
	if logbook.port<0 and job_button.text=="PICK IT UP":
		if not logbook.recover_hunt() and absf(logbook.speed)>1.4: logbook.notice("Let go of the stick and stop first.")
		_save()
		return
	_job_list()


func _job_list() -> void:
	if pause: return
	var prompt: String="Pick one. The compass will point to it until it’s done."
	if not logbook.curse.is_empty(): prompt="You’re cursed: %s. The compass is pointing to the cure. Break it before you take another job." % logbook.data["contracts"][logbook.curse]["name"]
	var sheet:=_wide("SEA JOBS",prompt)
	if not logbook.curse.is_empty():
		sheet.add_child(label(str(logbook.data["contracts"][logbook.curse]["label"]),23))
		return
	for id in logbook.data["contracts"]:
		var d: Dictionary=logbook.data["contracts"][id]
		var done: bool=logbook.cure_done.has(id) or logbook.contracts_done.has(id)
		var flag:String={"ship":"Beat a ship","monster":"Fight a sea monster","curse":"Take on a curse, then break it","hunt":"Find treasure"}.get(str(d["category"]),"")
		if done: flag="Done"
		elif id==logbook.contract: flag="The compass is on this one"
		elif not logbook.job_open(id): flag="You need a bounty of %d first" % d["fame"]
		elif logbook.job_pay(id)>0: flag+="  ·  pays %d extra" % logbook.job_pay(id)
		var item:=Big.button(str(d["name"]),func():_job_details(id),flag)
		item.disabled=done or not logbook.job_open(id)
		sheet.add_child(item)


func _job_details(id: String) -> void:
	var d: Dictionary=logbook.data["contracts"][id]
	var sheet:=_modal(str(d["name"]),str(d.get("note",d["label"])))
	if d["category"]=="hunt":
		sheet.add_child(label(str(logbook.data["chapters"]["chart_key"]),18,"#edc589"))
		var sheet_art:=const_chart(d)
		sheet.add_child(sheet_art)
		sheet.add_child(label(str(d["label"]),20))
	if d["category"]=="curse":
		sheet.add_child(label("If you take this, your ship is cursed until you reach the marker. You get 2 silver for breaking it.",22,"#edc589"))
	sheet.add_child(Big.main(Big.button("TAKE THIS JOB",func():
		if (id==logbook.contract and d["category"]!="curse") or logbook.accept_contract(id):
			_close()
			_save()
			_update(),"Your compass will point to it")))
	panel.foot.add_child(Big.button("BACK TO THE LIST",_job_list))


func _capture_card() -> void:
	var vessel: Dictionary=logbook.opponent(logbook.capture)
	var scene: Dictionary=logbook.data["boarding"]
	var sheet:=_conversation("",str(vessel["name"]).to_upper()+" CAN’T MOVE",str(scene["prompt"]))
	panel.name="Prize"
	if logbook.line==Rules.LOST_BOARDING:
		var told:=Talk.line(logbook.line,23,"#edc589")
		sheet.add_child(told)
		sheet.move_child(told,1)
	task.text=""
	# Three ways it can go, side by side with a picture each. Very big text needs the whole width, so there they stack.
	var wide:bool=UI.font_size(100)<=120
	var ways:=GridContainer.new()
	ways.columns=3 if wide else 1
	ways.add_theme_constant_override("h_separation",26)
	ways.add_theme_constant_override("v_separation",24)
	sheet.add_child(ways)
	for item in scene["choices"]:
		var id: String=item["id"]
		var offer:String="ROB · %d SILVER" % (logbook.rob_haul()+logbook.job_pay(logbook.capture)) if id=="rob" else str(item["label"])
		if id=="board": offer="BOARD · %d SILVER" % (4+logbook.job_pay(logbook.capture))
		if id=="sink" and logbook.job_pay(logbook.capture)>0: offer="SINK · %d SILVER" % logbook.job_pay(logbook.capture)
		var way:=Big.button(offer,_decide.bind(id,str(vessel.get("art","nearwater_enemy"))),str(item["why"]))
		way.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if wide: Big.picture(way,PRIZE[id],128)
		ways.add_child(way)


func _decide(id: String, hulk: String) -> void:
	var spot:Vector2=logbook.target
	var heading:float=logbook.foe_yaw
	if not logbook.resolve_capture(id): return
	_save()
	_scene()
	if id!="sink" or logbook.port>=0 or logbook.boarding: return
	var wreck: Node3D=instantiate(hulk,Vector3.ZERO)
	open_sea.float_on(wreck,spot,heading,-0.28)
	_let_sink(wreck)
	wreck_at=wreck.position
	curtain=Gunnery.GO_DOWN
	stick.cancel()
	_update()


func _board_intro() -> void:
	instantiate("voyage_deck",Vector3.ZERO)
	var state: Dictionary=logbook.board_state
	board=Voyage.new()
	if state.is_empty() or not board.restore(state.get("state",{})):
		var store:=StateFile.new()
		store.path="user://pirate_voyage_v1.json"
		var character:=store.read()
		store.free()
		if not board.restore(character):
			board.create(0,logbook.class_choice,[1,1,1,0,0,0],randi())
		board.step="challenge" # Boarding initiates a real duel, not a free hidden skill check.
		var foe:Dictionary=logbook.foe_captain()
		board.set_rival(foe["style"])
		board.act("challenge")
		board.rival_vigour+=int(foe["guard"])
		if logbook.upgrades.has(0): board.vigour+=1
	driver=instantiate("voyage_hero",at(Rules.point(state.get("hero",[0,3.4]))))
	driver.rotation.y=PI
	Duel.arm(driver,str(board.role_profile().get("asset","")))
	board_enemy=instantiate("voyage_hero",at(Rules.point(state.get("foe",[0,-1.8]))))
	Duel.wear(board_enemy,Duel.look_of(board.enemy))
	Duel.recolour(board_enemy,"rival")
	bout=Duel.new(driver,board_enemy)
	bout.tick(board)
	board_dodge=at(Rules.point(state.get("dash",[0,0])))
	marker=instantiate("voyage_marker",board_enemy.position)
	marker.visible=false


## Your captain wears their class everywhere they walk, not only in a fight.
func _dress_captain() -> void:
	Duel.arm(driver,str(Art.catalog()["voyage"]["combat_profiles"][logbook.class_choice]["asset"]))


func _board_bounds(at_feet: Vector3) -> Vector3:
	return Vector3(clampf(at_feet.x,-3.2,3.2),0,clampf(at_feet.z,-5.3,5.0))


func _board_tick(dt: float, axis: Vector2) -> void:
	var axis3:=Vector3(axis.x,0,axis.y)
	if board.closing>0:
		var line:=board_enemy.position-driver.position
		driver.position=_board_bounds(driver.position+line.normalized()*follow.stride(board,dt,line.length()))
		if follow.arrived(board,driver.position.distance_to(board_enemy.position)):
			_board_cut()
			if board.step!="fight": return
		axis3=Vector3.ZERO
	elif board.evade>0: axis3=board_dodge
	if axis3.length()>0.05:
		driver.position=_board_bounds(driver.position+axis3*dt*(6.6 if board.evade>0 else 3.9*float(board.role_profile()["pace"])))
		driver.rotation.y=lerp_angle(driver.rotation.y,atan2(axis3.x,axis3.z),minf(dt*13,1))
	var reach:=driver.position-board_enemy.position
	if reach.length()>1.1 and not board.sword_telegraph():
		board_enemy.position=_board_bounds(board_enemy.position+reach.normalized()*minf(reach.length()-1.1,board.rival_pace()*dt))
	board_enemy.rotation.y=atan2(reach.x,reach.z)
	var before: int=board.vigour
	var warning: bool=board.sword_telegraph()
	board.fight_tick(dt,board_enemy.position.distance_to(driver.position))
	if bout!=null: bout.tick(board)
	marker.visible=board.sword_telegraph()
	marker.position=board_enemy.position
	if marker.visible and not warning: get_node("/root/Subs").warn("[Quick cut coming: parry it]" if board.answer_due()=="parry" else "[Heavy blow coming: dodge it]")
	if before!=board.vigour: _save()
	_board_done()


func _board_parry() -> void:
	if _held(): return
	if board.parry():
		board.exchange="Good timing! Hold on…"
		_save()


func _board_evade() -> void:
	if _held(): return
	if board.dodge()>0:
		var aim: Vector2=stick.axis
		board_dodge=Vector3(aim.x,0,aim.y).normalized() if aim.length()>0.15 else (driver.position-board_enemy.position).normalized()
		_save()


func _board_cut() -> void:
	if _held() or board.step != "fight": return
	if board.swing_wait>0.0: return
	var direction:=board_enemy.position-driver.position
	if follow.begin(board,direction.length()): return
	driver.rotation.y=atan2(direction.x,direction.z)
	Duel.cut(driver,self)
	Art.cue(self,"cut")
	board.swing(direction.length())
	if bout != null and board.step == "fight": bout.tick(board)
	_save()
	_board_done()


func _board_tricks() -> void:
	if _held(): return
	if board.step!="fight": return
	var sheet:=_wide("TRICKS","One try each. If it fails you lose 1 health, but never your last.")
	for i in 4:
		var facts: Dictionary=board.trick_preview(i)
		if facts.is_empty(): continue
		sheet.add_child(Big.button(str(facts["label"]),func():
			var said: Dictionary=board.use_trick(i)
			if bout != null and not said.is_empty():
				bout.trick(i,said["passed"])
				if board.step == "fight": bout.tick(board)
			_close()
			_save()
			_board_done(),Big.trick(facts)))


func _board_done() -> void:
	if board.step=="fight": return
	get_node("/root/Subs").call_off()
	var won:=board.step=="charter"
	logbook.end_boarding(won)
	_save()
	if is_instance_valid(marker): marker.hide()
	stick.cancel()
	curtain=bout.close(won,"fall") if bout!=null else 0.0
	if curtain<=0.0: _scene()
	else: _update()


func _pause_help() -> void:
	if realm==null or stick==null: return
	if pause: return
	pause=true
	var sheet:=_modal("PAUSED","Your game is saved.")
	sheet.add_child(Big.main(Big.button("RESUME",func(): pause=false; _close())))
	sheet.add_child(Big.button("SAVE AND QUIT",func():
		_save()
		get_node("/root/Loader").go("res://scenes/title.tscn"),"Go back to the title screen"))


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_pause_help.call_deferred()


func const_chart(lead: Dictionary) -> Control:
	var paper:=Art.picture("textures","deck_chart_paper",Vector2(820,134))
	paper.stretch_mode=TextureRect.STRETCH_SCALE
	var chart_rect:=Rect2(70,14,670,106)
	for mark in logbook.harbours:
		var bay:=label("◊",19,"#4d4235")
		bay.position=_chart_pos(chart_rect,mark)
		paper.add_child(bay)
	var ship:=label("•",18,"#203d47")
	ship.position=_chart_pos(chart_rect,logbook.boat)
	paper.add_child(ship)
	var secret:=label("×",25,"#a73929")
	secret.position=_chart_pos(chart_rect,Rules.point(lead.get("via",lead["at"])))
	paper.add_child(secret)
	for storm:Dictionary in logbook.data["storms"]:
		var sail:=label("···",19,"#7a725b")
		sail.autowrap_mode=TextServer.AUTOWRAP_OFF
		sail.position=_chart_pos(chart_rect,Rules.point(storm["at"]))
		paper.add_child(sail)
	return paper


func _chart_pos(rect:Rect2, coord:Vector2) -> Vector2:
	return rect.position+Vector2((coord.x+62.0)/124.0,(coord.y+290.0)/303.0)*rect.size


func _sync_coasts() -> void:
	# Do not instantiate all 12 stage sets at sea. The real shore loads on mooring.
	for i in logbook.harbours.size():
		var strip: Vector2=logbook.harbours[i]
		if logbook.boat.distance_squared_to(strip)<56.0*56.0:
			if sea_sights.has(i): continue
			var signal_post:=instantiate("voyage_marker",at(strip))
			var land:=instantiate(str(logbook.port_data(i)["art"]),at(strip)+Vector3(0,0.19,4.7))
			land.scale=Vector3(0.44,0.74,0.44)
			if land.has_method("from_sea"): land.from_sea()
			signal_post.scale=Vector3(1.75,1.0,1.75)
			sea_sights[i]=[land,signal_post]
		elif sea_sights.has(i):
			for node in sea_sights[i]:
				if is_instance_valid(node): node.queue_free()
			sea_sights.erase(i)


func _world_chart() -> void:
	if _held(): return
	if logbook.battle!="" or logbook.capture!="": return
	var note:=_wide("MAP","Tap an island you’ve been to and you’ll go straight there. You have to be in a harbour to do it.")
	note.add_child(Art.picture("textures","deck_chart_paper",Vector2(805,108)))
	var shown: int=-1
	for i in logbook.harbours.size():
		var p:Dictionary=logbook.port_data(i)
		var zone:=int(p.get("region",0))
		if zone!=shown:
			shown=zone
			note.add_child(label(str(logbook.data["sectors"][zone]).to_upper(),23,"#edc589"))
		var visited:bool=logbook.visited.has(i)
		var status: String="You’re here" if logbook.port==i else (("Go there now" if logbook.port>=0 else "You’ve been here") if visited else "Not found yet")
		var button_at:=Big.button(str(p["name"]),func():
			if logbook.travel_to(i): _save(); _scene(),status)
		button_at.disabled=logbook.port<0 or logbook.port==i or not visited
		note.add_child(button_at)


func _crew_book() -> void:
	if pause: return
	if logbook.battle!="" or logbook.capture!="": return
	var sheet:=_wide("YOUR CREW","Pick one person to come ashore. They add their skill to your dice rolls.")
	if logbook.crew.is_empty(): sheet.add_child(label("Nobody yet. Help people on the islands and they’ll join you.",22))
	for sailor in logbook.crew:
		var who:=str(sailor)
		var facts:Dictionary=logbook.mate_profile(who)
		if facts.is_empty(): continue
		var title: String="+%d to %s%s" % [logbook.mate_worth(who),_skill(facts["skill"]),("  ·  coming ashore" if who==logbook.mate else "")+("  ·  unhappy with you" if logbook.quarrels.has(who) else "")]
		sheet.add_child(Big.button(who,func():_mate_details(who),title))
	for sailor in logbook.past_mates:
		var after:Dictionary=logbook.past_mates[sailor]
		sheet.add_child(label("%s · %s" % [sailor,after["line"]],20,"#edc589"))


func _mate_details(who:String) -> void:
	var f:Dictionary=logbook.mate_profile(who)
	var cross:bool=logbook.quarrels.has(who)
	var sheet:=_modal(who,str(f["argues"]) if cross else str(f["fate_aboard"]))
	sheet.add_child(Art.picture("portraits",who,Vector2(80,80)))
	sheet.add_child(label("Adds %d to %s. Likes captains who are %s." % [logbook.mate_worth(who),_skill(f["skill"]),"tough" if int(f["lean"])<0 else "kind"],21,"#edc589"))
	if logbook.can_hear_out(who):
		sheet.add_child(Big.button("TALK IT OUT",func():
			logbook.support_mate(who,"crew")
			_save()
			_mate_details(who),"They’ll trust you more and stay longer"))
	sheet.add_child(Big.button("BRING THEM ASHORE",func():
		logbook.choose_mate(who)
		_save()
		_crew_book(),"They help with the skill above"))
	sheet.add_child(Big.button("ASK THEM TO LEAVE",func():_mate_release(who),"They won’t come back"))
	panel.foot.add_child(Big.button("BACK TO THE CREW",_crew_book))


func _skill(kind: Variant) -> String:
	return {"talk":"talking","climb":"climbing","sneak":"sneaking","fight":"fighting"}.get(str(kind),str(kind))


func _mate_release(who:String) -> void:
	var f:Dictionary=logbook.mate_profile(who)
	var sheet:=_modal("ASK THEM TO LEAVE?","You can’t get them back, and you lose their help with dice rolls.")
	sheet.add_child(label(str(f["fate_ashore"]),20))
	sheet.add_child(Big.button("LET THEM LEAVE",func():
		if logbook.lose_mate(who,"release"): _save()
		_crew_book(),"You lose their help for good"))
	sheet.add_child(Big.button("KEEP THEM",func():_mate_details(who),"Nothing changes"))


func _captain_stats() -> Array:
	var s:=StateFile.new()
	s.path="user://pirate_voyage_v1.json"
	var current:=s.read()
	s.free()
	return current.get("stats",[0,0,0,0,0,0])


func _show_shore_check() -> void:
	if _held(): return
	var facts:Dictionary=logbook.shore_facts(captain_sheet)
	if facts.is_empty(): return
	var d:Dictionary=logbook.port_data(logbook.port)
	var sheet:=_modal("MAKE A DEAL","Try to win some silver from the clerk here. You only get one try, and it won’t affect the story.")
	var names:Array=Art.catalog()["voyage"]["stats"]
	sheet.add_child(Deal.table(_coins(int(facts["cost"])),_coins(3),facts,str(names[facts["stat"]])))
	if int(facts["standing_effect"])!=0: sheet.add_child(label("This is %s because people here %s you." % ["easier" if int(facts["standing_effect"])<0 else "harder","love" if logbook.standing()=="loved" else "fear"],20))
	if not str(facts["faction"]).is_empty(): sheet.add_child(label(str(facts["faction"]),20))
	_deal_foot(func():
		var result:Dictionary=logbook.roll_shore(captain_sheet)
		if not result.is_empty(): _save(); _shore_result(result),Big.chance(facts),"NO THANKS")


func _shore_result(result:Dictionary) -> void:
	var panel_at:=_modal("IT WORKED!" if result["passed"] else "IT DIDN’T WORK","You get 3 silver, and your bounty goes up by 10." if result["passed"] else ("You pay %d silver." % result["cost"] if int(result["cost"])>0 else "No deal, but it didn’t cost you anything."))
	panel_at.add_child(Deal.outcome(_coins(int(result["cost"])),_coins(3),result))
	panel.foot.add_child(Big.button("CARRY ON",_close))


func _shore_detail() -> void:
	if not logbook.in_reach(logbook.marker()): return
	var p:Dictionary=logbook.port_data(logbook.port)
	var next:int=int(logbook.island_steps.get(str(logbook.port),0))
	var step_id:String=p["sequence"][next]
	var card:=_modal(str(p["labels"][1]).to_upper(),"Step %d of %d" % [next+1,p["steps"].size()])
	card.add_child(Big.main(Big.button(str(p["steps"][next]).to_upper(),func():
		logbook.story(1,step_id)
		_close()
		_save()
		_update(),str(p["step_whys"][next]))))
	panel.foot.add_child(Big.button("NOT YET",_close))


func _last_watch_note() -> void:
	var plot:Dictionary=Art.catalog()["voyage"]["finale"]
	var card:=_modal(str(plot["place"]).to_upper(),str(plot["opening"]))
	card.add_child(Big.main(Big.button("SAIL TO THE LAST WATCH",func():
		_save()
		if Finale.enter_from(logbook):
			get_node("/root/Loader").go("res://scenes/pirate/finale.tscn"),"The end of the story starts here")))
	panel.foot.add_child(Big.button("NOT YET",_close,"Finish what you’re doing first"))



func _show_signature() -> void:
	if _held(): return
	var shown:Dictionary=logbook.signature_facts(captain_sheet)
	if shown.is_empty(): return
	var card:=_modal(str(shown["name"]),str(shown["line"]))
	var prize:=[str(logbook.data["signature_effects"][shown["effect"]]),3 if shown["effect"]=="coin" else 0]
	card.add_child(label("You only get one try at this, ever.",19,"#edc589"))
	card.add_child(Deal.table(_coins(int(shown["cost"])),prize,shown,str(Art.catalog()["voyage"]["stats"][shown["stat"]])))
	_deal_foot(func():
		var result:Dictionary=logbook.roll_signature(captain_sheet)
		if not result.is_empty():
			_save()
			var title:="IT WORKED!" if result["passed"] else "IT DIDN’T WORK"
			var print_card:=_modal(title,str(logbook.data["signature_effects"][shown["effect"]]) if result["passed"] else ("You pay %d silver." % result["cost"] if int(result["cost"])>0 else "It didn’t cost you anything."))
			print_card.add_child(Deal.outcome(_coins(int(result["cost"])),prize,result))
			panel.foot.add_child(Big.button("CARRY ON",func():_close(); _scene())),Big.chance(shown),"NOT YET")
