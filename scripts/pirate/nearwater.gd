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
const Duel=preload("res://scripts/salt/duel.gd")
const Weather=preload("res://scripts/salt/weather.gd")
const OpenSea = preload("res://scripts/salt/open_sea.gd")
const Isle = preload("res://scripts/salt/isle.gd")
const Look=preload("res://scripts/salt/look.gd")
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
var return_button: Button
var dim: ColorRect
var panel: Control
var save_left := 1.0
var last_battle := ""
var side_job: Node3D
var job_button: Button
var board := Voyage.new()
var board_enemy: Node3D
var bout: RefCounted
var sight:=Vector3.ZERO
var board_dodge := Vector3.ZERO
var board_swing: Button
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


func _ready() -> void:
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
	var b:=UI.button(value,action_cb,58)
	canvas.pin(b,at_screen,extent)
	return b


func _hud() -> void:
	for c in canvas.get_children():
		canvas.remove_child(c)
		c.queue_free()
	panel=null
	dim=null
	var header:=plate(Vector2(23,18),Vector2(748,148),0.91)
	var words:=VBoxContainer.new()
	header.add_child(words)
	place=label("",24,"#edc589")
	task=label("",23)
	aside=label("",19,"#edc589")
	words.add_child(place)
	words.add_child(task)
	words.add_child(aside)
	var in_action: bool=logbook.boarding or logbook.room>=0
	shore_parley=null
	signature_button=null
	if not in_action:
		# Two columns with room between: seven in one column left a thumb nowhere to miss (Duff, Dec 29).
		const LEFT := 788
		const RIGHT := 1030
		const MENU := Vector2(212,70)
		button("SHIP LOG",Vector2(LEFT,18),MENU,_log)
		return_button=button("RETURN TO DECK",Vector2(RIGHT,18),Vector2(226,70),_deck_button)
		button("SHIPYARD",Vector2(LEFT,118),MENU,_shipyard)
		job_button=button("SEA JOBS",Vector2(RIGHT,118),Vector2(226,70),_jobs)
		var chart_control:=button("CHART",Vector2(LEFT,218),MENU,_world_chart)
		chart_control.icon=Art.asset("icons","deck_chart_icon") as Texture2D
		chart_control.expand_icon=true
		button("CREW BOOK",Vector2(RIGHT,218),Vector2(226,70),_crew_button)
		if logbook.port>=4 or not logbook.faction_reaction().is_empty(): shore_parley=button("SHORE PARLEY",Vector2(RIGHT,318),Vector2(226,70),_show_shore_check)
		if logbook.port>0 and not logbook.signature_here().is_empty(): signature_button=button("CLASS MOMENT",Vector2(LEFT if shore_parley!=null else RIGHT,318),Vector2(226,70),_show_signature)
	else:
		return_button=null
		job_button=null
	stick=Stick.new()
	canvas.pin(stick,Vector2(24,508),Vector2(178,178))
	if logbook.boarding:
		board_guard=button("PARRY",Vector2(646,612),Vector2(170,78),_board_parry)
		board_dash=button("DODGE",Vector2(846,612),Vector2(170,78),_board_evade)
		board_swing=button("CUT",Vector2(1046,612),Vector2(210,78),_board_cut)
		canvas.on_touch([board_guard,board_dash,board_swing])
		button("CLASS TRICKS",Vector2(1009,512),Vector2(247,70),_board_tricks)
	elif logbook.room>=0:
		action=button("FIT",Vector2(913,612),Vector2(343,78),_room_fit)
		button("BACK ON DECK",Vector2(992,18),Vector2(264,70),_room_leave)
	elif logbook.port<0:
		port_fire=button("PORT GUNS",Vector2(646,612),Vector2(170,78),func():_fire("port"))
		starboard_fire=button("STARBOARD",Vector2(846,612),Vector2(170,78),func():_fire("starboard"))
		canvas.on_touch([port_fire,starboard_fire])
		dock=button("DOCK",Vector2(1046,612),Vector2(210,78),_dock)
		action=null
		boat_button=null
	else:
		action=button("WALK TO THE MARK",Vector2(945,612),Vector2(311,78),_land)
		boat_button=button("CAST OFF",Vector2(945,512),Vector2(311,70),_cast)
		port_fire=null
		starboard_fire=null
		dock=null
	_update()


func _sea_destination() -> int:
	var pick:=0
	var best:=9999.0
	for i in logbook.harbours.size():
		var cost:float=logbook.boat.distance_to(logbook.harbours[i])
		if cost<best:
			best=cost
			pick=i
	return pick


func _update() -> void:
	if logbook.boarding:
		place.text="%s · %s" % [logbook.data["boarding"]["title"],logbook.opponent(logbook.capture).get("name","Drifting ship")]
		task.text="YOUR GUARD %d   ·   CAPTAIN %d" % [board.vigour,board.rival_vigour]
		var cue:=board.cue()
		canvas.shout(cue)
		aside.text=(board.exchange if not board.exchange.is_empty() else "Their guard blocks every cut: %s." % board.rival_profile()["teach"])
		board_guard.disabled=not board.sword_telegraph() or board.answer_due()!="parry" or board.parry_wait>0
		board_dash.disabled=board.evade_wait>0
		board_swing.disabled=board.swing_wait>0
		return
	if logbook.room>=0:
		var r: Dictionary=logbook.data["rooms"][logbook.room]
		var fitted: bool=logbook.upgrades.has(logbook.room)
		place.text="%s · SHIP PURSE %d" % [r["name"],logbook.ship_purse()]
		task.text=r["hint"]
		aside.text="Fitting installed." if fitted else "Walk to the ring to fit %s." % r["fitting"]
		action.text="INSTALLED" if fitted else "FIT · %d SILVER" % logbook.price(int(r["cost"]))
		action.disabled=fitted or logbook.room_foot.distance_to(Vector2(0,-1.40))>1.75 or logbook.ship_purse()<logbook.price(int(r["cost"]))
		return
	if logbook.port<0:
		var next:int=logbook.desired_port()
		var aim:Vector2=logbook.harbours[next]-logbook.boat
		var angle:=wrapf(atan2(aim.x,aim.y)-logbook.yaw,-PI,PI)
		var bearings:="ahead" if absf(angle)<0.24 else "%s %.0f°" % ["right" if angle<0 else "left",absf(rad_to_deg(angle))]
		var zone:int=int(logbook.port_data(next).get("region",0))
		place.text="%s · Hull %d/%d · %s" % [str(logbook.data["sectors"][zone]).to_upper(),logbook.hull,logbook.max_hull,logbook.port_data(next)["name"]]
		var side:String=logbook.aim_side()
		port_fire.disabled = side!="port" or logbook.guns_wait>0 or not logbook.surfaced()
		starboard_fire.disabled = side!="starboard" or logbook.guns_wait>0 or not logbook.surfaced()
		var close_int:=_sea_destination()
		var distance:float=logbook.boat.distance_to(logbook.harbours[close_int])
		dock.disabled=distance>Rules.DOCK_DISTANCE or not logbook.route_lock(close_int).is_empty() or logbook.battle!="" or not logbook.capture.is_empty()
		dock.text="DOCK" if distance>Rules.DOCK_DISTANCE else "LAND "+str(logbook.port_data(close_int)["name"]).to_upper().split(" ")[0]
		dock.add_theme_font_size_override("font_size",UI.font_size(19))
		return_button.disabled=logbook.battle!="" or not logbook.capture.is_empty()
		job_button.disabled=return_button.disabled
		if logbook.battle!="":
			var foe: Dictionary=logbook.opponent()
			canvas.shout("%s · TURN OR BRAKE" % ("IT DIVES AT YOU" if logbook.seabeast() else "VOLLEY") if logbook.volley_incoming() else "")
			task.text="%s · %d plate%s · %s" % [foe["name"],logbook.battle_hp,"" if logbook.battle_hp==1 else "s",("LINE UP YOUR SIDE" if side=="" else side.to_upper()+" SIDE READY")]
			var bearing: Vector2 = logbook.target - logbook.boat
			var rel := wrapf(atan2(bearing.x,bearing.y)-logbook.yaw,-PI,PI)
			var word := "right" if rel<0 else "left"
			aside.text="Target %s %.0f° · %.0f m · %s" % [word,absf(rad_to_deg(rel)),bearing.length(),"SUBMERGED" if not logbook.surfaced() else str(foe["label"])]
			if logbook.line_left>0 and logbook.line!=str(foe["label"]): aside.text+=" · "+logbook.line
		else:
			canvas.shout("")
			var barred:String=logbook.route_lock(close_int) if distance<=Rules.DOCK_DISTANCE else ""
			task.text="Bow toward %s  ·  %.0f m  ·  %s" % [logbook.port_data(next)["name"],aim.length(),bearings]
			var guidance:=_job_bearing()
			if not guidance.is_empty(): task.text=guidance
			var storm: Dictionary=logbook.storm()
			if not barred.is_empty():
				aside.text=barred
			elif logbook.calm_left>0.0:
				aside.text="STILL WATER UNDER THE KEEL · %.1f s" % logbook.calm_left
			elif not storm.is_empty():
				aside.text="%s · %s" % [storm["name"],storm["text"]]
			else:
				aside.text=logbook.line if logbook.line_left>0 else "Up sails, left/right steers. Dock within four metres."
			var mark:=_job_point()
			var ready: bool=not mark.is_empty() and logbook.boat.distance_to(mark["at"])<=Rules.DOCK_DISTANCE
			job_button.text=str(mark.get("verb","SEA JOBS")) if ready else "SEA JOBS"
			if not ready and not storm.is_empty() and logbook.class_choice==3 and not logbook.calm_debt:
				job_button.text=str(logbook.data["rites"]["name"])
				aside.text=str(logbook.data["rites"]["keel"])
	else:
		var id:int=logbook.port
		var beat:int=logbook.stories[id]
		var fame:String=logbook.standing()
		place.text="%s · Wanted %d%s · %d crew · Hull %d/%d" % [logbook.port_data(id)["name"],logbook.bounty,"" if fame.is_empty() else " · "+fame.capitalize(),logbook.crew.size(),logbook.hull,logbook.max_hull]
		task.text=logbook.line if logbook.line_left>0 else str(logbook.port_data(id)["entry"])
		aside.text="Walk toward the ring and press the action when it lights." if beat<3 and id>0 else "Back aboard at the boarding ring, or open the ship log."
		boat_button.disabled=logbook.foot.distance_to(Vector2(0,5.05))>2.6
		action.disabled=false
		if id>0 and beat<3:
			action.disabled=not logbook.in_reach(logbook.marker())
			action.text=str(logbook.port_data(id)["labels"][beat]).to_upper()
			if beat==1 and logbook.port_data(id).has("sequence"):
				var progress:int=int(logbook.island_steps.get(str(id),0))
				aside.text=str(logbook.port_data(id)["steps"][progress])
		elif id==2 and not logbook.hold_upgraded:
			action.disabled=not logbook.in_reach(Vector2(0,4.9))
			action.text="FIT THE HULL BRACE"
			aside.text="At the boarding ring: fit the recovered brace before you leave."
		elif id==3 and not logbook.prize:
			action.disabled=not logbook.in_reach(Rules.point(logbook.data["treasure"]["at"]))
			action.text="DIG FOR THE CACHE"
			aside.text=str(logbook.data["treasure"]["label"])
		elif logbook.can_dig_port():
			action.disabled=not logbook.in_reach(Rules.point(logbook.port_data(id)["dig"]["at"]))
			action.text="DIG FOR THE CACHE"
			aside.text=logbook.port_data(id)["dig"]["clue"]
			if logbook.chart_aids.has(str(id)):
				var offset:Vector2=Rules.point(logbook.port_data(id)["dig"]["at"])-logbook.foot
				aside.text+=" · Saved margin: %s %.1f m and %s %.1f m." % ["right" if offset.x>=0 else "left",absf(offset.x),"up" if offset.y<=0 else "down",absf(offset.y)]
		elif logbook.world_complete() and id==11:
			action.text="READ THE LAST WATCH"
		elif logbook.complete() and id<4:
			action.text="COMPLETE THE FIRST REGION"
		else:
			action.text="SHIP LOG"
		marker.position=at(logbook.marker())
		marker.visible=id!=0 and not (id==3 and beat>=3 and not logbook.prize) and not logbook.can_dig_port()
		if is_instance_valid(shore_parley): shore_parley.disabled=logbook.shore_facts(captain_sheet).is_empty()
		if is_instance_valid(signature_button):
			signature_button.disabled=logbook.signature_facts(captain_sheet).is_empty()
			signature_button.visible=not logbook.signature_here().is_empty()
		if id>0 and beat<3:
			var gap: Vector2 = logbook.marker()-logbook.foot
			aside.text="Ring · %s %.1f m · %s %.1f m" % ["right" if gap.x>=0 else "left",absf(gap.x),"up" if gap.y<=0 else "down",absf(gap.y)]


func _physics_process(dt:float) -> void:
	# The hulls stop under a card, so the water they sit on stops with them.
	if is_instance_valid(open_sea): open_sea.still=panel!=null or pause
	if stick==null or panel!=null or pause:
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
		logbook.steer(dt,-axis.x,-axis.y)
		_ride()
		_sync_coasts()
		var active: String=logbook.capture if not logbook.capture.is_empty() else logbook.battle
		if last_battle!=active:
			if is_instance_valid(target_model):
				if active=="" and logbook.battle_hp<=0 and target_model.get("beast")!=null: _let_sink()
				else: target_model.queue_free()
				target_model=null
			if active!="":
				var enemy_art: String=logbook.opponent(active).get("art","nearwater_monster" if logbook.seabeast() else "nearwater_enemy")
				target_model=instantiate(enemy_art,at(logbook.target))
				foe_draft=0.0 if logbook.surfaced() else -1.9
				foe_plates_seen=logbook.battle_hp
			else: open_sea.haunt(logbook.target,0.0)
			last_battle=active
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
			open_sea.haunt(logbook.target,0.0 if shows else 1.0)
			_stir(shows)
		_sink_on()
		_sync_splash()
		_sync_job_mark()
		if not logbook.capture.is_empty(): _capture_card()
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
	if logbook.battle_hp<foe_plates_seen: beast.hurt()
	foe_plates_seen=logbook.battle_hp
	beast.drive(shows,1.0-logbook.enemy_wait/logbook.volley_warning() if logbook.volley_incoming() else -1.0)


## Beaten, it stays in the picture just long enough to go under. The fight is over the moment the rules say so.
func _let_sink() -> void:
	if is_instance_valid(beaten): beaten.queue_free()
	beaten=target_model
	beaten.visible=true


func _sink_on() -> void:
	if is_instance_valid(beaten) and beaten.get("beast").sink():
		beaten.queue_free()
		beaten=null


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
	open_sea.follow(logbook.boat,logbook.yaw,absf(logbook.speed)/float(body["speed"]),float(body["silhouette"]))


func _camera(blend:float) -> void:
	var pos:=driver.position
	var ocean: bool=logbook.port<0 and not logbook.boarding and logbook.room<0
	if ocean: pos.y=0.0
	var dir:=Vector3(sin(logbook.yaw),0,cos(logbook.yaw)) if ocean else Vector3(0,0,-1)
	var eye:=pos-dir*(9.0 if ocean else 6.4)+Vector3(0,6.5 if ocean else 4.3,0)
	var look:=pos+dir*2.1+Vector3(0,0.8,0)
	if bout!=null:
		eye=bout.eye()
		look=bout.look()
	camera.position=camera.position.lerp(eye,blend if bout==null else blend*0.45)
	sight=look if blend>=1.0 else sight.lerp(look,minf(1.0,blend*1.6))
	camera.look_at(sight)


## Paused, or reading a card: nothing under it may act, however it was pressed.
func _held() -> bool:
	return pause or panel!=null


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
	var origin:=driver.global_position+Vector3(0,0.78,0)
	var finish:=at(logbook.target)+Vector3(0,0.46,0)
	if logbook.fire(side):
		Art.cue(self,"broadside")
		get_node("/root/Subs").cue("[Broadside]")
		_shot_line(origin,finish)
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


func _close() -> void:
	if is_instance_valid(panel): panel.queue_free()
	if is_instance_valid(dim): dim.queue_free()
	panel=null
	dim=null


func _choice() -> void:
	var d:Dictionary=logbook.port_data(logbook.port)
	var sheet:=_modal(str(d.get("speaker",d["guest"])),str(d["lines"][2]))
	for decision in ["share","keep"]:
		var v := str(d[decision])
		var tag := "  ·  LOVED +1" if decision=="share" else "  ·  FEARED +1 / 2 silver"
		sheet.add_child(UI.button(v+tag,func():
			logbook.story(2,decision)
			_close()
			_save(),66))
	sheet.add_child(UI.button("NOT YET",_close,56))


func _log() -> void:
	if _held(): return
	var text: PackedStringArray=[]
	for i in 4:
		var p:Dictionary=logbook.port_data(i)
		text.append("%s  %s" % ["◊" if logbook.visited.has(i) else "–",p["name"]])
	var sheet:=_modal("SHIP LOG","  /  ".join(text))
	sheet.add_child(label("Chart: %d shores walked  ·  Wanted: %d  ·  Shore caches: %d / 6" % [logbook.visited.size(),logbook.bounty,logbook.shore_digs.size()],21,"#edc589"))
	sheet.add_child(label("Crew: %s" % ("None aboard" if logbook.crew.is_empty() else ", ".join(logbook.crew)),22))
	sheet.add_child(label(logbook.standing_line(),21))
	sheet.add_child(label("Ship purse: %d   ·   Hold: %s   ·   Cache: %s" % [logbook.ship_purse(),"braced" if logbook.hold_upgraded else "plain","found" if logbook.prize else "unfound"],22))
	if logbook.port==3 and not logbook.prize:
		sheet.add_child(label(str(logbook.data["treasure"]["label"]),21,"#edc589"))
	sheet.add_child(UI.button("CLOSE LOG",_close,57))


func _finish() -> void:
	var note:=_modal(str(logbook.data["name"]).to_upper()+" CLEARED","Four harbours, three berth stories, one recovered cache and two dangers at sea. The south gangplank leads onward to Far Sound. Turn back to the Oar Tax to check the ledger any time.")
	note.add_child(UI.button(str(logbook.data["notices"]["return_deck"]).to_upper(),_deck,63))
	note.add_child(UI.button("STAY ASHORE",_close,54))


func _deck() -> void:
	if pause: return
	if logbook.boarding or logbook.room>=0 or logbook.battle!="" or not logbook.capture.is_empty(): return
	if logbook.ship_purse()<=0: _go_deck(false); return
	var sheet:=_modal("BACK TO THE OAR TAX","There are %d silver in the ship purse. The shipyard only takes silver that's still aboard." % logbook.ship_purse())
	sheet.add_child(UI.button("LEAVE IT ABOARD",func():_go_deck(false),62))
	sheet.add_child(UI.button("TAKE IT ASHORE AS COIN",func():_go_deck(true),62))
	sheet.add_child(UI.button("STAY HERE",_close,56))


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
		var talk:=_modal("YOUR NAME GETS ABOUT",str(word["line"]))
		panel.want.y=0
		talk.add_child(label(logbook.standing_line(),21,"#edc589"))
		talk.add_child(UI.button("CARRY ON",_close,62))
		return true
	var title:String={"argue":"%s WANTS A WORD","seasoned":"%s SIGNS ON","conflict":"%s IS LEAVING","turned":"%s HAS TURNED ON YOU"}.get(str(word["kind"]),"%s") % who.to_upper()
	var sheet:=_modal(title,str(word["line"]))
	panel.want.y=0
	sheet.add_child(Art.picture("portraits",who,Vector2(80,80)))
	if word["kind"]=="argue":
		sheet.add_child(label(str(logbook.data["drift"]["warn"]) % who,21,"#edc589"))
		if logbook.can_hear_out(who):
			sheet.add_child(UI.button("HEAR THEM OUT",func():
				logbook.support_mate(who,"crew")
				_close()
				_save(),62))
		sheet.add_child(UI.button("MY SHIP, MY CALL",_close,58))
	else: sheet.add_child(UI.button("CARRY ON",_close,62))
	return true


func _shipyard() -> void:
	if _held(): return
	if logbook.battle!="" or not logbook.capture.is_empty(): return
	var sheet:=_wide("ABOARD YOUR SHIP","Ship purse: %d silver. Spend winnings aboard before you return them to shore." % logbook.ship_purse())
	if not logbook.standing().is_empty(): sheet.add_child(label("They know your name here: prices are %s." % ("a silver kinder" if logbook.price(5)<5 else "a silver steeper"),20))
	sheet.add_child(label("HULLS · refit while moored",23,"#edc589"))
	for i in logbook.data["hulls"].size():
		var boat: Dictionary=logbook.data["hulls"][i]
		var status: String="IN SERVICE" if logbook.hull_kind==i else ("OWNED" if logbook.owns_hulls.has(i) else "%d SILVER" % logbook.price(int(boat["cost"])))
		var item:=UI.button("%s · %d PLANKS · %s" % [boat["name"],boat["hp"],status],func():
			if logbook.buy_hull(i): _save(); _scene(),58)
		item.disabled=logbook.port<0 or logbook.hull_kind==i or (not logbook.owns_hulls.has(i) and logbook.ship_purse()<logbook.price(int(boat["cost"])))
		sheet.add_child(item)
	sheet.add_child(label("ROOMS · walk inside to fit them",23,"#edc589"))
	for i in logbook.data["rooms"].size():
		var r: Dictionary=logbook.data["rooms"][i]
		sheet.add_child(UI.button("%s  ·  %s" % [r["name"],"FITTED" if logbook.upgrades.has(i) else r["fitting"]],func():
			if logbook.take_room(i): _save(); _scene(),58))


func _room_leave() -> void:
	if _held(): return
	logbook.room=-1
	_save()
	_scene()


func _room_fit() -> void:
	if _held(): return
	if logbook.room_foot.distance_to(Vector2(0,-1.4))<=1.75 and logbook.fit_room(logbook.room):
		Art.cue(self,"fit")
		get_node("/root/Subs").cue("[Fitting slots home]")
		_save()
		_scene()


func _wide(title: String, description: String) -> VBoxContainer:
	var root_controls:=_modal(title,description)
	var scroll:=ScrollContainer.new()
	# Four rows and the top of a fifth. Bigger text needs the height for the words above the list.
	scroll.custom_minimum_size=Vector2(806,378 if UI.font_size(100)<=100 else 265)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root_controls.add_child(scroll)
	var items:=VBoxContainer.new()
	items.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation",26)
	scroll.add_child(items)
	root_controls.add_child(UI.button("BACK",_close,54))
	return items


func _job_point() -> Dictionary:
	if not logbook.curse.is_empty():
		return {"at":logbook.cleanse_point(),"name":logbook.data["contracts"][logbook.curse]["name"],"verb":"BREAK CURSE","category":"curse"}
	if logbook.contract.is_empty(): return {}
	var d: Dictionary=logbook.data["contracts"][logbook.contract]
	return {"at":logbook.hunt_point() if d["category"]=="hunt" else Rules.point(d["at"]),"name":d["name"],
		"verb":"RECOVER" if d["category"]=="hunt" else "SEA JOBS","category":d["category"]}


func _job_bearing() -> String:
	var d:=_job_point()
	if d.is_empty(): return ""
	var pointer: Vector2=d["at"]-logbook.boat
	var angle:=wrapf(atan2(pointer.x,pointer.y)-logbook.yaw,-PI,PI)
	var tide: String=" · %s tide" % ("low" if logbook.tide<=5.0 else "high") if logbook.contract=="brine_packet" else ""
	return "%s · %.0f m · %s%s" % [d["name"],pointer.length(),"ahead" if absf(angle)<0.24 else "%s %.0f°" % ["right" if angle<0 else "left",absf(rad_to_deg(angle))],tide]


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
		if not logbook.knot_tide(): logbook.notice("Ease off the sail to knot the tide.")
		_save()
		return
	if logbook.port<0 and job_button.text=="BREAK CURSE":
		if not logbook.cleanse(): logbook.notice("Hold still inside the ring. The Wake Shadow also needs a north-facing bow.")
		_save()
		return
	if logbook.port<0 and job_button.text=="RECOVER":
		if not logbook.recover_hunt() and absf(logbook.speed)>1.4: logbook.notice("Let go of the sail and recover when stopped.")
		_save()
		return
	_job_list()


func _job_list() -> void:
	if pause: return
	var prompt: String="Pick one chart lead. The sea menu gives its bearing; the buoy is visible when you get close."
	if not logbook.curse.is_empty(): prompt="Active curse: %s. The compass leads to the cure before other jobs." % logbook.data["contracts"][logbook.curse]["name"]
	var sheet:=_wide("LEADS FROM THE WHARF",prompt)
	if not logbook.curse.is_empty():
		sheet.add_child(label(str(logbook.data["contracts"][logbook.curse]["label"]),23))
		return
	for id in logbook.data["contracts"]:
		var d: Dictionary=logbook.data["contracts"][id]
		var done: bool=logbook.cure_done.has(id) or logbook.contracts_done.has(id)
		var flag:=str(d["category"]).to_upper()
		if done: flag="IN THE LOG"
		elif id==logbook.contract: flag="PLOTTED"
		elif not logbook.job_open(id): flag="NEEDS WANTED %d" % d["fame"]
		elif logbook.job_pay(id)>0: flag+=" · PAYS %d MORE" % logbook.job_pay(id)
		var item:=UI.button("%s · %s" % [d["name"],flag],func():_job_details(id),58)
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
		sheet.add_child(label("Accepting brings the curse aboard until you reach its cure.",22,"#edc589"))
	sheet.add_child(UI.button("CHART THIS LEAD",func():
		if (id==logbook.contract and d["category"]!="curse") or logbook.accept_contract(id):
			_close()
			_save()
			_update(),62))
	sheet.add_child(UI.button("BACK TO LEADS",_job_list,55))


func _capture_card() -> void:
	var vessel: Dictionary=logbook.opponent(logbook.capture)
	var scene: Dictionary=logbook.data["boarding"]
	var sheet:=_modal(str(vessel["name"]).to_upper()+" · CRIPPLED",str(scene["prompt"]))
	for item in scene["choices"]:
		var id: String=item["id"]
		var offer:String="ROB · %d SILVER" % (logbook.rob_haul()+logbook.job_pay(logbook.capture)) if id=="rob" else str(item["label"])
		if id=="board": offer="BOARD · FIGHT FOR %d SILVER" % (4+logbook.job_pay(logbook.capture))
		if id=="sink" and logbook.job_pay(logbook.capture)>0: offer="SINK · %d SILVER FOR THE JOB" % logbook.job_pay(logbook.capture)
		sheet.add_child(UI.button(offer,func():
			if logbook.resolve_capture(id): _save(); _scene(),65))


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
	if board.evade>0: axis3=board_dodge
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
	if marker.visible and not warning: get_node("/root/Subs").warn("[The captain readies a cut]" if board.answer_due()=="parry" else "[The captain winds up a heavy blow]")
	if before!=board.vigour: _save()
	_board_done()


func _board_parry() -> void:
	if _held(): return
	if board.parry():
		board.exchange="Parry held · wait for contact"
		_save()


func _board_evade() -> void:
	if _held(): return
	if board.dodge()>0:
		var aim: Vector2=stick.axis
		board_dodge=Vector3(aim.x,0,aim.y).normalized() if aim.length()>0.15 else (driver.position-board_enemy.position).normalized()
		_save()


func _board_cut() -> void:
	if _held(): return
	if board.swing_wait>0.0: return
	var direction:=board_enemy.position-driver.position
	driver.rotation.y=atan2(direction.x,direction.z)
	Duel.cut(driver,self)
	Art.cue(self,"cut")
	board.swing(direction.length())
	_save()
	_board_done()


func _board_tricks() -> void:
	if _held(): return
	if board.step!="fight": return
	var sheet:=_wide("DECK TRICKS","Two honest dice and the listed stat. A miss costs a guard point, never your last.")
	for i in 4:
		var facts: Dictionary=board.trick_preview(i)
		if facts.is_empty(): continue
		sheet.add_child(UI.button("%s · need %d · +%d %s · %d/36" % [facts["label"],facts["target"],facts["bonus"],board.data["stats"][facts["stat"]],facts["pairs"]],func():
			board.use_trick(i)
			_close()
			_save()
			_board_done(),57))


func _board_done() -> void:
	if board.step=="fight": return
	get_node("/root/Subs").call_off()
	var won:=board.step=="charter"
	logbook.end_boarding(won)
	_save()
	_scene()


func _pause_help() -> void:
	if realm==null or stick==null: return
	if pause: return
	pause=true
	var sheet:=_modal("VOYAGE PAUSED","Your exact ship or room position is saved.")
	sheet.add_child(UI.button("RESUME",func(): pause=false; _close(),61))
	sheet.add_child(UI.button("SAVE AND TITLE",func():
		_save()
		get_node("/root/Loader").go("res://scenes/title.tscn"),59))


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


func _shot_line(from: Vector3, toward: Vector3) -> void:
	var flight:=MeshInstance3D.new()
	var core:=SphereMesh.new()
	core.height=0.36
	core.radius=0.18
	core.radial_segments=8
	core.rings=3
	flight.mesh=core
	var glow:=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Art.color("foam")
	flight.material_override=glow
	realm.add_child(flight)
	flight.global_position=from
	var transit:=create_tween()
	transit.tween_property(flight,"global_position",toward,0.23)
	transit.tween_property(flight,"scale",Vector3(3.3,2.2,3.3),0.10)
	transit.tween_callback(flight.queue_free)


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
	var note:=_wide("THE THREE WATERS","Follow actual harbor lights. Fast travel only from one visited mooring to another.")
	note.add_child(Art.picture("textures","deck_chart_paper",Vector2(805,108)))
	var shown: int=-1
	for i in logbook.harbours.size():
		var p:Dictionary=logbook.port_data(i)
		var zone:=int(p.get("region",0))
		if zone!=shown:
			shown=zone
			note.add_child(label(str(logbook.data["sectors"][zone]).to_upper(),23,"#edc589"))
		var visited:bool=logbook.visited.has(i)
		var status: String="HERE" if logbook.port==i else ("VISITED" if visited else "UNREACHED")
		var button_at:=UI.button("%s · %s" % [p["name"],status],func():
			if logbook.travel_to(i): _save(); _scene(),57)
		button_at.disabled=logbook.port<0 or logbook.port==i or not visited
		note.add_child(button_at)


func _crew_book() -> void:
	if pause: return
	if logbook.battle!="" or logbook.capture!="": return
	var sheet:=_wide("WHO'S STILL ABOARD","Pick one mate for a matching check. A mate never fights in your stead.")
	if logbook.crew.is_empty(): sheet.add_child(label("No one aboard. Meet people ashore.",22))
	for sailor in logbook.crew:
		var who:=str(sailor)
		var facts:Dictionary=logbook.mate_profile(who)
		if facts.is_empty(): continue
		var title: String="%s · +%d %s%s" % [who,logbook.mate_worth(who),facts["skill"],(" · ACTIVE" if who==logbook.mate else "")+(" · WANTS A WORD" if logbook.quarrels.has(who) else "")]
		sheet.add_child(UI.button(title,func():_mate_details(who),61))
	for sailor in logbook.past_mates:
		var after:Dictionary=logbook.past_mates[sailor]
		sheet.add_child(label("%s · %s" % [sailor,after["line"]],20,"#edc589"))


func _mate_details(who:String) -> void:
	var f:Dictionary=logbook.mate_profile(who)
	var cross:bool=logbook.quarrels.has(who)
	var sheet:=_modal(who,str(f["argues"]) if cross else str(f["fate_aboard"]))
	sheet.add_child(Art.picture("portraits",who,Vector2(80,80)))
	sheet.add_child(label("Shore check: +%d to %s · values %s" % [logbook.mate_worth(who),f["skill"],"firm control" if int(f["lean"])<0 else "keeping the crew's promises"],21,"#edc589"))
	if logbook.can_hear_out(who):
		sheet.add_child(UI.button("HEAR THEM OUT",func():
			logbook.support_mate(who,"crew")
			_save()
			_mate_details(who),62))
	sheet.add_child(UI.button("ASK THEM TO COME ASHORE",func():
		logbook.choose_mate(who)
		_save()
		_crew_book(),62))
	sheet.add_child(UI.button("DISCUSS ENDING THEIR BERTH",func():_mate_release(who),55))
	sheet.add_child(UI.button("BACK TO THE CREW",_crew_book,55))


func _mate_release(who:String) -> void:
	var f:Dictionary=logbook.mate_profile(who)
	var sheet:=_modal("END THEIR BERTH?","They won't follow you or add a roll bonus afterward.")
	sheet.add_child(label(str(f["fate_ashore"]),20))
	sheet.add_child(UI.button("LET THEM LEAVE",func():
		if logbook.lose_mate(who,"release"): _save()
		_crew_book(),62))
	sheet.add_child(UI.button("KEEP THEIR BERTH",func():_mate_details(who),54))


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
	var sheet:=_modal("%s · PRIVATE PARLEY" % d["name"],"One chance to get three silver off the disputed manifest. A miss costs %d silver. The harbor story is still available." % facts["cost"])
	var names:Array=Art.catalog()["voyage"]["stats"]
	var facts_text:="%s · 2d6 + %d %s + %d from your mate ≥ %d · %d / 36" % [str(facts["kind"]).capitalize(),facts["bonus"],names[facts["stat"]],facts["crew"],facts["target"],facts["pairs"]]
	sheet.add_child(label(facts_text,23,"#edc589"))
	if int(facts["standing_effect"])!=0: sheet.add_child(label("Your name makes this %s: %s." % ["easier" if int(facts["standing_effect"])<0 else "harder",logbook.standing()],20))
	if not str(facts["faction"]).is_empty(): sheet.add_child(label(str(facts["faction"]),20))
	sheet.add_child(UI.button("ROLL BOTH DICE",func():
		var result:Dictionary=logbook.roll_shore(captain_sheet)
		if not result.is_empty(): _save(); _shore_result(result),64))
	sheet.add_child(UI.button("LEAVE IT",_close,54))


func _shore_result(result:Dictionary) -> void:
	var dice:Array=result["dice"]
	var text:="%d and %d · total %d / target %d" % [dice[0],dice[1],result["total"],result["target"]]
	var panel_at:=_modal("MANIFEST AGREED" if result["passed"] else "MANIFEST REFUSED",text)
	panel_at.add_child(label("Three silver and a louder bounty." if result["passed"] else "Settlement: %d silver." % result["cost"],21))
	panel_at.add_child(UI.button("BACK ASHORE",_close,61))


func _shore_detail() -> void:
	if not logbook.in_reach(logbook.marker()): return
	var p:Dictionary=logbook.port_data(logbook.port)
	var next:int=int(logbook.island_steps.get(str(logbook.port),0))
	var step_id:String=p["sequence"][next]
	var clue: String="At the shore mark: %s." % str(p["steps"][next]).to_lower()
	var card:=_modal(str(p["labels"][1]).to_upper(),clue)
	card.add_child(label(str(p["lines"][1]),23,"#edc589"))
	card.add_child(UI.button(str(p["steps"][next]).to_upper(),func():
		logbook.story(1,step_id)
		_close()
		_save()
		_update(),65))
	card.add_child(UI.button("WAIT HERE",_close,54))


func _last_watch_note() -> void:
	var plot:Dictionary=Art.catalog()["voyage"]["finale"]
	var card:=_modal(str(plot["place"]).to_upper(),str(plot["opening"]))
	card.add_child(UI.button("SAIL OUT TO THE LAST WATCH",func():
		_save()
		if Finale.enter_from(logbook):
			get_node("/root/Loader").go("res://scenes/pirate/finale.tscn"),64))
	card.add_child(UI.button("BACK TO THE SHORE",_close,61))



func _show_signature() -> void:
	if _held(): return
	var shown:Dictionary=logbook.signature_facts(captain_sheet)
	if shown.is_empty(): return
	var readout:="%d / 36 · 2d6 + %d stat + %d mate, target %d. A miss costs %d silver and the chance." % [shown["pairs"],shown["bonus"],shown["crew"],shown["target"],shown["cost"]]
	var card:=_modal(str(shown["name"]),str(shown["line"]))
	card.add_child(label(readout,22,"#dfad71"))
	card.add_child(label(str(logbook.data["signature_effects"][shown["effect"]]),21))
	card.add_child(UI.button("TAKE THE CHANCE",func():
		var result:Dictionary=logbook.roll_signature(captain_sheet)
		if not result.is_empty():
			_save()
			var title:="CLASS MOMENT HELD" if result["passed"] else "CLASS MOMENT LOST"
			var faces:Array=result["dice"]
			var print_card:=_modal(title,"%d + %d · total %d / %d" % [faces[0],faces[1],result["total"],result["target"]])
			print_card.add_child(label(str(logbook.data["signature_effects"][shown["effect"]]) if result["passed"] else "Paid %d silver. The opportunity is recorded." % result["cost"],22))
			print_card.add_child(UI.button("BACK ASHORE",func():_close(); _scene(),60)),64))
	card.add_child(UI.button("NOT YET",_close,55))
