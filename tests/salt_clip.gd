extends SceneTree
## 15 seconds of real play for the build video: a duel answered on the warning, then a broadside at sea.
## tools/autoplay.sh runs it with --write-movie, so every frame is drawn whatever the machine's speed.

const Sword := preload("res://scripts/pirate/voyage.gd")
const Waters := preload("res://scripts/pirate/nearwater_rules.gd")
const SaveFile := preload("res://scripts/save_game.gd")
const FPS := 30.0
var good := 0


func _initialize() -> void:
	play.call_deferred()


func keep(path: String, state: Dictionary) -> void:
	var file := SaveFile.new()
	file.path = path
	file.write(state)
	file.free()


func open(path: String) -> void:
	change_scene_to_file(path)
	await process_frame
	while current_scene == null or not current_scene.is_node_ready(): await process_frame


func play() -> void:
	await process_frame
	var captain := Sword.new()
	captain.create(0, 0, [1, 1, 1, 0, 0, 0], 5)
	captain.step = "challenge"
	captain.set_rival("watcher")
	captain.act("challenge")
	var state: Dictionary = captain.snapshot()
	state["world_position"] = [0.0, 0.4]
	state["opponent_position"] = [0.0, -2.6]
	keep("user://pirate_voyage_v1.json", state)
	var sea := Waters.new()
	sea.open(0, 0, 200)
	sea.begin("fleet")
	sea.boat = sea.target + Vector2(12, 6)
	sea.yaw = PI
	keep("user://pirate_nearwater_v1.json", sea.snapshot())

	await open("res://scenes/pirate/spine.tscn")
	var quay: Node = current_scene
	for i in int(7.5 * FPS):
		var v: RefCounted = quay.voyage
		if v.step == "fight":
			if v.sword_telegraph() and v.danger_clock < 0.4 and v.parry_wait <= 0.0: quay._parry()
			if v.rival_open() and v.swing_wait <= 0.0:
				var had: int = v.rival_vigour
				quay._swing()
				good += int(v.rival_vigour < had)
		await process_frame

	await open("res://scenes/pirate/nearwater.tscn")
	var ship: Node = current_scene
	for i in int(7.5 * FPS):
		var log_book: RefCounted = ship.logbook
		if log_book.battle != "":
			var toward: Vector2 = log_book.target - log_book.boat
			var off := wrapf(atan2(toward.x, toward.y) - log_book.yaw, -PI, PI)
			# Bring the target off one rail and keep it there.
			var want := PI * 0.5 if off > 0.0 else -PI * 0.5
			ship.stick.axis = Vector2(clampf(-(off - want) * 1.6, -1.0, 1.0), -0.8)
			var side: String = log_book.aim_side()
			if side != "" and log_book.guns_wait <= 0.0:
				var had: int = log_book.battle_hp
				ship._fire(side)
				good += int(log_book.battle_hp < had)
		await process_frame
	print("SALT CLIP PASS" if good >= 2 else "SALT CLIP FAIL", " · %d blows landed" % good)
	quit(0 if good >= 2 else 1)
