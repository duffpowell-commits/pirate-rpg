extends Node3D
const Art=preload("res://scripts/pirate_assets.gd")
const Story=preload("res://scripts/pirate/finale_rules.gd")
const UI=preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const File=preload("res://scripts/save_game.gd")
const StuckSave=preload("res://scripts/pirate/stuck_save.gd")
const Stick=preload("res://scripts/pirate/spine_stick.gd")
const SafeFrame=preload("res://scripts/pirate/safe_frame.gd")
const Card=preload("res://scripts/pirate/card.gd")
const Big=preload("res://scripts/pirate/big.gd")
const Compass=preload("res://scripts/pirate/compass.gd")
const Round=preload("res://scripts/pirate/round.gd")
const Score=preload("res://scripts/pirate/score.gd")
const Duel=preload("res://scripts/salt/duel.gd")
const Weather=preload("res://scripts/salt/weather.gd")
const SAVE:="user://pirate_finale_v1.json"
var story:=Story.new()
var realm:Node3D
var lens:Camera3D
var hero:Node3D
var cast:Node3D
var bout:RefCounted
var sight:=Vector3.ZERO
var hint:Node3D
var overlay:Control
var thumb:Control
var deck_action:Button
var cut:Button
var guard:Button
var tricks:Button
var dodge:Button
var status:Label
var compass:Control
var score:Control
var caption:Label
var beats:Label
var panel:Control
var escape_vector:=Vector2.ZERO
var left_to_save:=0.8
var scene_hint:=""
var pause := false
var curtain := 0.0                     # seconds left to watch the last fight after the rules have ended it


static func wipe() -> void:
	var save:=File.new()
	save.path=SAVE
	save.clear()
	save.free()


static func enter_from(sea:RefCounted) -> bool:
	var navigator:=File.new()
	navigator.path="user://pirate_voyage_v1.json"
	var before:=navigator.read()
	var choice:=Story.new()
	if not choice.begin(sea,before): navigator.free(); return false
	var stage:=File.new()
	stage.path=SAVE
	var success:=stage.write(choice.snapshot())
	stage.free()
	if success:
		before["active_scene"]="finale"
		before["bounty"]=maxi(int(before.get("bounty",0)),sea.bounty)
		success=navigator.write(before)
	navigator.free()
	return success


@onready var follow := preload("res://scripts/pirate/return_cut.gd").new()


func _ready() -> void:
	add_child(follow)
	var d:=File.new()
	d.path=SAVE
	var raw:=d.read()
	d.free()
	var took:bool=story.restore(raw)
	if StuckSave.caught(self,SAVE,raw,took): return
	if not took:
		get_node("/root/Loader").call_deferred("go","res://scenes/pirate/nearwater.tscn")
		return
	realm=Node3D.new()
	add_child(realm)
	_drop("voyage_finale",Vector3.ZERO)
	hero=_drop("voyage_hero",_at(story.foot))
	Duel.arm(hero,str(story.duel.role_profile()["asset"]))
	hero.rotation.y=PI
	hint=_drop("voyage_marker",Vector3.ZERO)
	add_child(Weather.new("storm"))
	lens=Camera3D.new()
	lens.fov=57
	add_child(lens)
	lens.current=true
	var layer:=CanvasLayer.new()
	add_child(layer)
	overlay=SafeFrame.new()
	overlay.theme=UI.theme()
	layer.add_child(overlay)
	_draw()
	_camera(1.0)


func _at(p:Vector2) -> Vector3:
	return Vector3(p.x,0,p.y)


func _drop(name:String, pos:Vector3) -> Node3D:
	var shape:=Art.asset("models",name) as PackedScene
	var part: Node3D=shape.instantiate() if shape!=null else Node3D.new()
	realm.add_child(part)
	part.position=pos
	return part


func _copy(value:String, points:int, tint:Color=Color("#ffe9bf")) -> Label:
	var row:=UI.label(value,points,tint)
	row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return row


func _button(text:String, at:Vector2, size:Vector2, action:Callable) -> Button:
	var b:=Big.button(text,action)
	overlay.pin(b,at,size)
	return b


func _paper(size:Vector2) -> Card:
	var a:=Card.new(size,_paper_look(),24)
	overlay.add_child(a)
	return a


func _paper_look() -> StyleBox:
	if not UI.contrast(): return Board.cut("board",Vector2(20,15))
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#191826")
	style.border_color=Color("#b38c54")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left=20
	style.content_margin_right=20
	style.content_margin_top=12
	style.content_margin_bottom=12
	return style


func _clear() -> void:
	if story.stage!="duel": get_node("/root/Subs").call_off()
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	# A card opened and shut in the middle of the fight leaves the fighters as they are.
	if story.stage!="duel" or curtain>0.0 or not is_instance_valid(cast):
		if bout!=null: bout.finish()
		bout=null
		if is_instance_valid(cast) and story.stage!="ending":      # Slate stays kneeling behind the ending
			cast.queue_free()
			cast=null
	curtain=0.0
	thumb=null
	compass=null
	panel=null


func _draw() -> void:
	_clear()
	hint.visible=false
	match story.stage:
		"war_choice": _choose()
		"ending": _ending(false)
		"final_credits": _ending(true)
		_:
			var slate:=PanelContainer.new()
			slate.mouse_filter=Control.MOUSE_FILTER_IGNORE
			slate.add_theme_stylebox_override("panel",_paper_look())
			overlay.pin(slate,Vector2(24,18),Vector2(900,145))
			var header:=VBoxContainer.new()
			slate.add_child(header)
			status=_copy("",25,Color("#dfad71"))
			caption=_copy("",22)
			beats=_copy("",19)
			score=Score.new()
			score.visible=story.stage=="duel"
			status.visible=not score.visible
			header.add_child(score)
			header.add_child(status)
			header.add_child(caption)
			header.add_child(beats)
			Big.navigation(_button("PAUSE",Vector2(1072,18),Vector2(184,84),_help))
			compass=Compass.new()
			overlay.pin(compass,Compass.PLACE,Compass.SIZE)
			thumb=Stick.new()
			overlay.pin(thumb,Stick.PLACE,Stick.EXTENT)
			if story.stage=="duel":
				if bout==null:
					cast=_drop("voyage_hero",_at(story.rival_foot))
					Duel.wear(cast,Duel.look_of(story.duel.enemy))
					Duel.recolour(cast,"rival")
					Duel.arm(hero,str(story.duel.role_profile()["asset"]))
					bout=Duel.new(hero,cast)
					bout.tick(story.duel)
				guard=Round.make("PARRY","shield",_parry,"quick cut",126)
				dodge=Round.make("DODGE","boot",_dodge,"heavy blow",126)
				cut=Round.make("ATTACK","sword",_strike,"wait for it",168)
				tricks=Round.make("TRICKS","spark",_tricks,"4 left",126)
				overlay.duel_pad(cut,guard,dodge,tricks)
			else:
				deck_action=Big.main(Big.button("",_objective))
				overlay.pin(deck_action,Vector2(900,594),Vector2(356,104))
				hint.visible=true
			_status()


func _choose() -> void:
	var sheet:=_paper(Vector2(910,495)).column
	sheet.add_child(_copy(str(story.storybook["place"]).to_upper(),38,Color("#dfad71")))
	sheet.add_child(_copy(str(story.storybook["opening"]),24))
	for route in story.storybook["routes"]:
		var info: Dictionary=story.storybook["routes"][route]
		sheet.add_child(Big.button(str(info["title"]).to_upper(),func():_confirm(route),str({"words":"Use proof, not swords","water":"Sneak everyone out","steel":"One duel to settle it"}.get(route,""))))
	sheet.add_child(Big.button("SAVE AND QUIT",_exit))


func _confirm(route:String) -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	var details:Dictionary=story.storybook["routes"][route]
	var sheet:=_paper(Vector2(870,410)).column
	sheet.add_child(_copy(str(details["title"]).to_upper(),34,Color("#dfad71")))
	sheet.add_child(_copy(str(details["stakes"]),25))
	sheet.add_child(Big.main(Big.button("DO IT THIS WAY",func():
		if story.pick(route):
			_save()
			_draw())))
	sheet.add_child(Big.button("LOOK AT THE OTHER WAYS",_draw,"Nothing is decided yet"))


func _status() -> void:
	if story.stage=="objectives":
		var v:Dictionary=story.storybook["routes"][story.route]
		var gap:=story.marker()-story.foot
		var there:=gap.length()<=1.64
		var what:=str(v["labels"][story.stage_step])
		status.text="%s   ·   Step %d of %d" % [v["title"],story.stage_step+1,v["actions"].size()]
		caption.text=scene_hint if not scene_hint.is_empty() else str(v["stakes"])
		hint.position=_at(story.marker())
		compass.aim(what,gap,1.64)
		deck_action.text=what.to_upper()
		Big.explain(deck_action,str(v["whys"][story.stage_step]))
		deck_action.disabled=not there
		beats.text="You’re here. Press the gold button." if there else "Goal: %s. Follow the compass to the gold ring." % what
	elif story.stage=="duel":
		compass.rest()
		status.text="YOUR HEALTH %d   ·   %s %d" % [story.duel.vigour,str(story.duel.rival_profile()["name"]).to_upper(),story.duel.rival_vigour]
		score.show_as(false,["YOU",story.duel.vigour,maxi(6,story.duel.vigour)],[str(story.duel.rival_profile()["name"]).to_upper(),story.duel.rival_vigour,maxi(int(story.duel.rival_profile()["vigour"]),story.duel.rival_vigour)])
		overlay.shout(story.duel.cue())
		caption.text=story.duel.exchange if not story.duel.exchange.is_empty() else "Attacks bounce off until you %s." % story.duel.rival_profile()["teach"]
		var gap := hero.position.distance_to(cast.position)
		beats.text=follow.instruction(story.duel,gap)
		guard.disabled=not story.duel.sword_telegraph() or story.duel.answer_due()!="parry" or story.duel.parry_wait>0
		dodge.disabled=story.duel.evade_wait>0
		cut.disabled=story.duel.swing_wait>0 or story.duel.closing>0
		Big.explain(cut,follow.hint(story.duel,gap))
		Big.explain(tricks,"%d left" % (4-story.duel.tricks_spent.size()))
		tricks.disabled=story.duel.tricks_spent.size()>=4 or story.duel.closing>0
		cut.lit=story.duel.rival_open()
		guard.lit=not guard.disabled
		dodge.lit=story.duel.sword_telegraph() and story.duel.answer_due()=="dodge"
		cut.wait(story.duel.swing_wait)
		guard.wait(story.duel.parry_wait)
		dodge.wait(story.duel.evade_wait)


func _camera(alpha:float) -> void:
	var from:Vector3=bout.eye() if bout!=null else hero.position+Vector3(0,4.1,6.45)
	var look:Vector3=bout.look() if bout!=null else hero.position+Vector3(0,0.97,-2.58)
	lens.position=lens.position.lerp(from,alpha if bout==null else alpha*0.45)
	sight=look if alpha>=1.0 else sight.lerp(look,minf(1.0,alpha*1.6))
	lens.look_at(sight,Vector3.UP)


func _physics_process(dt:float) -> void:
	if thumb==null or panel!=null or pause: return
	if curtain>0.0:
		curtain-=dt
		_camera(minf(dt*8,1.0))
		if curtain<=0.0: _draw()
		return
	var movement:Vector2=thumb.axis
	if movement.is_zero_approx(): movement=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if story.stage=="duel" and story.duel.closing>0:
		var line:=story.rival_foot-story.foot
		story.foot+=line.normalized()*follow.stride(story.duel,dt,line.length())
		movement=Vector2.ZERO
		# Both feet are inside the rectangular pier, so this segment is too.
		hero.position=_at(story.foot)
		if follow.arrived(story.duel,story.foot.distance_to(story.rival_foot)):
			_strike()
			if story.stage!="duel": return
	elif story.stage=="duel" and story.duel.evade>0: movement=escape_vector
	story.walk(dt,movement)
	hero.position=_at(story.foot)
	if movement.length()>0.04: hero.rotation.y=lerp_angle(hero.rotation.y,atan2(movement.x,movement.y),minf(dt*12,1.0))
	if story.stage=="duel":
		var jump:=story.foot-story.rival_foot
		if jump.length()>1.07 and not story.duel.sword_telegraph():
			story.rival_foot+=jump.normalized()*minf(jump.length()-1.07,story.duel.rival_pace()*dt)
		cast.rotation.y=atan2(jump.x,jump.y)
		cast.position=_at(story.rival_foot)
		var was:bool=story.duel.sword_telegraph()
		story.fight_tick(dt,story.foot.distance_to(story.rival_foot))
		if bout!=null: bout.tick(story.duel)
		hint.position=cast.position
		hint.visible=story.duel.sword_telegraph()
		if hint.visible and not was: get_node("/root/Subs").warn("[Quick cut coming: parry it]" if story.duel.answer_due()=="parry" else "[Heavy blow coming: dodge it]")
		if story.stage!="duel":
			scene_hint="You lost this one. You can fight the Commodore again."
			_save()
			_let_down(false)
			return
	_camera(minf(dt*8,1.0))
	_status()
	left_to_save-=dt
	if left_to_save<=0:
		_save()
		left_to_save=0.9


## Paused, or reading a card: nothing under it may act, however it was pressed.
func _held() -> bool:
	return pause or panel!=null or curtain>0.0


func _objective() -> void:
	if _held(): return
	var route:Dictionary=story.storybook["routes"][story.route]
	var line:=str(route["lines"][story.stage_step])
	if story.interact(story.current_action()):
		scene_hint=line
		# A caption over the parry button is no help once blades are out.
		if story.stage=="duel": get_node("/root/Subs").clear()
		else: get_node("/root/Subs").say(line)
		_save()
		_draw()


func _parry() -> void:
	if _held(): return
	if story.parry(): story.duel.exchange="Good timing! Hold on…"
	_save()


func _dodge() -> void:
	if _held(): return
	if story.dodge()<=0: return
	var direction:Vector2=thumb.axis
	escape_vector=direction.normalized() if direction.length()>0.10 else (story.foot-story.rival_foot).normalized()
	_save()


func _strike() -> void:
	if _held(): return
	if story.stage!="duel": return
	if story.duel.swing_wait>0: return
	var facing:=story.rival_foot-story.foot
	if follow.begin(story.duel,facing.length()): return
	hero.rotation.y=atan2(facing.x,facing.y)
	Duel.cut(hero,self)
	Art.cue(self,"cut")
	story.strike(facing.length())
	if bout != null and story.duel.step == "fight": bout.tick(story.duel)
	_save()
	if story.stage!="duel": _let_down(true)


## The rules and the save are done with the fight. Give the last blow time to land before the next page.
func _let_down(won:bool) -> void:
	get_node("/root/Subs").call_off()
	thumb.cancel()
	hint.visible=false
	var watch:float=bout.close(won,"kneel" if won else "rise") if bout!=null else 0.0
	if watch<=0.0:
		_draw()
		return
	curtain=watch
	overlay.shout("")
	status.text="YOUR HEALTH %d   ·   %s 0" % [story.duel.vigour,str(story.duel.rival_profile()["name"]).to_upper()] if won else "YOUR HEALTH 0"
	# The hearts say how it ended too. The rules have already wiped the loser's side clean, so keep how many they had.
	score.show_as(false,["YOU",story.duel.vigour if won else 0,score.you[2]],[score.them[0],0 if won else score.them[1],score.them[2]])
	caption.text=story.duel.exchange
	beats.text=""
	Big.rest([guard,dodge,cut,tricks])


func _tricks() -> void:
	if _held() or story.stage!="duel": return
	thumb.cancel()
	var dim:Control=overlay.shade(Color(0.03,0.03,0.06,0.48))
	var sheet:=_paper(Vector2(870,438))
	panel=sheet
	var box:=sheet.column
	box.add_child(_copy("TRICKS",31,Color("#dfad71")))
	for i in 4:
		var facts:Dictionary=story.duel.trick_preview(i)
		if facts.is_empty(): continue
		box.add_child(Big.button(str(facts["label"]),func():
			var said:Dictionary=story.trick(i)
			_save()
			var over:bool=story.stage!="duel"
			if over:
				for card:Control in [dim,panel]: card.queue_free()
				panel=null
			else: _draw()
			if bout != null and not said.is_empty():
				bout.trick(i,said["passed"])
				if story.duel.step == "fight": bout.tick(story.duel)
			if over: _let_down(true),Big.trick(facts)))
	sheet.foot.add_child(Big.button("BACK TO THE FIGHT",_draw))


func _ending(credits:bool) -> void:
	get_node("/root/Subs").clear()
	var words:Dictionary=story.storybook["ends"][story.final_id]
	# Everything to read scrolls. The way on and the way out stay put under it at any text size.
	var paper:=_paper(Vector2(954,620))
	var sheet:=paper.column
	sheet.add_child(_copy("FINAL CREDITS" if credits else str(words["title"]).to_upper(),38,Color("#dfad71")))
	sheet.add_child(_copy(str(words["title"]) if credits else str(words["lines"][0]),26))
	sheet.add_child(_copy(Art.line("pirate_last_word") if credits else str(words["lines"][1]),23))
	if not credits:
		var played:Array=story.storybook["routes"][story.route]["lines"]
		sheet.add_child(_copy(str(played[-1]),19,Color("#dfad71")))
	var text:=VBoxContainer.new()
	text.add_theme_constant_override("separation",11)
	sheet.add_child(text)
	if credits:
		for row in story.storybook["credits"]: text.add_child(_copy(row,22))
	else:
		text.add_child(_copy("WHAT HAPPENED TO YOUR CREW",23,Color("#dfad71")))
		var names:=story.fates()
		for who in names: text.add_child(_copy("%s · %s" % [who,names[who]],21))
	if not credits:
		paper.foot.add_child(Big.main(Big.button("READ THE FINAL CREDITS",func():
			if story.review_credits(): _save(); _draw())))
	paper.foot.add_child(Big.button("SAVE AND QUIT",_exit))


func _help() -> void:
	if pause or panel!=null or thumb==null: return
	pause=true
	thumb.cancel()
	_save()
	overlay.shade(Color(0.03,0.03,0.06,0.48))
	var sheet:=_paper(Vector2(780,368))
	panel=sheet
	var n:=sheet.column
	n.add_child(_copy("PAUSED",32,Color("#dfad71")))
	n.add_child(_copy("Your game is saved.",22))
	n.add_child(Big.main(Big.button("RESUME",func(): pause=false; _draw())))
	n.add_child(Big.button("SAVE AND QUIT",_exit,"Go back to the title screen"))


func _unhandled_key_input(event:InputEvent) -> void:
	if event.is_pressed() and event.is_action("ui_cancel"): _back.call_deferred()


func _notification(what:int) -> void:
	if realm==null: return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
		_help.call_deferred()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_save()
		_back.call_deferred()


## Android Back: shut the open card, else pause. On a story page it saves and goes to the title.
func _back() -> void:
	if panel!=null:
		pause=false
		_draw()
	elif thumb==null: _exit()
	else: _help()


func _save() -> void:
	if story.stage=="unopened": return
	var book:=File.new()
	book.path=SAVE
	if not book.write(story.snapshot()): StuckSave.missed(self)
	book.free()


func _exit() -> void:
	_save()
	get_node("/root/Loader").go("res://scenes/title.tscn")
