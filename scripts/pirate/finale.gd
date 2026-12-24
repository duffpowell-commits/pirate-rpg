extends Node3D
const Art=preload("res://scripts/pirate_assets.gd")
const Story=preload("res://scripts/pirate/finale_rules.gd")
const UI=preload("res://scripts/ui.gd")
const File=preload("res://scripts/save_game.gd")
const StuckSave=preload("res://scripts/pirate/stuck_save.gd")
const Stick=preload("res://scripts/pirate/spine_stick.gd")
const SafeFrame=preload("res://scripts/pirate/safe_frame.gd")
const Card=preload("res://scripts/pirate/card.gd")
const SAVE:="user://pirate_finale_v1.json"
var story:=Story.new()
var realm:Node3D
var lens:Camera3D
var hero:Node3D
var cast:Node3D
var hint:Node3D
var overlay:Control
var thumb:Control
var deck_action:Button
var cut:Button
var guard:Button
var dodge:Button
var status:Label
var caption:Label
var beats:Label
var panel:Control
var escape_vector:=Vector2.ZERO
var left_to_save:=0.8
var scene_hint:=""
var pause := false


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


func _ready() -> void:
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
	hero.rotation.y=PI
	hint=_drop("voyage_marker",Vector3.ZERO)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-49,-28,0)
	sun.shadow_enabled=not get_node("/root/Settings").get_value("low_graphics")
	sun.light_energy=0.83
	add_child(sun)
	var sea:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#57677e")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#dfcfac")
	e.ambient_light_energy=0.62
	sea.environment=e
	add_child(sea)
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
	var b:=UI.button(text,action,60)
	overlay.pin(b,at,size)
	return b


func _paper(size:Vector2) -> Card:
	var a:=Card.new(size,_paper_look(),10)
	overlay.add_child(a)
	return a


func _paper_look() -> StyleBoxFlat:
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
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	if is_instance_valid(cast):
		cast.queue_free()
		cast=null
	thumb=null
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
			overlay.pin(slate,Vector2(24,18),Vector2(751,145))
			var header:=VBoxContainer.new()
			slate.add_child(header)
			status=_copy("",25,Color("#dfad71"))
			caption=_copy("",22)
			beats=_copy("",19)
			header.add_child(status)
			header.add_child(caption)
			header.add_child(beats)
			_button("PAUSE",Vector2(1055,22),Vector2(190,61),_help)
			thumb=Stick.new()
			overlay.pin(thumb,Vector2(24,508),Vector2(178,178))
			if story.stage=="duel":
				cast=_drop("voyage_hero",_at(story.rival_foot))
				for piece in cast.get_children():
					if piece is MeshInstance3D and piece.get_meta("tone","")=="coat" and piece.material_override is StandardMaterial3D:
						var m:=piece.material_override.duplicate() as StandardMaterial3D
						m.albedo_color=Art.color("rival")
						piece.material_override=m
				var grip:=Art.asset("models",str(story.duel.role_profile()["asset"])) as PackedScene
				if grip!=null and hero.get("blade") is Node3D:
					hero.blade.hide()
					var h:=grip.instantiate() as Node3D
					hero.add_child(h)
					h.position=Vector3(0.51,0.86,0.09)
					hero.blade=h
				guard=_button("PARRY",Vector2(650,608),Vector2(184,69),_parry)
				dodge=_button("DODGE",Vector2(843,608),Vector2(187,69),_dodge)
				cut=_button("CUT",Vector2(1041,608),Vector2(206,69),_strike)
				overlay.on_touch([guard,dodge,cut])
				_button("CLASS TRICKS",Vector2(1014,528),Vector2(233,60),_tricks)
			else:
				deck_action=_button("",Vector2(812,606),Vector2(435,75),_objective)
				hint.visible=true
			_status()


func _choose() -> void:
	var sheet:=_paper(Vector2(910,495)).column
	sheet.add_child(_copy(str(story.storybook["place"]).to_upper(),38,Color("#dfad71")))
	sheet.add_child(_copy(str(story.storybook["opening"]),24))
	for route in story.storybook["routes"]:
		var info: Dictionary=story.storybook["routes"][route]
		sheet.add_child(UI.button(str(info["title"]).to_upper(),func():_confirm(route),62))
	sheet.add_child(UI.button("SAVE AND TITLE",_exit,54))


func _confirm(route:String) -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	var details:Dictionary=story.storybook["routes"][route]
	var sheet:=_paper(Vector2(870,410)).column
	sheet.add_child(_copy(str(details["title"]).to_upper(),34,Color("#dfad71")))
	sheet.add_child(_copy(str(details["stakes"]),25))
	sheet.add_child(UI.button("STEP ONTO THE PIER",func():
		if story.pick(route):
			_save()
			_draw(),65))
	sheet.add_child(UI.button("HEAR THE OTHER OPTIONS",_draw,59))


func _status() -> void:
	if story.stage=="objectives":
		var v:Dictionary=story.storybook["routes"][story.route]
		status.text="%s · %d / %d" % [v["title"],story.stage_step+1,v["actions"].size()]
		caption.text=scene_hint if not scene_hint.is_empty() else "Walk into the ring before committing the next action."
		hint.position=_at(story.marker())
		deck_action.text=str(v["labels"][story.stage_step]).to_upper()
		deck_action.disabled=story.foot.distance_to(story.marker())>1.64
		var gap:=story.marker()-story.foot
		beats.text="Ring · %s %.1f m · %s %.1f m" % ["right" if gap.x>=0 else "left",absf(gap.x),"up" if gap.y<=0 else "down",absf(gap.y)]
	elif story.stage=="duel":
		status.text="%s · %d GUARD / %d" % [story.duel.rival_profile()["name"],story.duel.vigour,story.duel.rival_vigour]
		var cue:=story.duel.cue()
		overlay.shout(cue)
		caption.text="Their guard blocks every cut: %s." % story.duel.rival_profile()["teach"]
		beats.text="Range %.1f m · %s" % [story.foot.distance_to(story.rival_foot),story.duel.exchange]
		guard.disabled=not story.duel.sword_telegraph() or story.duel.answer_due()!="parry" or story.duel.parry_wait>0
		dodge.disabled=story.duel.evade_wait>0
		cut.disabled=story.duel.swing_wait>0


func _camera(alpha:float) -> void:
	lens.position=lens.position.lerp(hero.position+Vector3(0,4.1,6.45),alpha)
	lens.look_at(hero.position+Vector3(0,0.97,-2.58),Vector3.UP)


func _physics_process(dt:float) -> void:
	if thumb==null or panel!=null or pause: return
	var movement:Vector2=thumb.axis
	if movement.is_zero_approx(): movement=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if story.stage=="duel" and story.duel.evade>0: movement=escape_vector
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
		cast.scale=Vector3.ONE*(0.92 if story.duel.rival_open() else 1.0)
		hint.position=cast.position
		hint.visible=story.duel.sword_telegraph()
		if hint.visible and not was: get_node("/root/Subs").cue("[Slate raises a cut]" if story.duel.answer_due()=="parry" else "[Slate winds up a heavy blow]")
		if story.stage!="duel":
			scene_hint="The line is still open. You can face the Commodore again."
			_save()
			_draw()
			return
	_camera(minf(dt*8,1.0))
	_status()
	left_to_save-=dt
	if left_to_save<=0:
		_save()
		left_to_save=0.9


## Paused, or reading a card: nothing under it may act, however it was pressed.
func _held() -> bool:
	return pause or panel!=null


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
	if story.parry(): story.duel.exchange="Parry held."
	_save()


func _dodge() -> void:
	if _held(): return
	if story.dodge()<=0: return
	var direction:Vector2=thumb.axis
	escape_vector=direction.normalized() if direction.length()>0.10 else (story.foot-story.rival_foot).normalized()
	_save()


func _strike() -> void:
	if _held(): return
	if story.duel.swing_wait>0: return
	var facing:=story.rival_foot-story.foot
	hero.rotation.y=atan2(facing.x,facing.y)
	if hero.get("blade") is Node3D:
		var swipe:=create_tween()
		swipe.tween_property(hero.blade,"rotation:y",1.12,0.09)
		swipe.tween_property(hero.blade,"rotation:y",0.0,0.15)
	Art.cue(self,"cut")
	story.strike(facing.length())
	_save()
	if story.stage!="duel": _draw()


func _tricks() -> void:
	if _held() or story.stage!="duel": return
	thumb.cancel()
	overlay.shade(Color(0.03,0.03,0.06,0.48))
	var sheet:=_paper(Vector2(870,438))
	panel=sheet
	var box:=sheet.column
	box.add_child(_copy("LAST WATCH · CLASS TRICKS",31,Color("#dfad71")))
	for i in 4:
		var facts:Dictionary=story.duel.trick_preview(i)
		if facts.is_empty(): continue
		var line:="%s · need %d · %d/36" % [facts["label"],facts["target"],facts["pairs"]]
		box.add_child(UI.button(line,func():
			story.trick(i)
			_save()
			_draw(),57))
	box.add_child(UI.button("BACK TO THE DUEL",_draw,56))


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
		text.add_child(_copy("THE EIGHT BERTHS",23,Color("#dfad71")))
		var names:=story.fates()
		for who in names: text.add_child(_copy("%s · %s" % [who,names[who]],21))
	if not credits:
		paper.foot.add_child(UI.button("READ THE FINAL CREDITS",func():
			if story.review_credits(): _save(); _draw(),64))
	paper.foot.add_child(UI.button("SAVE AND TITLE",_exit,58))


func _help() -> void:
	if pause or panel!=null or thumb==null: return
	pause=true
	thumb.cancel()
	_save()
	overlay.shade(Color(0.03,0.03,0.06,0.48))
	var sheet:=_paper(Vector2(780,368))
	panel=sheet
	var n:=sheet.column
	n.add_child(_copy("THE WATCH IS PAUSED",32,Color("#dfad71")))
	n.add_child(_copy("Your exact stage and remaining guard are saved.",22))
	n.add_child(UI.button("RESUME",func(): pause=false; _draw(),64))
	n.add_child(UI.button("SAVE AND TITLE",_exit,58))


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
