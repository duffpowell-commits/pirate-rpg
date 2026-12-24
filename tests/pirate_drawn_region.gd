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
	var start: Vector2 = root.get_final_transform() * Vector2(112.5,597.5)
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
		if buttons("CARRY ON").is_empty() and buttons("HEAR THEM OUT").is_empty(): return
		await shot("news_card")
		await click("CARRY ON" if not buttons("CARRY ON").is_empty() else "HEAR THEM OUT")
		await tick(6)


func sail_for(land: String) -> bool:
	var approach:=RegEx.new()
	approach.compile("^Bow toward (.+)  ·  ([0-9]+) m  ·  (ahead|right|left)(?: ([0-9]+)°)?")
	var target:=RegEx.new()
	target.compile("^Target (right|left) ([0-9]+)° · ([0-9]+) m")
	var battle_shot := false
	for i in 250:
		var on_land := "LAND " + land.to_upper().split(" ")[0]
		if not buttons(on_land).is_empty():
			return await click(on_land)
		if not buttons("ROB · 2 SILVER").is_empty():
			if not await click("ROB · 2 SILVER"): return false
			continue
		var fight:=target.search(text_start("Target "))
		if fight!=null:
			if not battle_shot:
				await shot("m3_"+land.to_snake_case()+"_encounter")
				battle_shot=true
			# Bow bearing exposed by the ship HUD. Fire only after the button lights up.
			if text_has("TURN OR BRAKE"):
				await press_axis(Vector2(0.0,-1.0),16)
				continue
			var delta := float(fight.get_string(2)) * (-1.0 if fight.get_string(1)=="right" else 1.0)
			if not buttons("PORT GUNS").is_empty():
				if not await click("PORT GUNS"): return false
				await tick(15)
			elif not buttons("STARBOARD").is_empty():
				if not await click("STARBOARD"): return false
				await tick(15)
			else:
				var goal := 90.0 if delta>=0 else -90.0
				var axis := clampf((goal-delta)/31.0,-1.0,1.0)
				if absf(axis)<0.1:
					await tick(17)
				else:
					await press_axis(Vector2(axis,0),14)
		else:
			var sail:=approach.search(text_start("Bow toward "))
			if sail==null:
				await frames(3)
				continue
			var name:=sail.get_string(1)
			if name!=land:
				bad("visible next island %s should be %s" % [name,land]); return false
			var degree:=float(sail.get_string(4))
			var yaw_error:=degree*(1.0 if sail.get_string(3)=="right" else -1.0)
			if absf(yaw_error)>21.0:
				await press_axis(Vector2(clampf(yaw_error/45.0,-0.85,0.85),-0.28),17)
			else:
				await press_axis(Vector2(clampf(yaw_error/50.0,-0.32,0.32),-1.0 if float(sail.get_string(2))>8 else -0.4),18)
	bad("could not bring ship into "+land)
	return false


func find_mark(control:String) -> bool:
	var hint:=RegEx.new()
	hint.compile("^Ring · (right|left) ([0-9.]+) m · (up|down) ([0-9.]+) m")
	for i in 75:
		if not buttons(control).is_empty():
			return true
		var bearing:=hint.search(text_start("Ring · "))
		if bearing==null:
			await frames(3)
			continue
		var x:=float(bearing.get_string(2))*(1.0 if bearing.get_string(1)=="right" else -1.0)
		var y:=float(bearing.get_string(4))*(-1.0 if bearing.get_string(3)=="up" else 1.0)
		await press_axis(Vector2(x,y).normalized(),17)
	bad("did not reach shore action "+control)
	return false


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out_dir=arg.trim_prefix("--shots=")
	if "--region-resume" in OS.get_cmdline_user_args():
		change_scene_to_file("res://scenes/title.tscn")
		await frames(14)
		if not await click("CONTINUE"): quit(1); return
		if not await click("COMPLETE THE FIRST REGION"): quit(1); return
		if not await click("BACK TO THE OAR TAX"): quit(1); return
		await frames(4)
		if not buttons("TAKE IT ASHORE").is_empty() and not await click("TAKE IT ASHORE"): quit(1); return
		if not await click("SAIL NEARWATER"): quit(1); return
		if not await click("COMPLETE THE FIRST REGION"): quit(1); return
		if not await click("BACK TO THE OAR TAX"): quit(1); return
		await frames(4)
		if not buttons("TAKE IT ASHORE").is_empty() and not await click("TAKE IT ASHORE"): quit(1); return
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
	if not await click("SAIL NEARWATER"): quit(1); return
	await frames(12)
	if buttons("CAST OFF").is_empty():
		await press_axis(Vector2(0,1),20)
	if not await click("CAST OFF"): quit(1); return
	await shot("m3_sailing")
	for path in [
		["Knucklemere","ASK AT THE MILL","READ THE TALLY BEAM","RETURN THE TALLY","Hang the true names"],
		["Caulk Key","MEET THE SHIPWRIGHT","PICK UP THE HULL BRACE","SETTLE THE BERTH FEE","Pay the berth crew"],
		["Three Pennies","TALK AT THE STONE STEPS","READ THE LONE PENNY","BRING IVEN","Split the purse"]]:
		if not await sail_for(path[0]): quit(1); return
		await shot("m3_"+str(path[0]).to_snake_case())
		for i in range(1,4):
			if not await find_mark(path[i]): quit(1); return
			if not await click(path[i]): quit(1); return
		if not await click(path[4]): quit(1); return
		await read_news()
		if path[0] == "Three Pennies":
			# The revealed clue names the eastern marker, then two steps waterward.
			await press_axis(Vector2(1,-0.84).normalized(),51)
			if buttons("DIG FOR THE CACHE").is_empty():
				await press_axis(Vector2(0,-1),14)
			if not await click("DIG FOR THE CACHE"): quit(1); return
			if not await click("COMPLETE THE FIRST REGION"): quit(1); return
			await shot("m3_nearwater_clear")
			if not await click("STAY ASHORE"): quit(1); return
			break
		# Boarding ring sits at the southern edge of the playable shore.
		await press_axis(Vector2(0.0 if path[0]=="Knucklemere" else -0.2,1).normalized(),128)
		if path[0] == "Caulk Key":
			if not await click("FIT THE HULL BRACE"): quit(1); return
		if not await click("CAST OFF"): quit(1); return
	print("PIRATE NEARWATER DRAWN PASS: real rudder, guns, all landings, three crew, hold, cache")
	quit(1 if failed else 0)
