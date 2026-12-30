extends "res://tests/pirate_drawn_region.gd"
## The last crossing: The Crown Ledger bars the way to Skelffin. Beat it at sea, board it, beat the bounty
## captain, land, and hear Soss out. Starts from a legal save ashore at Black Salt Stair; everything after
## that is the same buttons, stick and words a player has.
## --price=N sails with that bounty. Past 765 the hunter brings more plates and the captain more guard.
## Needs --fixed-fps 60: only the frames in the pictures are drawn, so an undrawn frame has to count as 1/60 s.
## (Draw them all again if the game ever gets GPU particles.)
const Rules = preload("res://scripts/pirate/nearwater_rules.gd")


func run() -> void:
	RenderingServer.render_loop_enabled = false
	var price := 795
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out_dir = arg.trim_prefix("--shots=")
		elif arg.begins_with("--price="): price = int(arg.trim_prefix("--price="))
	var ready := Voyage.new()
	ready.create(2,0,[0,1,1,1,0,0],1521)
	ready.step = "answer"
	ready.bounty = price
	var base := ready.snapshot()
	base["active_scene"] = "nearwater"
	var file := StateFile.new()
	file.path = "user://pirate_voyage_v1.json"
	file.write(base)
	var prior := Rules.new()
	prior.open(0,2,price)
	prior.port = 10
	prior.last_port = 10
	prior.foot = Vector2(0,4.9)
	prior.fleet_done = true
	prior.monster_done = true
	prior.prize = true
	prior.hold_upgraded = true
	prior.crew.assign(["Tern Low","Sada Lean","Iven Chalk"])
	for i in 11:
		prior.visited.append(i)
		if i > 0: prior.stories[i] = 3
	prior.contracts_done.assign(["vane_brokers","underlined_patrol"])
	file.path = "user://pirate_nearwater_v1.json"
	file.write(prior.snapshot())
	file.free()

	change_scene_to_file("res://scenes/title.tscn")
	await frames(12)
	if not await click("CONTINUE"): quit(1); return
	await frames(9)
	if not await click("CAST OFF"): quit(1); return
	if not await meet("Skelffin"): quit(1); return
	var plates := int(current_scene.logbook.battle_hp)
	await shot("m5_crown_ledger")
	var tows := 0
	while buttons("BOARD ·").is_empty():
		if await sea_fight(): break
		tows += 1
		if tows > 2: bad("three tries and the Crown Ledger still won't strike"); quit(1); return
		if not await meet("Skelffin"): quit(1); return
	await shot("m5_crown_ledger_crippled")
	if not await click("BOARD ·"): quit(1); return
	await frames(14)
	if current_scene.board.enemy != "hunter": bad("the bounty captain meets you on that deck, not " + current_scene.board.enemy)
	var guard := int(current_scene.board.rival_vigour)
	await shot("m5_bounty_captain")
	await press_axis(Vector2(0,-1),26)
	await fight_by_cue("CUT",func(): return not current_scene.logbook.boarding)
	await read_news()
	if not current_scene.logbook.contracts_done.has("ledger_hunter"): bad("the boarding fight has to settle the hunter"); quit(1); return
	if not await sail_for("Skelffin"): quit(1); return
	await frames(10)
	await shot("m5_skelffin_soss")
	var d: Dictionary = current_scene.logbook.port_data(11)
	for beat in 3:
		var title := str(d["labels"][beat]).to_upper()
		if not await find_mark(title) or not await click(title): quit(1); return
		if beat == 1:
			for j in d["steps"].size():
				if j > 0 and not await click(title): quit(1); return
				if not await click(str(d["steps"][j]).to_upper()): quit(1); return
		elif beat == 2:
			if text_start("Soss").is_empty(): bad("Soss's name is on the card that asks you to choose")
			await shot("m5_skelffin_choice")
			if not await click(d["share"]): quit(1); return
	await read_news()
	if buttons("READ THE LAST WATCH").is_empty(): bad("Skelffin settled opens the last watch")
	await shot("m5_skelffin_settled")
	print("PIRATE HUNTER DRAWN PASS · price %d · The Crown Ledger, %d plates, %d tow%s · bounty captain, %d guard · Skelffin, Soss and the way to the last watch" % [price,plates,tows,"" if tows == 1 else "s",guard])
	quit(1 if failed else 0)


func shot(name: String) -> void:
	if out_dir.is_empty(): return
	RenderingServer.render_loop_enabled = true
	await frames(5)
	await super(name)
	RenderingServer.render_loop_enabled = false


## Sail toward the harbour until the ship that bars it turns up.
func meet(land: String) -> bool:
	var approach := RegEx.create_from_string("^Bow toward (.+)  ·  ([0-9]+) m  ·  (ahead|right|left)(?: ([0-9]+)°)?")
	for i in 120:
		if not text_start("Target ").is_empty(): return true
		var sail := approach.search(text_start("Bow toward "))
		if sail == null: await frames(3); continue
		var off := float(sail.get_string(4))*(1.0 if sail.get_string(3) == "right" else -1.0)
		await press_axis(Vector2(clampf(off/45.0,-0.85,0.85),-0.28 if absf(off) > 21.0 else -1.0),14)
	bad("nothing barred the crossing to " + land)
	return false


## True once she is crippled, false if you were towed home. It does what the words on the screen say:
## close in, but not under 8 m, show her a side, and turn or brake when a volley is coming.
## The thumb stays down the whole time, as a player's does. Lifting it between looks drops the sails.
func sea_fight() -> bool:
	var target := RegEx.create_from_string("^Target (right|left) ([0-9]+)° · ([0-9]+) m")
	var done := false
	var settled := false
	for turn in 2400:
		if not buttons("BOARD ·").is_empty(): done = true; settled = true; break
		var aim := target.search(text_start("Target "))
		if aim == null:
			if not text_start("Bow toward ").is_empty(): settled = true; break
			await tick(3); continue
		var bearing := float(aim.get_string(2))*(-1.0 if aim.get_string(1) == "right" else 1.0)   # + is to the left
		var gap := float(aim.get_string(3))
		if not buttons("PORT GUNS").is_empty() and gap <= 20.0 and gap >= 8.0: await click("PORT GUNS")
		elif not buttons("STARBOARD").is_empty() and gap <= 20.0 and gap >= 8.0: await click("STARBOARD")
		if text_has("TURN OR BRAKE"): await hold_axis(Vector2(1.0,-1.0))
		elif gap > 17.0: await hold_axis(Vector2(clampf(-bearing/45.0,-1.0,1.0),-1.0))
		else: await hold_axis(Vector2(clampf(((90.0 if bearing >= 0 else -90.0)-bearing)/31.0,-1.0,1.0),-1.0 if gap < 10.0 else -0.6))
		await tick(4)
	await let_go()
	if not settled: bad("the sea fight never ended")
	return done


var held_at := Vector2.INF


func hold_axis(value: Vector2) -> void:
	var start: Vector2 = root.get_final_transform() * Vector2(112.5,597.5)
	if held_at == Vector2.INF:
		var touch := InputEventScreenTouch.new()
		touch.index = 6
		touch.position = start
		touch.pressed = true
		Input.parse_input_event(touch)
		held_at = start
		await frames(1)
	var drag := InputEventScreenDrag.new()
	drag.index = 6
	drag.position = start+value.limit_length()*76
	drag.relative = drag.position-held_at
	held_at = drag.position
	Input.parse_input_event(drag)


func let_go() -> void:
	if held_at == Vector2.INF: return
	var up := InputEventScreenTouch.new()
	up.index = 6
	up.position = held_at
	up.pressed = false
	Input.parse_input_event(up)
	held_at = Vector2.INF
	await frames(1)
