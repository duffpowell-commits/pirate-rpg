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
		if not await click("Accept the quay duel"): quit(1); return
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
			await fight_by_cue("SWING",func(): return shows("Claim the charter") or shows("Accept the quay duel"))
			if shows("Claim the charter"): break
			if not await click("Accept the quay duel") or not await click(style): quit(1); return
		if not shows("Claim the charter"):
			bad("class %d did not win rendered duel" % role); quit(1); return
		print("PIRATE CLASS DRAWN PASS %s versus %s" % [game.data["classes"][role],style])
	print("PIRATE SEVEN CLASSES DRAWN PASS")
	quit(1 if failed else 0)
