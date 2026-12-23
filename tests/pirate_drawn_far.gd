extends "res://tests/pirate_drawn_region.gd"
## Regional smoke starts from an explicit earlier legal-checkpoint fixture. Final campaign never uses it.
const Rules=preload("res://scripts/pirate/nearwater_rules.gd")


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out_dir=arg.trim_prefix("--shots=")
	var west:bool="--far-sound" in OS.get_cmdline_user_args()
	var ready:=Voyage.new()
	ready.create(2,0,[0,1,1,1,0,0],1521)
	ready.step="answer"
	var base:=ready.snapshot()
	base["active_scene"]="nearwater"
	var file:=StateFile.new()
	file.path="user://pirate_voyage_v1.json"
	file.write(base)
	var prior:=Rules.new()
	prior.open(0)
	var port:=3 if west else 7
	prior.port=port
	prior.last_port=port
	prior.foot=Vector2(0,4.9)
	prior.fleet_done=true
	prior.monster_done=true
	prior.prize=true
	prior.hold_upgraded=true
	prior.crew.assign(["Tern Low","Sada Lean","Iven Chalk"])
	for i in range(port+1):
		prior.visited.append(i)
		if i>0: prior.stories[i]=3
	if not west: prior.contracts_done.append("vane_brokers")
	file.path="user://pirate_nearwater_v1.json"
	file.write(prior.snapshot())
	file.free()

	change_scene_to_file("res://scenes/title.tscn")
	await frames(12)
	if not await click("CONTINUE"): quit(1); return
	await frames(9)
	if not await click("CAST OFF"): quit(1); return
	var target_port:int=4 if west else 8
	var d:Dictionary=prior.port_data(target_port)
	if not await sail_for(d["name"]): quit(1); return
	await shot("m5_"+str(d["name"]).to_snake_case()+"_landfall")
	for beat in 3:
		var scene_title:=str(d["labels"][beat]).to_upper()
		if not await find_mark(scene_title) or not await click(scene_title): quit(1); return
		if beat==1:
			for j in d["steps"].size():
				if j>0 and not await click(scene_title): quit(1); return
				if not await click(str(d["steps"][j]).to_upper()): quit(1); return
		elif beat==2 and not await click(d["share"]): quit(1); return
	await read_news()
	await shot("m5_"+str(d["name"]).to_snake_case()+"_closed_scene")
	if west:
		if not await click("CREW BOOK") or not await click("Eda Sill"): quit(1); return
		await shot("m5_mate_bonuses")
		if not await click("ASK THEM TO COME ASHORE") or not await click("BACK"): quit(1); return
		await press_axis(Vector2(0,1),48)
		if not buttons("SHORE PARLEY").is_empty():
			if not await click("SHORE PARLEY"): quit(1); return
			await shot("m5_shore_dice_facts")
			if not await click("ROLL BOTH DICE"): quit(1); return
			await shot("m5_shore_roll_result")
			if not await click("BACK ASHORE"): quit(1); return
		else:
			bad("cannot reach optional shore parley after story"); quit(1); return
	if not await click("CHART"): quit(1); return
	await shot("m5_visited_only_chart_"+str(target_port))
	if not buttons("Skelffin").is_empty():
		bad("never allow fast travel to unopened Skelffin")
	print("PIRATE FAR DRAWN PASS · %s · normal title, sailing, landing and all authored character interactions" % d["name"])
	quit(1 if failed else 0)
