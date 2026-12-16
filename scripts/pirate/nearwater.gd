extends Node3D
const Art = preload("res://scripts/pirate_assets.gd")
const UI = preload("res://scripts/ui.gd")
const Rules = preload("res://scripts/pirate/nearwater_rules.gd")
const StateFile = preload("res://scripts/save_game.gd")
const Stick = preload("res://scripts/pirate/spine_stick.gd")
const SAVE := "user://pirate_nearwater_v1.json"
var logbook = Rules.new()
var camera: Camera3D
var realm: Node3D
var driver: Node3D
var target_model: Node3D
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


static func wipe_new_voyage() -> void:
	var d:=StateFile.new()
	d.path=SAVE
	d.clear()
	d.free()


func _ready() -> void:
	var shelf:=StateFile.new()
	shelf.path=SAVE
	var raw:=shelf.read()
	shelf.free()
	if not logbook.restore(raw):
		var role:=int(get_tree().root.get_meta("nearwater_role",0))
		logbook.open(role)
		logbook.arrive(0)
	realm=Node3D.new()
	add_child(realm)
	camera=Camera3D.new()
	camera.fov=55
	camera.current=true
	camera.far=190.0
	add_child(camera)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-47,-32,0)
	sun.light_energy=0.84
	sun.shadow_enabled=not get_node("/root/Settings").get_value("low_graphics")
	add_child(sun)
	var backdrop:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#526f7e")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#e1e1cd")
	e.ambient_light_energy=0.53
	backdrop.environment=e
	add_child(backdrop)
	var layer:=CanvasLayer.new()
	add_child(layer)
	canvas=Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.theme=UI.theme()
	layer.add_child(canvas)
	_scene()


func at(p: Vector2) -> Vector3:
	return Vector3(p.x,0,p.y)


func instantiate(key: String,p: Vector3) -> Node3D:
	var packed:=Art.asset("models",key) as PackedScene
	var a: Node3D=packed.instantiate() if packed!=null else Node3D.new()
	realm.add_child(a)
	a.position=p
	return a


func _scene() -> void:
	for child in realm.get_children():
		realm.remove_child(child)
		child.queue_free()
	target_model=null
	last_battle=""
	if logbook.port<0:
		var water:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(170,195)
		water.mesh=plane
		water.position=Vector3(0,-0.19,-34)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Art.color("water")
		mat.roughness=0.36
		water.material_override=mat
		realm.add_child(water)
		for i in 4:
			var strip: Vector2 = logbook.harbours[i]
			var land := instantiate(str(logbook.port_data(i)["art"]),at(strip)+Vector3(0,0.19,4.7))
			land.scale=Vector3(0.44,0.74,0.44)
			var beacon := instantiate("voyage_marker",at(strip))
			beacon.scale=Vector3(1.75,1.0,1.75)
		driver=instantiate("nearwater_ship",at(logbook.boat))
		driver.rotation.y=logbook.yaw
		marker=null
		guest=null
	else:
		var world: Dictionary=logbook.port_data(logbook.port)
		instantiate(str(world["art"]),Vector3.ZERO)
		driver=instantiate("voyage_hero",at(logbook.foot))
		driver.rotation.y=PI
		marker=instantiate("voyage_marker",at(logbook.marker()))
		var rope:=instantiate("voyage_marker",Vector3(0,0.02,5.05))
		rope.scale=Vector3(0.7,0.4,0.7)
		guest=instantiate("voyage_hero",Vector3(0,0,-0.85)) if logbook.port>0 else null
	_camera(1.0)
	_hud()


func label(value: String, h: int, c: String="#fff0d0") -> Label:
	var l:=UI.label(value,h,Color(c))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l


func plate(pos: Vector2, extent: Vector2, opacity:float) -> PanelContainer:
	var pad:=PanelContainer.new()
	pad.position=pos
	pad.size=extent
	pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var s:=StyleBoxFlat.new()
	s.bg_color=Color(0.09,0.08,0.14,opacity)
	s.border_color=Color("#b98f65")
	s.set_border_width_all(2)
	s.set_corner_radius_all(9)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=10
	s.content_margin_bottom=10
	pad.add_theme_stylebox_override("panel",s)
	canvas.add_child(pad)
	return pad


func button(value:String, at_screen:Vector2, extent:Vector2, action_cb:Callable) -> Button:
	var b:=UI.button(value,action_cb,58)
	b.position=at_screen
	b.size=extent
	canvas.add_child(b)
	return b


func _hud() -> void:
	for c in canvas.get_children():
		canvas.remove_child(c)
		c.queue_free()
	panel=null
	dim=null
	var header:=plate(Vector2(23,18),Vector2(755,148),0.91)
	var words:=VBoxContainer.new()
	header.add_child(words)
	place=label("",24,"#edc589")
	task=label("",23)
	aside=label("",19,"#edc589")
	words.add_child(place)
	words.add_child(task)
	words.add_child(aside)
	button("SHIP LOG",Vector2(812,22),Vector2(174,62),_log)
	return_button=button("RETURN TO DECK",Vector2(1004,22),Vector2(246,62),_deck)
	stick=Stick.new()
	stick.position=Vector2(24,508)
	stick.size=Vector2(178,178)
	canvas.add_child(stick)
	if logbook.port<0:
		port_fire=button("PORT GUNS",Vector2(657,607),Vector2(181,73),func():_fire("port"))
		starboard_fire=button("STARBOARD",Vector2(853,607),Vector2(183,73),func():_fire("starboard"))
		dock=button("DOCK",Vector2(1051,607),Vector2(196,73),_dock)
		action=null
		boat_button=null
	else:
		action=button("WALK TO THE MARK",Vector2(936,607),Vector2(311,74),_land)
		boat_button=button("CAST OFF",Vector2(954,524),Vector2(294,64),_cast)
		port_fire=null
		starboard_fire=null
		dock=null
	_update()


func _sea_destination() -> int:
	var pick:=0
	var best:=9999.0
	for i in 4:
		var cost:float=logbook.boat.distance_to(logbook.harbours[i])
		if cost<best:
			best=cost
			pick=i
	return pick


func _update() -> void:
	if logbook.port<0:
		var next:int=logbook.desired_port()
		var aim:Vector2=logbook.harbours[next]-logbook.boat
		var angle:=wrapf(atan2(aim.x,aim.y)-logbook.yaw,-PI,PI)
		var bearings:="ahead" if absf(angle)<0.24 else "%s %.0f°" % ["right" if angle<0 else "left",absf(rad_to_deg(angle))]
		place.text="%s · Hull %d/%d · %s" % [str(logbook.data["name"]).to_upper(),logbook.hull,logbook.max_hull,logbook.port_data(next)["name"]]
		var side:String=logbook.aim_side()
		port_fire.disabled = side!="port" or logbook.guns_wait>0 or not logbook.surfaced()
		starboard_fire.disabled = side!="starboard" or logbook.guns_wait>0 or not logbook.surfaced()
		var close_int:=_sea_destination()
		var distance:float=logbook.boat.distance_to(logbook.harbours[close_int])
		dock.disabled=distance>Rules.DOCK_DISTANCE or not logbook.route_lock(close_int).is_empty() or logbook.battle!=""
		dock.text="DOCK" if distance>Rules.DOCK_DISTANCE else "LAND "+str(logbook.port_data(close_int)["name"]).to_upper().split(" ")[0]
		dock.add_theme_font_size_override("font_size",UI.font_size(19))
		return_button.disabled=logbook.battle!=""
		if logbook.battle!="":
			var foe: Dictionary=logbook.data[logbook.battle]
			task.text="%s · %d plates · %s" % [foe["name"],logbook.battle_hp,"LINE UP YOUR SIDE" if side=="" else side.to_upper()+" SIDE READY"]
			var bearing: Vector2 = logbook.target - logbook.boat
			var rel := wrapf(atan2(bearing.x,bearing.y)-logbook.yaw,-PI,PI)
			var word := "right" if rel<0 else "left"
			aside.text="Target %s %.0f° · %.0f m · %s" % [word,absf(rad_to_deg(rel)),bearing.length(),"SUBMERGED" if not logbook.surfaced() else str(foe["label"])]
		else:
			task.text="Bow toward %s  ·  %.0f m  ·  %s" % [logbook.port_data(next)["name"],aim.length(),bearings]
			aside.text=logbook.line if logbook.line_left>0 else "Up sails, left/right steers. Dock within four metres."
	else:
		var id:int=logbook.port
		var beat:int=logbook.stories[id]
		place.text="%s · %s · %d crew · Hull %d/%d" % [logbook.port_data(id)["name"],"WELCOME" if beat<3 else "BERTH OPEN",logbook.crew.size(),logbook.hull,logbook.max_hull]
		task.text=logbook.line if logbook.line_left>0 else str(logbook.port_data(id)["entry"])
		aside.text="Walk toward the ring and press the action when it lights." if beat<3 and id>0 else "Back aboard at the boarding ring, or open the ship log."
		boat_button.disabled=logbook.foot.distance_to(Vector2(0,5.05))>2.6
		action.disabled=false
		if id>0 and beat<3:
			action.disabled=not logbook.in_reach(logbook.marker())
			action.text=str(logbook.port_data(id)["labels"][beat]).to_upper()
		elif id==2 and not logbook.hold_upgraded:
			action.disabled=not logbook.in_reach(Vector2(0,4.9))
			action.text="FIT THE HULL BRACE"
			aside.text="At the boarding ring: fit the recovered brace before you leave."
		elif id==3 and not logbook.prize:
			action.disabled=not logbook.in_reach(Rules.point(logbook.data["treasure"]["at"]))
			action.text="DIG FOR THE CACHE"
			aside.text=str(logbook.data["treasure"]["label"])
		elif logbook.complete():
			action.text="COMPLETE THE FIRST REGION"
		else:
			action.text="SHIP LOG"
		marker.position=at(logbook.marker())
		marker.visible=id!=0 and not (id==3 and beat>=3 and not logbook.prize)
		if id>0 and beat<3:
			var gap: Vector2 = logbook.marker()-logbook.foot
			aside.text="Ring · %s %.1f m · %s %.1f m" % ["right" if gap.x>=0 else "left",absf(gap.x),"up" if gap.y<=0 else "down",absf(gap.y)]


func _physics_process(dt:float) -> void:
	if stick==null or panel!=null:
		return
	var axis:Vector2=stick.axis
	if axis.is_zero_approx(): axis=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if logbook.port<0:
		var was:String=logbook.battle
		logbook.steer(dt,-axis.x,-axis.y)
		driver.position=at(logbook.boat)
		driver.rotation.y=logbook.yaw
		if was!=logbook.battle or last_battle!=logbook.battle:
			if is_instance_valid(target_model):
				target_model.queue_free()
				target_model=null
			if logbook.battle!="":
				target_model=instantiate("nearwater_enemy" if logbook.battle=="fleet" else "nearwater_monster",at(logbook.target))
			last_battle=logbook.battle
			_save()
		if is_instance_valid(target_model):
			target_model.position.y=0.0 if logbook.surfaced() else -0.75
			target_model.rotation.y+=dt*0.17
	else:
		logbook.walk(dt,axis)
		driver.position=at(logbook.foot)
		if axis.length()>0.05:
			driver.rotation.y=lerp_angle(driver.rotation.y,atan2(axis.x,axis.y),minf(dt*12,1))
	_camera(minf(dt*7.4,1))
	_update()
	save_left-=dt
	if save_left<=0:
		_save()
		save_left=1.25


func _camera(blend:float) -> void:
	var pos:=driver.position
	var dir:=Vector3(sin(logbook.yaw),0,cos(logbook.yaw)) if logbook.port<0 else Vector3(0,0,-1)
	var eye:=pos-dir*(9.0 if logbook.port<0 else 6.4)+Vector3(0,6.5 if logbook.port<0 else 4.3,0)
	camera.position=camera.position.lerp(eye,blend)
	camera.look_at(pos+dir*2.1+Vector3(0,0.8,0))


func _dock() -> void:
	if logbook.arrive(_sea_destination()):
		_save()
		_scene()


func _cast() -> void:
	if logbook.foot.distance_to(Vector2(0,5.05))<=2.6 and logbook.cast_off():
		_save()
		_scene()


func _fire(side:String) -> void:
	if logbook.fire(side):
		get_node("/root/Audio").sfx("click")
		_save()
		_update()


func _land() -> void:
	var port:int=logbook.port
	var beat:int=logbook.stories[port]
	if port>0 and beat<3:
		if beat==2:
			if logbook.in_reach(logbook.marker()): _choice()
		elif logbook.story(beat,"hear" if beat==0 else "find"):
			_save()
	elif port==2 and not logbook.hold_upgraded:
		if logbook.upgrade_hold(): _save()
	elif port==3 and not logbook.prize:
		if logbook.dig(): _save()
	elif logbook.complete():
		_finish()
	else:
		_log()
	_update()


func _modal(title:String, description:String) -> VBoxContainer:
	_close()
	stick.cancel()
	dim=ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color(0.03,0.03,0.06,0.48)
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	canvas.add_child(dim)
	panel=plate(Vector2(205,128),Vector2(870,464),0.98)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",14)
	panel.add_child(col)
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
	var sheet:=_modal(str(d["guest"]),str(d["lines"][2]))
	for decision in ["share","keep"]:
		var v := str(d[decision])
		var tag := "  ·  LOVED +1" if decision=="share" else "  ·  FEARED +1 / 2 silver"
		sheet.add_child(UI.button(v+tag,func():
			logbook.story(2,decision)
			_close()
			_save(),66))
	sheet.add_child(UI.button("NOT YET",_close,56))


func _log() -> void:
	var text: PackedStringArray=[]
	for i in 4:
		var p:Dictionary=logbook.port_data(i)
		text.append("%s  %s" % ["◆" if logbook.visited.has(i) else "○",p["name"]])
	var sheet:=_modal("SHIP LOG","  /  ".join(text))
	sheet.add_child(label("Crew: %s" % ("None aboard" if logbook.crew.is_empty() else ", ".join(logbook.crew)),22))
	sheet.add_child(label("Reputation: %d   ·   Silver: %d   ·   Hold: %s   ·   Cache: %s" % [logbook.reputation,logbook.silver,"braced" if logbook.hold_upgraded else "plain","found" if logbook.prize else "unfound"],22))
	if logbook.port==3 and not logbook.prize:
		sheet.add_child(label(str(logbook.data["treasure"]["label"]),21,"#edc589"))
	sheet.add_child(UI.button("CLOSE LOG",_close,57))


func _finish() -> void:
	var note:=_modal(str(logbook.data["name"]).to_upper()+" CLEARED","Four harbours, three berth stories, one recovered cache and two dangers at sea. Enter the deck to answer the Fleet when you’re ready.")
	note.add_child(UI.button(str(logbook.data["notices"]["return_deck"]).to_upper(),_deck,63))
	note.add_child(UI.button("STAY ASHORE",_close,54))


func _deck() -> void:
	var vessel_file:=StateFile.new()
	vessel_file.path="user://pirate_voyage_v1.json"
	var before:=vessel_file.read()
	if not before.is_empty():
		var old_total:=int(before.get("nearwater_silver",0))
		var award:=maxi(0,logbook.silver-old_total)
		before["nearwater_silver"]=logbook.silver
		before["coin"]=int(before.get("coin",0))+award
		before["active_scene"]="spine"
		if vessel_file.write(before):
			logbook.transferred=logbook.silver
	vessel_file.free()
	_save()
	get_node("/root/Loader").go("res://scenes/pirate/spine.tscn")


func _save() -> void:
	var file:=StateFile.new()
	file.path=SAVE
	file.write(logbook.snapshot())
	file.free()


func _notification(what:int) -> void:
	if realm!=null and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
