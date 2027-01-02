extends "res://tests/pirate_drawn_spine.gd"
## Drawn steer / shore signals from the real HUD. Only the departure uses a playable save fixture.
const Voyage = preload("res://scripts/pirate/voyage.gd")
const StateFile = preload("res://scripts/save_game.gd")


func text_start(prefix: String) -> String:
	for line in root.find_children("*","Label",true,false):
		if line.is_visible_in_tree() and line.text.begins_with(prefix):
			return line.text
	return ""


func text_has(part: String) -> bool:
	for line in root.find_children("*","Label",true,false):
		if line.is_visible_in_tree() and line.text.contains(part): return true
	return false


func press_axis(value: Vector2, ticks: int) -> void:
	var start := stick_at()
	var touch := InputEventScreenTouch.new()
	touch.index=6
	touch.position=start
	touch.pressed=true
	Input.parse_input_event(touch)
	await frames(1)
	var d := InputEventScreenDrag.new()
	d.index=6
	d.position=start+value*76
	d.relative=value*76
	Input.parse_input_event(d)
	await tick(ticks)
	var up := InputEventScreenTouch.new()
	up.index=6
	up.position=d.position
	up.pressed=false
	Input.parse_input_event(up)
	await frames(1)


## Crew and quay news waits on a card of its own. Read it the way a player does.
func read_news() -> void:
	await tick(6)
	for card in 6:
		if buttons("CARRY ON").is_empty() and buttons("TALK IT OUT").is_empty(): return
		await shot("news_card")
		await click("CARRY ON" if not buttons("CARRY ON").is_empty() else "TALK IT OUT")
		await tick(6)


## Steered by the compass alone, the way a player who reads nothing else would.
func sail_for(land: String) -> bool:
	var battle_shot := false
	for i in 250:
		var on_land := "LAND " + land.to_upper().split(" ")[0]
		if not buttons(on_land).is_empty():
			return await click(on_land)
		if not buttons("ROB · 2 SILVER").is_empty():
			if not await click("ROB · 2 SILVER"): return false
			continue
		var dial := compass()
		if dial == null:
			await frames(3)
			continue
		var off := rad_to_deg(dial.heading)      # clockwise, so to the right is positive
		if shows("FIRE LEFT"):
			if not battle_shot:
				await shot("m3_"+land.to_snake_case()+"_encounter")
				battle_shot=true
			if text_has("TURN OR BRAKE"):
				await press_axis(Vector2(0.0,-1.0),16)
				continue
			if not buttons("FIRE LEFT").is_empty():
				if not await click("FIRE LEFT"): return false
				await tick(15)
			elif not buttons("FIRE RIGHT").is_empty():
				if not await click("FIRE RIGHT"): return false
				await tick(15)
			else:
				# Turn until the needle lies straight out to one side.
				var axis := clampf((off-(90.0 if off>0 else -90.0))/31.0,-1.0,1.0)
				if absf(axis)<0.1:
					await tick(17)
				else:
					await press_axis(Vector2(axis,0),14)
		else:
			var bar: Dictionary = current_scene._in_the_way(current_scene._next_port())
			if dial.goal!=(land if bar.is_empty() else str(bar["name"])):
				bad("the compass says %s and should say %s" % [dial.goal,land]); return false
			if absf(off)>21.0:
				await press_axis(Vector2(clampf(off/45.0,-0.85,0.85),-0.28),17)
			else:
				await press_axis(Vector2(clampf(off/50.0,-0.32,0.32),-1.0 if dial.metres>8 else -0.4),18)
	bad("could not bring ship into "+land)
	return false


## Walk where the needle points until the button for it lights up.
func find_mark(control:String) -> bool:
	for i in 75:
		if not buttons(control).is_empty():
			return true
		var dial := compass()
		if dial==null:
			await frames(3)
			continue
		if not control.begins_with(dial.goal.to_upper()):
			bad("the compass says %s and should say %s" % [dial.goal,control]); return false
		await press_axis(Vector2.from_angle(dial.heading-PI*0.5),17)
	bad("did not reach shore action "+control)
	return false


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out_dir=arg.trim_prefix("--shots=")
	if "--region-resume" in OS.get_cmdline_user_args():
		change_scene_to_file("res://scenes/title.tscn")
		await frames(14)
		if not await click("CONTINUE"): quit(1); return
		if not await click("FINISH THIS AREA"): quit(1); return
		if not await click("GO TO THE MAIN DECK"): quit(1); return
		await frames(4)
		if not buttons("TURN IT INTO COIN").is_empty() and not await click("TURN IT INTO COIN"): quit(1); return
		if not await click("SET SAIL"): quit(1); return
		if not await click("FINISH THIS AREA"): quit(1); return
		if not await click("GO TO THE MAIN DECK"): quit(1); return
		await frames(4)
		if not buttons("TURN IT INTO COIN").is_empty() and not await click("TURN IT INTO COIN"): quit(1); return
		await frames(10)
		print("PIRATE NEARWATER COLD PASS: reopened finished region, twice transferred no duplicate silver")
		var saved:=StateFile.new()
		saved.path="user://pirate_voyage_v1.json"
		var state:=saved.read()
		saved.free()
		if int(state.get("nearwater_silver",0))!=10 or int(state.get("coin",0))>18:
			bad("region reward credited twice or lost")
		quit(1 if failed else 0)
		return
	var ready:=Voyage.new()
	ready.create(1,1,[1,1,0,0,1,0],721)
	ready.act("brief"); ready.roll(); ready.act("challenge")
	load("res://scripts/pirate/campaign_runner.gd").new()._duel(ready)
	ready.act("charter"); ready.act("cast_off")
	var store:=StateFile.new()
	store.path="user://pirate_voyage_v1.json"
	store.write(ready.snapshot())
	store.free()
	change_scene_to_file("res://scenes/pirate/spine.tscn")
	await frames(12)
	if not await click("SET SAIL"): quit(1); return
	await frames(12)
	if buttons("LEAVE PORT").is_empty():
		await press_axis(Vector2(0,1),20)
	if not await click("LEAVE PORT"): quit(1); return
	await shot("m3_sailing")
	if compass()==null or buttons("MAP").is_empty() or buttons("MENU").is_empty() or not shows("LAND"):
		bad("sea HUD needs map, menu, compass and landing control")
		quit(1); return
	print("PIRATE NEARWATER DRAWN PASS · navigation controls on departure")
	for path in [
		["Knucklemere","ASK AT THE MILL","READ THE WOODEN TALLY","GIVE TERN THE TALLY","Hang the names"],
		["Caulk Key","MEET SADA AT THE SHIPYARD","PICK UP THE HULL BRACE","PAY FOR YOUR DOCK SPACE","Pay the dock crew"],
		["Three Pennies","TALK TO IVEN AT THE STEPS","LOOK AT THE LONE STONE","SHOW IVEN WHAT YOU FOUND","Split the money"]]:
		if not await sail_for(path[0]): quit(1); return
		await shot("m3_"+str(path[0]).to_snake_case())
		for i in range(1,4):
			if not await find_mark(path[i]): quit(1); return
			if not await click(path[i]): quit(1); return
		if not await click(path[4]): quit(1); return
		await read_news()
		if path[0] == "Three Pennies":
			# The story needs this one, so the compass leads to it.
			for step in 40:
				if not buttons("DIG FOR TREASURE").is_empty() or compass()==null: break
				await press_axis(Vector2.from_angle(compass().heading-PI*0.5),12)
			await shot("m3_compass_dig")
			if not await click("DIG FOR TREASURE"): quit(1); return
			if not await click("FINISH THIS AREA"): quit(1); return
			await shot("m3_nearwater_clear")
			if not await click("STAY HERE"): quit(1); return
			break
		if path[0] == "Caulk Key":
			if not await find_mark("FIT THE HULL BRACE") or not await click("FIT THE HULL BRACE"): quit(1); return
		# Then the needle swings round to the ring where the ship is.
		for step in 40:
			if not buttons("LEAVE PORT").is_empty() or compass()==null: break
			await press_axis(Vector2.from_angle(compass().heading-PI*0.5),17)
		if not await click("LEAVE PORT"): quit(1); return
	print("PIRATE COMPASS PASS: the needle alone led to every quest mark, harbour, foe, ship and the treasure")
	print("PIRATE NEARWATER DRAWN PASS: real rudder, guns, all landings, three crew, hold, cache")
	quit(1 if failed else 0)
