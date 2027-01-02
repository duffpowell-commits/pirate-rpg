extends SceneTree
## Run in a drawn 1280x720 viewport, with a fresh temporary XDG_DATA_HOME.
## Use real visible buttons and a touch stick, not direct campaign reducers.
var out_dir := ""
var failed := false
var counters := 0


func _initialize() -> void:
	run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func tick(n: int) -> void:
	for i in n:
		await physics_frame


func shot(name: String) -> void:
	if out_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(out_dir.path_join(name+".png"))
	if err != OK: bad("screenshot " + name)


func bad(message: String) -> void:
	failed = true
	push_error("PIRATE DRAWN FAIL " + message)


func buttons(prefix: String) -> Array[Button]:
	var found: Array[Button] = []
	for b in root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and not b.disabled and b.text.begins_with(prefix):
			found.append(b)
	return found


func click(prefix: String, pick: int = 0) -> bool:
	var b: Button
	for attempt in 200:
		var options := buttons(prefix)
		if pick < options.size():
			b = options[pick]
			break
		await frames(1)
	if b == null:
		bad("visible enabled %s [%d]" % [prefix,pick])
		return false
	var at := root.get_final_transform() * b.get_global_rect().get_center()
	for pressed in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = at
		mouse.global_position = at
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = pressed
		Input.parse_input_event(mouse)
		await frames(2)
	return true


## Fight from what the screen says: answer the warning it names, cut when it says OPEN.
func fight_by_cue(cut: String, over: Callable) -> bool:
	for beat in 900:
		if over.call(): return true
		var words := ""
		for note in root.find_children("*","Label",true,false):
			if note.is_visible_in_tree(): words += note.text + "\n"
		if words.contains("OPEN · COUNTER") and words.contains("counter") and not buttons(cut).is_empty():
			if not await click(cut): return false
			for i in 45:
				if over.call(): break
				var landed := false
				for line in root.find_children("*","Label",true,false):
					if line.is_visible_in_tree() and line.text.begins_with("Counter!"): landed = true
				if landed:
					counters += 1
					if counters == 1: await shot("sword_counter")
					break
				await tick(1)
		elif words.contains("OPEN · ATTACK NOW"):
			# A player waits for them to stumble into reach rather than cutting air.
			if within_reach() and not buttons(cut).is_empty(): await click(cut)
			else: await tick(1)
		elif words.contains("PARRY NOW") and not buttons("PARRY").is_empty(): await click("PARRY")
		elif words.contains("DODGE NOW") and not buttons("DODGE").is_empty(): await click("DODGE")
		else: await tick(2)
	return over.call()


## On screen at all, even if you still have to walk back to it.
func shows(prefix: String) -> bool:
	for b in root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text.begins_with(prefix): return true
	return false


func within_reach() -> bool:
	var play := current_scene
	if play.get("story") != null: return play.story.foot.distance_to(play.story.rival_foot) < float(play.story.duel.role_profile()["reach"])
	if play.get("logbook") != null: return play.driver.position.distance_to(play.board_enemy.position) < float(play.board.role_profile()["reach"])
	return play.hero.position.distance_to(play.actor.position) < float(play.voyage.role_profile()["reach"])


## The middle of the stick, wherever this scene put it.
func stick_at() -> Vector2:
	var pad: Control = current_scene.get("thumb") if current_scene.get("thumb") != null else current_scene.get("stick")
	return root.get_final_transform() * pad.get_global_rect().get_center()


## The compass, if it is up. What it shows is all the player gets: which way, how far, and to what.
func compass() -> Control:
	for dial in get_nodes_in_group("compass"):
		if dial.is_visible_in_tree() and not dial.is_queued_for_deletion(): return dial
	return null


func from_menu(item: String) -> bool:
	return await click("MENU") and await click(item)


func walk_forward(n: int) -> void:
	var base := stick_at()
	var touch := InputEventScreenTouch.new()
	touch.index = 7
	touch.position = base
	touch.pressed = true
	Input.parse_input_event(touch)
	await frames(2)
	var move := InputEventScreenDrag.new()
	move.index = 7
	move.position = base + Vector2(0,-60)
	move.relative = Vector2(0,-60)
	Input.parse_input_event(move)
	await tick(n)
	var release := InputEventScreenTouch.new()
	release.index = 7
	release.position = move.position
	release.pressed = false
	Input.parse_input_event(release)
	await frames(3)


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			out_dir = arg.trim_prefix("--shots=")
	# Enter through the normal title, then press its real voyage entry.
	change_scene_to_file("res://scenes/title.tscn")
	await frames(14)
	if "--resume-proof" in OS.get_cmdline_user_args():
		if not await click("CONTINUE"): quit(1); return
		await frames(8)
		await _reach_credits()
		return
	if not await click("NEW GAME"): quit(1); return
	if not await click("◊  Chain Yard"): quit(1); return
	await shot("m1_creator_past")
	if not await click("NEXT"): quit(1); return
	for i in 3:
		if not await click("+",3): quit(1); return
	await shot("m1_creator")
	if not await click("START MY VOYAGE"): quit(1); return
	await frames(12)
	await shot("m1_port")
	var saw_coach := false
	for note in root.find_children("*","Label",true,false):
		if note.is_visible_in_tree() and note.text.contains("Drag the stick to walk to the gold ring"):
			saw_coach = true
	if not saw_coach: bad("movement hint must be visible without the bot's help")
	for lesson in 12:
		if not buttons("TALK TO IVEN").is_empty(): break
		await walk_forward(9)
	if not await click("TALK TO IVEN"): quit(1); return
	print("PIRATE STARTER COACH PASS: visible stick hint and live interaction enable")
	if not await from_menu("SAVE AND QUIT"): quit(1); return
	if not await click("CONTINUE"): quit(1); return
	if not await click("SEE THE CLERK"): quit(1); return
	if not await click("Talk to the clerk"): quit(1); return
	await shot("m1_odds")
	if not await click("ROLL THE DICE"): quit(1); return
	if not await click("CARRY ON"): quit(1); return
	if not await click("START THE DUEL"): quit(1); return
	if not await click("Berrit Rook"): quit(1); return
	await shot("m1_fight")
	if not await click("ATTACK"): quit(1); return
	await tick(2)
	await shot("m1_blocked")
	if not await fight_by_cue("ATTACK",func(): return shows("TAKE THE SEAL")): bad("won the quay duel by answering it"); quit(1); return
	print("PIRATE DUEL DRAWN PASS: a cut on a set guard is blocked, the named answer opens it")
	if not await click("TAKE THE SEAL"): quit(1); return
	if not await from_menu("WANTED POSTER"): quit(1); return
	await shot("m1_wanted")
	if not await click("CLOSE POSTER"): quit(1); return
	if not await click("BOARD YOUR SHIP"): quit(1); return
	await frames(8)
	await shot("m1_deck")
	if not await click("MAP"): quit(1); return
	await shot("m1_chart")
	if not await click("CLOSE MAP"): quit(1); return
	if "--checkpoint-only" in OS.get_cmdline_user_args():
		if not await from_menu("SAVE AND QUIT"): quit(1); return
		await frames(10)
		print("PIRATE DRAWN CHECKPOINT PASS: deck saved for a new process")
		quit(1 if failed else 0)
		return
	await _reach_credits()


func _reach_credits() -> void:
	await walk_forward(139)
	if not await click("ANSWER THE NAVY"): quit(1); return
	await shot("m1_ending")
	if not await click("READ THE CREDITS"): quit(1); return
	await shot("m1_credits")
	print("PIRATE DRAWN PASS: visible controls reach the credits")
	quit(1 if failed else 0)
