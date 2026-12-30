extends Node3D
## M1: a walkable port/deck around the deterministic voyage spine.
const Art = preload("res://scripts/pirate_assets.gd")
const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const Rules = preload("res://scripts/pirate/voyage.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const StuckSave = preload("res://scripts/pirate/stuck_save.gd")
const Nearwater = preload("res://scripts/pirate/nearwater.gd")
const Stick = preload("res://scripts/pirate/spine_stick.gd")
const SafeFrame = preload("res://scripts/pirate/safe_frame.gd")
const Card = preload("res://scripts/pirate/card.gd")
const Duel = preload("res://scripts/salt/duel.gd")
const Weather = preload("res://scripts/salt/weather.gd")
const Planks = preload("res://scripts/salt/planks.gd")
## Who is standing at the mark, step by step. Their looks: assets/pirate.json "people".
const AT_THE_MARK := {"unstarted":"harbour_keeper","brief":"harbour_keeper","check":"harbour_keeper","challenge":"challenge_person","charter":"challenge_person","cast_off":"captain"}
const SAVE_PATH := "user://pirate_voyage_v1.json"
const PHASE_BUTTON := {"brief":"Speak to the keeper","challenge":"Accept the quay duel","charter":"Claim the charter","cast_off":"Board your ship","answer":"Answer the Fleet","ending":"Read the credits"}
const PHASE_ACTION := {"brief":"brief","challenge":"challenge","charter":"charter","cast_off":"cast_off","answer":"answer","ending":"credits"}
var voyage = Rules.new()
var map_data: Dictionary
var dialogue: Dictionary
var overlay: Control
var realm: Node3D
var scene_kind := ""
var hero: Node3D
var actor: Node3D
var bout: RefCounted                   # the sword work, while a duel is on
var weather: Node3D
var sight := Vector3.ZERO              # what the camera is looking at
var camera: Camera3D
var stick: Control
var action: Button
var body: Label
var clue: Label
var purse: Label
var clock: Label
var scroll_menu: Control
var modal_shade: ColorRect
var world_limit := Vector2.ONE
var mark_position := Vector3.ZERO
var mark: Node3D
var allocation: Array[int] = [0,0,0,0,0,0]
var origin := 0
var role := 0
var showing_dice := false
var leaving_for_sea := false
var parry_button: Button
var dodge_button: Button
var trick_button: Button
var evasion_move := Vector3.ZERO
var evade_motion := 0.0
var stage_choices := ["talk","sneak","climb"]


static func read_save() -> Dictionary:
	var f := SaveFile.new()
	f.path = SAVE_PATH
	var result := f.read()
	f.free()
	return result


static func has_save() -> bool:
	var f := SaveFile.new()
	f.path = SAVE_PATH
	var there := f.exists()
	f.free()
	return there


static func clear_save() -> void:
	var f := SaveFile.new()
	f.path = SAVE_PATH
	f.clear()
	f.free()


func _ready() -> void:
	var start_fresh := bool(get_tree().root.get_meta("pirate_fresh_creator",false))
	if get_tree().root.has_meta("pirate_fresh_creator"):
		get_tree().root.remove_meta("pirate_fresh_creator")
	var raw := {} if start_fresh else read_save()
	var took: bool = voyage.restore(raw)
	if not start_fresh and StuckSave.caught(self,SAVE_PATH,raw,took): return
	map_data = voyage.data["world"]
	dialogue = Art.catalog().get("dialogue", {})
	realm = Node3D.new()
	add_child(realm)
	camera = Camera3D.new()
	camera.fov = 54
	camera.current = true
	add_child(camera)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	overlay = SafeFrame.new()
	overlay.theme = UI.theme()
	canvas.add_child(overlay)
	if took:
		if not _thin_proof() and voyage.step in ["ending","credits"]: voyage.step="answer"
		_load_map(_realm_for_phase(), true)
		var p: Array = raw.get("world_position",[])
		if p.size() == 2:
			hero.position = _limit(Vector3(float(p[0]),0,float(p[1])))
		var opponent: Array = raw.get("opponent_position",[])
		if actor != null and opponent.size() == 2:
			actor.position = _limit(Vector3(float(opponent[0]),0,float(opponent[1])))
		_camera(1.0)
		_hud()
	else:
		_load_map("port", true)
		_creator()


func _line(id: String) -> String:
	return str(dialogue.get(id,""))


func _realm_for_phase() -> String:
	return "deck" if voyage.step in ["answer","ending","credits"] else "port"


func _place_model(part: String, at: Vector3) -> Node3D:
	var packed := Art.asset("models",part) as PackedScene
	var result: Node3D = packed.instantiate() if packed != null else Node3D.new()
	realm.add_child(result)
	result.position = at
	return result


func _load_map(kind: String, reset: bool = false) -> void:
	if kind == scene_kind and not reset:
		return
	for child in realm.get_children():
		realm.remove_child(child)
		child.queue_free()
	actor = null
	scene_kind = kind
	var limit: Array = map_data[kind+"_span"]
	world_limit = Vector2(float(limit[0]),float(limit[1]))
	var landmark: Array = map_data[kind+"_landmark"]
	mark_position = Vector3(float(landmark[0]),0,float(landmark[1]))
	weather = Weather.new("dawn" if kind == "port" else "storm")
	realm.add_child(weather)
	_place_model("voyage_"+kind,Vector3.ZERO)
	mark = _place_model("voyage_marker",mark_position)
	hero = _place_model("voyage_hero",Vector3(0,0,2.6))
	hero.rotation.y = PI
	if voyage.step != "unstarted": _arm_hero()
	_recast()
	_camera(1.0)


func _arm_hero() -> void:
	Duel.arm(hero,str(voyage.role_profile()["asset"]))


func _recast() -> void:
	if bout != null: bout.finish()
	bout = null
	if is_instance_valid(actor):
		realm.remove_child(actor)
		actor.queue_free()
	actor = _place_model("voyage_hero",mark_position)
	mark.visible = voyage.step != "fight"
	var paint := "npc"
	if voyage.step == "fight":
		var at: Array = map_data["duel_spawn"]
		actor.position = Vector3(float(at[0]),0,float(at[1]))
		paint = "rival"
		Duel.wear(actor,Duel.look_of(voyage.enemy))
		bout = Duel.new(hero,actor)
	else:
		Duel.wear(actor,Duel.look_for(_line(AT_THE_MARK[voyage.step]) if AT_THE_MARK.has(voyage.step) else "navy"))
	Duel.recolour(actor,paint)


func _limit(p: Vector3) -> Vector3:
	var at := Vector3(clampf(p.x,-world_limit.x,world_limit.x),0,clampf(p.z,-world_limit.y,world_limit.y))
	var feet := Planks.keep(Vector2(at.x,at.z),map_data.get(scene_kind+"_walk",[]))
	return Vector3(feet.x,0,feet.y)


func _camera(t: float) -> void:
	var look := hero.position + Vector3(0,1.12,-1.45)
	var from := hero.position + Vector3(0,4.25,6.4)
	if bout != null:
		from = bout.eye()
		look = bout.look()
	camera.position = camera.position.lerp(from,t if bout == null else t*0.45)
	sight = look if t >= 1.0 else sight.lerp(look,minf(1.0,t*1.6))
	camera.look_at(sight)


func _glass(name: String, at: Vector2, extent: Vector2) -> PanelContainer:
	var pane := PanelContainer.new()
	pane.name = name
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_theme_stylebox_override("panel",_glass_look(0.9))
	overlay.pin(pane,at,extent)
	return pane


func _glass_look(opacity: float) -> StyleBox:
	if not UI.contrast(): return Board.cut("board",Vector2(20, 15),opacity)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11,0.10,0.16,opacity)
	style.border_color = Color("#b78d61")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _wrap(t: String, font: int, tone: String = "#fff0ce") -> Label:
	var result := UI.label(t,font,Color(tone))
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _layout_clear() -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	stick = null
	action = null
	parry_button = null
	dodge_button = null
	trick_button = null
	scroll_menu = null
	modal_shade = null


func _creator() -> void:
	_layout_clear()
	var pane := Card.new(Vector2(1240,690),_glass_look(0.98),9)
	pane.name = "Creator"
	overlay.add_child(pane)
	var screen: VBoxContainer = pane.column
	screen.add_child(_wrap("SIGN THE HARBOUR BOOK",38))
	screen.add_child(_wrap("Choose an origin and class. Spend three stat points.",22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",36)
	screen.add_child(row)
	var past := VBoxContainer.new()
	past.custom_minimum_size.x = 286
	var career := VBoxContainer.new()
	career.custom_minimum_size.x = 440
	var points := VBoxContainer.new()
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for col in [past,career,points]:
		row.add_child(col)
		col.add_theme_constant_override("separation",20)
	past.add_child(_wrap("Origin",24,"#edc589"))
	for i in voyage.data["origins"].size():
		var pick := UI.button(("%s" % ("◊  " if i == origin else ""))+str(voyage.data["origins"][i]["name"]),func(): origin = i; _creator(),52)
		past.add_child(pick)
	career.add_child(_wrap("Class",24,"#edc589"))
	# Two by two, so every choice has bare board round it.
	var trades := GridContainer.new()
	trades.columns = 2
	trades.add_theme_constant_override("h_separation",22)
	trades.add_theme_constant_override("v_separation",20)
	career.add_child(trades)
	for i in voyage.data["classes"].size():
		var trade := UI.button(("%s" % ("◊  " if i == role else ""))+str(voyage.data["classes"][i]),func(): role=i; _creator(),52)
		trade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trades.add_child(trade)
	var opener := _wrap(str(voyage.data["origins"][origin]["opening"]),20)
	opener.custom_minimum_size.x = 440
	career.add_child(opener)
	var left := Rules.ALLOCATION - _allocated()
	points.add_child(_wrap("Stats · %d left" % left,24,"#edc589"))
	for i in Rules.ORIGIN_STATS:
		var stat := HBoxContainer.new()
		stat.add_theme_constant_override("separation",22)
		var value := _wrap("%s  %d" % [voyage.data["stats"][i],int(voyage.data["origins"][origin]["stats"][i])+allocation[i]],19)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_child(value)
		var minus := UI.button("−",func(): allocation[i] -= 1; _creator(),50)
		minus.disabled = allocation[i] <= 0
		minus.custom_minimum_size.x = 76
		stat.add_child(minus)
		var plus := UI.button("+",func(): allocation[i] += 1; _creator(),50)
		plus.disabled = left <= 0
		plus.custom_minimum_size.x = 76
		stat.add_child(plus)
		points.add_child(stat)
	var leave := UI.button("BACK TO TITLE",_leave,49)
	var launch := UI.button("SIGN AND WALK",_launch,56)
	launch.disabled = left != 0
	# Both stay on screen under the choices, however big the text.
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation",24)
	pane.foot.add_child(ways)
	for way in [leave,launch]:
		way.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ways.add_child(way)


func _allocated() -> int:
	var sum := 0
	for point in allocation:
		sum += point
	return sum


func _launch() -> void:
	if not has_save(): _sign(); return
	var warn := _dialog("Replace",Vector2(760,330))
	warn.add_child(_wrap("LEAVE YOUR OLD VOYAGE?",35,"#edc589"))
	warn.add_child(_wrap("You already have a pirate at sea. Signing here ends that voyage for good.",23))
	scroll_menu.foot.add_child(UI.button("KEEP MY OLD VOYAGE",_leave,62))
	scroll_menu.foot.add_child(UI.button("START A NEW ONE",_sign,62))


func _sign() -> void:
	_close_panel()
	if voyage.create(origin,role,allocation,randi()):
		Nearwater.wipe_new_voyage()
		_arm_hero()
		_save()
		_hud()


func _hud() -> void:
	_layout_clear()
	if voyage.step in ["ending","credits"]:
		_ending_panel()
		return
	var pane := _glass("Ledger",Vector2(24,18),Vector2(708,148))
	var words := VBoxContainer.new()
	pane.add_child(words)
	purse = _wrap("",22,"#edc589")
	words.add_child(purse)
	body = _wrap(_line(voyage.step),24)
	words.add_child(body)
	clue = _wrap("",18)
	words.add_child(clue)
	overlay.pin(UI.button("CHART",_chart,70),Vector2(750,18),Vector2(140,70))
	overlay.pin(UI.button("WANTED",_poster,70),Vector2(920,18),Vector2(160,70))
	overlay.pin(UI.button("TITLE",_title_button,70),Vector2(1110,18),Vector2(146,70))
	if scene_kind == "deck":
		overlay.pin(UI.button("SAIL NEARWATER",_sail,70),Vector2(971,512),Vector2(285,70))
	stick = Stick.new()
	overlay.pin(stick,Vector2(25,510),Vector2(175,175))
	if voyage.step == "fight":
		action = UI.button("SWING",_swing,72)
		parry_button = UI.button("PARRY",_parry,58)
		dodge_button = UI.button("DODGE",_dodge,58)
		trick_button = UI.button("TRICKS",_tricks,58)
		for pair in [[parry_button,Vector2(970,512)],[dodge_button,Vector2(1128,512)],[trick_button,Vector2(812,512)]]:
			overlay.pin(pair[0],pair[1],Vector2(128,70))
		overlay.on_touch([action,parry_button,dodge_button])
	elif voyage.step == "check":
		action = UI.button("VIEW THE CHECK",_check_button,70)
	else:
		action = UI.button(_shore_button(),_interact,70)
	overlay.pin(action,Vector2(971,612),Vector2(285,78))
	_sync_hud()


func _rank() -> String:
	var title := ""
	for r in voyage.data["ranks"]:
		if voyage.bounty >= int(r[0]):
			title = str(r[1])
	return title


func _sync_hud() -> void:
	var place := _line("place_"+scene_kind)
	purse.text = "%s   ·   %s   ·   Wanted %d   /   Coin %d" % [place,_rank(),voyage.bounty,voyage.coin]
	if voyage.step == "fight":
		var spectre: Dictionary = voyage.rival_profile()
		var cue: String = voyage.cue()
		overlay.shout(cue)
		clue.text = "Guard %d/6 · %s %d/%d
%s" % [voyage.vigour,spectre["name"],voyage.rival_vigour,spectre["vigour"],voyage.exchange if not voyage.exchange.is_empty() else "Their guard blocks every cut: %s." % spectre["teach"]]
		action.disabled = voyage.swing_wait > 0.0
		parry_button.disabled = voyage.parry_wait > 0.0
		dodge_button.disabled = voyage.evade_wait > 0.0
		trick_button.disabled = voyage.tricks_spent.size() >= 4
	else:
		var near := hero.position.distance_to(mark_position) < 2.65
		action.disabled = not near
		clue.text = "You’re in reach." if near else "Drag the stick toward the gold marker."
		if voyage.step == "challenge" and not voyage.last_roll.is_empty():
			clue.text += "  Dice %d + %d · total %d vs %d · paid %d coin" % [voyage.last_roll["dice"][0],voyage.last_roll["dice"][1],voyage.last_roll["total"],voyage.last_roll["target"],voyage.last_roll["cost"]]


func _physics_process(delta: float) -> void:
	if stick == null or scroll_menu != null or voyage.step == "unstarted":
		return
	var movement: Vector2 = stick.axis
	if movement.is_zero_approx():
		movement = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var drift := Vector3(movement.x,0,movement.y)
	var speed := 4.1 if voyage.step != "fight" else 4.1 * float(voyage.role_profile()["pace"])
	if evade_motion > 0.0:
		evade_motion = maxf(0.0,evade_motion-delta)
		drift = evasion_move
		speed = 6.6
	if drift.length() > 0.045:
		hero.position = _limit(hero.position + drift*delta*speed)
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(drift.x,drift.z),minf(delta*13.0,1.0))
	_camera(minf(delta*8.0,1.0))
	if voyage.step == "fight":
		var to_hero := hero.position - actor.position
		var dist := to_hero.length()
		if dist > 1.05 and not voyage.sword_telegraph():
			actor.position = _limit(actor.position + to_hero.normalized()*minf(dist-1.05,voyage.rival_pace()*delta))
		if dist > 0.1:
			actor.rotation.y = atan2(to_hero.x,to_hero.z)
		var previous_vigour: int = voyage.vigour
		var old_step: String = voyage.step
		voyage.fight_tick(delta,dist)
		if bout != null: bout.tick(voyage)
		if voyage.step != old_step:
			_recast()
			_save()
			_hud()
			return
		if voyage.vigour != previous_vigour:
			_save()
	elif actor != null:
		var toward := hero.position - actor.position
		actor.rotation.y = atan2(toward.x,toward.z)
		if actor.has_method("attend"): actor.attend(hero,_line(voyage.step))
	_sync_hud()


func _thin_proof() -> bool:
	return "--pirate-thin-proof" in OS.get_cmdline_user_args()


func _shore_button() -> String:
	return "Follow the Three Waters" if voyage.step=="answer" and not _thin_proof() else str(PHASE_BUTTON.get(voyage.step,"Continue"))


## A card is up (the pause card too): nothing under it may act, however it was pressed.
func _held() -> bool:
	return scroll_menu != null or showing_dice


## On-screen buttons whose action a card also offers. The button waits for the card; the card doesn't.
func _title_button() -> void:
	if not _held(): _leave()


func _check_button() -> void:
	if not _held(): _dice()


func _interact() -> void:
	if _held(): return
	if hero.position.distance_to(mark_position) >= 2.65:
		return
	var before: String = voyage.step
	if before=="answer" and not _thin_proof():
		_sail()
		return
	if before == "challenge":
		_choose_rival()
		return
	if voyage.act(str(PHASE_ACTION.get(before,""))):
		var next := _realm_for_phase()
		if next != scene_kind:
			_load_map(next)
		elif before == "challenge":
			_recast()
		_save()
		_hud()


func _choose_rival() -> void:
	var box := _dialog("Rival",Vector2(860,375))
	box.add_child(_wrap("SET THE QUAY’S TERMS",35,"#edc589"))
	box.add_child(_wrap("The witnesses agree to one bout. Read their reach before you commit.",23))
	for id in ["watcher","breaker"]:
		var rival: Dictionary = voyage.data["enemies"][id]
		box.add_child(UI.button("%s · %s" % [rival["name"],str(rival["label"])],func():
			voyage.set_rival(id)
			voyage.act("challenge")
			_close_panel()
			_recast()
			_save()
			_hud(),58))
	box.add_child(UI.button("NOT YET",_close_panel,56))


func _parry() -> void:
	if _held(): return
	if voyage.parry():
		voyage.exchange = "Parry held · wait for contact"
	elif not voyage.sword_telegraph():
		voyage.exchange = "Wait for PARRY NOW"


func _dodge() -> void:
	if _held(): return
	var dash: float = voyage.dodge()
	if dash <= 0.0: return
	evade_motion = dash
	var intent: Vector2 = stick.axis
	var away := (hero.position-actor.position).normalized()
	evasion_move = Vector3(intent.x,0,intent.y).normalized() if intent.length()>0.15 else away


func _tricks() -> void:
	if _held(): return
	if voyage.step != "fight":
		return
	var panel := _dialog("Tricks",Vector2(840,570))
	panel.add_child(_wrap("CLASS TRICKS · %s" % voyage.role_profile()["weapon"],33,"#edc589"))
	panel.add_child(_wrap("Each trick is once per bout. A miss costs one guard, but never your last.",22))
	for index in 4:
		var facts: Dictionary = voyage.trick_preview(index)
		if facts.is_empty():
			continue
		var tactic := str(facts.get("effect","stagger")).capitalize()
		var title := str(facts["label"])
		var line := "%s · %s · %d/36 · need %d · +%d %s" % [title,tactic,facts["pairs"],facts["target"],facts["bonus"],voyage.data["stats"][facts["stat"]]]
		panel.add_child(UI.button(line,func():
			var before: String = voyage.step
			voyage.use_trick(index)
			_close_panel()
			_save()
			if voyage.step != before:
				_recast()
				_hud(),56))
	panel.add_child(UI.button("BACK TO THE DUEL",_close_panel,55))


func _swing() -> void:
	if _held(): return
	if voyage.swing_wait > 0.0:
		return
	var before: String = voyage.step
	var toward := actor.position - hero.position
	hero.rotation.y = atan2(toward.x,toward.z)
	var hit: bool = voyage.swing(hero.position.distance_to(actor.position))
	Duel.cut(hero,self)
	Art.cue(self,"cut")
	if hit:
		_save()
	if voyage.step != before:
		_recast()
		_hud()


func _dialog(name: String, size: Vector2) -> VBoxContainer:
	_close_panel()
	if stick != null:
		stick.cancel()
	modal_shade = overlay.shade(Color(0.05,0.04,0.075,0.46))
	var pane := Card.new(size,_glass_look(0.99),24)
	pane.name = name
	overlay.add_child(pane)
	scroll_menu = pane
	return pane.column


func _close_panel() -> void:
	if is_instance_valid(scroll_menu):
		scroll_menu.queue_free()
	if is_instance_valid(modal_shade):
		modal_shade.queue_free()
	scroll_menu=null
	modal_shade=null


func _dice() -> void:
	if showing_dice or voyage.step != "check" or hero.position.distance_to(mark_position) >= 2.65:
		return
	var options := _dialog("Approach",Vector2(780,490))
	options.add_child(_wrap("REACH THE CLERK",32,"#edc589"))
	options.add_child(_wrap(str(voyage.data["guest"]["line"]),22))
	var guest_name: String = voyage.data["guest"]["name"]
	options.add_child(UI.button(("◊  Bring " if voyage.guest else "–  Bring ") + guest_name,func():
		voyage.pick_check(voyage.check_kind,not voyage.guest)
		_save()
		_dice(),51))
	for method in stage_choices:
		var info: Dictionary = voyage.trial_preview(method,voyage.guest)
		options.add_child(UI.button(str(info["label"]),func():
			voyage.pick_check(method,voyage.guest)
			_save()
			_show_dice(),56))
	options.add_child(UI.button("CLOSE",_close_panel,49))


func _show_dice() -> void:
	var shown: Dictionary = voyage.preview()
	var panel := _dialog("Dice",Vector2(630,396))
	panel.add_child(_wrap("THE CLERK’S QUESTION",33))
	panel.add_child(_wrap(str(shown["prompt"]),24))
	var odds := "%d of 36  ·  %.0f%%" % [shown["pairs"],shown["pairs"] * 100.0 / 36.0]
	panel.add_child(_wrap("2d6 + %d %s + %d mate  vs  %d  ·  %s" % [shown["bonus"],voyage.data["stats"][shown["stat"]],shown["crew"],shown["target"],odds],26,"#edc589"))
	panel.add_child(_wrap("If you miss: pay %d coin. No reroll." % shown["cost"],21))
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",24)
	panel.add_child(controls)
	controls.add_child(UI.button("CLOSE",_close_panel,56))
	var commit := UI.button("ROLL BOTH DICE",func():
		if showing_dice:
			return
		showing_dice = true
		var result: Dictionary = voyage.roll()
		_save()
		_close_panel()
		var resolved := _dialog("DiceResult",Vector2(625,370))
		var face := _wrap("?     ?",61,"#edc589")
		resolved.add_child(face)
		var note := _wrap("Rolling…",23)
		resolved.add_child(note)
		await get_tree().create_timer(0.38).timeout
		if not is_instance_valid(face):
			showing_dice = false
			return
		face.text = "%d   ·   %d" % [result["dice"][0],result["dice"][1]]
		var result_line := "pass" if result["passed"] else "fail"
		if voyage.check_kind != "talk":
			result_line = voyage.check_kind + "_" + result_line
		note.text = "%d vs %d  ·  %s\n%s" % [result["total"],result["target"],"PASSED" if result["passed"] else "PAID %d COIN" % result["cost"],_line(result_line)]
		resolved.add_child(UI.button("BACK TO THE QUAY",func(): showing_dice=false; _close_panel(); _hud(),58)),
		56)
	controls.add_child(commit)


func _chart() -> void:
	if _held(): return
	var chart := _dialog("Chart",Vector2(1000,620))
	chart.add_child(_wrap("%s  ·  SEA CHART" % _line("sea"),34,"#edc589"))
	chart.add_child(_wrap("◊ Landed   – Not yet",20))
	var map := Control.new()
	map.custom_minimum_size = Vector2(930,385)
	chart.add_child(map)
	var cloth := TextureRect.new()
	cloth.texture = Board.SEA
	cloth.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(cloth)
	cloth.size = map.custom_minimum_size
	var landed: Array = Nearwater.landed()
	for i in voyage.data["islands"].size():
		var entry: Array = voyage.data["islands"][i]
		var idx: int = int(entry[1])
		var body_label := "%s  %s" % ["◊" if i == 0 or landed.has(i) else "–",entry[0]]
		var nameplate := _wrap(body_label,18,["#4a2c14","#123c44","#6e1f1c"][idx])
		map.add_child(nameplate)
		nameplate.position = Vector2(float(entry[2])*790-45,float(entry[3])*360-35)
		nameplate.size = Vector2(150,34)
	var zones := []
	for zone in voyage.data["regions"]:
		zones.append(str(zone))
	chart.add_child(_wrap("   /   ".join(zones),22,"#edc589"))
	chart.add_child(UI.button("CLOSE CHART",_close_panel,57))


func _poster() -> void:
	if _held(): return
	var board := _dialog("Wanted",Vector2(668,486))
	board.add_child(_wrap("WANTED",61,"#edc589"))
	board.add_child(_wrap("Posted by %s" % _line("navy"),22))
	board.add_child(_wrap("%d coin" % voyage.bounty,58))
	board.add_child(_wrap("%s  ·  %s" % [_rank(),voyage.data["classes"][voyage.class_choice]],24))
	var ranks := PackedStringArray()
	for r in voyage.data["ranks"]:
		ranks.append("%d  %s" % [int(r[0]),r[1]])
	board.add_child(_wrap("   /   ".join(ranks),19,"#edc589"))
	board.add_child(UI.button("CLOSE POSTER",_close_panel,58))


func _ending_panel() -> void:
	var panel := _dialog("Ending",Vector2(710,436))
	panel.add_child(_wrap("YOUR NAME ON THE POSTER" if voyage.step=="ending" else "CREDITS",43,"#edc589"))
	panel.add_child(_wrap(_line(voyage.step),27))
	panel.add_child(_wrap("%s   /   Bounty %d   /   %s" % [_rank(),voyage.bounty,voyage.data["classes"][voyage.class_choice]],23))
	if voyage.step=="ending":
		panel.add_child(UI.button("READ THE CREDITS",func(): voyage.act("credits"); _save(); _hud(),63))
	else:
		panel.add_child(_wrap("Salt & Articles  ·  3i’d Fox Studios",25))
	panel.add_child(UI.button("RETURN TO TITLE",_leave,56))


func _save() -> void:
	if voyage.step == "unstarted":
		return
	var f := SaveFile.new()
	f.path = SAVE_PATH
	var snapshot: Dictionary = voyage.snapshot()
	snapshot["active_scene"] = "nearwater" if leaving_for_sea else "spine"
	if is_instance_valid(hero):
		snapshot["world_position"] = [hero.position.x,hero.position.z]
	if is_instance_valid(actor):
		snapshot["opponent_position"] = [actor.position.x,actor.position.z]
	if not f.write(snapshot): StuckSave.missed(self)
	f.free()


func _sail() -> void:
	if _held(): return
	leaving_for_sea=true
	_save()
	get_tree().root.set_meta("nearwater_role",voyage.class_choice)
	get_tree().root.set_meta("nearwater_origin",voyage.origins_choice)
	get_node("/root/Loader").go("res://scenes/pirate/nearwater.tscn")


func _leave() -> void:
	_save()
	get_node("/root/Loader").go("res://scenes/title.tscn")


func _notification(what: int) -> void:
	if realm == null: return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
		_hold.call_deferred()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_save()
		_back.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back.call_deferred()


## The duel is live, so leaving the app has to stop the clock. Any open card already does.
func _hold() -> void:
	if stick == null or scroll_menu != null or voyage.step == "unstarted": return
	var sheet := _dialog("Pause",Vector2(700,330))
	sheet.add_child(_wrap("VOYAGE PAUSED",36,"#edc589"))
	sheet.add_child(_wrap("Your place and your guard are saved.",23))
	sheet.add_child(UI.button("RESUME",_close_panel,64))
	sheet.add_child(UI.button("SAVE AND TITLE",_leave,58))


## Android Back: shut the card, else pause, else go to the title. It never closes the game.
func _back() -> void:
	if showing_dice: return
	if stick == null: _leave()
	elif scroll_menu != null: _close_panel()
	else: _hold()


func bug_state() -> String:
	return "pirate spine · %s · %s" % [voyage.step,scene_kind]
