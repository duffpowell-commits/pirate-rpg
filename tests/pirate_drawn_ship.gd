extends "res://tests/pirate_drawn_region.gd"
## Drawn milestones use a logbook fixture at a real captured ship, not a fabricated victory.
const Fleet = preload("res://scripts/pirate/nearwater_rules.gd")


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out_dir=arg.trim_prefix("--shots=")
	if "--ship-cold" in OS.get_cmdline_user_args():
		change_scene_to_file("res://scenes/title.tscn")
		await frames(12)
		if not await click("CONTINUE"): quit(1); return
		await frames(8)
		if text_start("Bilge deck").is_empty(): bad("cold start returns to the same physical room")
		var snapshot:=StateFile.new()
		snapshot.path="user://pirate_nearwater_v1.json"
		var cold:=snapshot.read()
		snapshot.free()
		if int(cold.get("room",-1))!=5 or not cold.get("upgrades",[]).has(5.0):
			bad("restored room and deck fitting")
		await shot("m4_cold_bilge")
		print("PIRATE SHIP COLD PASS · Bilge deck and fitting survive process restart")
		quit(1 if failed else 0)
		return

	var character:=Voyage.new()
	character.create(2,0,[0,2,0,0,1,0],721)
	character.step="answer"
	var spine:=character.snapshot()
	spine["active_scene"]="nearwater"
	var file:=StateFile.new()
	file.path="user://pirate_voyage_v1.json"
	file.write(spine)
	var sea:=Fleet.new()
	sea.open(0)
	sea.fleet_done=true
	sea.monster_done=true
	sea.stories=[0,3,3,3]
	sea.silver=10
	for lead in ["bell_scrap","brine_packet","candle_deed"]:
		sea.accept_contract(lead)
		sea.yaw=PI
		sea.boat=sea.hunt_point()
		sea.recover_hunt()
		if not sea.contract.is_empty():
			sea.boat=sea.hunt_point()
			sea.recover_hunt()
	sea.accept_contract("courier")
	sea.begin("courier")
	sea.yaw=PI
	sea.boat=sea.target+Vector2(12,0)
	sea.target=sea.harbours[0]+Vector2(-12,-2)
	sea.boat=sea.target+Vector2(12,0)
	file.path="user://pirate_nearwater_v1.json"
	file.write(sea.snapshot())
	file.free()

	change_scene_to_file("res://scenes/title.tscn")
	await frames(12)
	if not await click("CONTINUE"): quit(1); return
	await frames(9)
	await shot("m4_live_courier")
	for turn in 160:
		if not buttons("BOARD ·").is_empty(): break
		if text_has("TURN OR BRAKE"):
			await shot("m4_volley_ring")
			await press_axis(Vector2(0,-1),16)
		elif not buttons("PORT GUNS").is_empty(): await click("PORT GUNS")
		elif not buttons("STARBOARD").is_empty(): await click("STARBOARD")
		else:
			var aim:=RegEx.create_from_string("^Target (right|left) ([0-9]+)° · ([0-9]+) m").search(text_start("Target "))
			if aim==null: await tick(4); continue
			var bearing:=float(aim.get_string(2))*(-1.0 if aim.get_string(1)=="right" else 1.0)
			var off:=(90.0 if bearing>=0 else -90.0)-bearing
			await press_axis(Vector2(clampf(off/31.0,-1.0,1.0),0),10) if absf(off)>8.0 else await tick(8)
	await shot("m4_crippled_choice")
	if not await click("BOARD ·"): quit(1); return
	await frames(14)
	await shot("m4_boarded")
	await press_axis(Vector2(0,-1),26)
	await fight_by_cue("CUT",func(): return not text_start("Bow toward ").is_empty() or not buttons("CARRY ON").is_empty())
	await read_news()
	if text_start("Bow toward ").is_empty(): bad("had to win the actual boarding fight to get back to sea"); quit(1); return
	await shot("m4_boarded_result")
	# The fight wandered off, so sail home.
	for leg in 120:
		if not buttons("LAND TINWAKE").is_empty(): break
		var log_now=current_scene.logbook
		var home:Vector2=log_now.harbours[0]-log_now.boat
		var off:=wrapf(atan2(home.x,home.y)-log_now.yaw,-PI,PI)
		await press_axis(Vector2(clampf(-off*1.6,-1,1),0.0 if absf(off)>0.7 else (-1.0 if home.length()>9 else -0.4)),10)
	if not await click("LAND TINWAKE"): quit(1); return
	if not await click("SHIPYARD") or not await click("Limebank Ketch"): quit(1); return
	await frames(8)
	if not await click("SHIPYARD") or not await click("Copper Packet"): quit(1); return
	for name in ["Captain’s cabin","Chart room","Cargo hold","Galley","Crew quarters","Bilge deck"]:
		if not await click("SHIPYARD"): quit(1); return
		await frames(5)
		var entries:=buttons(name)
		if entries.is_empty(): bad("missing real room button "+name); quit(1); return
		var entry:Button=entries[0]
		var menu:ScrollContainer=entry.get_parent().get_parent()
		menu.ensure_control_visible(entry)
		await frames(3)
		if not await click(name): quit(1); return
		for i in 8:
			if not buttons("FIT ·").is_empty(): break
			await press_axis(Vector2(0,-1),15)
		if not await click("FIT ·"): quit(1); return
		await shot("m4_room_"+name.to_snake_case().replace("’",""))
		if not name.begins_with("Bilge") and not await click("BACK ON DECK"): quit(1); return
	await tick(70)
	print("PIRATE SHIP DRAWN PASS · real boarding swordfight and six walked/fitted rooms; purchased both larger hulls")
	quit(1 if failed else 0)
