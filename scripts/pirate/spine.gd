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
const Big = preload("res://scripts/pirate/big.gd")
const Compass = preload("res://scripts/pirate/compass.gd")
const Round = preload("res://scripts/pirate/round.gd")
const Score = preload("res://scripts/pirate/score.gd")
const Talk = preload("res://scripts/pirate/talk.gd")
const Deal = preload("res://scripts/pirate/deal.gd")
const Gifts = preload("res://scripts/pirate/gifts.gd")
const Duel = preload("res://scripts/salt/duel.gd")
const Weather = preload("res://scripts/salt/weather.gd")
const Planks = preload("res://scripts/salt/planks.gd")
## Who is standing at the mark, step by step. Their looks: assets/pirate.json "people".
const AT_THE_MARK := {"unstarted":"harbour_keeper","brief":"harbour_keeper","check":"harbour_keeper","challenge":"challenge_person","charter":"challenge_person","cast_off":"captain"}
const SAVE_PATH := "user://pirate_voyage_v1.json"
## Step: what the gold button says, why you would press it, and the same thing on the compass.
const PHASE_BUTTON := {"brief":["TALK TO IVEN","Find out how to clear your name","Talk to Iven"],"check":["SEE THE CLERK","Talk, sneak or climb your way in","See the clerk"],
	"challenge":["START THE DUEL","Win it to earn the harbour seal","Start the duel"],"charter":["TAKE THE SEAL","You need it to leave port","Take the seal"],
	"cast_off":["BOARD YOUR SHIP","Sada is ready to sail","Board your ship"],"answer":["ANSWER THE NAVY","Tell them you’re keeping your name","Answer the navy"],"ending":["READ THE CREDITS","","Read the credits"]}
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
var after: RefCounted                  # and just after: who fell, who won. The rules are already past it
var after_t := 0.0
var walker: Node3D                     # whoever you fought, until they are back at the mark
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
var compass: Control
var score: Control                     # both sides' health, in a fight
var face: TextureRect                  # whoever is speaking in the words at the top
var world_limit := Vector2.ONE
var mark_position := Vector3.ZERO
var mark: Node3D
var allocation: Array[int] = [0,0,0,0,0,0]
var origin := 0
var role := 0
var spending := false                  # the creator is on its second page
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


@onready var follow := preload("res://scripts/pirate/return_cut.gd").new()


func _ready() -> void:
	add_child(follow)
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
	walker = null
	after = null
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
	_clear_after()
	if bout != null and is_instance_valid(actor) and voyage.step in ["charter","challenge"] and Duel.moves(actor):
		after = bout
		after_t = bout.close(voyage.step == "charter")
		walker = actor
		actor = null
	elif bout != null: bout.finish()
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
		bout.tick(voyage)
	else:
		Duel.wear(actor,Duel.look_for(_line(AT_THE_MARK[voyage.step]) if AT_THE_MARK.has(voyage.step) else "navy"))
	Duel.recolour(actor,paint)
	# The same person can't stand in two places: the one at the mark waits for the one who fought.
	if walker != null and actor.get("look") == walker.look: actor.hide()


func _clear_after() -> void:
	if after != null: after.finish()
	after = null
	after_t = 0.0
	if is_instance_valid(walker): walker.queue_free()
	walker = null
	if is_instance_valid(actor): actor.show()


## The fight is over and saved. The two of them get up, and your rival walks back to where people find them.
func _aftermath(delta: float) -> void:
	if after == null and walker == null: return
	if after != null:
		after_t -= delta
		if after_t > 0.0: return
		after.finish()
		after = null
	if not is_instance_valid(walker): return
	# Someone else at the mark already? Then stand beside them and watch what you do next.
	var way := _limit(mark_position + (Vector3.ZERO if not actor.visible else Vector3(1.6,0,0.2))) - walker.position
	if way.length() < 0.12:
		if not actor.visible:
			if actor.has_method("carry_on"): actor.carry_on(walker)
			_clear_after()
		else: walker.rotation.y = lerp_angle(walker.rotation.y,atan2(hero.position.x-walker.position.x,hero.position.z-walker.position.z),minf(delta*5.0,1.0))
		return
	walker.position += way.normalized()*minf(way.length(),2.0*delta)
	walker.rotation.y = lerp_angle(walker.rotation.y,atan2(way.x,way.z),minf(delta*8.0,1.0))


func _limit(p: Vector3) -> Vector3:
	var at := Vector3(clampf(p.x,-world_limit.x,world_limit.x),0,clampf(p.z,-world_limit.y,world_limit.y))
	var feet := Planks.keep(Vector2(at.x,at.z),map_data.get(scene_kind+"_walk",[]))
	return Vector3(feet.x,0,feet.y)


func _camera(t: float) -> void:
	var look := hero.position + Vector3(0,1.12,-1.45)
	var from := hero.position + Vector3(0,4.25,6.4)
	var shot := bout if bout != null else after
	if shot != null:
		from = shot.eye()
		look = shot.look()
	camera.position = camera.position.lerp(from,t if shot == null else t*0.45)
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
	compass = null


func _creator() -> void:
	_layout_clear()
	var pane := Card.new(Vector2(1240,696),_glass_look(0.98),9)
	pane.name = "Creator"
	overlay.add_child(pane)
	var screen: VBoxContainer = pane.column
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation",24)
	# These stay on screen under the choices, however big the text.
	pane.foot.add_child(ways)
	if spending: _creator_points(screen,ways)
	else: _creator_past(screen,ways)
	for way in ways.get_children(): way.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _creator_grid(into: Control, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",gap)
	grid.add_theme_constant_override("v_separation",20)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(grid)
	return grid


## Page one: where you come from and what you do.
func _creator_past(screen: VBoxContainer, ways: HBoxContainer) -> void:
	screen.add_child(_wrap("WHO ARE YOU?",28))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",36)
	screen.add_child(row)
	for side in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		col.custom_minimum_size.x = 500
		col.add_theme_constant_override("separation",7)
		row.add_child(col)
		col.add_child(_wrap("Where you grew up" if side == 0 else "What you do",22,"#edc589"))
		var grid := _creator_grid(col,22)
		var names: Array = voyage.data["origins"].map(func(o): return o["name"]) if side == 0 else voyage.data["classes"]
		for i in names.size():
			var pick := Big.button(("◊  " if i == (origin if side == 0 else role) else "")+str(names[i]),func():
				if side == 0: origin = i
				else: role = i
				_creator())
			pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(pick)
		if side == 0: col.add_child(_wrap("%s\n%s" % [voyage.data["origins"][origin]["opening"],Gifts.home_line(origin)],19))
		else:
			# Seven classes leave the eighth place free for what the picked one is like.
			var about := _wrap(str(voyage.data["class_help"][role]),18)
			about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grid.add_child(about)
			col.add_child(_wrap(Gifts.class_line(role),19,"#edc589"))
	ways.add_child(Big.button("BACK TO TITLE",_leave))
	ways.add_child(Big.main(Big.button("NEXT",func(): spending = true; _creator())))


## Page two: three points to spend, with what each one is for.
func _creator_points(screen: VBoxContainer, ways: HBoxContainer) -> void:
	var left := Rules.ALLOCATION - _allocated()
	screen.add_child(_wrap("WHAT ARE YOU GOOD AT?",30))
	screen.add_child(_wrap("Risky moves are a roll of two dice, plus the number that fits. Each point makes those rolls easier: a hard one goes from %d%% to %d%%, then %d%%." % [Gifts.worth(10,0),Gifts.worth(10,1),Gifts.worth(10,2)],19))
	screen.add_child(_wrap("You have %d point%s left to spend." % [left,"" if left == 1 else "s"],22,"#edc589"))
	var grid := _creator_grid(screen,40)
	var best := Gifts.best(role)
	for i in Rules.ORIGIN_STATS:
		var stat := HBoxContainer.new()
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override("separation",20)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation",0)
		words.add_child(Talk.line("%s  %d  ·  %s" % [voyage.data["stats"][i],int(voyage.data["origins"][origin]["stats"][i])+allocation[i],voyage.data["stat_help"][i]],21))
		if best.has(i): words.add_child(Talk.line("◊  Good for a %s" % str(voyage.data["classes"][role]).to_lower(),17,"#edc589"))
		words.add_child(Talk.line(Gifts.uses_line(role,origin,i),17,"#d9c9a6"))
		stat.add_child(words)
		var minus := Big.button("−",func(): allocation[i] -= 1; _creator())
		minus.disabled = allocation[i] <= 0
		stat.add_child(minus)
		var plus := Big.button("+",func(): allocation[i] += 1; _creator())
		plus.disabled = left <= 0
		stat.add_child(plus)
		for b in [minus,plus]:
			b.custom_minimum_size = Vector2(84,84)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(stat)
	screen.add_child(_wrap("Class skills are one-time chances on the islands that only your class gets. Deals are bargains for silver.",17,"#d9c9a6"))
	ways.add_child(Big.button("GO BACK",func(): spending = false; _creator(),"Change where you’re from or your class"))
	var launch := Big.main(Big.button("START MY VOYAGE",_launch))
	Big.explain(launch,"These stay the same for the whole game" if left == 0 else "Spend all 3 points first")
	launch.disabled = left != 0
	ways.add_child(launch)


func _allocated() -> int:
	var sum := 0
	for point in allocation:
		sum += point
	return sum


func _launch() -> void:
	if not has_save(): _sign(); return
	var warn := _dialog("Replace",Vector2(760,330))
	warn.add_child(_wrap("DELETE YOUR OLD VOYAGE?",35,"#edc589"))
	warn.add_child(_wrap("You already have a saved game. If you start a new one, the old one is gone for good.",23))
	scroll_menu.foot.add_child(Big.button("KEEP MY OLD VOYAGE",_leave,"Go back without changing anything"))
	scroll_menu.foot.add_child(Big.button("START A NEW ONE",_sign,"The old game is deleted"))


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
	var pane := _glass("Ledger",Vector2(24,18),Vector2(866,148))
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation",16)
	pane.add_child(across)
	var who := _line(str(AT_THE_MARK.get(voyage.step,"")))
	face = Art.picture("portraits",Talk.picture_of(who,""),Vector2(104,104))
	face.visible = _line(voyage.step).contains("“") and Talk.has_face(who)
	across.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(words)
	score = Score.new()
	score.visible = voyage.step == "fight"
	words.add_child(score)
	purse = _wrap("",22,"#edc589")
	purse.visible = not score.visible
	words.add_child(purse)
	body = _wrap(_line(voyage.step),23)
	words.add_child(body)
	clue = _wrap("",20,"#edc589")
	words.add_child(clue)
	overlay.pin(Big.navigation(Big.button("MAP",_chart)),Vector2(924,18),Vector2(151,84))
	overlay.pin(Big.navigation(Big.button("MENU",_menu)),Vector2(1105,18),Vector2(151,84))
	compass = Compass.new()
	overlay.pin(compass,Compass.PLACE,Compass.SIZE)
	stick = Stick.new()
	overlay.pin(stick,Stick.PLACE,Stick.EXTENT)
	if voyage.step == "fight":
		action = Round.make("ATTACK","sword",_swing,"wait for it",168)
		parry_button = Round.make("PARRY","shield",_parry,"quick cut",126)
		dodge_button = Round.make("DODGE","boot",_dodge,"heavy blow",126)
		trick_button = Round.make("TRICKS","spark",_tricks,"4 left",126)
		overlay.duel_pad(action,parry_button,dodge_button,trick_button)
	else:
		if scene_kind == "deck" and not _thin_proof():
			action = Big.main(Big.button("SET SAIL",_sail))
			Big.explain(action,"Go and explore the islands")
		else:
			var says: Array = PHASE_BUTTON.get(voyage.step,["CONTINUE","","Carry on"])
			action = Big.main(Big.button(says[0],_check_button if voyage.step == "check" else _interact))
			Big.explain(action,says[1])
			if scene_kind == "deck": overlay.pin(Big.button("SET SAIL",_sail,"Go and explore the islands"),Vector2(900,460),Vector2(356,104))
		overlay.pin(action,Vector2(900,594),Vector2(356,104))
	_sync_hud()


func _rank() -> String:
	var title := ""
	for r in voyage.data["ranks"]:
		if voyage.bounty >= int(r[0]):
			title = str(r[1])
	return title


func _sync_hud() -> void:
	if voyage.step == "fight":
		var spectre: Dictionary = voyage.rival_profile()
		compass.rest()
		overlay.shout(voyage.cue())
		purse.text = "YOUR HEALTH %d / 6   ·   %s %d / %d" % [voyage.vigour,str(spectre["name"]).to_upper(),voyage.rival_vigour,spectre["vigour"]]
		score.show_as(false,["YOU",voyage.vigour,maxi(6,voyage.vigour)],[str(spectre["name"]).to_upper(),voyage.rival_vigour,spectre["vigour"]])
		body.text = voyage.exchange if not voyage.exchange.is_empty() else "Attacks bounce off until you %s." % spectre["teach"]
		var gap := hero.position.distance_to(actor.position)
		clue.text = follow.instruction(voyage,gap)
		action.disabled = voyage.swing_wait > 0.0 or voyage.closing > 0
		Big.explain(action,follow.hint(voyage,gap))
		Big.explain(trick_button,"%d left" % (4-voyage.tricks_spent.size()))
		action.lit = voyage.rival_open()
		parry_button.lit = voyage.sword_telegraph() and voyage.answer_due() == "parry"
		dodge_button.lit = voyage.sword_telegraph() and voyage.answer_due() == "dodge"
		action.wait(voyage.swing_wait)
		parry_button.wait(voyage.parry_wait)
		dodge_button.wait(voyage.evade_wait)
		parry_button.disabled = voyage.parry_wait > 0.0
		dodge_button.disabled = voyage.evade_wait > 0.0
		trick_button.disabled = voyage.tricks_spent.size() >= 4 or voyage.closing > 0
		return
	purse.text = "%s   ·   %s   ·   Bounty %d   ·   Coin %d" % [_line("place_"+scene_kind),_rank(),voyage.bounty,voyage.coin]
	if scene_kind == "deck" and not _thin_proof():
		compass.rest()
		clue.text = "Goal: Press SET SAIL to explore the islands."
		return
	var says: Array = PHASE_BUTTON.get(voyage.step,["CONTINUE","","Carry on"])
	var way := mark_position-hero.position
	var near := way.length() < 2.65
	compass.aim(str(says[2]),Vector2(way.x,way.z),2.65)
	action.disabled = not near
	if near: clue.text = "You’re here. Press the gold button."
	elif voyage.step == "brief": clue.text = "Drag the stick to walk to the gold ring. The compass points the way."
	else: clue.text = "Goal: %s. Follow the compass to the gold ring." % says[2]


func _physics_process(delta: float) -> void:
	if stick == null or scroll_menu != null or voyage.step == "unstarted":
		return
	var movement: Vector2 = stick.axis
	if movement.is_zero_approx():
		movement = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if after_t > 0.0 and hero.get("action") in ["fall","rise"]:       # flat on your back
		movement = Vector2.ZERO
		evade_motion = 0.0
	var drift := Vector3(movement.x,0,movement.y)
	var speed := 4.1 if voyage.step != "fight" else 4.1 * float(voyage.role_profile()["pace"])
	if voyage.closing > 0:
		var line := actor.position - hero.position
		hero.position = _limit(hero.position + line.normalized()*follow.stride(voyage,delta,line.length()))
		if follow.arrived(voyage,hero.position.distance_to(actor.position)): _swing()
		drift = Vector3.ZERO
	elif evade_motion > 0.0:
		evade_motion = maxf(0.0,evade_motion-delta)
		drift = evasion_move
		speed = 6.6
	if drift.length() > 0.045:
		hero.position = _limit(hero.position + drift*delta*speed)
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(drift.x,drift.z),minf(delta*13.0,1.0))
	_aftermath(delta)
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
		voyage.fight_tick(delta,hero.position.distance_to(actor.position))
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
	box.add_child(_wrap("WHO WILL YOU FIGHT?",35,"#edc589"))
	box.add_child(_wrap("Beat either one and you get the seal. If you lose, you can try again.",23))
	for id in ["watcher","breaker"]:
		var rival: Dictionary = voyage.data["enemies"][id]
		box.add_child(Big.button(str(rival["name"]),func():
			voyage.set_rival(id)
			voyage.act("challenge")
			_close_panel()
			_recast()
			_save()
			_hud(),str(rival["label"])))
	scroll_menu.foot.add_child(Big.button("NOT YET",_close_panel))


func _parry() -> void:
	if _held(): return
	if voyage.parry():
		voyage.exchange = "Good timing! Hold on…"
	elif not voyage.sword_telegraph():
		voyage.exchange = "Too early. Wait until you see PARRY NOW."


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
	var panel := _dialog("Tricks",Vector2(880,570))
	panel.add_child(_wrap("TRICKS",33,"#edc589"))
	panel.add_child(_wrap("One try each. If it fails you lose 1 health, but never your last.",21))
	for index in 4:
		var facts: Dictionary = voyage.trick_preview(index)
		if facts.is_empty():
			continue
		panel.add_child(Big.button(str(facts["label"]),func():
			var before: String = voyage.step
			var said: Dictionary = voyage.use_trick(index)
			_close_panel()
			if bout != null and not said.is_empty():
				bout.trick(index,said["passed"])
				if voyage.step == "fight": bout.tick(voyage)
			_save()
			if voyage.step != before:
				_recast()
				_hud(),Big.trick(facts)))
	scroll_menu.foot.add_child(Big.button("BACK TO THE FIGHT",_close_panel))


func _swing() -> void:
	if _held() or voyage.step != "fight": return
	if voyage.swing_wait > 0.0:
		return
	var before: String = voyage.step
	var toward := actor.position - hero.position
	if voyage.counter: evade_motion = 0.0
	if follow.begin(voyage,toward.length()): return
	hero.rotation.y = atan2(toward.x,toward.z)
	Duel.cut(hero,self)
	var hit: bool = voyage.swing(hero.position.distance_to(actor.position))
	if bout != null and voyage.step == "fight": bout.tick(voyage)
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


## Someone to talk to, along the bottom, with the place still in sight behind them.
func _conversation(who: String, heading: String, says: String) -> VBoxContainer:
	_close_panel()
	if stick != null: stick.cancel()
	modal_shade = overlay.shade(Color(0.05,0.04,0.075,0.22))
	_ledger(false)
	var pane := Talk.new(who,"",_glass_look(0.99))
	overlay.add_child(pane)
	scroll_menu = pane
	if not heading.is_empty(): pane.column.add_child(Talk.line(heading,27,"#edc589"))
	pane.column.add_child(Talk.line(says,23))
	return pane.column


func _close_panel() -> void:
	if is_instance_valid(scroll_menu):
		scroll_menu.queue_free()
	if is_instance_valid(modal_shade):
		modal_shade.queue_free()
	scroll_menu=null
	modal_shade=null
	_ledger(true)


## The words at the top step aside while the same person is talking to you below.
func _ledger(shown: bool) -> void:
	var pane := overlay.get_node_or_null("Ledger")
	if pane != null: pane.visible = shown


func _dice() -> void:
	if showing_dice or voyage.step != "check" or hero.position.distance_to(mark_position) >= 2.65:
		return
	var guest_name: String = voyage.data["guest"]["name"]
	var talk := _conversation(guest_name,"HOW WILL YOU GET TO THE CLERK?",str(voyage.data["guest"]["line"]))
	var options := GridContainer.new()
	options.columns = 2 if UI.font_size(100) <= 100 else 1
	options.add_theme_constant_override("h_separation",24)
	options.add_theme_constant_override("v_separation",24)
	talk.add_child(options)
	var help: Dictionary = voyage.data["guest"]["bonuses"]
	options.add_child(Big.button(("◊  %s is helping" if voyage.guest else "–  Ask %s to help") % guest_name,func():
		voyage.pick_check(voyage.check_kind,not voyage.guest)
		_save()
		_dice(),"Adds %d to sneaking and %d to climbing" % [help["sneak"],help["climb"]]))
	for method in stage_choices:
		var info: Dictionary = voyage.trial_preview(method,voyage.guest)
		options.add_child(Big.button(str(info["label"]),func():
			voyage.pick_check(method,voyage.guest)
			_save()
			_show_dice(),"%s  ·  costs %d coin if it fails" % [Big.chance(info),info["cost"]]))
	for b in options.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_menu.foot.add_child(Big.button("NOT YET",_close_panel))


func _show_dice() -> void:
	var shown: Dictionary = voyage.preview()
	var panel := _dialog("Dice",Vector2(900,396))
	panel.add_child(_wrap(str(shown["label"]).to_upper(),33))
	panel.add_child(_wrap(str(shown["prompt"]),23))
	var risk := ["%d coin" % shown["cost"],int(shown["cost"])]
	var win := ["In to see the clerk, for free",0]
	panel.add_child(Deal.table(risk,win,shown,str(voyage.data["stats"][shown["stat"]])))
	panel.add_child(_wrap("The story goes on either way. You only get one try.",19,"#edc589"))
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",24)
	scroll_menu.foot.add_child(controls)
	controls.add_child(Big.button("GO BACK",_dice,"Pick another way"))
	var commit := Big.main(Big.button("ROLL THE DICE",func():
		if showing_dice:
			return
		showing_dice = true
		var result: Dictionary = voyage.roll()
		_save()
		_close_panel()
		var resolved := _dialog("DiceResult",Vector2(900,370))
		var note := _wrap("ROLLING…",33,"#edc589")
		resolved.add_child(note)
		var rolling := Deal.table(risk,win,shown,str(voyage.data["stats"][shown["stat"]]))
		resolved.add_child(rolling)
		for i in 6:
			for die in rolling.dice: die.texture = Deal.DICE[randi() % 6]
			await get_tree().create_timer(0.065).timeout
			if not is_instance_valid(rolling):
				showing_dice = false
				return
		rolling.queue_free()
		resolved.add_child(Deal.outcome(["%d coin" % result["cost"] if int(result["cost"]) > 0 else "Nothing",int(result["cost"])],win,result))
		var result_line := "pass" if result["passed"] else "fail"
		if voyage.check_kind != "talk":
			result_line = voyage.check_kind + "_" + result_line
		note.text = "IT WORKED!" if result["passed"] else "IT DIDN’T WORK"
		resolved.add_child(_wrap(_line(result_line),23))
		scroll_menu.foot.add_child(Big.button("CARRY ON",func(): showing_dice=false; _close_panel(); _hud()))))
	Big.explain(commit,Big.chance(shown))
	controls.add_child(commit)
	for b in controls.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _chart() -> void:
	if _held(): return
	var chart := _dialog("Chart",Vector2(1000,620))
	chart.add_child(_wrap("%s  ·  MAP" % _line("sea"),34,"#edc589"))
	chart.add_child(_wrap("◊ You’ve been there   – Not yet",20))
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
	scroll_menu.foot.add_child(Big.button("CLOSE MAP",_close_panel))


func _poster() -> void:
	if _held(): return
	var board := _dialog("Wanted",Vector2(760,486))
	board.add_child(_wrap("WANTED",61,"#edc589"))
	board.add_child(_wrap("The navy will pay this much for you. The more they pay, the more famous you are.",22))
	board.add_child(_wrap("%d coin" % voyage.bounty,58))
	board.add_child(_wrap("%s  ·  %s" % [_rank(),voyage.data["classes"][voyage.class_choice]],24))
	var ranks := PackedStringArray()
	for r in voyage.data["ranks"]:
		ranks.append("%d  %s" % [int(r[0]),r[1]])
	board.add_child(_wrap("   /   ".join(ranks),19,"#edc589"))
	scroll_menu.foot.add_child(Big.button("CLOSE POSTER",_close_panel))


func _ending_panel() -> void:
	var panel := _dialog("Ending",Vector2(710,436))
	panel.add_child(_wrap("YOUR NAME ON THE POSTER" if voyage.step=="ending" else "CREDITS",43,"#edc589"))
	panel.add_child(_wrap(_line(voyage.step),27))
	panel.add_child(_wrap("%s   ·   Bounty %d   ·   %s" % [_rank(),voyage.bounty,voyage.data["classes"][voyage.class_choice]],23))
	if voyage.step=="ending":
		panel.add_child(Big.button("READ THE CREDITS",func(): voyage.act("credits"); _save(); _hud()))
	else:
		panel.add_child(_wrap("Salt & Articles  ·  3i’d Fox Studios",25))
	panel.add_child(Big.button("BACK TO TITLE",_leave))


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
	sheet.add_child(_wrap("PAUSED",36,"#edc589"))
	sheet.add_child(_wrap("Your game is saved.",22))
	sheet.add_child(Big.main(Big.button("RESUME",_close_panel)))
	sheet.add_child(Big.button("WANTED POSTER",func(): _close_panel(); _poster(),"See your bounty and your rank"))
	sheet.add_child(Big.button("SAVE AND QUIT",_leave,"Go back to the title screen"))


## The MENU button: the same card the pause uses.
func _menu() -> void:
	if not _held(): _hold()


## Android Back: shut the card, else pause, else go to the title. It never closes the game.
func _back() -> void:
	if showing_dice: return
	if stick == null: _leave()
	elif scroll_menu != null: _close_panel()
	else: _hold()


func bug_state() -> String:
	return "pirate spine · %s · %s" % [voyage.step,scene_kind]
