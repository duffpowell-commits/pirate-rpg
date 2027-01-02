extends "res://tests/pirate_drawn_spine.gd"
## Legally reached class test checkpoints, then real duel/UI input for each class.
const Rules = preload("res://scripts/pirate/voyage.gd")
const SaveFile = preload("res://scripts/save_game.gd")


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			out_dir = arg.trim_prefix("--shots=")
	for role in 7:
		var game = Rules.new()
		if not game.create(role%5,role,[1,1,0,0,1,0],761+role) or not game.act("brief"):
			bad("could not prepare class %d" % role); quit(1); return
		game.pick_check("sneak" if role%2 else "talk",role%2==1)
		game.roll()
		var snapshot: Dictionary = game.snapshot()
		snapshot["world_position"]=[0.0,-2.2]
		var save := SaveFile.new()
		save.path = "user://pirate_voyage_v1.json"
		save.write(snapshot)
		save.free()
		change_scene_to_file("res://scenes/pirate/spine.tscn")
		await frames(10)
		if not await click("START THE DUEL"): quit(1); return
		var style := "Berrit Rook" if role%2==0 else "Pell Stave"
		if not await click(style): quit(1); return
		await tick(25)
		if not await click("TRICKS"): quit(1); return
		await shot("m2_class%d_trick_odds" % role)
		# A real normal-input class trick once; its displayed result stays on the fight HUD.
		if not await click(str(game.role_profile()["tricks"][0]["name"])): quit(1); return
		await shot("m2_class%d_drawn_fight" % role)
		# A loss sends you back to the terms, not to a game over. Slow test machines may need that.
		for bout in 3:
			await fight_by_cue("ATTACK",func(): return shows("TAKE THE SEAL") or shows("START THE DUEL"))
			if shows("TAKE THE SEAL"): break
			if not await click("START THE DUEL") or not await click(style): quit(1); return
		if not shows("TAKE THE SEAL"):
			bad("class %d did not win rendered duel" % role); quit(1); return
		print("PIRATE CLASS DRAWN PASS %s versus %s" % [game.data["classes"][role],style])
	if counters == 0 or root.get_node("Feel").sounds == 0:
		bad("expected a visible counter hit and an impact during the seven bouts")
		quit(1); return
	print("PIRATE CLASS DRAWN PASS · dodge, counter and blade impact")
	print("PIRATE SEVEN CLASSES DRAWN PASS")
	quit(1 if failed else 0)
