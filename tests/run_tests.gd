extends SceneTree
## Rule tests, headless: godot --headless --path . --script tests/run_tests.gd
## Last line is "ALL PASS (N)" or "FAILED k of N". Add a test_* function for every rule.
## A new test only counts once you've seen it fail (break the code, watch it go red, restore).

const Config = preload("res://scripts/config.gd")
const UI = preload("res://scripts/ui.gd")
const Updater = preload("res://scripts/updater.gd")
const BugReport = preload("res://scripts/bug_report.gd")
const Bot = preload("res://scripts/pirate/campaign_runner.gd")

var n := 0
var bad := 0


func _initialize() -> void:
	Engine.max_fps = 0   # nothing here is drawn, so don't wait for a 60 fps clock
	OS.low_processor_usage_mode_sleep_usec = 1   # with no window the engine naps 6.9 ms every frame
	await process_frame   # autoloads are ready after the first frame
	var only := PackedStringArray()   # -- --only=test_a,test_b runs just those; it can never print ALL PASS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=").split(",")
	for m in get_method_list():
		if m.name.begins_with("test_") and (only.is_empty() or only.has(m.name)):
			n += 1
			var before := bad
			Engine.max_fps = 0   # the battery saver puts the 60 fps clock back as it changes state
			await call(m.name)
			print(("ok   " if bad == before else "FAIL ") + m.name)
	# The headless runner can finish inside one mixer buffer. Release the
	# test voices and let Godot's audio thread retire playback before quit.
	for player in root.get_node("Audio").get_children():
		if player is AudioStreamPlayer: player.stop()
	await create_timer(0.12,true,false,true).timeout
	print(("ALL PASS (%d)" if only.is_empty() else "PART PASS (%d)") % n if bad == 0 else "FAILED %d of %d" % [bad, n])
	quit(1 if bad > 0 else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("  failed: " + what)


## Win a duel the way it asks to be won: right answer to the warning, then cut while they're open.
func duel_out(game: RefCounted, gap: float = 1.05) -> void:
	var hand = Bot.Hand.new()
	for tick in 3600:
		if game.step != "fight": return
		game.fight_tick(1.0 / 60.0, gap)
		match hand.choose(game, 1.0 / 60.0):
			"parry": game.parry()
			"dodge": game.dodge()
			"cut": game.swing(gap)


func test_save_roundtrip() -> void:
	var save: Node = root.get_node("Save")
	save.path = "user://test_run.json"
	save.clear()
	check(not save.exists(), "no save at start")
	check(save.write({"level": 3, "score": 27, "lives": 1}), "write ok")
	var d: Dictionary = save.read()
	check(int(d.get("level")) == 3 and int(d.get("score")) == 27, "same values back")
	check(int(d.get("_version")) == save.VERSION, "version stamped")
	save.clear()
	check(not save.exists(), "cleared")
	save.path = "user://run.json"


func test_full_disk_preserves_save() -> void:
	# Limit only a child process to 1 KiB per file. Ignoring SIGXFSZ makes
	# oversized writes return an I/O failure instead of killing Godot.
	if OS.get_name() != "Linux":
		return
	if not "--limited-save" in OS.get_cmdline_user_args():
		# Limit the child's save, never the parent process's telemetry log.
		var child_data := ProjectSettings.globalize_path("user://limited-save-data")
		var events := FileAccess.get_file_as_bytes("user://events.jsonl")
		var output := []
		var status := OS.execute("/usr/bin/env", ["--ignore-signal=XFSZ", "XDG_DATA_HOME="+child_data, "prlimit", "--fsize=1024", "--",
				OS.get_executable_path(), "--headless",
				"--path", ProjectSettings.globalize_path("res://"),
				"--script", "tests/run_tests.gd", "--", "--only=test_full_disk_preserves_save",
				"--limited-save"], output, true)
		check(status == 0 and "PART PASS (1)" in output[0], "limited save %d: %s" % [status, output])
		check(FileAccess.get_file_as_bytes("user://events.jsonl")==events, "file limit leaves parent events intact")
		return
	var save: Node = root.get_node("Save")
	save.path = "user://test_full.json"
	check(save.write({"level": 3}), "seed good save")
	var before := FileAccess.get_file_as_bytes(save.path)
	check(not before.is_empty(), "seed has bytes")
	check(not save.write({"cargo": "x".repeat(2048)}), "short write returns false")
	check(FileAccess.get_file_as_bytes(save.path) == before, "good save survives byte for byte")
	check(save.write({"level": 5}) and save.read().get("level") == 5, "retry replaces good save")
	# A kill left the only good copy under the temp name, and the next save runs out of room.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(save.path), ProjectSettings.globalize_path(save.path + ".tmp"))
	check(not save.write({"cargo": "x".repeat(2048)}), "a short write over a recovered save returns false")
	check(save.read().get("level") == 5, "and the recovered save is still there")
	save.clear()


func test_corrupt_save_is_ignored() -> void:
	var save: Node = root.get_node("Save")
	save.path = "user://test_bad.json"
	var f := FileAccess.open(save.path, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	check(save.read().is_empty(), "garbage save reads as empty, no crash")
	save.clear()
	save.path = "user://run.json"


func test_settings_defaults_and_persist() -> void:
	var s: Node = root.get_node("Settings")
	s.reset_for_tests()
	for k in ["music", "sfx", "vibration", "gamma", "text_size", "invert_y", "sensitivity",
			"low_graphics", "left_handed", "subtitles", "high_contrast", "colorblind"]:
		check(s.DEFAULTS.has(k), "setting exists: " + k)
	s.set_value("music", 0.25)
	s.values["music"] = 0.9
	s.load_settings()
	check(absf(float(s.get_value("music")) - 0.25) < 0.001, "music volume saved to disk")
	var bus := AudioServer.get_bus_index("Music")
	check(bus > 0, "Music bus exists at boot")
	check(AudioServer.get_bus_index("SFX") > 0, "SFX bus exists at boot")
	check(absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.25)) < 0.1, "music slider moves the bus")
	s.reset_for_tests()
	s.save_settings()


func test_text_scale_steps() -> void:
	var s: Node = root.get_node("Settings")
	s.values["text_size"] = 3
	check(UI.font_size(20) > 20, "large text is larger")
	s.values["text_size"] = 1
	check(UI.font_size(20) == 20, "normal is unchanged")


func test_colorblind_swaps_key_colors() -> void:
	var s: Node = root.get_node("Settings")
	s.values["colorblind"] = false
	var a := UI.key("good")
	s.values["colorblind"] = true
	check(UI.key("good") != a, "colorblind palette differs")
	s.values["colorblind"] = false


func test_touch_targets() -> void:
	check(UI.MIN_TOUCH >= 62, "min touch >= 48dp (~62 base units)")
	var b := UI.button("X")
	check(b.custom_minimum_size.y >= UI.MIN_TOUCH, "buttons use the minimum")
	b.free()


func test_updater_compare() -> void:
	check(Updater.is_newer(5, 4), "newer build offered")
	check(not Updater.is_newer(4, 4), "same build not offered")
	check(not Updater.is_newer(9, 0), "editor build (0) never offered")
	check(Updater.should_offer(6, 4, 5), "build newer than the one put off is offered")
	check(not Updater.should_offer(5, 4, 5), "LATER holds for that build")
	check(Updater.should_offer(5, 4, 0), "nothing put off: newer build offered")


func test_config_paths() -> void:
	check(Config.apk_name().ends_with(".apk"), "apk name")
	check(Config.release_url().begins_with("https://github.com/") and Config.release_url().ends_with("/releases/download/dev/"), "release url")


func test_bug_report_text() -> void:
	var t := BugReport.report_text("it broke", self)
	check(t.begins_with("it broke"), "note first")
	check("build:" in t and "device:" in t, "build + device added")
	check(BugReport.issue_url(t).contains("/issues/new?"), "issue link")


# ---------------------------------------------------------------- house standards (GROK_STANDARDS.md)

## 11. Every game action works on keyboard AND gamepad, and remaps survive a restart.
func test_controls_keyboard_and_pad() -> void:
	var c: Node = root.get_node("Controls")
	for a in c.ACTIONS:
		var has_key := false
		var has_pad := false
		for e in InputMap.action_get_events(a):
			has_key = has_key or e is InputEventKey
			has_pad = has_pad or c.is_pad(e)
		check(has_key and has_pad, a + " has a key and a pad input")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_G
	c.rebind("attack", k)
	var fresh: Node = load("res://scripts/controls.gd").new()
	fresh._load()
	check(fresh._custom.has("attack") and (fresh._custom.attack.key as InputEventKey).physical_keycode == KEY_G, "remap saved and loaded")
	fresh.free()
	c.reset()
	check(not InputMap.action_has_event("attack", k), "reset restores defaults")


## 9 + 12. Stats stay on the phone unless the player opts in AND an endpoint is set; a run that
## didn't close cleanly is spotted next launch.
func test_telemetry_offline_and_crash_flag() -> void:
	var t: Node = root.get_node("Telemetry")
	check(not t.allowed(), "nothing is sent by default")
	var before: int = t.events().size()
	t.event("unit_test", {"x": 1})
	check(t.events().size() == before + 1, "event kept locally")
	var f := FileAccess.open(t.RUN_FLAG, FileAccess.WRITE)
	f.store_string("Game v0.1.0")
	f = null
	var fresh: Node = load("res://scripts/telemetry.gd").new()
	root.add_child(fresh)
	check(fresh.crashed_last_run, "unclean exit detected")
	fresh.clean_exit()
	check(not FileAccess.file_exists(t.RUN_FLAG), "clean exit clears the flag")
	fresh.queue_free()
	var http := 0
	for n in root.find_children("*", "HTTPRequest", true, false):
		if t.is_ancestor_of(n):
			http += 1
	check(http == 0, "no network request without consent")


## 8. Portable assets: every model is glTF on the standard humanoid skeleton and listed in SOURCES.
func test_models_portable() -> void:
	var sources := FileAccess.get_file_as_string("res://assets/models/SOURCES.md")
	var d := DirAccess.open("res://assets/models")
	var count := 0
	for f in d.get_files():
		if f.ends_with(".import") or f.ends_with(".md"):
			continue
		count += 1
		check(f.ends_with(".glb") or f.ends_with(".gltf"), f + " is glTF")
		check(f in sources, f + " listed in SOURCES.md")
		var scene: Node = (load("res://assets/models/" + f) as PackedScene).instantiate()
		var sk := scene.find_children("*", "Skeleton3D", true, false)
		check(sk.size() == 1, f + " has one skeleton")
		if sk.size() == 1:
			for b in ["pelvis", "spine_01", "Head", "thigh_l", "calf_l", "foot_l", "upperarm_r", "hand_r"]:
				check((sk[0] as Skeleton3D).find_bone(b) >= 0, f + " has bone " + b)
			_check_model_scale(f, scene as Node3D, sk[0] as Skeleton3D)
		scene.free()
	check(count > 0, "models found")


## Normalised import: 1 unit = 1 m, root scale 1, feet on y = 0, same facing as the mannequin
## (glTF +Z forward; Character3D turns it). Catches 100x centimetre roots and floating feet.
func _check_model_scale(f: String, root: Node3D, sk: Skeleton3D) -> void:
	check(root.scale.is_equal_approx(Vector3.ONE), f + " root scale is 1")
	var xf := Transform3D.IDENTITY
	var n: Node = sk
	while n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var head := (xf * sk.get_bone_global_rest(sk.find_bone("Head"))).origin
	var foot := (xf * sk.get_bone_global_rest(sk.find_bone("foot_l"))).origin
	var toe_i := sk.find_bone("ball_l")
	var toe := (xf * sk.get_bone_global_rest(toe_i)).origin if toe_i >= 0 else foot
	check(head.y > 1.2 and head.y < 2.2, f + " is human height in metres (head at %.2f)" % head.y)
	check(minf(toe.y, foot.y) > -0.05 and minf(toe.y, foot.y) < 0.12, f + " feet on y = 0 (%.2f)" % minf(toe.y, foot.y))
	check(toe_i < 0 or toe.z > foot.z, f + " faces +Z like the mannequin")


## Every person the game can show, in both sets of models, with every piece the look asks for.
func test_salt_carved_people_are_whole() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var looks: Dictionary = load("res://scripts/pirate_assets.gd").catalog()["looks"]
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for id in looks:
			var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
			who.look = id
			root.add_child(who)
			var worn := {}
			for piece in who.find_children("*", "MeshInstance3D", true, false): worn[str(piece.name)] = piece
			for other in looks[id].get("borrow", {}):
				for want in looks[id]["borrow"][other]: check(worn.has(want), "%s %s has %s" % [set_name, id, want])
			var faces := 0
			for piece: MeshInstance3D in worn.values():
				if str(piece.name).ends_with("_face") and piece.visible: faces += 1
			check(faces == 1, "%s %s shows one face, not %d" % [set_name, id, faces])
			var lent := []
			for other in looks[id].get("borrow", {}): lent.append_array(looks[id]["borrow"][other])
			for hidden in looks[id].get("hide", []):
				for piece in worn: check(lent.has(piece) or not (piece == hidden or hidden in piece.split("_")), "%s %s left off %s" % [set_name, id, hidden])
			who.free()
	Look.force = ""
	for named in ["watcher", "breaker", "high_seal", "hunter"]:
		check(looks.has(load("res://scripts/salt/duel.gd").look_of(named)), "%s has a look" % named)
	check(load("res://scripts/salt/duel.gd").look_of("high_seal") == "commodore", "Slate is the commodore")
	# The five with faces of their own wear them wherever they turn up, and nobody else borrows one.
	var Duel = load("res://scripts/salt/duel.gd")
	var faces_of := {"Iven Chalk": "iven", "Sada Lean": "sada", "Tern Low": "tern", "Berrit Rook": "berrit", "Pell Stave": "pell"}
	for named in faces_of:
		var own: String = faces_of[named]
		check(Duel.look_for(named) == own, "%s has their own face" % named)
		check(looks[own]["borrow"].get(own, []) == ["head_face", "head_live"], "%s wears the head carved for them" % named)
	check(Duel.look_of("watcher") == Duel.look_for("Berrit Rook"), "Berrit is the same person in a duel and at the mark")
	check(Duel.look_of("breaker") == Duel.look_for("Pell Stave"), "Pell is the same person in a duel and at the mark")
	for stranger in ["Dolle", "Moss Cress", "navy"]: check(not Duel.look_for(stranger) in ["iven", "sada", "tern", "berrit", "pell"], "%s does not wear a named face" % stranger)


## A harbour isn't one tailor: nine cuts, no more than three people to a cut, and your long blue coat is only yours.
func test_salt_coats_have_different_cuts() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var looks: Dictionary = load("res://scripts/pirate_assets.gd").catalog()["looks"]
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		var cuts := {}
		for id in looks:
			var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
			who.look = id
			root.add_child(who)
			var worn := {}
			for piece: MeshInstance3D in who.body.find_children("*", "MeshInstance3D", true, false):
				if not piece.is_queued_for_deletion(): worn[str(piece.name)] = piece
			var own := ""
			for other in looks[id].get("borrow", {}):
				if "coat_cut" in looks[id]["borrow"][other]: own = other
			if own == "": own = "captain, long" if looks[id]["kit"] == "captain" and worn.has("body_tails") else str(looks[id]["kit"]) + (", short" if looks[id]["kit"] == "captain" else "")
			else:
				check(worn.has("coat_cut") and worn["coat_cut"].skin != null and worn["coat_cut"].skeleton == NodePath(".."), "%s %s's coat hangs on their bones" % [set_name, id])
				check(own == "cloak" or not (worn.has("body_coat") or worn.has("body_tails")), "%s %s wears one coat, not two: %s" % [set_name, id, worn.keys()])
			if not id in ["townsfolk", "rival"]: cuts[own] = cuts.get(own, []) + [id]
			who.free()
		check(cuts.size() >= 10, "%s has %d cuts: %s" % [set_name, cuts.size(), cuts])
		for cut in cuts: check(cuts[cut].size() <= 3, "%s: %s share the %s" % [set_name, cuts[cut], cut])
		check(cuts.get("captain, long", []) == ["captain"], "%s: the long blue coat is the player's: %s" % [set_name, cuts.get("captain, long")])
	Look.force = ""


## Each class fights in its own outfit with its own weapon, and changing class changes all of it.
func test_salt_every_class_wears_its_own() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var book: Dictionary = load("res://scripts/pirate_assets.gd").catalog()
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
		root.add_child(who)
		for kind: Dictionary in book["voyage"]["combat_profiles"] + [book["voyage"]["combat_profiles"][2]]:
			var asset: String = kind["asset"]
			who.wield(asset)
			var worn := []
			var faces := 0
			for piece: MeshInstance3D in who.body.find_children("*", "MeshInstance3D", true, false):
				if not piece.is_visible_in_tree() or piece.is_queued_for_deletion(): continue
				worn.append(str(piece.name))
				if str(piece.name).ends_with("_face"): faces += 1
			check(faces == 1, "%s %s has one face" % [set_name, asset])
			if asset == "weapon_navigator":
				check("body_blade" in worn and "smirk_hat" in worn and not "blade_gear" in worn, "%s the navigator is the captain as carved: %s" % [set_name, worn])
			else:
				check("blade_gear" in worn and "worn_gear" in worn, "%s %s carries and wears its own" % [set_name, asset])
				check(not "body_blade" in worn and not "smirk_hat" in worn and not "body_plate" in worn, "%s %s left the captain's hat, plate and cutlass behind: %s" % [set_name, asset, worn])
		who.free()
	Look.force = ""


## Below deck, the title ship, the ring you stand in and every menu wear the locked look, in both sets.
func test_salt_no_plain_pieces_left() -> void:
	var Look = load("res://scripts/salt/look.gd")
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for i in 6:
			for bought in [false, true]:
				var room: Node3D = (load("res://scenes/pirate/nearwater_room.tscn") as PackedScene).instantiate()
				room.room_index = i
				room.furnished = bought
				root.add_child(room)
				var pieces := room.find_children("*", "MeshInstance3D", true, false)
				check(pieces.size() == (3 if bought else 2), "%s room %d has its hull, its fittings and what you bought: %d" % [set_name, i, pieces.size()])
				for piece: MeshInstance3D in pieces:
					check(piece.mesh is ArrayMesh and (piece.material_override as ShaderMaterial).get_shader_parameter("t_col") != null, "%s room %d is carved: %s" % [set_name, i, piece.name])
				room.free()
		var ring: Node3D = (load("res://scenes/pirate/spine_marker.tscn") as PackedScene).instantiate()
		root.add_child(ring)
		for piece: MeshInstance3D in ring.find_children("*", "MeshInstance3D", true, false):
			var box := piece.get_aabb()
			check(piece.mesh is ArrayMesh and box.size.x > 1.9 and box.size.x < 2.6 and box.position.y > -0.1, "%s the ring is rope, lies on the ground and is as wide as it was: %s" % [set_name, box])
		ring.free()
	Look.force = ""
	var Board = load("res://scripts/salt/board.gd")
	var theme: Theme = UI.theme()
	for state in ["normal", "hover", "pressed", "disabled"]:
		check(theme.get_stylebox(state, "Button").get_script() == Board, "a %s button is a plank" % state)
	check(theme.get_stylebox("panel", "PanelContainer").get_script() == Board, "a panel is a board")
	var settings := root.get_node("Settings")
	settings.set_value("high_contrast", true)
	check(UI.theme().get_stylebox("normal", "Button") is StyleBoxFlat, "high contrast keeps plain black and white")
	settings.set_value("high_contrast", false)


## The captain keeps their class on wherever they walk after chapter one: boarding a ship, ashore, below, and the last pier.
func test_salt_captain_stays_dressed() -> void:
	var Look = load("res://scripts/salt/look.gd")
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for role in [1, 6]:                 # 2, the navigator, is the captain as carved
			var game := duel_with("watcher", role)
			keep(VOYAGE_SAVE, game.snapshot())
			var kit: String = game.role_profile()["asset"]
			for place in ["boarding", "port", "room"]:
				var sea := Waters.new()
				sea.open(role)
				sea.port = 1
				if place == "room": sea.port = -1; sea.room = 0
				if place == "boarding": sea.port = -1; sea.boarding = true
				keep(SEA_SAVE, sea.snapshot())
				var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
				play.logbook.port = sea.port; play.logbook.room = sea.room; play.logbook.boarding = sea.boarding
				play._scene()
				check(wears(play.driver, kit), "%s: %s is still %s in the %s" % [set_name, role, kit, place])
				await leave_window(play)
			var tale = load("res://scripts/pirate/finale_rules.gd").new()
			check(tale.begin(finished_sea(), game.snapshot()), "the last watch opens")
			keep(WATCH_SAVE, tale.snapshot())
			var pier = await in_window("res://scenes/pirate/finale.tscn", Vector2i(1560, 720))
			check(wears(pier.hero, kit), "%s: %s is still %s on the last pier" % [set_name, role, kit])
			await leave_window(pier)
	Look.force = ""
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


func wears(who: Node3D, asset: String) -> bool:
	var own := false
	for piece in who.find_children("*", "MeshInstance3D", true, false): if str(piece.name) == "blade_gear" and piece.is_visible_in_tree(): own = true
	return own and who.get("_gear") == asset


## Every shore past Tinwake Cut is laid out from finished pieces, in both sets, with room to stand at every mark.
func test_salt_every_shore_is_carved() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var Isle = load("res://scripts/salt/isle.gd")
	var sea := Waters.new()
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for port in range(1, 12):
			var shore: Dictionary = sea.port_data(port)
			var whole: Node3D = (load("res://scripts/pirate_assets.gd").asset("models", shore["art"]) as PackedScene).instantiate()
			root.add_child(whole)
			var stage := Node3D.new()                # the same shore with its pieces still loose
			Isle.lay(stage, whole.style)
			root.add_child(stage)
			var asked: int = Isle.plan()["shore"].size() + Isle.plan()["isles"][whole.style]["pieces"].size()
			if Look.light(): asked += Isle.plan()["isles"][whole.style].get("shade", []).size()
			check(_tris(whole) == _tris(stage), "%s %s draws every triangle once joined: %d of %d" % [set_name, shore["name"], _tris(whole), _tris(stage)])
			check(whole.get_child_count() <= 13, "%s %s is joined into few pieces, not %d" % [set_name, shore["name"], whole.get_child_count()])
			whole.free()
			check(stage.get_child_count() == asked, "%s %s has all %d pieces, not %d" % [set_name, shore["name"], asked, stage.get_child_count()])
			var marks := [Vector2(0, 4.9), Vector2(0, -0.85)]
			for spot in shore["spots"]: marks.append(Waters.point(spot))
			if shore.has("dig"): marks.append(Waters.point(shore["dig"]["at"]))
			if port == 3: marks.append(Waters.point(sea.data["treasure"]["at"]))
			var card: Dictionary = {}
			for piece: MeshInstance3D in stage.get_children():
				check(piece.material_override is ShaderMaterial, "%s %s is painted" % [shore["name"], piece.name])
				if piece.get_meta("backdrop"): continue
				var round := {}                # which ways out of a mark this piece stands in: all of them means you'd be inside it
				for surface in piece.mesh.get_surface_count():
					for v: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
						var at := piece.transform * v
						if at.y < 0.35 or at.y > 1.7: continue
						for mark: Vector2 in marks:
							var off := Vector2(at.x, at.z) - mark
							if off.length() < 0.5: card[str(piece.name)] = mark
							if off.length() < 3.0: round.get_or_add(mark, {})[int(floor((off.angle() + PI) / TAU * 7.999))] = true
				for mark in round: if round[mark].size() == 8: card[str(piece.name)] = mark
			check(card.is_empty(), "%s %s leaves room at its marks: %s" % [set_name, shore["name"], card])
			stage.free()
	Look.force = ""


## The words of a dig clue name a thing on the shore. That thing has to stand where the digging is, in both sets:
## a carved cue at your feet, near the authored spot, and any landmark the words steer by lined up with it.
func test_salt_dig_clues_point_at_the_cache() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var Isle = load("res://scripts/salt/isle.gd")
	var sea := Waters.new()
	# port: the piece at the spot, then the landmark the clue names, how far it may stand off, and which way it lies
	var said := {3: ["boulders", "penny", Waters.WALK_REACH, Vector2(Isle.sun("pennies").x, Isle.sun("pennies").z).normalized()],   # up the sun's own line, so its shadow falls on the dig
		4: ["lens", "", 0.0, Vector2.ZERO], 5: ["linepole", "", 0.0, Vector2.ZERO],
		6: ["bells", "", 0.0, Vector2.ZERO], 8: ["board", "loft", 1.9, Vector2(0, -1)], 9: ["boards", "", 0.0, Vector2.ZERO], 10: ["mud", "whiterail", 1.9, Vector2(0, -1)]}
	for port in range(1, 12): check(said.has(port) == (port == 3 or sea.port_data(port).has("dig")), "%s has its clue checked" % sea.port_data(port)["name"])
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for port: int in said:
			var shore: Dictionary = sea.port_data(port)
			var spot: Vector2 = Waters.point(sea.data["treasure"]["at"] if port == 3 else shore["dig"]["at"])
			var stage := Node3D.new()
			var whole: Node3D = (load("res://scripts/pirate_assets.gd").asset("models", shore["art"]) as PackedScene).instantiate()
			Isle.lay(stage, whole.style)
			whole.free()
			# From the shore camera, a captain standing on the dig is in plain sight.
			var walk: Array[Vector2] = [spot]
			if port == 3:
				# The words, walked as they read on the screen: east from Iven's step to the tall stone, two steps on toward the water.
				var tall: MeshInstance3D
				for piece: MeshInstance3D in stage.get_children():
					if str(piece.get_meta("what", "")) == "penny" and (tall == null or piece.scale.x > tall.scale.x): tall = piece
				var stone := Vector2(tall.position.x, -5.0)
				for step in 13: walk.append(Vector2(-2.9, -5.0).lerp(stone, step / 12.0))
				var on := stone + Vector2(1.5, 0.0)
				walk.append(on)
				check(on.distance_to(spot) < Waters.WALK_REACH, "two steps on from the stone reach the dig")
			for foot in walk:
				var seen := _captain_seen(stage, foot)
				check(seen >= 8, "%s %s: you can see yourself at %s, %d parts of 9" % [set_name, shore["name"], foot, seen])
			var cue := INF
			var mark := INF
			for piece: MeshInstance3D in stage.get_children():
				var stem := str(piece.get_meta("what", ""))
				var off := Vector2(piece.position.x, piece.position.z) - spot
				if stem == said[port][0] and piece.scale.x < 0.95: cue = minf(cue, off.length())
				if stem == said[port][1] and (port == 3 or absf(off.x) <= 0.4) and off.normalized().dot(said[port][3]) > 0.98: mark = minf(mark, off.length())
			check(cue <= 1.0, "%s %s: the %s its clue names is at the dig, not %.1f m off" % [set_name, shore["name"], said[port][0], cue])
			if said[port][1] != "": check(mark <= said[port][2], "%s %s: the %s lines up with the dig, not %.1f m off" % [set_name, shore["name"], said[port][1], mark])
			stage.free()
	Look.force = ""


func _captain_seen(stage: Node3D, foot: Vector2) -> int:
	var eye := Vector3(foot.x, 4.3, foot.y + 6.4)
	var seen := 0
	for i in 9:
		var bit := Vector3(foot.x + 0.3 * (i % 3 - 1), 0.4 + 0.55 * floorf(i / 3.0), foot.y)
		var hid := false
		for piece: MeshInstance3D in stage.get_children():
			if piece.get_meta("backdrop") or not (piece.transform * piece.get_aabb()).intersects_segment(eye, bit): continue
			var into := piece.transform.affine_inverse()
			if not piece.mesh.generate_triangle_mesh().intersect_segment(into * eye, into * bit).is_empty(): hid = true
		seen += int(not hid)
	return seen


func _tris(under: Node3D) -> int:
	var count := 0
	for piece in under.get_children():
		for surface in piece.mesh.get_surface_count():
			var at: Array = piece.mesh.surface_get_arrays(surface)
			count += (at[Mesh.ARRAY_INDEX].size() if at[Mesh.ARRAY_INDEX] else at[Mesh.ARRAY_VERTEX].size()) / 3
	return count


## A step written backwards, smoothstep(high, low, x), has no set answer on some phones: every one runs low to high.
func test_salt_shaders_step_forwards() -> void:
	var steps := RegEx.create_from_string("smoothstep\\(\\s*(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)")
	for file in DirAccess.get_files_at("res://shaders/salt"):
		if not file.ends_with(".gdshader"): continue
		for step in steps.search_all(FileAccess.get_file_as_string("res://shaders/salt/" + file)):
			check(float(step.get_string(1)) < float(step.get_string(2)), "%s steps forwards: %s" % [file, step.get_string()])


## Every ship that sails has its carved hull, in both sets, about the size of the plain one it replaced.
func test_salt_ships_are_carved() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var book: Dictionary = load("res://scripts/pirate_assets.gd").catalog()
	var arts := {"nearwater_enemy": true}
	for hull in book["voyage"]["nearwater"]["hulls"]: arts[hull["art"]] = true
	for foe in book["voyage"]["nearwater"]["watch"].values(): if str(foe["art"]).contains("hull"): arts[foe["art"]] = true
	check(arts.size() == 4, "your three hulls and the navy's: %s" % [arts.keys()])
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for art in arts:
			var boat: Node3D = (load(book["models"][art]) as PackedScene).instantiate()
			root.add_child(boat)
			var pieces := boat.find_children("*", "MeshInstance3D", true, false)
			check(pieces.size() == 1, "%s %s is one carved piece, not %d" % [set_name, art, pieces.size()])
			var box: AABB = pieces[0].get_aabb()
			check(box.size.z > 6.0 and box.size.z < 9.8 and box.size.x < 4.2 and box.position.y < -0.2, "%s %s sits in the water at its old size: %s" % [set_name, art, box])
			check(box.end.z > -box.position.z, "%s %s points the way it sails" % [set_name, art])
			boat.free()
	Look.force = ""


## The studio mark on the title is only the mark: the sky shows round it, and its edges are smooth at that size.
func test_salt_title_mark_has_no_square() -> void:
	var title: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	var mark: TextureRect = title.find_child("StudioMark", true, false)
	var art: Image = mark.texture.get_image()
	if art.is_compressed(): art.decompress()
	var w := art.get_width() - 1
	for at in [Vector2i(0, 0), Vector2i(w, 0), Vector2i(0, w), Vector2i(w, w)]: check(art.get_pixelv(at).a < 0.02, "the corner at %s is clear" % at)
	check(art.get_pixel(w / 2, w / 2).a > 0.98, "and the fox is not")
	check(mark.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and art.has_mipmaps(), "shrunk smoothly")
	title.free()


## Every carved head can shout, wince, laugh, blink and talk, in both sets, and is itself again afterwards.
func test_salt_faces_change() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var looks: Dictionary = load("res://scripts/pirate_assets.gd").catalog()["looks"]
	var heads := looks.keys().filter(func(id): return looks[id].get("face") == "head")
	check(heads.size() == 15, "fifteen heads carved for one person each: %d" % heads.size())
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for id in heads:
			var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
			who.look = id
			root.add_child(who)
			await process_frame
			var skin: MeshInstance3D = who._live
			check(skin != null and skin.visible and skin.skin != null, "%s %s has a face that moves" % [set_name, id])
			if skin == null:
				who.free()
				continue
			var shown := func() -> Dictionary:
				var out := {}
				for shape in who._shapes: out[shape] = skin.get_blend_shape_value(who._shapes[shape])
				return out
			check(who._shapes.size() == 7, "%s %s has its seven shapes: %s" % [set_name, id, who._shapes.keys()])
			who._lid = 9.0
			for i in 20: who._process(1.0 / 60.0)
			check((shown.call() as Dictionary).values().all(func(v): return v < 0.001), "%s %s rests as it was carved" % [set_name, id])
			for mood in [["shout", "jaw"], ["hurt", "blink"], ["laugh", "smile"]]:
				who.mood(mood[0], 0.4)
				for i in 18: who._process(1.0 / 60.0)
				check(who.feel == mood[0] and shown.call()[mood[1]] > 0.6, "%s %s: %s shows (%.2f)" % [set_name, id, mood[0], shown.call()[mood[1]]])
				who._lid = 9.0
				for i in 60: who._process(1.0 / 60.0)
				check(who.feel == "" and shown.call()[mood[1]] < 0.02, "%s %s: %s passes" % [set_name, id, mood[0]])
			who._lid = 0.02
			var shut := 0.0
			for i in 20:
				who._process(1.0 / 60.0)
				shut = maxf(shut, shown.call()["blink"])
			check(shut > 0.85 and shown.call()["blink"] < 0.05, "%s %s blinks (%.2f)" % [set_name, id, shut])
			# Someone walks up and gets an answer. The same line isn't said twice.
			var ear := Node3D.new()
			root.add_child(ear)
			ear.global_position = who.global_position + Vector3(0, 0, 2.0)
			var wide := 0.0
			for i in 60:
				who.attend(ear, "Mind the third plank.")
				who._process(1.0 / 60.0)
				wide = maxf(wide, shown.call()["jaw"])
			check(who.talking and wide > 0.25, "%s %s talks (%.2f)" % [set_name, id, wide])
			for i in 90:
				who.attend(ear, "Mind the third plank.")
				who._process(1.0 / 60.0)
			check(not who.talking and shown.call()["jaw"] < 0.05, "%s %s stops when the line is over" % [set_name, id])
			ear.global_position += Vector3(0, 0, 9.0)
			who.attend(ear, "Come back.")
			check(who.watch == null and who._talk_t == 0.0, "%s %s doesn't shout after you" % [set_name, id])
			# Leaving halfway through a long line stops it there and then, mouth and hands.
			var long := "Mind the third plank, and the fourth, and whatever you do keep off the fifth, it was never any good."
			ear.global_position = who.global_position + Vector3(0, 0, 2.0)
			for i in 40:
				who.attend(ear, long)
				who._process(1.0 / 60.0)
			check(who.talking and who._talk_t > 3.0, "%s %s is halfway through a long line (%.1f s left)" % [set_name, id, who._talk_t])
			ear.global_position += Vector3(0, 0, 1.6)
			who.attend(ear, long)
			check(not who.talking and who.watch == null, "%s %s stops the moment you leave" % [set_name, id])
			who._lid = 9.0
			var after := 0.0
			for i in 30:
				who.attend(ear, long)
				who._process(1.0 / 60.0)
				if i > 14: after = maxf(after, shown.call()["jaw"])
			check(not who.talking and after < 0.02, "%s %s has its mouth shut (%.3f)" % [set_name, id, after])
			ear.free()
			who.free()
	Look.force = ""


## Starting and stopping a talk moves the hands about 40 cm. They travel there; they don't jump in one frame.
func test_salt_hands_ease_in_and_out_of_a_talk() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var Figure = load("res://scripts/salt/figure.gd")
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for id in ["iven", "hali"]:
			var who: Node3D = Figure.new()
			who.look = id
			root.add_child(who)
			var ear := Node3D.new()
			root.add_child(ear)
			ear.global_position = who.global_position + Vector3(0, 0, 2.0)
			var hands := func() -> Array:
				return ["hand_l", "hand_r"].map(func(b): return who.sk.get_bone_global_pose(who.sk.find_bone(b)).origin)
			var long := "Mind the third plank, and the fourth, and whatever you do keep off the fifth, it was never any good."
			for i in 20: who._process(1.0 / 60.0)
			for leg in ["start", "stop"]:
				if leg == "stop": ear.global_position += Vector3(0, 0, 1.6)
				var from: Array = hands.call()
				var last := from
				var jump := 0.0
				for i in 30:
					who.attend(ear, long)
					who._process(1.0 / 60.0)
					var now: Array = hands.call()
					for h in 2: jump = maxf(jump, (now[h] - last[h]).length())
					last = now
				var went: float = maxf((last[0] - from[0]).length(), (last[1] - from[1]).length())
				check(who.talking == (leg == "start"), "%s %s: talk %s" % [set_name, id, leg])
				check(went > 0.2, "%s %s: the hands do move at the %s (%.2f m)" % [set_name, id, leg, went])
				check(jump < 0.09, "%s %s: no jump at the %s (%.2f m in a frame)" % [set_name, id, leg, jump])
			ear.free()
			who.free()
	Look.force = ""


## The four beasts are carved too, and one that can't be hit can't be seen, only its pale wake.
func test_salt_beasts_are_carved_and_dive() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var book: Dictionary = load("res://scripts/pirate_assets.gd").catalog()
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		for art in ["nearwater_monster", "nearwater_drake", "nearwater_lantern", "nearwater_coil"]:
			var beast: Node3D = (load(book["models"][art]) as PackedScene).instantiate()
			root.add_child(beast)
			var pieces := beast.find_children("*", "MeshInstance3D", true, false)
			check(pieces.size() == 1 and pieces[0].get_aabb().get_longest_axis_size() > 2.4, "%s %s is one carved piece" % [set_name, art])
			beast.free()
	Look.force = ""
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var sea := Waters.new()
	sea.open(0)
	sea.port = -1
	sea.boat = Vector2(-8, -60)
	sea.begin("monster")
	sea.target = sea.boat + Vector2(6, -7)
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	# It changes with the rules on the same frame, down and up again, not a moment later.
	for up in [true, false, true, false]:
		play.logbook.enemy_wait = 3.5 if up else 1.0
		play._physics_process(0.016)
		play.logbook.enemy_wait = 3.5 if up else 1.0
		for later in 2:
			check(play.logbook.surfaced() == up, "the rules say it is %s" % ("up" if up else "under"))
			var box: AABB = play.target_model.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
			var top: float = play.target_model.position.y + box.end.y
			var wake: float = (play.open_sea._paint.get_shader_parameter("below") as Vector4).w
			var when := "at once" if later == 0 else "and later"
			if up: check(play.target_model.visible and top > 0.4 and wake == 0.0, "it shows %s, its back at %.2f" % [when, top])
			else: check(not play.target_model.visible and wake == 1.0, "it is out of sight %s, all but the pale wake (%.2f)" % [when, wake])
			for i in 40:
				play.logbook.enemy_wait = 3.5 if up else 1.0
				await physics_frame
	await leave_window(play)


## Vig saw FIRE RIGHT lit while the top line still said to wait for it to come up. What it says and what you can do agree.
func test_salt_the_ravel_never_says_wait_when_you_can_fire() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var sea := Waters.new()
	sea.open(0)
	sea.port = -1
	sea.boat = Vector2(-8, -60)
	sea.begin("monster")
	sea.target = sea.boat + Vector2(9, 0)
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play.set_physics_process(false)
	for under in [true, false]:
		for note in ["", "It’s underwater. Wait for it to come up."]:
			play.logbook.enemy_wait = 0.9 if under else 3.0
			play.logbook.line = note
			play.logbook.line_left = 5.0 if note != "" else 0.0
			play._update()
			check(play.task.text.contains("Wait for it") == under, "%s it says '%s'" % ["underwater" if under else "on top", play.task.text])
	play.logbook.line = "You hit it!"
	play.logbook.line_left = 5.0
	play._update()
	check(play.task.text == "You hit it!", "other news still shows")
	await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Beat one monster inside the next one's water and the next fight starts on the same tick. The beaten one still
## goes under, its last blow never lands on you, and the new fight is exactly the one the rules began.
func test_salt_one_monster_falls_as_the_next_one_comes() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var sea := Waters.new()
	sea.open(0)
	sea.port = -1
	sea.stories[2] = 3
	sea.bounty = 900
	sea.contract = "lantern"
	sea.begin("lantern")
	var near := Waters.point(sea.data["monster"]["at"])
	sea.boat = near + Vector2(-12, 0)
	sea.yaw = 0.0
	sea.target = sea.boat + Vector2(-9, 0)
	sea.enemy_wait = 0.6
	sea.volley_set = true
	sea.volley_live = true
	sea.aim_spot = sea.boat
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play.set_physics_process(false)
	play.guns.set_physics_process(false)
	var tick := func() -> void:
		play._physics_process(1.0 / 60.0)
		play.guns._physics_process(1.0 / 60.0)
	play.logbook.boat = near + Vector2(-12, 0)
	play.logbook.target = play.logbook.boat + Vector2(-9, 0)
	play.logbook.battle_hp = 1
	play.logbook.guns_wait = 0.0
	play.logbook.last_side = ""
	play.logbook.enemy_wait = 0.6
	play.logbook.volley_set = true
	play.logbook.volley_live = true
	play.logbook.aim_spot = play.logbook.boat
	play._ride()
	check(play.logbook.battle == "lantern" and play.last_battle == "lantern", "fighting the Beacon")
	var beacon: Node3D = play.target_model
	var plain := Waters.new()
	plain.restore(play.logbook.snapshot())
	for key in ["enemy_wait", "volley_set", "volley_live", "aim_spot", "last_side", "guns_wait", "boat", "target"]: plain.set(key, play.logbook.get(key))
	var side: String = play.logbook.aim_side()
	var health: int = play.logbook.hull
	play._fire(side)
	plain.fire(side)
	check(play.logbook.battle == "" and play.logbook.volley_live, "beaten while its blow was on the way")
	var old := {}
	for one in play.guns.get_children(): old[one] = true
	tick.call()
	plain.steer(1.0 / 60.0, 0.0, 0.0)
	check(play.logbook.battle == "monster" and play.last_battle == "monster" and play.target_model != beacon, "the Ravel's fight is on")
	check(play.beaten == beacon and beacon.visible, "the Beacon is still there to go under")
	check(not play.guns._rock.has(play.driver) or absf(play.guns._rock[play.driver][1]) < 0.7, "nothing but your own guns rocks you")
	for i in 60:
		tick.call()
		plain.steer(1.0 / 60.0, 0.0, 0.0)
		for one in play.guns.get_children():
			if one is CPUParticles3D and not old.has(one):
				old[one] = true
				check(one.global_position.distance_to(play.driver.global_position) < 2.2 and one.color_initial_ramp.colors.size() == 2 or one.global_position.distance_to(beacon.global_position) < 3.0, "a burst at %s belongs to your guns or the Beacon" % one.global_position)
	check(play.logbook.hull == health and play.logbook.snapshot() == plain.snapshot(), "the rules had it the same way")
	for i in 200:
		if play.beaten == null: break
		beacon.beast._process(1.0 / 60.0)
		tick.call()
	check(play.beaten == null, "the Beacon has gone under")
	await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## They move their own bodies: swimming, rearing back before a blow, flinching at a hit, rolling over when beaten.
## And only their bodies: the rules never hear about any of it.
func test_salt_beasts_move_their_bodies() -> void:
	var shape := func(beast: Node3D) -> Array:
		var out := []
		for i in beast.sk.get_bone_count(): out.append(beast.sk.get_bone_global_pose(i))
		return out
	var apart := func(a: Array, b: Array) -> float:
		var most := 0.0
		for i in a.size(): most = maxf(most, (a[i].origin as Vector3).distance_to(b[i].origin) + (a[i].basis.get_rotation_quaternion() as Quaternion).angle_to(b[i].basis.get_rotation_quaternion()))
		return most
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	for foe in [["monster", ""], ["drake", "drake"], ["lantern", "lantern"], ["coil", "coil"]]:
		var sea := Waters.new()
		sea.open(0)
		sea.port = -1
		sea.boat = Vector2(-8, -60)
		sea.bounty = 900
		if foe[1] != "": sea.contract = foe[1]
		sea.begin(foe[0])
		sea.target = sea.boat + Vector2(9, -3)
		sea.enemy_wait = 3.5
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		var tick := func(times: int, wait: float) -> void:
			for i in times:
				play.logbook.enemy_wait = wait
				play._physics_process(1.0 / 60.0)
				play.target_model.beast._process(1.0 / 60.0)
		await tick.call(90, 3.5)
		var beast: Node3D = play.target_model.beast
		check(beast.doing == "swim", "%s has settled after coming up" % foe[0])
		var one: Array = shape.call(beast)
		await tick.call(40, 3.5)
		check(apart.call(one, shape.call(beast)) > 0.15, "%s swims: its body moved by %.2f" % [foe[0], apart.call(one, shape.call(beast))])
		# Nobody drives it under a card, so it holds still with the water.
		for i in 12: beast._process(1.0 / 60.0)
		one = shape.call(beast)
		for i in 30: beast._process(1.0 / 60.0)
		check(apart.call(one, shape.call(beast)) < 0.001, "%s holds still when the sea does" % foe[0])
		# The warning, as a player sees it. Three rear back in plain sight. The Ravel gives its warning from
		# under the water, where it can't be hit or seen: its cue is the pale wake, then it comes up biting.
		var head: int = beast.sk.find_bone("basket" if foe[1] == "lantern" else "head")
		var before: float = beast.sk.get_bone_global_pose(head).origin.y
		var under: bool = foe[0] == "monster"
		var honest := true
		var most := before
		for i in 40:
			play.logbook.volley_set = true
			play.logbook.volley_live = true
			play.logbook.enemy_wait = play.logbook.volley_warning() * (1.0 - i / 40.0) - 0.01
			play._physics_process(1.0 / 60.0)
			beast._process(1.0 / 60.0)
			var wake: float = (play.open_sea._paint.get_shader_parameter("below") as Vector4).w
			honest = honest and play.logbook.surfaced() == not under and play.target_model.visible == not under and wake == (1.0 if under else 0.0)
			if under: honest = honest and beast.ready_to_strike == 0.0 and beast.doing != "rear"
			most = maxf(most, beast.sk.get_bone_global_pose(head).origin.y)
		check(honest, "%s warns %s the whole way" % [foe[0], "by its wake, out of sight and out of reach," if under else "in plain sight"])
		if not under: check(beast.ready_to_strike > 0.9 and most > before + 0.25, "%s has reared back when its blow is due (%.2f, head up %.2f)" % [foe[0], beast.ready_to_strike, most - before])
		play.logbook.volley_set = false
		play.logbook.volley_live = false
		await tick.call(1, 3.5)
		check(play.target_model.visible and beast.doing == ("rise" if under else "snap"), "%s is in sight as the blow lands: %s" % [foe[0], beast.doing])
		await tick.call(75, 3.5)
		check(beast.ready_to_strike == 0.0 and beast.doing == "swim", "%s goes back to swimming after the blow" % foe[0])
		var spot: Vector2 = play.logbook.target
		play.logbook.battle_hp -= 1
		play._physics_process(0.0)
		check(beast.doing == "hurt", "%s flinches when a broadside goes home" % foe[0])
		check(play.logbook.target == spot, "%s stays where the rules put it" % foe[0])
		# Beaten: the fight is over at once, the body goes down by itself and is gone.
		play.logbook.battle_hp = 0
		play.logbook.battle = ""
		play._physics_process(1.0 / 60.0)
		check(play.target_model == null and is_instance_valid(play.beaten) and play.last_battle == "", "%s is out of the fight, still in the picture" % foe[0])
		for i in 130:
			if not is_instance_valid(play.beaten): break
			beast._process(1.0 / 60.0)
			play.guns._physics_process(1.0 / 60.0)
			play._sink_on(1.0 / 60.0)
		check(not is_instance_valid(play.beaten) or play.beaten == null, "%s has gone under" % foe[0])
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Their motion is real clips, not sums: every bone of each monster has a track in all six moves, a swim
## closes on itself, and the script that plays them never works out a pose of its own.
func test_salt_beasts_play_real_clips() -> void:
	var lib: AnimationLibrary = load("res://assets/salt/beast_clips.res")
	for kind in ["ravel", "drake", "coil", "lantern"]:
		for set_name in ["hi", "lo"]:
			var body: Node3D = (load("res://assets/salt/%s/beast_%s.glb" % [set_name, kind]) as PackedScene).instantiate()
			var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
			for move in ["swim", "rise", "rear", "snap", "hurt", "sink"]:
				var clip: Animation = lib.get_animation("%s_%s" % [kind, move])
				var bones := {}
				var gap := 0.0
				for n in clip.get_track_count():
					var path := clip.track_get_path(n)
					if path.get_subname_count() > 0: bones[str(path.get_subname(0))] = true
					check(body.get_node_or_null(NodePath(str(path).get_slice(":", 0))) != null, "%s %s_%s moves something that is there" % [set_name, kind, move])
					if clip.track_get_type(n) == Animation.TYPE_ROTATION_3D:
						gap = maxf(gap, (clip.track_get_key_value(n, 0) as Quaternion).angle_to(clip.track_get_key_value(n, clip.track_get_key_count(n) - 1)))
				check(bones.size() == sk.get_bone_count(), "%s %s_%s has every bone (%d of %d)" % [set_name, kind, move, bones.size(), sk.get_bone_count()])
				if move == "swim": check(clip.loop_mode == Animation.LOOP_LINEAR and gap < 0.01, "%s swims in a loop with no jump (%.3f)" % [kind, gap])
			body.free()
	var code := FileAccess.get_file_as_string("res://scripts/salt/beast.gd")
	for word in ["sin(", "cos(", "set_bone_pose", "set_bone_global_pose", "create_tween"]: check(not word in code, "the monster script has no %s" % word)


## The open sea and the hulls agree on the waves, and none of it reaches the rules.
func test_salt_hulls_ride_the_sea_they_show() -> void:
	var water := FileAccess.get_file_as_string("res://shaders/salt/sea_open.gdshader").get_slice("float swell(vec2 p) {", 1).get_slice("return ", 1).get_slice(";", 0)
	var hull := FileAccess.get_file_as_string("res://scripts/salt/open_sea.gd").get_slice("func height(p: Vector2) -> float:", 1).get_slice("return ", 1).get_slice("\n", 0)
	check(water == hull and water.length() > 60, "the same waves in the shader and under the boat")
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var sea := Waters.new()
	sea.open(0)
	sea.port = -1
	sea.boat = Vector2(4, -160)
	sea.yaw = 1.0
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	var low := 9.0
	var high := -9.0
	for i in 90:
		play.open_sea.clock += 0.1
		await physics_frame
		low = minf(low, play.driver.position.y)
		high = maxf(high, play.driver.position.y)
		check(Vector2(play.driver.position.x, play.driver.position.z).distance_to(play.logbook.boat) < 0.01, "the hull is where the rules say")
	check(high - low > 0.08 and high < 0.6 and low > -0.6, "it rises and falls a little: %.2f to %.2f" % [low, high])
	check(absf(play.logbook.yaw - 1.0) < 0.01, "and the course is untouched")
	# Under a card the hulls hold still, so the water has to hold still with them, then both go on.
	play._log()
	await physics_frame
	await process_frame
	var held: float = play.open_sea.clock
	for i in 20: await physics_frame
	check(play.panel != null and play.open_sea.clock == held, "the sea waits while a card is open")
	play._close()
	for i in 20: await physics_frame
	await process_frame
	check(play.open_sea.clock > held, "and moves again after")
	await leave_window(play)


## A named head turns with the head bone and its neck bends into the collar, in both sets.
func test_salt_every_carved_neck_bends() -> void:
	for set_name in ["hi", "lo"]:
		for named in ["berrit", "pell", "iven", "sada", "tern", "eda", "pip", "hali", "lav", "moss", "hunter", "dolle", "linch", "soss", "officer"]:
			var who: Node3D = (load("res://assets/salt/%s/%s.glb" % [set_name, named]) as PackedScene).instantiate()
			var head: MeshInstance3D = who.find_children("head_face", "MeshInstance3D", true, false)[0]
			var arrays: Array = head.mesh.surface_get_arrays(0)
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			var each: int = arrays[Mesh.ARRAY_BONES].size() / count
			var neck := 0
			for i in count:
				for k in each:
					var bind: int = arrays[Mesh.ARRAY_BONES][i * each + k]
					var bone := str(head.skin.get_bind_name(bind))
					if bone.is_empty(): bone = head.get_node(head.skeleton).get_bone_name(head.skin.get_bind_bone(bind))
					if arrays[Mesh.ARRAY_WEIGHTS][i * each + k] > 0.2 and bone == "neck_01": neck += 1
			check(neck >= 20, "%s %s has a neck that bends, %d points of it" % [set_name, named, neck])
			who.free()


## No daylight between a sleeve and its glove. The captain's sleeves were carved short of the hands, so a
## cuff runs from inside the sleeve to inside the fist and bends with both. (The commodore's overlap.)
func test_salt_hands_are_joined_to_sleeves() -> void:
	for set_name in ["hi", "lo"]:
		var body: Node3D = (load("res://assets/salt/%s/captain.glb" % set_name) as PackedScene).instantiate()
		var piece: MeshInstance3D = body.find_child("body_body", true, false)
		var parts: Array = piece.mesh.surface_get_arrays(0)
		var each: int = parts[Mesh.ARRAY_BONES].size() / parts[Mesh.ARRAY_VERTEX].size()
		for side in ["l", "r"]:
			var shared := 0
			for v in parts[Mesh.ARRAY_VERTEX].size():
				var pull := {}
				for k in each: pull[str(piece.skin.get_bind_name(parts[Mesh.ARRAY_BONES][v * each + k]))] = parts[Mesh.ARRAY_WEIGHTS][v * each + k]
				if pull.get("lowerarm_" + side, 0.0) > 0.1 and pull.get("hand_" + side, 0.0) > 0.1: shared += 1
			check(shared >= 8, "%s: the captain's %s sleeve and hand are joined (%d points)" % [set_name, side, shared])
		body.free()


## The arms follow the fight's clock and never touch it.
func test_salt_sword_work_follows_the_rules() -> void:
	var Duel = load("res://scripts/salt/duel.gd")
	var plain = Sword.new()
	var shown = Sword.new()
	for v in [plain, shown]:
		v.create(0, 2, [1, 1, 1, 0, 0, 0], 11)
		v.step = "challenge"
		v.set_rival("high_seal")
		v.act("challenge")
	var pair := []
	for x in [0.0, 1.0]:
		var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
		root.add_child(who)
		who.position.x = x
		pair.append(who)
	var stage = Duel.new(pair[0], pair[1])
	var seen := {}
	var back := 0.0
	var reach_at_contact := -1.0
	for beat in 900:
		for v in [plain, shown]:
			if v.sword_telegraph() and v.danger_clock < 0.2:
				if v.answer_due() == "parry": v.parry()
				else: v.dodge()
			if v.rival_open() and v.swing_wait <= 0.0: v.swing(1.0)
		if shown.step != "fight": break
		var blows: int = shown.strike_n
		var driven: float = pair[1]._seek
		for v in [plain, shown]: v.fight_tick(1.0 / 60.0, 1.0)
		stage.tick(shown)
		for who in pair:
			who._process(1.0 / 60.0)
			if who.action != "": seen[who.action] = true
		if driven >= 0.0: back = maxf(back, driven)
		if shown.strike_n != blows and reach_at_contact < 0.0: reach_at_contact = driven
	check(plain.snapshot() == shown.snapshot(), "showing a fight leaves the rules exactly as they were")
	for move in ["quick_blow", "heavy_blow", "block", "clash", "roll", "stagger"]: check(seen.has(move), "the fight shows a %s" % move)
	check(reach_at_contact > 0.235, "the arm has arrived when the blow lands (%.3f)" % reach_at_contact)
	for who in pair: who.free()


## Every class fights its own way: its own three cuts, a move for each of its three tricks, all from real clips,
## and every cut touches and is over before the rules let the next one start.
func test_salt_every_class_has_its_own_moves() -> void:
	var Figure = load("res://scripts/salt/figure.gd")
	var clips: AnimationLibrary = load("res://assets/salt/clips.res")
	var book: Dictionary = load("res://scripts/pirate_assets.gd").catalog()
	for move in Figure.MOVES:
		var m: Array = Figure.MOVES[move]
		check(clips.has_animation(m[0]) and m[1] < m[2] and m[2] <= clips.get_animation(m[0]).length + 0.05 and (m[4] == 0.0 or (m[4] > m[1] and m[4] < m[2])), "%s is a real piece of a real clip" % move)
	for blow in Figure.BLOWS:
		var b: Array = Figure.BLOWS[blow]
		check(clips.has_animation(b[0]) and b[1] < b[2] and b[2] < b[3] and b[3] < b[4], "%s goes back, arrives and follows through" % blow)
	var sets := {}
	var tricks := {}
	for profile in book["voyage"]["combat_profiles"]:
		var own: Dictionary = book["fight_moves"].get(profile["asset"], {})
		check(own.get("cuts", []).size() == 3 and own.get("tricks", []).size() == 3, "%s has three cuts and three tricks" % profile["asset"])
		sets[",".join(own["cuts"])] = true
		for cut in own["cuts"]:
			var m: Array = Figure.MOVES[cut]
			check(Figure.CUTS.has(cut) and m[4] > 0.0 and m[3] <= float(profile["cooldown"]) + 0.001, "%s: %s is over in %.2f s, and it may cut again after %.2f" % [profile["asset"], cut, m[3], float(profile["cooldown"])])
		for i in 3:
			var moves: Array = own["tricks"][i]
			tricks[profile["asset"] + str(moves)] = true
			var hits: bool = profile["tricks"][i]["effect"] in ["cut", "stagger"]
			check(moves.all(func(m): return Figure.MOVES.has(m)) and moves.any(func(m): return Figure.MOVES[m][4] > 0.0) == hits, "%s: %s %s" % [profile["asset"], profile["tricks"][i]["name"], "reaches them" if hits else "is a move of your own"])
	check(sets.size() == 7 and tricks.size() == 21, "seven sets of cuts, and no class does one thing for two tricks (%d, %d)" % [sets.size(), tricks.size()])
	for who in book["rivals"].values():
		check(book["rival_moves"].has(who) and book["rival_moves"][who]["quick"].all(func(b): return Figure.BLOWS.has(b)) and book["rival_moves"][who]["heavy"].all(func(b): return Figure.BLOWS.has(b)), "%s has blows of their own" % who)


func _swordsmen(gap: float, asset: String, look := "berrit") -> Array:
	var pair := []
	for who_look in ["captain", look]:
		var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
		who.look = who_look
		root.add_child(who)
		pair.append(who)
	pair[1].position.z = -gap
	pair[0].wield(asset)
	return pair


## A hit is felt when the blade gets there, a set guard turns it aside, and neither ever hides a warning.
func test_salt_hits_land_with_the_blade() -> void:
	var Duel = load("res://scripts/salt/duel.gd")
	for role in 7:
		var v = duel_with("watcher", role)
		var pair := _swordsmen(1.3, str(v.role_profile()["asset"]))
		var stage = Duel.new(pair[0], pair[1])
		var tick := func() -> void:
			v.fight_tick(1.0 / 60.0, 1.3)
			stage.tick(v)
			for who in pair: who._process(1.0 / 60.0)
		v.danger_clock = 9.0
		for i in 30: tick.call()
		# Their guard is up: turned aside, no harm done.
		var health: int = v.rival_vigour
		var seen := {}
		check(not v.swing(1.3), "the rules say blocked")
		Duel.cut(pair[0], root)
		for i in 40:
			tick.call()
			for who in pair: seen[who.action] = true
		check(seen.has("ward") and seen.has("rebound") and not seen.has("reel") and v.rival_vigour == health, "%d: they block it and your blade comes back" % role)
		# Open: the blow is felt on the frame it arrives, not when the button went down.
		v._open_rival(3.0)
		for i in 30: tick.call()
		v.swing_wait = 0.0
		v.rival_vigour = 9
		stage._theirs = 9
		check(v.swing(1.3), "the rules say hit")
		Duel.cut(pair[0], root)
		var due: float = pair[0].lands_in()
		var felt := -1.0
		for i in 40:
			tick.call()
			if felt < 0.0 and pair[1].action in ["reel", "jolt"]: felt = (i + 1) / 60.0
		check(due > 0.05 and absf(felt - due) < 0.04, "%d: felt %.2f s after the press, the blade takes %.2f" % [role, felt, due])
		# On its way to hit you, it doesn't stop to block.
		v.stagger = 0.0
		v.cuts_left = 0
		v.swing_wait = 0.0
		v.danger_clock = 0.5
		tick.call()
		v.swing(1.3)
		Duel.cut(pair[0], root)
		for i in 26:
			tick.call()
			check(pair[1].action == "quick_blow", "%d: the warning stays up while you swing at it (%s)" % [role, pair[1].action])
		for who in pair: who.free()


## Showing it all (cuts, tricks that work and fail, blocks, hits, both endings) leaves every number as it was.
func test_salt_moves_never_touch_the_rules() -> void:
	var Duel = load("res://scripts/salt/duel.gd")
	for role in 7:
		for style in ["watcher", "breaker", "hunter", "high_seal"]:
			var plain = duel_with(style, role)
			var shown = duel_with(style, role)
			var pair := _swordsmen(1.3, str(shown.role_profile()["asset"]))
			var stage = Duel.new(pair[0], pair[1])
			var clumsy: bool = role % 2 == 1
			for beat in 1500:
				for v in [plain, shown]:
					if v.sword_telegraph() and v.danger_clock < 0.2 and not (clumsy and beat % 3 == 0):
						if v.answer_due() == "parry": v.parry()
						else: v.dodge()
					var said := {}
					if beat in [200, 400, 600, 800]: said = v.use_trick(beat / 200 - 1)
					if v == shown and not said.is_empty(): stage.trick(beat / 200 - 1, said["passed"])
					if v.swing_wait <= 0.0 and beat % 40 < 20:
						v.swing(1.3)
						if v == shown: Duel.cut(pair[0], root)
				if shown.step != "fight": break
				for v in [plain, shown]: v.fight_tick(1.0 / 60.0, 1.3)
				stage.tick(shown)
				for who in pair: who._process(1.0 / 60.0)
				if shown.step != "fight": break
			if shown.step != "fight": stage.close(shown.step == "charter")
			for i in 200:
				for who in pair: who._process(1.0 / 60.0)
			check(plain.snapshot() == shown.snapshot(), "%s against class %d ends exactly as the rules have it (%s)" % [style, role, shown.step])
			for who in pair: who.free()


## Nobody blinks out of a fight they lost: they go down when the blade arrives, get up, and go back to where
## you'd look for them. The save has it all settled before any of that.
func test_salt_the_beaten_get_up_and_walk_back() -> void:
	for won in [true, false]:
		var v = duel_with("watcher", 2)
		var snap: Dictionary = v.snapshot()
		snap["active_scene"] = "spine"
		snap["world_position"] = [0.0, 0.6]
		snap["opponent_position"] = [0.0, -0.7]
		keep(VOYAGE_SAVE, snap)
		var play = await in_window("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		var rival: Node3D = play.actor
		if won:
			play.voyage._open_rival(3.0)
			play.voyage.rival_vigour = 1
			play._swing()
		else:
			play.voyage.vigour = 1
			play.voyage.danger_clock = 0.01
			play._physics_process(1.0 / 60.0)
		check(play.voyage.step == ("charter" if won else "challenge") and JSON.parse_string(FileAccess.get_file_as_string(VOYAGE_SAVE))["step"] == play.voyage.step, "it is decided and saved at once")
		check(play.walker == rival and not play.actor.visible and play.actor.position.distance_to(play.mark_position) < 0.01, "the one at the mark waits for the one who fought")
		var seen := {}
		var loser: Node3D = rival if won else play.hero
		var winner: Node3D = play.hero if won else rival
		for i in 700:
			if play.walker == null: break
			play._physics_process(1.0 / 60.0)
			for who in [rival, play.hero]:
				who._process(1.0 / 60.0)
				if who == loser: seen[who.action] = true
				elif who.action == "salute": seen["saluted"] = true
		check(seen.has("fall") and seen.has("rise") and seen.has("saluted"), "%s: down, up again, and a salute (%s)" % ["won" if won else "lost", seen.keys()])
		check(play.walker == null and play.actor.visible and play.after == null, "and Berrit is back at the mark")
		check(is_instance_valid(winner) or not won, "the winner is still here")
		await leave_window(play)
	keep(VOYAGE_SAVE, {})


## Planted boots hold their spot. The clips do all the moving, so a move that keeps its stance drags nothing,
## and going from guard to a lunge and back drags a good deal less than the bare clips do.
func test_salt_planted_feet_hold_their_ground() -> void:
	var dragged := {}
	for held in [true, false]:
		var pair := _swordsmen(1.6, "weapon_navigator")
		var who: Node3D = pair[0]
		var feet: Array = who._legs.map(func(leg): return leg[2])
		if not held: who._legs.clear()
		who.foe = pair[1]
		who.duelling = true
		for move in ["ward", "clash", "slam", "shove", "hew", "slash_up", "slash_back", "spin"]:
			who.fresh()
			for i in 50: who._process(1.0 / 60.0)
			var was := feet.map(func(b): return who.sk.get_bone_global_pose(b).origin)
			var far := 0.0
			who.act(move)
			for i in 80:
				who._process(1.0 / 60.0)
				for f in 2:
					var at: Vector3 = who.sk.get_bone_global_pose(feet[f]).origin
					if at.y < 0.115 and was[f].y < 0.115: far += Vector2(at.x - was[f].x, at.z - was[f].z).length()
					was[f] = at
			dragged[[move, held]] = far
		for one in pair: one.free()
	var with := 0.0
	var without := 0.0
	for move in ["ward", "clash", "slam", "shove", "hew"]: check(dragged[[move, true]] < 0.35, "%s drags the boots %.2f m" % [move, dragged[[move, true]]])
	for key in dragged:
		if key[1]: with += dragged[key]
		else: without += dragged[key]
	check(with < without * 0.7, "%.1f m of dragging over eight moves, %.1f with the clips alone" % [with, without])
	# And nothing here animates: no sums on a bone, only the reach that holds a foot.
	var code := FileAccess.get_file_as_string("res://scripts/salt/figure.gd").get_slice("func _plant(", 1).get_slice("## Where in its clip the move is.", 0)
	check(code.length() > 400 and not "sin(" in code and not "cos(" in code.replace("acos(", ""), "holding a foot adds no motion of its own")


## Setting off is a step, not a snap: no shin turns further in a frame than it does at a full run.
func test_salt_setting_off_is_a_step() -> void:
	var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
	root.add_child(who)
	for i in 60: who._process(1.0 / 60.0)
	var shins := [who.sk.find_bone("calf_l"), who.sk.find_bone("calf_r")]
	var was := shins.map(func(b): return who.sk.get_bone_pose_rotation(b))
	var first := 0.0
	var running := 0.0
	for i in 100:
		who.position.z += 4.1 / 60.0
		who._process(1.0 / 60.0)
		for k in 2:
			var now: Quaternion = who.sk.get_bone_pose_rotation(shins[k])
			var turned := rad_to_deg(now.angle_to(was[k]))
			was[k] = now
			if i < 12: first = maxf(first, turned)
			elif i >= 40: running = maxf(running, turned)
	check(running > 10.0 and first <= running, "a shin turns %.0f degrees in the first steps and %.0f at a run" % [first, running])
	who.free()


## At sea the shot flies, lands and is felt, and the rules never know: the same fight with and without the picture.
func test_salt_sea_fight_shows_every_shot() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var sea := Waters.new()
	sea.open(2)
	sea.port = -1
	sea.boat = Vector2(-8, -60)
	sea.bounty = 900
	sea.begin("fleet")
	sea.target = sea.boat + Vector2(9, 3)
	sea.enemy_wait = 2.0
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play.set_physics_process(false)
	play.guns.set_physics_process(false)
	var plain := Waters.new()
	plain.restore(play.logbook.snapshot())
	var most := {"shots": 0, "rock": 0.0}
	var tick := func(also: bool) -> void:
		play._physics_process(1.0 / 60.0)
		play.guns._physics_process(1.0 / 60.0)
		if also: plain.steer(1.0 / 60.0, 0.0, 0.0)
		most["shots"] = maxi(most["shots"], play.guns._shots.size())
		for hull in play.guns._rock: most["rock"] = maxf(most["rock"], absf(play.guns._rock[hull][0]))
	# Theirs: in the air during the last of the warning, down as it lands.
	var flying := false
	for i in 150:
		tick.call(true)
		flying = flying or (play.logbook.volley_incoming() and play.guns._shots.size() > 0)
	check(flying and most["shots"] == 3, "their three shots are in the air before the rules land them")
	check(play.guns._shots.is_empty(), "and none is left hanging")
	# Yours: three shots, their hull takes the shove, and the card waits until they've landed.
	for i in 3:
		play.logbook.guns_wait = 0.0
		plain.guns_wait = 0.0
		play.logbook.enemy_wait = 9.0
		plain.enemy_wait = 9.0
		var side: String = play.logbook.aim_side()
		if side == "": break
		play._fire(side)
		plain.fire(side)
		most["shots"] = 0
		most["rock"] = 0.0
		var early := false
		for k in 30:
			if play.panel == null:
				tick.call(play.logbook.capture == "")
				early = early or (play.panel != null and play.guns._shots.size() > 0)
		check(most["shots"] == 3 and most["rock"] > 0.03 and not early, "broadside %d flies and is felt (%d shots, %.2f rad)" % [i, most["shots"], most["rock"]])
	check(play.logbook.snapshot() == plain.snapshot(), "the sea fight reads the same with the picture and without")
	# Stopped with their volley in the air: it never lands. Nothing splashes, nothing rocks you, the card still waits.
	play.panel = null
	play._close()
	play.logbook.capture = ""
	play.logbook.battle = "fleet"
	play.logbook.battle_hp = 1
	play.logbook.guns_wait = 0.0
	play.logbook.boat = Vector2(-8, -60)
	play.logbook.yaw = 0.0
	play.logbook.target = play.logbook.boat + Vector2(9, 0)
	play.logbook.enemy_wait = 0.30
	play.logbook.volley_set = true
	play.logbook.volley_live = true
	play.logbook.aim_spot = play.logbook.boat
	tick.call(false)
	check(play.guns._shots.any(func(s): return s[6] == play.target_model), "their shots are in the air")
	var health: int = play.logbook.hull
	play._fire(play.logbook.aim_side())
	check(play.logbook.capture == "fleet" and play.logbook.volley_live, "stopped, with the rules' warning still set")
	var settled: Dictionary = play.logbook.snapshot()
	var bursts := 0
	var lit := {}
	for one in play.guns.get_children(): lit[one] = true
	for k in 40:
		if play.panel != null: break
		tick.call(false)
		check(not play.guns._shots.any(func(s): return s[6] == play.target_model), "their shots are taken back")
		for one in play.guns.get_children():
			if one is CPUParticles3D and not lit.has(one):
				lit[one] = true
				if one.global_position.distance_to(play.driver.global_position) < 3.0 and one.color_initial_ramp.colors.size() == 3: bursts += 1
	check(bursts == 0, "nothing lands on you (%d bursts)" % bursts)
	check(play.panel != null and play.logbook.hull == health, "the card came up and your ship is as it was")
	check(play.logbook.snapshot() == settled, "and the save is the one from the shot")
	# Sent to the bottom, she goes there.
	play.logbook.capture = "fleet"
	play._capture_card()
	play._close()
	play._decide("sink", "nearwater_enemy")
	check(is_instance_valid(play.beaten) and play.logbook.capture == "", "settled at once, still in the picture")
	var deep := 0.0
	for i in 170:
		if not is_instance_valid(play.beaten) or play.beaten == null: break
		deep = minf(deep, play.beaten.position.y)
		if i == 100: check(play.wreck_at.is_finite() and play.camera.is_position_in_frustum(play.wreck_at), "and you're turned to watch her go")
		play._physics_process(1.0 / 60.0)
	check(deep < -3.0 and play.beaten == null, "she rolls over and goes under (%.1f m)" % deep)
	play._physics_process(1.0 / 60.0)
	check(play.curtain <= 0.0 and play.wreck_at == Vector3.INF and not play._held(), "then the sea is yours again")
	await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## A fight that's over stops giving orders while its ending plays: no warning, no lit button.
func test_salt_an_ending_clears_the_fight_off_the_screen() -> void:
	for ending in ["boarding", "your ship"]:
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		var sea := Waters.new()
		sea.open(2)
		sea.port = -1
		sea.boat = Vector2(-8, -60)
		if ending == "boarding":
			sea.boarding = true
			sea.capture = "fleet"
			sea.board_state = {"state": duel_with("hunter", 0).snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
		else:
			sea.begin("fleet")
			sea.target = sea.boat + Vector2(9, 3)
			sea.hull = 1
			sea.enemy_wait = 1.0
			sea.guns_wait = 0.0
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		var warned := false
		var orders := ""
		for tick in 900:
			if play.curtain > 0.0: break
			orders = play.aside.text
			play._physics_process(1.0 / 60.0)
			var shouting: bool = is_instance_valid(play.canvas._shout) and play.canvas._shout.visible
			warned = warned or shouting
			if ending == "boarding" and shouting:
				play.board.step = "charter"        # the cut or the trick that wins it
				play._board_done()
		check(warned and play.curtain > 0.0, ending + ": the warning was up, and the ending plays")
		var before: Dictionary = play.logbook.snapshot()
		check(not play.canvas._shout.visible, ending + ": nothing is shouted over it")
		var pads: Array = [play.board_guard, play.board_dash, play.board_swing, play.board_trick] if ending == "boarding" else [play.port_fire, play.starboard_fire, play.dock]
		for pad: Button in pads: check(put_away(pad), "%s: %s is off and says nothing" % [ending, pad.text])
		if ending == "boarding":
			check(play.place.text.contains("THEIR CAPTAIN 0"), "and their captain reads 0")
			check(play.score.is_visible_in_tree() and play.score.them[1] == 0 and play.score.them[2] > 0 and play.score.you[1] > 0, "so do the hearts: %s %s" % [play.score.you, play.score.them])
		else:
			check(orders.contains("Press FIRE"), "you were lined up when it hit: " + orders)
			check(play.place.text == "YOUR SHIP 0 / %d" % play.logbook.max_hull, "your ship reads 0: " + play.place.text)
			check(play.task.text == "" and play.aside.text == "", "and nothing tells you to turn or fire: " + play.task.text + play.aside.text)
		play._update()
		check(play.logbook.snapshot() == before, ending + ": only the screen changed")
		for tick in 400:
			if play.curtain <= 0.0: break
			play._physics_process(1.0 / 60.0)
		check(play.curtain <= 0.0 and not play._held(), ending + ": then on with it")
		if ending == "your ship": check(play.logbook.port >= 0 or play.place.text.contains("Ship health"), "back to the usual words: " + play.place.text)
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


func put_away(pad: Button) -> bool:
	var why := pad.get_node_or_null("Why") as Label
	return pad.disabled and (why == null or why.text == "")


## Beaten on a deck is beaten: whoever fell is still down when the scene goes back to the sea.
func test_salt_the_beaten_captain_stays_down() -> void:
	for won in [true, false]:
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		var sea := Waters.new()
		sea.open(2)
		sea.port = -1
		sea.boarding = true
		sea.capture = "fleet"
		sea.board_state = {"state": duel_with("hunter", 0).snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		var loser: Node3D = play.board_enemy if won else play.driver
		var winner: Node3D = play.driver if won else play.board_enemy
		play.board.step = "charter" if won else "challenge"
		play._board_done()
		var did := []
		var saluted := false
		var settled := 0.0
		while play.curtain > 1.0 / 60.0:
			play._physics_process(1.0 / 60.0)
			for who in [loser, winner]: who._process(1.0 / 60.0)
			if loser.action != "" and not loser.action in did: did.append(loser.action)
			saluted = saluted or winner.action == "salute"
			if loser.action == "fall": settled += 1.0 / 60.0
		check(did == ["fall"] and loser.action == "fall", "%s: down, and still down at the end (%s)" % ["won" if won else "lost", did])
		check(settled > 1.05, "long enough for the whole fall (%.2f s)" % settled)
		check(saluted, "and the winner salutes")
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Every ship room costs silver for something its button promises. With and without it, side by side.
func test_salt_every_ship_room_does_what_it_says() -> void:
	var pair := func(which: int) -> Array:
		var both := []
		for bought in [false, true]:
			var sea := Waters.new()
			sea.open(2)
			sea.silver = 20
			var purse: int = sea.ship_purse()
			if bought:
				check(sea.fit_room(which), "room %d can be built" % which)
				check(purse - sea.ship_purse() == sea.price(int(sea.data["rooms"][which]["cost"])), "room %d costs what it says" % which)
				check(not sea.fit_room(which), "room %d is only paid for once" % which)
			both.append(sea)
		return both
	# The cabin's lamp: one more health in a boarding fight.
	var health := []
	for sea in pair.call(0):
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		sea.boarding = true
		sea.capture = "fleet"
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		health.append(play.board.vigour)
		await leave_window(play)
	check(health[1] == health[0] + 1, "the lamp gives one more health aboard: %s" % [health])
	# The chart rail: a storm pushes you less.
	var pushed := []
	for sea in pair.call(1):
		sea.boat = Waters.point(sea.data["storms"][0]["at"])
		var from: Vector2 = sea.boat
		for i in 60: sea.steer(1.0 / 60.0, 0.0, 0.0)
		pushed.append(sea.boat.distance_to(from))
	check(pushed[1] > 0.0 and pushed[1] < pushed[0] * 0.6, "the rail halves a storm's push: %s" % [pushed])
	# The braces: two more health, now and at the most.
	var hold: Array = pair.call(2)
	check(hold[1].hull == hold[0].hull + 2 and hold[1].max_hull == hold[0].max_hull + 2, "the braces give the ship two more health")
	# The galley: landing repairs one.
	var landed := []
	for sea in pair.call(3):
		sea.port = -1
		sea.boat = sea.harbours[0]
		sea.hull = 3
		check(sea.arrive(0), "landed")
		landed.append(sea.hull)
	check(landed == [3, 4], "hot food repairs one on landing: %s" % [landed])
	# The bunks: the guns are ready sooner.
	var wait := []
	for sea in pair.call(4):
		sea.begin("fleet")
		sea.boat = sea.target + Vector2(12, 0)
		sea.yaw = PI
		sea.guns_wait = 0.0
		check(sea.fire(sea.aim_side()), "fired")
		wait.append(sea.guns_wait)
	check(wait[1] > 0.0 and wait[1] < wait[0] * 0.9, "more hands reload faster: %s" % [wait])
	# The pump: rough water can't hurt a fast ship.
	var dry := []
	for sea in pair.call(5):
		sea.boat = Vector2(23, -73)
		sea.speed = 7.0
		sea.wave_wait = 3.98
		var before: int = sea.hull
		sea.steer(0.04, 0.0, 1.0)
		dry.append(before - sea.hull)
	check(dry == [1, 0], "the pump keeps a wave from costing health: %s" % [dry])
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Losing a boarding brings the choice straight back. The card says you lost; nothing half hidden behind it does.
func test_salt_a_lost_boarding_is_told_on_the_card() -> void:
	for big in [1, 3]:
		root.get_node("Settings").set_value("text_size", big)
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		var sea := Waters.new()
		sea.open(2)
		sea.port = -1
		sea.boarding = true
		sea.capture = "fleet"
		sea.board_state = {"state": duel_with("hunter", 0).snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		play.board.step = "challenge"
		play._board_done()
		for tick in 400:
			if play.curtain <= 0.0: break
			play._physics_process(1.0 / 60.0)
		for i in 4: await process_frame
		for visit in ["fresh", "a while later", "reopened"]:
			if visit == "a while later":
				play.logbook.line_left = 0.0
				play._update()
			elif visit == "reopened":
				play._save()
				await leave_window(play)
				play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
				play.set_physics_process(false)
				for i in 4: await process_frame
			var at := "text %d, %s: " % [big, visit]
			check(play.panel != null and play.logbook.capture == "fleet", at + "the choice is back up")
			if play.panel == null: continue
			var said := ""
			for words in play.panel.column.find_children("*", "Label", true, false): said += words.text + "\n"
			check(said.count("You lost the sword fight") == 1, at + "the card says you lost, once: " + said)
			check(play.panel.column.find_children("*", "Button", true, false).size() == 3, at + "with all three choices")
			var card: Rect2 = play.panel.get_global_rect()
			for words: Label in [play.task, play.aside]:
				check(words.text == "" or not card.intersects(words.get_global_rect()), at + "the card covers no message: " + words.text)
			if big == 1: check(not play.panel.scroll.get_v_scroll_bar().visible, at + "and it all fits without scrolling")
		await leave_window(play)
	root.get_node("Settings").set_value("text_size", 1)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## The last duel's ending does the same, won or lost.
func test_salt_the_last_duels_ending_clears_the_screen() -> void:
	for won in [true, false]:
		var tale := LastWatch.new()
		tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
		tale.pick("steel")
		for action in ["set_receipt", "take_guard"]:
			tale.foot = tale.marker()
			tale.interact(action)
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		keep(WATCH_SAVE, tale.snapshot())
		var play = await in_window("res://scenes/pirate/finale.tscn", Vector2i(1280, 720))
		play.set_physics_process(false)
		for tick in 60: play._physics_process(1.0 / 60.0)
		var before: String = JSON.stringify(play.story.snapshot())
		play._let_down(won)
		check(play.curtain > 0.0, "the ending plays")
		for pad: Button in [play.guard, play.dodge, play.cut, play.tricks]: check(put_away(pad), "%s is off and says nothing" % pad.text)
		check(play.status.text.ends_with(" 0"), "whoever fell reads 0: " + play.status.text)
		# What a player sees is the hearts: none left for whoever fell, and the other side as it was.
		var hearts: Control = play.score
		check(hearts.is_visible_in_tree() and not play.status.is_visible_in_tree(), "the hearts are what's on screen")
		check((hearts.them[1] if won else hearts.you[1]) == 0 and (hearts.you[1] if won else hearts.them[1]) > 0, "the hearts say who fell: %s %s" % [hearts.you, hearts.them])
		check(hearts.you[2] == 6 and hearts.them[2] == int(play.story.duel.rival_profile()["vigour"]), "out of as many as there were: %s %s" % [hearts.you, hearts.them])
		for tick in 20: play._physics_process(1.0 / 60.0)
		check(play.curtain > 0.0 and (hearts.them[1] if won else hearts.you[1]) == 0, "and they stay that way while it plays")
		check(JSON.stringify(play.story.snapshot()) == before, "only the screen changed")
		await leave_window(play)
	for path in [VOYAGE_SAVE, WATCH_SAVE]: keep(path, {})


## He brought his tea, and it stays level through his own cuts.
func test_salt_the_commodore_keeps_his_tea_level() -> void:
	var who: Node3D = (load("res://scenes/salt/figure.tscn") as PackedScene).instantiate()
	who.look = "commodore"
	root.add_child(who)
	var hand: int = who.sk.find_bone("hand_l")
	var level: Vector3 = who._cup["hand"].inverse() * Vector3.UP
	var worst := 1.0
	who.duelling = true
	for beat in 90:
		who.wind_up(beat > 45, 0.6 - 0.6 * (beat % 45) / 45.0, 0.6)
		who._process(1.0 / 60.0)
		worst = minf(worst, (who.sk.get_bone_global_pose(hand).basis.orthonormalized() * level).dot(Vector3.UP))
	check(worst > 0.98, "the cup never tips (%.2f)" % worst)
	who.free()


## The carved quay and deck have edges. A save from outside them opens on the planks, not in the sea.
func test_salt_old_saves_open_on_the_carved_places() -> void:
	for spot in [["brief", [10.9, -12.8]], ["brief", [-10.9, 12.9]], ["answer", [4.1, -10.0]], ["answer", [-4.1, 10.0]]]:
		var v = Sword.new()
		v.create(1, 3, [1, 1, 1, 0, 0, 0], 5)
		v.step = spot[0]
		var raw: Dictionary = v.snapshot()
		raw["world_position"] = spot[1]
		raw["active_scene"] = "spine"
		var f := preload("res://scripts/save_game.gd").new()
		f.path = "user://pirate_voyage_v1.json"
		f.write(raw)
		f.free()
		var got: Array = await stage("res://scenes/pirate/spine.tscn", Vector2i(1280, 720))
		var at: Vector3 = got[1].hero.position
		var deck: bool = spot[0] == "answer"
		check(got[1].voyage.step == spot[0], "%s save still opens at its step" % spot[0])
		check(absf(at.x) <= (3.95 if deck else 6.65) and at.z >= (-9.65 if deck else -6.05), "%s %s stands on the planks, at %s" % [spot[0], spot[1], at])
		check(got[1].hero.position.distance_to(got[1].mark_position) < 20.0, "and can walk to the mark")
		await strike(got[0])


## Sailing back to Tinwake Cut puts you on the same carved quay, so it has the same edges as chapter one.
func test_salt_coming_back_to_the_first_port_stays_on_the_planks() -> void:
	var room: Array = load("res://scripts/pirate_assets.gd").catalog()["voyage"]["world"]["port_walk"]
	var wide := float(room[0][1])
	for spot in [Vector2(7.7, -8.8), Vector2(-7.7, -8.8), Vector2(7.7, 6.4), Vector2(-7.7, 2.0)]:
		var sea := Waters.new()
		sea.open(0)
		sea.port = 0
		sea.foot = spot                    # where the older, wider shore let you save
		var raw: Dictionary = sea.snapshot()
		check(raw["foot"] == [spot.x, spot.y], "the old save holds %s" % spot)
		var back := Waters.new()
		check(back.restore(raw), "and it opens")
		check(absf(back.foot.x) <= wide and back.foot.y >= float(room[0][0]), "standing on the quay, at %s" % back.foot)
		for push in [Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0), Vector2(-1, 1)]:
			for step in 120: back.walk(0.05, push)
			check(absf(back.foot.x) <= wide + 0.001 and back.foot.y >= float(room[0][0]) - 0.001, "and can't be walked off it: %s" % back.foot)
		for goal in [back.marker(), Vector2(0, 4.9)]:
			for step in 240: back.walk(0.05, (goal - back.foot) * 4.0)
			check(back.in_reach(goal), "the mark and the gangplank are both in reach: %s" % goal)
	# The plain shores keep the room they had.
	var far := Waters.new()
	far.open(0)
	far.port = 1
	for step in 200: far.walk(0.05, Vector2(1, -1).normalized())
	check(far.foot.is_equal_approx(Vector2(7.7, -8.8)), "Knucklemere is as wide as before: %s" % far.foot)


## A phone unpacks plain pictures to four bytes a dot. The carved set stays squeezed in video memory.
func test_salt_carved_pictures_stay_small_in_memory() -> void:
	var Look = load("res://scripts/salt/look.gd")
	for set_name in ["hi", "lo"]:
		Look.force = set_name
		var total := 0
		for path: String in _files("res://assets/salt/" + set_name, [".png.import"]):
			var cfg := ConfigFile.new()
			cfg.load(path)
			check(int(cfg.get_value("params", "compress/mode", 0)) in [2, 4], "%s is squeezed in video memory" % path)
			var picture: Texture2D = Look.piece(path.get_file().trim_suffix(".import"))
			total += int(picture.get_width() * picture.get_height() * 4.0 / 3.0)
			check(Look.piece(path.get_file().trim_suffix(".import")) == picture, "%s isn't opened twice in a row" % path)
		check(Look.kept_bytes() <= Look.BUDGET, "going everywhere keeps %d MB of the %s set's %d open" % [Look.kept_bytes() / 1_000_000, set_name, total / 1_000_000])
		if set_name == "hi": check(total > Look.BUDGET, "and the full set is big enough to try it")
	Look.force = ""


## Texture imports are explicit: colour maps are sRGB and never normal maps; only *_n / *_normal
## files may be normal maps. (Godot's "detect" setting can flip a colour map to a normal map.)
func test_texture_imports_explicit() -> void:
	for path: String in _files("res://assets", [".png.import", ".jpg.import", ".jpeg.import", ".webp.import"]):
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			continue
		var base: String = path.get_file().get_basename().get_basename()
		var is_normal: bool = base.ends_with("_n") or base.ends_with("_normal")
		var nm: int = cfg.get_value("params", "compress/normal_map", 0)
		check(nm == (1 if is_normal else 2), "%s normal_map is %s (set it, don't detect)" % [path, "on" if is_normal else "off"])


func _files(dir: String, ends: Array) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		for e in ends:
			if f.ends_with(e):
				out.append(dir + "/" + f)
	for sub in d.get_directories():
		out.append_array(_files(dir + "/" + sub, ends))
	return out


## Phone textures: 3D textures import as ETC2/ASTC (the VRAM formats Android phones read directly).
func test_mobile_texture_compression() -> void:
	check(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false),
		"ETC2/ASTC texture compression is on for phones")


## Atlases: a sheet + json made by tools/pack_atlas.py hands back the right piece.
func test_atlas_regions() -> void:
	var Atlas = preload("res://scripts/atlas.gd")
	var t: AtlasTexture = Atlas.tex("res://tests/fixtures/atlas_demo", "coin")
	check(t != null and t.region == Rect2(26, 0, 16, 16), "coin region read from the json")
	if t != null:
		var c := t.atlas.get_image().get_pixel(26 + 8, 8)
		check(c.r > 0.85 and c.g > 0.7 and c.b < 0.3, "coin pixel is gold (%s)" % c)
	check(Atlas.names("res://tests/fixtures/atlas_demo").size() == 3, "three images in the sheet")
	check(Atlas.tex("res://tests/fixtures/atlas_demo", "coin") == t, "atlas pieces are cached")


## Quality tiers: LOW sets low graphics + a smaller 3D render, HIGH undoes it, the pick is saved.
func test_quality_tiers() -> void:
	var Q = preload("res://scripts/quality.gd")
	var st: Node = root.get_node_or_null("Settings")
	check(st != null, "Settings autoload present")
	if st == null:
		return
	Q.apply(self, 0)
	check(st.get_value("low_graphics") == true and st.get_value("tier") == 0 and is_equal_approx(root.scaling_3d_scale, 0.7), "LOW applies")
	check(root.mesh_lod_threshold > 1.0, "LOW lets models go simple sooner")
	Q.apply(self, 2)
	check(st.get_value("low_graphics") == false and st.get_value("tier") == 2 and is_equal_approx(root.scaling_3d_scale, 1.0), "HIGH applies")
	check(is_equal_approx(root.mesh_lod_threshold, 1.0), "HIGH draws them as carved")
	check(Q.NAMES.size() == 3 and Q.SCALE.size() == 3 and Q.LOD.size() == 3, "three tiers")


## Each build carries one set of the look and leaves the other out, so nothing a phone can be set to may
## ask for the set it doesn't have. LOW draws the full set the cheap way instead.
func test_salt_each_build_carries_one_set() -> void:
	var Look = load("res://scripts/salt/look.gd")
	var Q = load("res://scripts/quality.gd")
	for tier in 3:
		Q.apply(self, tier)
		check(Look.tier() == "hi", "a phone on %s uses the full set, the only one it has" % Q.NAMES[tier])
		check(Look.light() == (tier == 0), "only LOW is drawn the cheap way (%s)" % Q.NAMES[tier])
	Q.apply(self, 0)
	check(Look.paint("captain_body").shader == Look.LIGHT, "LOW wears the light paint")
	Q.apply(self, 2)
	check(Look.paint("captain_body").shader == Look.FULL, "HIGH wears the full paint")
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "the export settings open")
	var left_out := {"Android": "lo", "Web": "hi"}
	for i in 2:
		var named: String = presets.get_value("preset.%d" % i, "name")
		var skipped: String = presets.get_value("preset.%d" % i, "exclude_filter")
		for set_name in ["hi", "lo"]:
			check(("assets/salt/%s/*" % set_name in skipped) == (left_out[named] == set_name), "%s %s the %s set" % [named, "leaves out" if left_out[named] == set_name else "carries", set_name])


## The rulebook stays split: every standards/ file is listed in the GROK_STANDARDS.md index,
## every link in the index exists, and no topic file grows past 60 lines (load only what you need).
func test_standards_index() -> void:
	var index := FileAccess.get_file_as_string("res://GROK_STANDARDS.md")
	check(index.length() > 0, "GROK_STANDARDS.md index exists")
	var d := DirAccess.open("res://standards")
	check(d != null, "standards/ folder exists")
	if d == null:
		return
	var count := 0
	for f in d.get_files():
		if not f.ends_with(".md"):
			continue
		count += 1
		check(("standards/" + f) in index, f + " is listed in the index")
		var lines := FileAccess.get_file_as_string("res://standards/" + f).split("\n").size()
		check(lines <= 60, "%s is short (%d lines)" % [f, lines])
	check(count >= 10, "topic files present")
	for m in RegEx.create_from_string("\\((standards/[^)]+)\\)").search_all(index):
		check(FileAccess.file_exists("res://" + m.get_string(1)), m.get_string(1) + " exists")


## Your own music: GAME MUSIC off mutes only the Music bus; sound effects keep playing. On iPhone
## the game mixes with other apps' audio. (Android: Godot never grabs audio focus, so Spotify etc.
## keep playing; never add a plugin that does.)
func test_play_your_own_music() -> void:
	var s: Node = root.get_node("Settings")
	var music := AudioServer.get_bus_index("Music")
	var sfx := AudioServer.get_bus_index("SFX")
	s.set_value("game_music", false)
	check(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(sfx), "GAME MUSIC off mutes music only")
	s.set_value("game_music", true)
	check(not AudioServer.is_bus_mute(music), "GAME MUSIC on brings it back")
	check(ProjectSettings.get_setting("audio/general/ios/mix_with_others", false), "iPhone mixes with other apps' music")


## Battery saver: paused/menu/idle = 30 fps, background = 5 fps + low-processor, play = full speed.
func test_battery_saver_states() -> void:
	var b: Node = root.get_node("Battery")
	b.set_state("saver")
	check(Engine.max_fps == 30, "saver caps at 30 fps")
	b.set_state("background")
	check(Engine.max_fps == 5 and OS.low_processor_usage_mode, "background drops to 5 fps, low-processor mode")
	b.set_state("play")
	check(Engine.max_fps == 60 and not OS.low_processor_usage_mode, "play is full speed")


## 7. Coach hints are short (no text walls).
func test_coach_hints_short() -> void:
	var re := RegEx.create_from_string('Coach\\.teach\\([^,]+,\\s*"[^"]+",\\s*"([^"]+)"')
	for f in ["res://scripts/character_test.gd", "res://scripts/game.gd"]:
		if not FileAccess.file_exists(f):
			continue
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			check(m.get_string(1).split(" ", false).size() <= 4, "hint '%s' is 4 words or fewer" % m.get_string(1))


func test_tune_saves_applies_and_reports() -> void:
	var Tune = preload("res://scripts/tune_panel.gd")
	var feel: Node = root.get_node("Feel")
	var dm: Node = root.get_node("DebugMenu")
	Tune.clear()
	check(feel.is_in_group("tunable") and "feel" in Tune.kinds(self), "Feel is tunable")
	check(dm.tune_defaults.get("feel.shake_scale") == 1.0, "code value remembered")
	Tune.save_value("feel", "shake_scale", 2.0)
	feel.shake_scale = 1.0
	Tune.apply(feel)
	check(is_equal_approx(feel.shake_scale, 2.0), "saved value applied")
	var lines: PackedStringArray = Tune.changed_lines(self, dm.tune_defaults)
	check("feel.shake_scale = 2.0 (code 1.0)" in lines, "changed value reported: %s" % [lines])
	check("labels=tuning" in Tune.share_url("x"), "share link files a tuning issue")
	Tune.clear()
	feel.shake_scale = 1.0
	check(Tune.saved("feel", "shake_scale") == null, "reset clears saved values")


## Real audio: a converted clip (.ogg/.mp3 from tools/audio_intake.py) beats the placeholder .wav of
## the same name, a missing name is silent, and music_* clips loop without touching their .import.
func test_audio_prefers_real_clips() -> void:
	var a: Node = root.get_node("Audio")
	var dir := "res://tests/fixtures/audio/"
	check(a.find_clip("pick", dir) == dir + "pick.ogg", "ogg beats the placeholder wav")
	check(a.find_clip("only", dir) == dir + "only.wav", "wav still plays when it's all there is")
	check(a.find_clip("nope", dir) == "", "a missing sound resolves to nothing")
	var m: AudioStream = a.load_clip("music_pick", dir)
	check(m is AudioStreamOggVorbis and m.loop, "music_* ogg loops")
	var s: AudioStream = a.load_clip("pick", dir)
	check(s is AudioStreamOggVorbis and not s.loop, "sound effects don't loop")
	a.sfx("no_such_sound")
	check(a.missing.has("no_such_sound"), "a sound with no clip is remembered as missing (autoplay AUDIO PASS)")
	a.step("lava")
	check(not a.missing.has("step_lava"), "an unknown footstep surface falls back to stone, not missing")
	a.missing.clear()


func test_pirate_spine_twenty_seeds() -> void:
	var model = load("res://scripts/pirate/voyage.gd")
	if model == null:
		check(false, "the voyage rules must be available")
		return
	for seed_number in range(1, 21):
		var game = model.new()
		check(game.create((seed_number - 1) % 5, (seed_number - 1) % 7, [1, 0, 1, 0, 1, 0], seed_number), "valid creator")
		check(game.act("brief"), "speak to the harbour keeper")
		check(game.preview().get("target", 0) == 10, "displayed target before roll")
		var saved := JSON.stringify(game.snapshot())
		var echo = model.new()
		check(echo.restore(JSON.parse_string(saved)), "resume before dice")
		var a: Dictionary = game.roll()
		var b: Dictionary = echo.roll()
		check(a == b and a.get("dice", []).size() == 2, "same dice after reload")
		check(game.roll().is_empty(), "no reroll")
		check(game.act("challenge"), "negotiate or pay stated cost, then choose to fight")
		duel_out(game, 1.1)
		check(game.step == "charter", "win via the real-time sword rules")
		for action in ["charter", "cast_off", "answer", "credits"]:
			check(game.act(action), "reachable campaign step: " + action)
		check(game.step == "credits", "reach credits on seed %d" % seed_number)
		check(game.bounty == 1000, "whole reputation arc")
	print("PIRATE SPINE: tried 20 creator-to-credits seeds")


func test_pirate_dice_target_is_inclusive() -> void:
	var model = load("res://scripts/pirate/voyage.gd")
	if model == null:
		check(false, "the voyage rules must be available")
		return
	check(model.winning_pairs(7, 0) == 21, "2d6 >= 7: 21 of 36 ordered pairs")
	check(model.winning_pairs(12, 0) == 1, "exact target counts")
	check(model.winning_pairs(13, 0) == 0, "over the maximum never passes")
	check(model.winning_pairs(2, 0) == 36, "minimum always passes")


func test_pirate_m2_honest_visible_dice() -> void:
	var rules = load("res://scripts/pirate/voyage.gd")
	var game = rules.new()
	check(game.create(2,0,[0,0,0,3,0,0],218),"create M2 seed")
	if not game.has_method("trial_preview"):
		check(false,"M2 check profiles and shared live sampler missing")
		return
	for kind in ["talk","sneak","climb","fight"]:
		for mate_active in [false,true]:
			var preview: Dictionary = game.trial_preview(kind, mate_active)
			check(preview.size() >= 5,"show target stat, crew and cost")
			var won := 0
			var counted := 0
			var rng := RandomNumberGenerator.new()
			rng.seed = 2153 + int(mate_active)
			for i in 10000:
				var rolled: Dictionary = rules.sample_check(preview,rng)
				if rolled["passed"]:
					won += 1
				if rolled["total"] >= preview["target"]:
					counted += 1
			var actual := won / 10000.0
			var shown := float(preview["pairs"]) / 36.0
			check(won == counted and absf(actual-shown) < 0.025,"honest %s with optional mate: %.3f vs %.3f" % [kind,actual,shown])
			print("PIRATE DICE %s mate=%s: %d/10000, shown %.3f" % [kind,mate_active,won,shown])


func test_pirate_m2_realtime_combat_choices() -> void:
	var rules = load("res://scripts/pirate/voyage.gd")
	if not rules.new().has_method("parry"):
		check(false,"M2 realtime sword actions missing")
		return
	for role in 7:
		var game = rules.new()
		check(game.create(2,role,[0,0,0,3,0,0],1248+role),"creator produces class")
		game.act("brief")
		game.roll()
		game.act("challenge")
		var variety: Array = game.role_profile()["tricks"]
		check(variety.size()==3,"three named class tricks")
		for j in 3:
			var preview: Dictionary = game.trick_preview(j)
			check(preview.has("target") and preview.has("cost"),"trick shows its risk before rolling")
		game.fight_tick(0.06,1.0)
		check(not game.parry(),"early parry cannot null the coming hit")
		for i in 23:
			if game.sword_telegraph(): break
			game.fight_tick(0.06,1.0)
		check(game.sword_telegraph() and game.parry(),"timed parry")
		for i in 12:
			game.fight_tick(0.06,1.0)
		check(game.vigour == 6,"parry prevented damage")
		var start: float = game.dodge()
		check(start>0.0 and game.dodge()==0.0,"dodge has cooldown")
		duel_out(game)
		check(game.step=="charter","%s can fight through to win" % game.data["classes"][role])


func test_pirate_m2_each_class_trick_uses_the_preview() -> void:
	var rules = load("res://scripts/pirate/voyage.gd")
	for role in 7:
		for trick in 4:
			var game = rules.new()
			game.create(role%5,role,[1,1,0,0,1,0],5433+role*4+trick)
			game.act("brief")
			game.roll()
			game.act("challenge")
			var before: Dictionary = game.trick_preview(trick)
			var mirror := RandomNumberGenerator.new()
			mirror.state = game.rng.state
			var predicted: Dictionary = rules.sample_check(before,mirror)
			var result: Dictionary = game.use_trick(trick)
			check(result["dice"] == predicted["dice"] and result["passed"] == predicted["passed"] and result["target"]==before["target"],
				"class %d trick %d uses disclosed rule and real dice" % [role,trick])
			check(game.use_trick(trick).is_empty(),"spent trick can't hear a second roll")


func test_pirate_m3_chapter_routes() -> void:
	var script = load("res://scripts/pirate/nearwater_rules.gd")
	if script == null:
		check(false,"Nearwater playable chapter rules are missing")
		return
	for role in 7:
		var trip = script.new()
		trip.open(role)
		check(trip.arrive(0),"home port opens")
		check(trip.cast_off(),"leave home waters")
		check(not trip.arrive(3),"islands can't be reached remotely")
		for land in [1,2,3]:
			var point: Vector2 = trip.harbours[land]
			# The phone and bot use the same throttle, rudder, broadside and walking code.
			for tick in 2700:
				var diff: Vector2 = point-trip.boat
				if diff.length()<2.8 and trip.battle=="": break
				if trip.capture != "":
					trip.resolve_capture("rob")
				elif trip.battle != "":
					Bot.battle_tick(trip,1.0/60.0)
				else:
					var head := atan2(diff.x,diff.y)
					var err := wrapf(head-trip.yaw,-PI,PI)
					trip.steer(1.0/60.0,clampf(err*2.0,-1,1),1.0 if absf(err)<0.48 else 0.0)
			check(trip.arrive(land),"land island %d for class %d" % [land,role])
			check(not trip.story(2,"share"),"cannot jump the centre beat")
			for beat in 3:
				for tick in 180:
					var delta: Vector2 = trip.marker()-trip.foot
					if delta.length()<0.8: break
					trip.walk(1.0/60.0,delta.normalized())
				check(trip.story(beat,["hear","find","share"][beat]),"play physically to story %d:%d" % [land,beat])
			if land==2:
				check(trip.upgrade_hold(),"fit a real barrellined hold")
			if land==3:
				for tick in 180:
					var delta: Vector2 = trip.marker()-trip.foot
					if delta.length()<0.8: break
					trip.walk(1.0/60.0,delta.normalized())
				check(trip.dig(),"solve the parchment and recover a cache")
			if land<3:
				check(trip.cast_off(),"leave cleared island")
		check(trip.complete(),"all four landed, sea encounters and first arcs")
		var other = script.new()
		check(other.restore(JSON.parse_string(JSON.stringify(trip.snapshot()))),"region resume after kill")
		check(other.complete() and other.reputation==trip.reputation,"choices and cargo persisted")


func test_pirate_m4_ship_decisions_and_cures() -> void:
	var seas = load("res://scripts/pirate/nearwater_rules.gd")
	var s = seas.new()
	if not s.has_method("resolve_capture"):
		check(false,"M4 ship decisions missing")
		return
	for method in ["sink","rob","board"]:
		var voyage=seas.new()
		voyage.open(0)
		voyage.begin("fleet")
		voyage.boat=voyage.target+Vector2(12,0)
		voyage.yaw=PI
		check(voyage.aim_side()=="port","side-relative firing check")
		check(voyage.fire("port"),"broadside aligns")
		for tick in 1800:
			if voyage.battle.is_empty(): break
			Bot.battle_tick(voyage,1.0/60.0)
		check(voyage.capture=="fleet","crippled ship waits on a player choice")
		check(not voyage.fleet_done,"no automatic capture reward before choice")
		check(voyage.resolve_capture(method),"resolve crippled vessel via "+method)
		if method=="board":
			check(not voyage.fleet_done and voyage.boarding,"boarding cannot award a ship without the deck fight")
			check(not voyage.end_boarding(false) and not voyage.fleet_done,"losing a boarding doesn't award loot")
			check(voyage.resolve_capture("board"),"re-attempt damaged vessel")
			check(voyage.end_boarding(true),"actual combat result can resolve")
		check(voyage.fleet_done,"first route opens after valid disposition")
	for curse in ["ebb_thread","glass_debt","wake_shadow"]:
		var v=seas.new()
		v.open(2)
		check(v.accept_contract(curse),"accept curse challenge")
		check(not v.cleanse(),"can't break a curse far from its mark")
		v.boat=v.cleanse_point()
		v.yaw=PI
		check(v.cleanse() and v.curse.is_empty(),"break cursed state at actual mark")
		var copy=seas.new()
		check(copy.restore(JSON.parse_string(JSON.stringify(v.snapshot()))) and copy.cure_done.has(curse),"cure persists")
	s.open(3)
	s.silver=70
	check(not s.buy_hull(1), "cannot buy a hull at sea")
	check(s.arrive(0),"refit at a dock")
	check(s.buy_hull(1) and s.buy_hull(2) and s.owns_hulls.size()==3,"three hulls purchasable and swappable with winnings")
	for i in 6:
		check(s.fit_room(i),"six legitimate room upgrades")
	check(s.upgrades.size()==6,"all room upgrades recorded")


func test_pirate_m4_weather_and_treasure() -> void:
	var seas=load("res://scripts/pirate/nearwater_rules.gd")
	var wave=seas.new()
	wave.open(0)
	wave.boat=Vector2(23,-73)
	wave.speed=7
	wave.wave_wait=3.98
	wave.steer(0.04,0,1)
	check(wave.hull==7,"high speed near swell splits a plank")
	wave.silver=4
	check(wave.fit_room(5),"pump fits")
	wave.wave_wait=3.98
	wave.steer(0.04,0,1)
	check(wave.hull==7 and wave.ship_purse()==1,"bilge pump protects while preserving recorded earnings")
	for pattern in ["bell_scrap","brine_packet","candle_deed"]:
		var s=seas.new()
		s.open(0)
		check(s.accept_contract(pattern),"take original lead at port")
		s.boat=s.hunt_point()
		s.speed=2.0
		check(not s.recover_hunt(),"moving ship can't pick up clue")
		s.speed=0.0
		match pattern:
			"bell_scrap":
				s.yaw=0
				check(not s.recover_hunt(),"wrong heading must not claim cache")
				s.yaw=PI
			"brine_packet":
				s.tide=12.0
				check(not s.recover_hunt(),"high tide rejects")
				s.tide=2.0
			"candle_deed":
				check(s.recover_hunt() and s.silver==0,"first mark reveals clue, not reward")
				var cold=seas.new()
				check(cold.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and cold.clue_rubbed,"rubbing survives cold resume")
				s=cold
				s.boat=s.hunt_point()
		check(s.recover_hunt() and s.silver>=7 and not s.recover_hunt(),"solve distinct clue and receive reward only once")
	var coil=seas.new()
	coil.open(0)
	coil.begin("coil")
	coil.boat=coil.target+Vector2(8,0)
	coil.yaw=PI
	check(coil.fire("port"),"coil initial side takes damage")
	coil.guns_wait=0.0
	var hardened:int=coil.battle_hp
	check(not coil.fire("port") and coil.battle_hp==hardened,"same side recoils after shell hardens")
	coil.yaw=0
	coil.guns_wait=0
	check(coil.fire("starboard") and coil.battle_hp==hardened-1,"opposite side damages")
	var migration: Dictionary=coil.snapshot()
	migration["nearwater"]=1
	for name in ["capture","board_state","room_foot","paid","wave_wait"]: migration.erase(name)
	var legacy=seas.new()
	check(legacy.restore(migration) and legacy.room==-1 and legacy.paid==0,"old Nearwater saves migrate with no fabricated purchasing")


func test_pirate_tide_witch_storm_rite() -> void:
	var seas=load("res://scripts/pirate/nearwater_rules.gd")
	var who=seas.new()
	who.open(3)
	check(not who.knot_tide(),"a still harbour is not a storm")
	who.boat=Vector2(-20,-31)
	who.speed=6.0
	check(not who.knot_tide(),"don't cast the rite full sail")
	who.speed=0.0
	check(who.knot_tide(),"tide witch can still the storm under the ship")
	var before:Vector2=who.boat
	who.steer(0.05,0,0)
	check(who.boat.is_equal_approx(before) and not who.knot_tide(),"a finite rite stops wind drift and can't be recast in the same storm")
	var cold=seas.new()
	check(cold.restore(JSON.parse_string(JSON.stringify(who.snapshot()))) and cold.calm_debt,"resume can't refresh same storm rite")
	var other=seas.new()
	other.open(0)
	other.boat=before
	check(not other.knot_tide(),"only Tide witch changes the sea directly")


func test_pirate_m5_open_chart_crew_and_hunters() -> void:
	var source=load("res://scripts/pirate/nearwater_rules.gd")
	var trip=source.new()
	trip.open(0)
	check(trip.harbours.size()==12,"M5 requires twelve actual arrival points")
	if not trip.has_method("travel_to"):
		check(false,"M5 explored-port travel missing")
		return
	check(not trip.travel_to(11),"never travel to an undiscovered port")
	check(trip.arrive(0),"onboard first harbor")
	check(not trip.route_lock(4).is_empty(),"far regions need genuine Nearwater clearance")
	var visited_marks:=0
	var crew_names:Array[String]=[]
	for island in range(1,12):
		check(trip.cast_off(),"cast off for port %d" % island)
		for tick in 3600:
			var goal:Vector2=trip.harbours[island]-trip.boat
			if goal.length()<2.7 and trip.battle=="" and trip.capture=="": break
			if trip.capture!="":
				trip.resolve_capture("rob")
			elif trip.battle!="":
				Bot.battle_tick(trip,1.0/60.0)
			else:
				var err:=wrapf(atan2(goal.x,goal.y)-trip.yaw,-PI,PI)
				trip.steer(1.0/60.0,clampf(err*2.0,-1,1),1.0 if absf(err)<0.48 else 0.0)
		var d:Dictionary=trip.port_data(island)
		check(trip.arrive(island),"actual sailing and docking at "+str(d["name"]))
		while trip.stories[island]<3:
			var beat:int=trip.stories[island]
			for tick in 200:
				var step:Vector2=trip.marker()-trip.foot
				if step.length()<0.55: break
				trip.walk(1.0/60.0,step.normalized())
			var choice:String="share" if beat==2 else ("find" if beat==1 else "hear")
			if beat==1 and island>=4:
				choice=str(d.get("sequence",["find"])[0])
				for extra in d.get("sequence",["find"]):
					if not trip.story(beat,extra): check(false,"could not complete named task "+str(d["name"])); break
			else:
				if not trip.story(beat,choice): check(false,"could not complete named scene "+str(d["name"])); break
			visited_marks+=1
		if island==2: check(trip.upgrade_hold(),"old physical brace placement remains")
		if island==3:
			for tick in 220:
				var step:Vector2=trip.marker()-trip.foot
				if step.length()<0.6: break
				trip.walk(1.0/60.0,step.normalized())
			check(trip.dig(),"old copper cache gates expansion")
		if not str(d.get("guest","")).is_empty(): crew_names.append(str(d["guest"]))
		# A captain who listens can keep the whole crew on either road.
		for upset in trip.quarrels.duplicate():
			if trip.can_hear_out(upset): check(trip.support_mate(upset,"crew"),"hear out "+str(upset))
	check(trip.world_complete(),"all two new regions and escalating actions clear")
	check(trip.visited.size()==12 and visited_marks>=33,"bot landed and walked every named new island")
	check(crew_names.size()==8 and trip.crew.size()==8,"full eight recruited by playing their stories")
	for name in crew_names:
		check(trip.choose_mate(name),"one active skilled mate")
		var description:Dictionary=trip.mate_profile(name)
		check(int(trip.mate_bonus(str(description["skill"])))>0,"shown eligible roll helper")
		check(trip.lose_mate(name,"release") and int(trip.mate_bonus(str(description["skill"])))==0,"each mate has a lasting physical departure")
		check(not trip.choose_mate(name),"departed mate can't help")
	var save:Dictionary=trip.snapshot()
	var cold=source.new()
	check(cold.restore(JSON.parse_string(JSON.stringify(save))) and cold.world_complete(),"far seas resume exactly")
	check(cold.travel_to(4) and cold.port==4,"chart returns only to known shores")


func test_pirate_m5_chart_declares_one_eligible_roll_and_cache() -> void:
	var Sea=load("res://scripts/pirate/nearwater_rules.gd")
	var trip=Sea.new()
	trip.open(0)
	if not trip.has_method("shore_facts"):
		check(false,"shore parley needs a displayed check before any dice")
		return
	# Focused already-visited state; the open-chart test walks this leg separately.
	trip.port=4
	trip.stories[4]=3
	trip.foot=Vector2(0,0)
	trip.crew.assign(["Eda Sill","Iven Chalk"])
	check(trip.choose_mate("Eda Sill"),"choose first eligible mate only")
	var stats:Array=[0,2,1,0,1,0]
	var before:Dictionary=trip.shore_facts(stats)
	check(not before.is_empty() and int(before["crew"])==1,"displayed bonus comes only from one eligible mate")
	check(int(before["pairs"])==Sea.winning_pairs(int(before["target"]),int(before["bonus"])+int(before["crew"])),"same honest 36 ordered pair odds")
	var result:Dictionary=trip.roll_shore(stats)
	check(result.get("dice",[]).size()==2 and int(result["target"])==int(before["target"]),"actual dice and original advertised target")
	check(trip.roll_shore(stats).is_empty(),"one optional shore check per port, cannot reroll")
	check(not trip.dig_far(),"never dig from the talk mark")
	trip.foot=Sea.point(trip.port_data(4)["dig"]["at"])
	var coins:int=trip.silver
	check(trip.dig_far() and trip.silver==coins+int(trip.port_data(4)["dig"]["reward"]),"physical dig gives exact reward")
	var resumed=Sea.new()
	check(resumed.restore(JSON.parse_string(JSON.stringify(trip.snapshot()))) and not resumed.dig_far() and resumed.roll_shore(stats).is_empty(),"cold resume cannot farm coins or reroll")


func test_pirate_m5_far_landmarks_are_drawn_scenes() -> void:
	var Art=load("res://scripts/pirate_assets.gd")
	var Sea=load("res://scripts/pirate/nearwater_rules.gd")
	var trip=Sea.new()
	var labels:Array[String]=[]
	for i in range(4,12):
		var shore:PackedScene=Art.asset("models",trip.port_data(i)["art"])
		check(shore!=null,"actual PackedScene for island "+str(i))
		if shore==null: continue
		var stage=shore.instantiate()
		root.add_child(stage)
		if not stage.has_node("ArrivalLandmark"):
			check(false,"no playable unique arrival landmark for "+str(trip.port_data(i)["name"]))
		else:
			var id:=str(stage.get_node("ArrivalLandmark").get_meta("name",""))
			check(not labels.has(id) and not id.is_empty(),"each far shore has a visibly distinct physical center")
			labels.append(id)
		stage.free()
	check(labels.size()==8,"all eight authored distinct 3D landmarks load")


func test_pirate_m6_actual_navy_results_and_six_endings() -> void:
	if not ResourceLoader.exists("res://scripts/pirate/finale_rules.gd"):
		check(false,"M6 lacks playable war paths and final credits")
		return
	var F=load("res://scripts/pirate/finale_rules.gd")
	var R=load("res://scripts/pirate/nearwater_rules.gd")
	var V=load("res://scripts/pirate/voyage.gd")
	var endings:Array[String]=[]
	var seen_war:Array[String]=[]
	for leaning in [3,-3]:
		for route in ["words","water","steel"]:
			var ready=R.new()
			ready.open(0)
			var hero=V.new()
			hero.create(0,0,[1,1,0,0,1,0],650+leaning)
			var story=F.new()
			check(not story.begin(ready,hero.snapshot()),"early opening cannot promise a pretend whole game")
			for port in 12:
				ready.visited.append(port)
				ready.stories[port]=3
			ready.port=11; ready.last_port=11; ready.fleet_done=true; ready.prize=true; ready.monster_done=true; ready.hold_upgraded=true
			ready.reputation=leaning; ready.bounty=925
			for watcher in ready.data["watch"]: ready.contracts_done.append(watcher)
			for sailor in ready.data["mates"]: ready.crew.append(sailor)
			check(ready.lose_mate("Tern Low","release"),"fate fixture is earned recorded departure")
			check(story.begin(ready,hero.snapshot()),"last watch opens only after all campaign flags")
			check(not story.review_credits() and story.final_id=="","can’t call a route or credits finished before the Navy outcome")
			check(story.pick(route),"distinct Navy route can be selected")
			for stage_i in story.storybook["routes"][route]["actions"].size():
				check(not story.interact("guess"),"an incorrect objective cannot advance")
				for frame in 240:
					var direction:Vector2=story.marker()-story.foot
					if direction.length()<0.45: break
					story.walk(1.0/60.0,direction.normalized())
				var action:String=story.storybook["routes"][route]["actions"][stage_i]
				check(story.interact(action),"play physical route objective "+action)
			if route=="steel":
				check(story.stage=="duel" and story.final_id=="","boardfight only starts here")
				var hand=Bot.Hand.new()
				for frame in 3600:
					story.fight_tick(1.0/60.0,1.1)
					if story.stage!="duel": break
					match hand.choose(story.duel,1.0/60.0):
						"parry": story.parry()
						"dodge": story.dodge()
						"cut": story.strike(1.1)
				check(story.stage=="ending","actual duel tied to ending")
			check(story.stage=="ending" and not story.navy_result.is_empty(),"completed legitimate Navy outcome")
			check(story.fates().size()==8 and str(story.fates().get("Tern Low","")).contains("leaves the ship"),"eight individual crew fates preserve actual departure")
			check(not endings.has(story.final_id),"six outcomes have different actual endings")
			endings.append(story.final_id)
			if not seen_war.has(story.navy_result): seen_war.append(story.navy_result)
			check(story.review_credits() and story.stage=="final_credits","standalone final credits marker")
			var resumed=F.new()
			check(resumed.restore(JSON.parse_string(JSON.stringify(story.snapshot()))) and resumed.final_id==story.final_id and resumed.stage=="final_credits","cold resume keeps real ending and credits marker")
	check(endings.size()==6 and seen_war.size()==3,"three actual war routes crossed with actual feared/loved reputation")


func test_pirate_m6_class_moments_are_exclusive_real_choices() -> void:
	var Sea=load("res://scripts/pirate/nearwater_rules.gd")
	var empty=Sea.new()
	if not empty.has_method("signature_facts"):
		check(false,"M6 signature choices not bound to the captain's class")
		return
	var names:Array[String]=[]
	for role in 7:
		var voyage=Sea.new()
		voyage.open(role)
		var other=Sea.new()
		other.open((role+1)%7)
		var events:Array=voyage.data["signatures"][role]
		check(events.size()>=5,"five original signature opportunities per role")
		var heard_effects: Array[String]=[]
		for moment:Dictionary in events:
			voyage.port=int(moment["port"])
			voyage.foot=Sea.point(moment["at"])
			var facts:Dictionary=voyage.signature_facts([0,2,1,2,1,0])
			other.port=voyage.port
			other.foot=voyage.foot
			check(other.signature_facts([0,2,1,2,1,0]).get("id","")!=moment["id"],"other class cannot resolve this story")
			check(facts.get("id","")==moment["id"] and not names.has(str(moment["name"])),"each named place-bound signature exists separately")
			if not facts.is_empty():
				var roll:Dictionary=voyage.roll_signature([0,2,1,2,1,0])
				check(roll.get("dice",[]).size()==2 and roll["target"]==facts["target"],"real honest two-dice check and advertised target")
				check(voyage.roll_signature([0,2,1,2,1,0]).is_empty(),"distinct event commits only once")
			names.append(str(moment["name"]))
			if not heard_effects.has(moment["effect"]): heard_effects.append(moment["effect"])
		check(heard_effects.size()>=3,"class meets genuinely different outcomes")
		var cold=Sea.new()
		check(cold.restore(JSON.parse_string(JSON.stringify(voyage.snapshot()))) and cold.signature_rolls.size()==events.size(),"class outcomes survive restore")
	check(names.size()==35,"7 x 5 originally written exclusive class opportunities")


func test_pirate_m7_real_campaign_twenty_seeds_plus_classes() -> void:
	if not ResourceLoader.exists("res://scripts/pirate/campaign_runner.gd"):
		check(false,"missing no-fixture creator to actual Navy and final-credits runner")
		return
	var Bot=load("res://scripts/pirate/campaign_runner.gd")
	var p=Bot.new()
	var results:Array=p.verify_full_campaign()
	check(results.size()==27,"exact twenty-seed set plus seven individual class routes")
	var outcomes:Array[String]=[]
	var roles:Array[int]=[]
	var starts:Array[int]=[]
	for row:Dictionary in results:
		check(row.get("ok",false),"real campaign did not finish: "+str(row))
		check(row.get("ports",[]).size()==12 and row.get("trace",[]).has("charter_earned") and row.get("trace",[]).has("last_watch"),"creator, prior swordfight, sea gates, twelve ports and Last Watch all played")
		check(row.get("marker","")=="three_waters_actual_navy_credits" and not row.get("navy","").is_empty() and not row.get("ending","").is_empty(),"reject thin credits, require actual Navy result and ending")
		var role:=int(row.get("class",-1))
		if not roles.has(role): roles.append(role)
		var origin:=int(row.get("origin",-1))
		if not starts.has(origin): starts.append(origin)
		var ending:=str(row.get("ending",""))
		if not outcomes.has(ending): outcomes.append(ending)
	check(roles.size()==7 and starts.size()==5 and outcomes.size()==6,"all seven classes, five origins and six endings covered across full campaigns")


func test_pirate_m7_origin_traits_change_actual_route_odds() -> void:
	var Sea=load("res://scripts/pirate/nearwater_rules.gd")
	var draft=Sea.new()
	if not draft.has_method("faction_reaction"):
		check(false,"origins must influence an actual group reaction, not just initial stats")
		return
	var observed:Array[String]=[]
	for role in 5:
		var voyage=Sea.new()
		voyage.open(0,role)
		var r:Dictionary=voyage.faction_reaction()
		for port in range(1,12):
			voyage.port=port
			r=voyage.faction_reaction()
			if not r.is_empty(): break
		check(not r.is_empty() and not observed.has(str(r.get("group",""))),"each of five unique origin histories changes a named group's treatment")
		if r.is_empty(): continue
		observed.append(str(r["group"]))
		voyage.foot=Vector2.ZERO
		var f:Dictionary=voyage.shore_facts([1,1,1,1,1,1])
		check(not f.is_empty() and f["origin_effect"]==int(r["delta"]) and f["pairs"]==Sea.winning_pairs(int(f["target"]),int(f["bonus"])+int(f["crew"])),"origin effect shown in the same true odds")
		var cold=Sea.new()
		check(cold.restore(JSON.parse_string(JSON.stringify(voyage.snapshot()))) and cold.origin_choice==role,"group identity survives cold restore")


func test_pirate_m7_active_data_slots_can_swap_each_type() -> void:
	var Art=load("res://scripts/pirate_assets.gd")
	var ready:=false
	for method in Art.get_script_method_list():
		if method["name"]=="picture": ready=true
	if not ready:
		check(false,"missing production swappable art and sound slots")
		return
	var c:Dictionary=Art.catalog()
	var original:=c.duplicate(true)
	var before=Art.asset("models","voyage_hero")
	c["models"]["voyage_hero"]="res://scenes/pirate/spine_marker.tscn"
	check(Art.asset("models","voyage_hero")!=before,"a model can be loaded from alternate data")
	for pair in [["textures","deck_chart_paper"],["icons","deck_chart_icon"],["portraits","Tern Low"]]:
		var card:TextureRect=Art.picture(pair[0],pair[1],Vector2(88,88))
		check(card.texture!=null,"active "+pair[0]+" draws with default source")
		var saved_path: String=card.texture.resource_path if card.texture!=null else ""
		c[pair[0]][pair[1]]="res://icon.svg"
		var next:TextureRect=Art.picture(pair[0],pair[1],Vector2(88,88))
		check(next.texture!=null and next.texture.resource_path!=saved_path,"real picture changes on data swap: "+pair[0])
		card.free(); next.free()
	var one:AudioStreamPlayer=Art.cue(root,"broadside")
	c["sounds"]["broadside"]="res://assets/audio/good.wav"
	var two:AudioStreamPlayer=Art.cue(root,"broadside")
	check(one!=null and two!=null and one.stream.resource_path!=two.stream.resource_path,"true audio playback slot has a different stream")
	if one!=null: one.free()
	if two!=null: two.free()
	c["dialogue"]["pirate_last_word"]="Local presentation swap proof."
	check(Art.line("pirate_last_word")=="Local presentation swap proof.","published line read through its data slot")
	c.clear()
	c.merge(original,true)

func test_salt_title_opening() -> void:
	check(not FileAccess.file_exists("res://scenes/intro.tscn"), "obsolete intro card removed")
	var boot := FileAccess.get_file_as_string("res://scripts/boot.gd")
	check("scenes/title.tscn" in boot and not "scenes/intro.tscn" in boot, "boot routes directly to title")
	var voyage = preload("res://scripts/pirate/spine.gd")
	voyage.clear_save()
	var title := load("res://scenes/title.tscn").instantiate() as Control
	root.add_child(title)
	await process_frame
	for label in ["NewGame", "Continue", "Settings"]:
		check(title.find_child(label, true, false) is Button, "title plank " + label)
	var menu := title.find_child("PlankMenu", true, false)
	check(menu != null and menu.get_child_count() == 3, "exactly three title planks")
	var resume := title.find_child("Continue", true, false) as Button
	check(resume != null and resume.disabled, "continue disabled without a voyage")
	check(title.find_child("Banner", true, false) != null, "approved banner overlay present")
	var diorama := title.find_child("Diorama", true, false)
	check(diorama is SubViewportContainer, "live diorama retained")
	if diorama != null:
		var ship := diorama.find_child("TitleShip", true, false)
		check(ship is Node3D, "title has the imported pack ship, not placeholder blocks")
		if ship is Node3D:
			var meshes := ship.find_children("*", "MeshInstance3D", true, false)
			check(meshes.size() > 0 and meshes[0].mesh is ArrayMesh, "title uses a real imported mesh")
			if not meshes.is_empty():
				check(meshes[0].material_override is ShaderMaterial, "ship has custom finish material")
		check(diorama.has_method("ship_screen_bounds"), "ship has projected composition proof")
		var first: Vector3 = diorama.camera.position
		await create_timer(0.1).timeout
		check(diorama.camera.position.distance_to(first) > 0.001, "live camera drift")
	if menu != null:
		(menu.get_node("Settings") as Button).pressed.emit()
		var report := false
		for button in title.find_children("*", "Button", true, false):
			if button.text == "REPORT A BUG": report = true
		check(report, "bug report remains reachable through Settings")
		# Let the 50ms click finish before the test process tears down audio.
		await create_timer(0.15).timeout
	title.queue_free()
	await process_frame
	var save := preload("res://scripts/save_game.gd").new()
	save.path = voyage.SAVE_PATH
	save.write({"class": 1, "origin": 2, "active_scene": "nearwater"})
	save.free()
	title = load("res://scenes/title.tscn").instantiate() as Control
	root.add_child(title)
	await process_frame
	resume = title.find_child("Continue", true, false) as Button
	check(resume != null and not resume.disabled, "continue enabled for persisted voyage")
	title.queue_free()
	await process_frame
	voyage.clear_save()


# ---- The six fixes from Claude's review of bf944e9 (PR #1, comment 7957230862) ----

const Sword = preload("res://scripts/pirate/voyage.gd")
const Waters = preload("res://scripts/pirate/nearwater_rules.gd")
const LastWatch = preload("res://scripts/pirate/finale_rules.gd")
const SafeFrame = preload("res://scripts/pirate/safe_frame.gd")
const VOYAGE_SAVE := "user://pirate_voyage_v1.json"
const SEA_SAVE := "user://pirate_nearwater_v1.json"
const WATCH_SAVE := "user://pirate_finale_v1.json"


func duel_with(style: String, role: int) -> RefCounted:
	var game := Sword.new()
	game.create(role % 5, role, [1, 1, 1, 0, 0, 0], 40 + role)
	game.step = "challenge"
	game.set_rival(style)
	game.act("challenge")
	return game


## A voyage with every shore done, one press from the Last Watch.
func finished_sea(name: int = 0, posted: int = 925) -> RefCounted:
	var sea := Waters.new()
	sea.open(0)
	for port in 12:
		sea.visited.append(port)
		sea.stories[port] = 3
	sea.port = 11
	sea.last_port = 11
	sea.fleet_done = true
	sea.monster_done = true
	sea.prize = true
	sea.hold_upgraded = true
	for id in sea.data["watch"]: sea.contracts_done.append(id)
	for who in sea.data["mates"]: sea.crew.append(who)
	sea.reputation = name
	sea.spoken_standing = sea.standing()
	for who in sea.crew: sea.joined[who] = name
	sea.bounty = posted
	return sea


func keep(path: String, state: Dictionary) -> void:
	var file := preload("res://scripts/save_game.gd").new()
	file.path = path
	file.write(state)
	file.free()


func kept(path: String) -> Dictionary:
	var file := preload("res://scripts/save_game.gd").new()
	file.path = path
	var state := file.read()
	file.free()
	return state


## Show a real scene on a canvas of this size. A headless window is 64x64, which proves nothing.
func stage(scene: String, canvas: Vector2i) -> Array:
	var screen := SubViewport.new()
	screen.size = canvas
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	var play: Node = load(scene).instantiate()
	screen.add_child(play)
	for i in 4: await process_frame
	return [screen, play]


func strike(screen: SubViewport) -> void:
	screen.queue_free()
	for i in 2: await process_frame


## The same scene on the root window, where a finger can reach it. Put it away with leave_window().
func in_window(scene: String, canvas: Vector2i) -> Node:
	root.size = canvas
	var play: Node = load(scene).instantiate()
	root.add_child(play)
	for i in 4: await process_frame
	return play


func leave_window(play: Node) -> void:
	play.queue_free()
	for i in 2: await process_frame
	root.size = Vector2i(64, 64)


## One finger, down and up, on the glass. It presses whatever is really on top there.
func finger(at: Vector2) -> void:
	for down in [true, false]: await thumb(1, at, down)


func steer(index: int, at: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = root.get_final_transform() * at
	Input.parse_input_event(drag)
	for i in 2: await process_frame


func thumb(index: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = root.get_final_transform() * at
	touch.pressed = down
	Input.parse_input_event(touch)
	for i in 2: await process_frame


func shown_buttons(from: Node) -> Array[Button]:
	var found: Array[Button] = []
	for b in from.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion(): found.append(b)
	return found


func shown_button(from: Node, prefix: String) -> Button:
	for b in shown_buttons(from):
		if b.text.begins_with(prefix): return b
	return null


func shown_text(from: Node) -> String:
	var words := PackedStringArray()
	for l in from.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and not l.is_queued_for_deletion(): words.append(l.text)
	return "\n".join(words)


func test_salt_name_changes_ports_prices_and_foes() -> void:
	# One save, three names: nothing else differs.
	var base: Dictionary = finished_sea().snapshot()
	base["shore_rolls"] = {}
	base["port"] = 4
	base["foot"] = [0, 0]
	var seen := {}
	for name in [-50, 0, 50]:
		var raw := base.duplicate(true)
		raw["rep"] = name
		var sea := Waters.new()
		check(sea.restore(raw), "restore the same save")
		seen[name] = {"parley": int(sea.shore_facts([1, 1, 1, 1, 1, 1])["target"]), "price": sea.price(7),
			"navy": sea.foe_plates("ledger_hunter"), "rival": sea.foe_plates("courier"), "rob": sea.rob_haul()}
	check(seen[50]["parley"] < seen[0]["parley"] and seen[0]["parley"] < seen[-50]["parley"], "a loved name talks easier, a feared one harder: %s" % seen)
	check(seen[50]["price"] < seen[0]["price"] and seen[0]["price"] < seen[-50]["price"], "ports change their prices: %s" % seen)
	check(seen[-50]["navy"] > seen[0]["navy"] and seen[0]["navy"] > seen[50]["navy"], "the navy sends more after a feared captain: %s" % seen)
	check(seen[-50]["rival"] < seen[0]["rival"] and seen[0]["rival"] < seen[50]["rival"], "rival crews fold for a feared captain: %s" % seen)
	check(seen[-50]["rob"] > seen[0]["rob"], "feared captains get handed more")
	# The other road: sneaking and fighting talk gets easier for the feared.
	var feared := Waters.new()
	var raw := base.duplicate(true)
	raw["rep"] = -50
	raw["port"] = 5
	feared.restore(raw)
	var plain := Waters.new()
	raw["rep"] = 0
	plain.restore(raw)
	check(int(feared.shore_facts([1, 1, 1, 1, 1, 1])["target"]) < int(plain.shore_facts([1, 1, 1, 1, 1, 1])["target"]), "a feared name opens the quiet doors")


func test_salt_bounty_brings_hunters_jobs_and_recruits() -> void:
	var cheap := Waters.new()
	cheap.open(0, 0, 0)
	var dear := Waters.new()
	dear.open(0, 0, 5000)
	check(dear.foe_plates("ledger_hunter") > cheap.foe_plates("ledger_hunter"), "a big price brings a tougher hunter")
	check(dear.foe_cadence("ledger_hunter") < cheap.foe_cadence("ledger_hunter"), "and one that fires faster")
	check(cheap.heat("fleet") == 0 and dear.heat("fleet") == 3, "ordinary crews for a small name, three steps for a legend")
	for role in ["assay", "coil", "drake"]:
		check(not cheap.accept_contract(role) and cheap.contract.is_empty(), "the wharf keeps %s for a bigger name" % role)
		check(dear.accept_contract(role), "%s opens at a big enough price" % role)
	check(dear.job_pay("assay") > 0, "bigger jobs pay more")
	var worth := {}
	for posted in [130, 400]:
		var sea := Waters.new()
		sea.open(0, 0, posted)
		sea.port = 2
		sea.stories[2] = 2
		sea.foot = sea.marker()
		check(sea.story(2, "share"), "sign Sada on")
		worth[posted] = sea.mate_worth("Sada Lean")
	check(worth[400] == worth[130] + 1, "a known name gets a better recruit: %s" % worth)


func test_salt_bounty_is_one_number() -> void:
	var game := Sword.new()
	game.create(0, 0, [1, 1, 1, 0, 0, 0], 3)
	game.step = "cast_off"
	game.act("cast_off")
	keep(VOYAGE_SAVE, game.snapshot())
	keep(SEA_SAVE, {})
	var set_up := await stage("res://scenes/pirate/nearwater.tscn", Vector2i(1280, 720))
	var play = set_up[1]
	check(game.bounty > 0 and play.logbook.bounty == game.bounty, "the ship log opens on the deck's price: %d vs %d" % [play.logbook.bounty, game.bounty])
	play._log()
	check(shown_text(play).contains("Bounty: %d" % game.bounty), "and shows it")
	play._close()
	play.logbook.bounty = 480
	play._save()
	await strike(set_up[0])
	# An older deck price can't pull it back down, and going aboard carries the sea price over.
	set_up = await stage("res://scenes/pirate/nearwater.tscn", Vector2i(1280, 720))
	check(set_up[1].logbook.bounty == 480, "the price only goes up")
	await strike(set_up[0])
	keep(VOYAGE_SAVE, {})
	keep(SEA_SAVE, {})


func test_salt_mates_argue_leave_and_turn() -> void:
	var sea: RefCounted = finished_sea()
	sea.silver = 9
	for step in 4: sea.change_name(-1)
	check(sea.quarrels.has("Tern Low") and sea.crew.has("Tern Low"), "a kind mate argues first and stays aboard")
	check(sea.crew_news.any(func(n): return n["who"] == "Tern Low" and n["kind"] == "argue"), "and the player is told")
	check(not sea.quarrels.has("Sada Lean"), "a hard mate has no quarrel with a hard captain")
	check(sea.support_mate("Iven Chalk", "crew"), "hear Iven out")
	check(not sea.support_mate("Iven Chalk", "crew"), "once each")
	for step in 4: sea.change_name(-1)
	check(not sea.crew.has("Tern Low") and sea.past_mates.has("Tern Low"), "ignored, Tern leaves without being dismissed")
	check(str(sea.past_mates["Tern Low"]["line"]) == str(sea.mate_profile("Tern Low")["leaves"]), "in her own words")
	check(sea.crew.has("Iven Chalk"), "the one who was heard out stays")
	check(not sea.choose_mate("Tern Low"), "a mate who left lends no bonus")
	# The hard ones don't just go.
	var soft: RefCounted = finished_sea()
	soft.silver = 9
	var price: int = soft.bounty
	for step in 8: soft.change_name(1)
	check(not soft.crew.has("Sada Lean") and str(soft.past_mates.get("Sada Lean", {}).get("reason", "")) == "turned", "Sada turns on a captain gone soft")
	check(soft.ship_purse() < 9 and soft.bounty > price, "silver goes with her and the navy hears")
	check(soft.crew.has("Tern Low"), "the kind mates stay with a loved captain")
	var cold := Waters.new()
	check(cold.restore(JSON.parse_string(JSON.stringify(sea.snapshot()))) and cold.quarrels == sea.quarrels and cold.past_mates.has("Tern Low"), "all of it survives a restart")
	# Playing on is enough: no menu, no dismissal.
	var played := Waters.new()
	played.restore(finished_sea().snapshot())
	for id in ["courier", "assay"]:
		for go in 3:
			played.contracts_done.erase(id)
			played.capture = id
			played.finish_capture("sink")
	check(played.crew.size() < 8, "sinking everything costs you crew: %d left" % played.crew.size())
	# Nobody who signed on under an old save holds the past against you.
	var old: Dictionary = finished_sea(9).snapshot()
	old["nearwater"] = 5
	for gone in ["joined", "quarrels", "crew_news", "spoken_standing"]: old.erase(gone)
	var moved := Waters.new()
	check(moved.restore(old), "version 5 saves still load")
	moved.crew_react()
	check(moved.crew.size() == 8 and moved.quarrels.is_empty(), "with the whole crew calm")


func test_salt_endings_reachable_at_every_text_size() -> void:
	var settings: Node = root.get_node("Settings")
	var taps := 0
	check(settings.TEXT_NAMES[-1] == "HUGE" and settings.TEXT_NAMES.size() == settings.TEXT_SCALES.size(), "the biggest size is in the list")
	var captain := Sword.new()
	captain.create(0, 0, [1, 1, 1, 0, 0, 0], 9)
	for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
		for size in settings.TEXT_NAMES.size():
			settings.values["text_size"] = size
			for ending in ["charter_loved", "charter_feared", "crossing_loved", "crossing_feared", "yield_loved", "yield_feared"]:
				var tale := LastWatch.new()
				var sea: RefCounted = finished_sea(-3 if ending.ends_with("feared") else 3)
				check(tale.begin(sea, captain.snapshot()), "open the last watch")
				var route: String = {"charter": "words", "crossing": "water", "yield": "steel"}[ending.split("_")[0]]
				tale.pick(route)
				for action in tale.storybook["routes"][route]["actions"]: tale.trace.append(action)
				tale.stage_step = 9
				if route == "steel":
					tale.stage = "duel"
					tale.duel.step = "charter"
				check(tale.resolve() and tale.final_id == ending, "reach " + ending)
				keep(WATCH_SAVE, tale.snapshot())
				var play := await in_window("res://scenes/pirate/finale.tscn", canvas)
				var where := "%s, %s text, %s" % [ending, settings.TEXT_NAMES[size], canvas]
				var glass := root.get_visible_rect()
				check(glass.size.is_equal_approx(Vector2(canvas)), "the canvas really is " + str(canvas))
				for page in ["ending", "final_credits"]:
					var needed: Array = ["READ THE FINAL CREDITS", "SAVE AND QUIT"] if page == "ending" else ["SAVE AND QUIT"]
					for prefix in needed:
						var b := shown_button(play, prefix)
						check(b != null and glass.encloses(b.get_global_rect()) and b.size.y >= 48, "%s on screen: %s %s" % [prefix, where, b.get_global_rect() if b != null else "missing"])
					if page == "ending":
						await finger(shown_button(play, "READ THE FINAL CREDITS").get_global_rect().get_center())
						for i in 2: await process_frame
						check(play.story.stage == "final_credits", "a finger on it opens the credits: " + where)
				await finger(shown_button(play, "SAVE AND QUIT").get_global_rect().get_center())
				for i in 5: await process_frame
				# _exit requests the title synchronously. If the finger was
				# intercepted there is no load to wait for on any of 48 pages.
				check(current_scene != null or root.get_node("Loader").busy(), "SAVE AND QUIT started the title load: " + where)
				if root.get_node("Loader").busy(): await until(func(): return current_scene != null)
				check(current_scene != null and current_scene.scene_file_path == "res://scenes/title.tscn", "a finger on SAVE AND QUIT leaves: " + where)
				unload_current_scene()
				taps += 1
				await leave_window(play)
	check(taps == 2 * settings.TEXT_NAMES.size() * 6, "every size, ending and canvas was touched: %d" % taps)
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	keep(WATCH_SAVE, {})


func test_salt_back_and_focus_pause_the_first_duel() -> void:
	check(not quit_on_go_back, "Android Back must not close the game")
	var game: RefCounted = duel_with("watcher", 0)
	keep(VOYAGE_SAVE, game.snapshot())
	var set_up := await stage("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
	var play = set_up[1]
	for tick in 400: play._physics_process(1.0 / 60.0)
	check(play.voyage.vigour < 6, "the rival really does hit a captain who stands there")
	var guard: int = play.voyage.vigour
	var clock: float = play.voyage.danger_clock
	play.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for i in 3: await process_frame
	for tick in 480: play._physics_process(1.0 / 60.0)
	check(play.voyage.vigour == guard and is_equal_approx(play.voyage.danger_clock, clock), "eight seconds in another app cost nothing: guard %d to %d" % [guard, play.voyage.vigour])
	check(shown_button(play, "RESUME") != null, "a pause card is waiting")
	play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 3: await process_frame
	check(play.scroll_menu == null, "Back shuts the card")
	play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 3: await process_frame
	check(shown_button(play, "SAVE AND QUIT") != null, "Back again pauses, and offers the title")
	await strike(set_up[0])
	keep(VOYAGE_SAVE, {})


## Duff, Dec 29: the buttons were too close together. On the play screens every pair keeps 30 units
## (test_salt_controls_reach_the_edges_of_a_wide_phone). On a card, where rows are full width, it is at least 20.
func test_salt_buttons_on_cards_have_room() -> void:
	var settings: Node = root.get_node("Settings")
	var sea := Waters.new()
	sea.open(0)
	sea.silver = 60
	for name in ["Tern Low", "Eda Sill", "Hali Reed"]: sea.crew.append(name)
	keep(SEA_SAVE, sea.snapshot())
	var asking := Sword.new()
	asking.create(0, 0, [1, 1, 1, 0, 0, 0], 12)
	asking.act("brief")
	var looked := 0
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			for view in [["nearwater", "_jobs"], ["nearwater", "_shipyard"], ["nearwater", "_crew_book"], ["nearwater", "_world_chart"], ["nearwater", "_pause_help"],
				["spine", "_chart"], ["spine", "_poster"], ["spine", "_show_dice"], ["spine", "_creator"], ["spine", "_menu"], ["nearwater", "_menu"], ["title", "settings"]]:
				if view[0] == "spine": keep(VOYAGE_SAVE, asking.snapshot())
				var set_up := await stage("res://scenes/title.tscn" if view[0] == "title" else "res://scenes/pirate/%s.tscn" % view[0], canvas)
				var play: Control = set_up[1] if set_up[1] is Control else null
				if view[0] == "title": preload("res://scripts/settings_sheet.gd").open(play)
				else: set_up[1].call(view[1])
				for i in 4: await process_frame
				var card: Node = set_up[1].get("panel") if view[0] == "nearwater" else (set_up[1].overlay.find_child("Creator", true, false) if view[1] == "_creator" else (set_up[1].scroll_menu if view[0] == "spine" else get_nodes_in_group("sheet")[-1]))
				var buttons := card.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
				check(buttons.size() > 0, "%s %s has buttons" % view)
				for i in buttons.size():
					for j in range(i + 1, buttons.size()):
						# On the same scroll they keep their distance wherever it is. Across its edge, only what shows can be pressed.
						var together := in_scroll(buttons[i]) == in_scroll(buttons[j])
						var one: Rect2 = buttons[i].get_global_rect() if together else in_reach(buttons[i])
						var two: Rect2 = buttons[j].get_global_rect() if together else in_reach(buttons[j])
						if not one.has_area() or not two.has_area(): continue
						check(not one.grow(19.0).intersects(two), "a thumb can hit %s and %s at once: %s %s, %s text, %s" % [buttons[i].text, buttons[j].text, view[0], view[1], settings.TEXT_NAMES[size], canvas])
				looked += 1
				await strike(set_up[0])
	check(looked == 96, "every sheet was measured: %d" % looked)
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Every sheet off the title stays whole on the shortest screen, at every text size.
func test_salt_title_sheets_fit_the_screen() -> void:
	var settings: Node = root.get_node("Settings")
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for sheet in ["res://scripts/settings_sheet.gd", "res://scripts/bug_report.gd"]:
			var set_up := await stage("res://scenes/title.tscn", Vector2i(1280, 720))
			load(sheet).open(set_up[1])
			for i in 4: await process_frame
			var top: Node = set_up[1].get_children().filter(func(n): return n.is_in_group("sheet"))[-1]
			var board: Control = top.find_children("*", "PanelContainer", true, false)[0]
			check(Rect2(0, 0, 1280, 720).encloses(board.get_global_rect()), "%s fits at %s text: %s" % [sheet.get_file(), settings.TEXT_NAMES[size], board.get_global_rect()])
			await strike(set_up[0])
	settings.values["text_size"] = settings.DEFAULTS["text_size"]


## A sound caption waits behind an open card and still gets its time afterwards. A warning goes straight up.
func test_salt_captions_wait_behind_a_card() -> void:
	var sea := Waters.new()
	sea.open(0)
	keep(SEA_SAVE, sea.snapshot())
	var subs: Node = root.get_node("Subs")
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1280, 720))
	subs.set_process(false)            # the test drives its clock
	subs.clear()
	subs.cue("[Broadside]")
	subs._process(0.0)
	check(subs.showing() == "[Broadside]", "the sound is written out at sea")
	subs._process(0.5)
	var had: float = subs._left
	play._log()
	for i in 3: await process_frame
	check(subs.hush, "the frame says a card is up")
	subs.cue("[A bell]")
	for i in 40: subs._process(0.25)   # ten seconds, far longer than either caption lasts
	check(subs.showing() == "", "sounds wait while a card is up")
	subs.tell("That didn't save.")
	subs._process(0.0)
	check(subs.showing() == "That didn't save.", "what you have to know goes ahead of the waiting sounds")
	for i in 40: subs._process(0.25)
	check(subs.showing() == "", "and leaves when its time is up")
	play._close()
	for i in 3: await process_frame
	check(not subs.hush, "the card is gone")
	subs._process(0.0)
	check(subs.showing() == "[Broadside]" and is_equal_approx(subs._left, had), "the first sound is back with the time it had left: %.2f of %.2f" % [subs._left, had])
	subs._process(had - 0.01)
	check(subs.showing() == "[Broadside]", "for all of that time")
	subs._process(0.02)
	check(subs.showing() == "[A bell]", "then the one that came while the card was open")
	subs.clear()
	subs.set_process(true)
	await leave_window(play)
	keep(SEA_SAVE, {})


## A wind-up caption is about the blow on its way. It never queues behind an old one, and it ends with the fight.
## (A blow comes round faster than its caption takes to read, so waiting in line put them blows behind.)
func test_salt_a_blow_caption_is_never_an_old_blow() -> void:
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "ledger_hunter"
	deck.boarding = true
	deck.board_state = {"state": duel_with("hunter", 0).snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
	tale.pick("steel")
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	var subs: Node = root.get_node("Subs")
	for view in [["nearwater", SEA_SAVE, deck.snapshot()], ["finale", WATCH_SAVE, tale.snapshot()]]:
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		keep(view[1], view[2])
		var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1280, 720))
		play.set_physics_process(false)   # the test drives both clocks
		subs.set_process(false)
		subs.clear()
		var fight: RefCounted = play.story.duel if view[0] == "finale" else play.board
		var blows := 0
		var late := []
		var warned := false
		for tick in 1200:
			fight.vigour = 6              # he only stands there and takes it
			play._physics_process(1.0 / 60.0)
			subs._process(1.0 / 60.0)
			var warning: bool = fight.sword_telegraph()
			if warning and not warned: blows += 1
			var says: String = subs.showing()
			if warning and not says.to_lower().contains("cut" if fight.answer_due() == "parry" else "heavy blow"): late.append("blow %d says '%s'" % [blows, says])
			warned = warning
		check(blows > 8, "%s: enough blows to judge by: %d" % [view[0], blows])
		check(late.is_empty(), "%s: the caption names the blow being wound up: %d wrong ticks, first %s" % [view[0], late.size(), late.slice(0, 1)])
		fight.danger_clock = float(fight.rival_profile()["telegraph"]) + 0.01
		fight.stagger = 0.0
		play._physics_process(1.0 / 60.0)
		subs._process(0.0)
		check(subs.showing() != "", view[0] + ": a last wind-up is on screen")
		fight.vigour = 1
		for tick in 60:
			if fight.step != "fight": break
			play._physics_process(1.0 / 60.0)
		check(fight.step != "fight", view[0] + ": the fight is over")
		subs._process(0.0)
		check(subs.showing() == "", "%s: no blow is announced after it: '%s'" % [view[0], subs.showing()])
		subs.clear()
		subs.set_process(true)
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


func in_reach(button: Control) -> Rect2:
	var box := button.get_global_rect()
	var over := in_scroll(button)
	while over != null:
		box = box.intersection((over as Control).get_global_rect())
		over = in_scroll(over.get_parent())
	return box


func in_scroll(node: Node) -> Node:
	while node != null and not node is ScrollContainer: node = node.get_parent()
	return node


func test_salt_controls_reach_the_edges_of_a_wide_phone() -> void:
	var game: RefCounted = duel_with("breaker", 0)
	keep(VOYAGE_SAVE, game.snapshot())
	var at_sea := Waters.new()
	at_sea.open(0)
	at_sea.boat = Vector2(0, -8)
	var fight: RefCounted = finished_sea()
	var tale := LastWatch.new()
	tale.begin(fight, game.snapshot())
	tale.pick("steel")
	keep(WATCH_SAVE, tale.snapshot())
	var moored: RefCounted = finished_sea()
	var boarded := Waters.new()
	boarded.open(0)
	boarded.capture = "fleet"
	boarded.boarding = true
	boarded.board_state = {"state": game.snapshot(), "hero": [0, 2], "foe": [0, -1.8], "dash": [0, 0]}
	var fighting := Waters.new()
	fighting.open(0, 0, 200)
	fighting.begin("fleet")
	fighting.boat = fighting.target + Vector2(12, 0)
	# scene, sea save, the buttons that belong under the right thumb
	var views := [["spine", {}, ["ATTACK", "MENU"]], ["nearwater", at_sea.snapshot(), ["LAND", "MENU"]],
		["nearwater", moored.snapshot(), ["LEAVE PORT", "MENU", "FACE THE NAVY"]], ["finale", {}, ["PAUSE", "PUT DOWN THE RECEIPT"]]]
	# Every size of text: a longer button may not cover its neighbour or leave the screen.
	var settings: Node = root.get_node("Settings")
	views.append(["nearwater", boarded.snapshot(), ["ATTACK"]])
	views.append(["nearwater", fighting.snapshot(), ["FIRE RIGHT"]])
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			for view in views:
				if not view[1].is_empty(): keep(SEA_SAVE, view[1])
				var set_up := await stage("res://scenes/pirate/%s.tscn" % view[0], canvas)
				for i in 2: await process_frame
				var where := "%s, %s text, %s" % [view[0], settings.TEXT_NAMES[size], canvas]
				var there := shown_buttons(set_up[1])
				for i in there.size():
					var box := there[i].get_global_rect()
					check(Rect2(Vector2.ZERO, canvas).grow(0.5).encloses(box) and box.size.y >= 84, "%s on screen and big enough: %s %s" % [there[i].text, where, box])
					for j in range(i + 1, there.size()):
						var shared := box.intersection(there[j].get_global_rect())
						check(shared.size.x < 1.0 or shared.size.y < 5.0, "%s and %s overlap: %s %s" % [there[i].text, there[j].text, where, shared])
						check(not box.grow(29.0).intersects(there[j].get_global_rect()), "a thumb can hit %s and %s at once: %s %s %s" % [there[i].text, there[j].text, where, box, there[j].get_global_rect()])
				for plate in set_up[1].find_children("*", "PanelContainer", true, false):
					for b in there:
						if plate.is_visible_in_tree(): check(not plate.get_global_rect().grow(-2).intersects(b.get_global_rect()), "%s covers the words: %s" % [b.text, where])
				await strike(set_up[0])
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	views.resize(4)
	for notch in [Vector4.ZERO, Vector4(60, 0, 60, 20)]:
		SafeFrame.pretend = notch
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720), Vector2i(1280, 960)]:
			var safe := Rect2(notch.x, notch.y, canvas.x - notch.x - notch.z, canvas.y - notch.y - notch.w)
			for view in views:
				if not view[1].is_empty(): keep(SEA_SAVE, view[1])
				var set_up := await stage("res://scenes/pirate/%s.tscn" % view[0], canvas)
				var where := "%s at %s, notch %s" % [view[0], canvas, notch]
				for b in shown_buttons(set_up[1]):
					check(safe.grow(0.5).encloses(b.get_global_rect()), "%s inside the safe area: %s %s" % [b.text, where, b.get_global_rect()])
				for prefix in view[2]:
					var b := shown_button(set_up[1], prefix)
					check(b != null and safe.end.x - b.get_global_rect().end.x <= 40.0, "%s by the right edge: %s %s" % [prefix, where, b.get_global_rect() if b != null else "missing"])
				if view[0] == "nearwater" and view[2].has("LAND"):
					# Force a genuinely oversized control. Normal text can
					# now fit both navigation labels even at HUGE.
					var chart := shown_button(set_up[1],"MAP")
					var menu := shown_button(set_up[1],"MENU")
					menu.custom_minimum_size.x = 220
					for i in 3: await process_frame
					var left := chart.get_global_rect()
					var right := menu.get_global_rect()
					check(is_equal_approx(left.position.y,right.position.y) and left.end.x+30<=right.position.x, "wide MENU keeps MAP beside it with a full gap: "+where)
				# A new screen throws the old buttons away. The frame has to let go of them too.
				if view[0] == "finale": set_up[1]._draw()
				else: set_up[1]._hud()
				for i in 3: await process_frame
				var frame: Control = set_up[1].canvas if view[0] == "nearwater" else set_up[1].overlay
				var stray := Button.new()
				frame.pin(stray, Vector2(900, 300), Vector2(90, 60))
				stray.free()
				for i in 2: await process_frame
				check(frame._held.size() > 0 and frame._held.all(func(n): return is_instance_valid(n) and n.get_parent() == frame), "the frame only keeps what is on it: " + where)
				if view[0] == "nearwater" and view[2][0] == "LAND":
					set_up[1]._jobs()
					for i in 3: await process_frame
					var card: Control = set_up[1].panel
					check(absf(card.get_global_rect().get_center().x - safe.get_center().x) < 1.0, "menus sit in the middle: " + where)
				await strike(set_up[0])
	SafeFrame.pretend = Vector4.ZERO
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


func test_salt_mashing_cut_never_wins_a_duel() -> void:
	var rivals: Dictionary = Sword.new().data["enemies"]
	check(rivals.has("high_seal") and rivals.size() >= 4, "every rival is in this test")
	for style in rivals:
		for role in 7:
			for wait in [0.0, 0.1, 0.25]:
				var game: RefCounted = duel_with(style, role)
				var held := 0.0
				for tick in 7200:
					if game.step != "fight": break
					game.fight_tick(1.0 / 60.0, 1.05)
					held = held + 1.0 / 60.0 if game.swing_wait <= 0 else 0.0
					if game.swing_wait <= 0 and held >= wait: game.swing(1.05)
				check(game.step == "challenge", "class %d mashing CUT every %.2f s against %s must lose: %s" % [role, wait, style, game.step])
			var fair: RefCounted = duel_with(style, role)
			duel_out(fair)
			check(fair.step == "charter" and fair.vigour >= 4, "class %d answering %s fairly wins, guard %d" % [role, style, fair.vigour])


func test_salt_rivals_ask_for_different_answers() -> void:
	# Each rival, and what giving only one kind of answer gets you.
	var got := {}
	for style in ["watcher", "breaker", "hunter", "high_seal"]:
		for only in ["parry", "dodge"]:
			var game: RefCounted = duel_with(style, 0)
			for tick in 1500:
				if game.step != "fight": break
				game.fight_tick(1.0 / 60.0, 1.05)
				if game.sword_telegraph():
					if only == "parry": game.parry()
					else: game.dodge()
				elif game.rival_open(): game.swing(1.05)
			got[style + only] = "%s %d" % [game.step, game.vigour]
	check(got["watcherparry"] == "charter 6" and got["watcherdodge"].begins_with("fight"), "Rook has to be parried: %s" % got)
	check(got["breakerdodge"] == "charter 6" and got["breakerparry"].begins_with("challenge"), "Stave has to be dodged: %s" % got)
	for mixed in ["hunter", "high_seal"]:
		check(got[mixed + "parry"] != "charter 6", "%s gets through a captain who only parries: %s" % [mixed, got])
	var game: RefCounted = duel_with("breaker", 0)
	while not game.sword_telegraph(): game.fight_tick(1.0 / 60.0, 1.05)
	check(game.cue() == "DODGE NOW" and not game.parry(), "the warning names the answer")


func test_salt_blows_and_volleys_do_damage_both_ways() -> void:
	for style in ["watcher", "breaker", "hunter", "high_seal"]:
		var game: RefCounted = duel_with(style, 0)
		for tick in 240: game.fight_tick(1.0 / 60.0, 1.05)
		check(game.vigour < 6, style + " hits a captain who does nothing")
		game = duel_with(style, 0)
		var before: int = game.rival_vigour
		game._open_rival(1.0)
		check(game.swing(1.05) and game.rival_vigour < before, "a cut on an open guard hurts " + style)
	var sea := Waters.new()
	for id in ["fleet", "monster", "vane_brokers", "underlined_patrol", "ledger_hunter", "drake", "lantern", "coil", "courier", "assay"]:
		sea.open(0)
		sea.hull = 8
		sea.begin(id)
		sea.boat = sea.target + Vector2(15, 0)
		sea.speed = 0
		var spot := sea.target
		for tick in 300: sea.steer(1.0 / 60.0, 0, 0)
		check(sea.hull <= 6, "%s hits a ship at rest: hull %d" % [id, sea.hull])
		check(sea.target.distance_to(spot) > 2.0, "%s is under way, not parked" % id)
		sea.battle = ""


func test_salt_no_safe_standoff_at_sea() -> void:
	var guns := float(Waters.new().data["sea_fight"]["gun_range"])
	for id in ["fleet", "monster", "vane_brokers", "underlined_patrol", "ledger_hunter", "drake", "lantern", "coil", "courier", "assay"]:
		var parked_lost := 0
		var sailed_lost := 0
		var sailed_won := 0
		for sailing in [false, true]:
			for bearing in 8:
				var sea := Waters.new()
				sea.open(0, 0, 130)
				sea.begin(id)
				if not sailing: check(sea.opponent().get("reach", 0.0) >= guns or sea.opponent().get("pattern", "") == "near" , "%s can reach as far as your guns" % id)
				sea.boat = sea.target + Vector2.from_angle(bearing * TAU / 8) * (12.0 if id == "lantern" else 19.5)
				sea.yaw = bearing * 0.8
				for tick in 5400:
					if sea.battle.is_empty(): break
					if sailing:
						Bot.battle_tick(sea, 1.0 / 60.0)
						continue
					# The old exploit: sit still, keep a side on them, fire.
					var gap: Vector2 = sea.target - sea.boat
					var off := wrapf(atan2(gap.x, gap.y) - sea.yaw, -PI, PI)
					var side := PI / 2 if absf(off - PI / 2) < absf(off + PI / 2) else -PI / 2
					if id == "coil" and sea.last_side != "": side = PI / 2 if sea.last_side == "starboard" else -PI / 2
					sea.steer(1.0 / 60.0, clampf(wrapf(off - side, -PI, PI) * 2.2, -1, 1), 0.0)
					if sea.battle != "" and sea.aim_side() != "" and sea.vulnerability(sea.aim_side()).is_empty(): sea.fire(sea.aim_side())
				var won: bool = sea.capture == id or sea.contracts_done.has(id) or sea.monster_done
				var lost: int = 8 - sea.hull if won else 8
				if sailing:
					sailed_lost += lost
					sailed_won += int(won)
				else:
					parked_lost += lost
					# Not an average: no single approach may be the safe one.
					check(lost >= 2, "%s: parking at bearing %d is free, lost %d" % [id, bearing * 45, lost])
		check(parked_lost >= 16, "%s: parking costs at least two planks a fight, got %.1f" % [id, parked_lost / 8.0])
		check(sailed_won == 8 and sailed_lost <= 12, "%s: a captain who sails wins with the hull mostly whole: won %d, lost %.1f" % [id, sailed_won, sailed_lost / 8.0])


func test_salt_every_kind_of_check_rolls_what_it_shows() -> void:
	var worst := 0.0
	var kinds := 0
	var stats := [1, 1, 1, 1, 1, 1]
	var parleys: Array = []
	for port in range(4, 12): parleys.append([port, (port + 1) % 5, 0])
	for row in Waters.new().data["factions"]:
		for port in row["ports"]: parleys.append([int(port), int(row["origin"]), 0])
	parleys += [[4, 2, 9], [4, 2, -9], [5, 2, 9], [5, 2, -9]]
	for spec in parleys:
		var sea := Waters.new()
		sea.open(0, spec[1])
		sea.salt.seed = 77 + kinds
		sea.reputation = spec[2]
		sea.port = spec[0]
		sea.stories[spec[0]] = 3
		sea.foot = Vector2.ZERO
		var shown: Dictionary = sea.shore_facts(stats)
		check(not shown.is_empty(), "parley %s shows its odds" % str(spec))
		var won := 0
		for go in 10000:
			sea.shore_rolls.clear()
			var got: Dictionary = sea.roll_shore(stats)
			won += int(got["passed"])
		var off := absf(won / 10000.0 - shown["pairs"] / 36.0)
		worst = maxf(worst, off)
		check(off < 0.02, "parley %s shows %.3f and rolls %.3f" % [str(spec), shown["pairs"] / 36.0, won / 10000.0])
		kinds += 1
	for role in 7:
		var sea := Waters.new()
		sea.open(role)
		for moment in sea.data["signatures"][role]:
			sea.port = int(moment["port"])
			sea.foot = Waters.point(moment["at"])
			sea.salt.seed = 901 + kinds
			var shown: Dictionary = sea.signature_facts(stats)
			var won := 0
			for go in 10000:
				sea.signature_rolls.clear()
				sea.crew_news.clear()
				var got: Dictionary = sea.roll_signature(stats)
				won += int(got["passed"])
			var off := absf(won / 10000.0 - shown["pairs"] / 36.0)
			worst = maxf(worst, off)
			check(off < 0.02, "%s shows %.3f and rolls %.3f" % [moment["name"], shown["pairs"] / 36.0, won / 10000.0])
			sea.signature_rolls[str(moment["id"])] = {}
			kinds += 1
	print("PIRATE HONEST DICE: %d parleys and class moments, 10000 rolls each, worst gap %.4f" % [kinds, worst])


func test_salt_dock_and_cut_buttons_work_in_the_real_scenes() -> void:
	var sea := Waters.new()
	sea.open(0)
	sea.visited.append(0)
	sea.port = -1
	sea.boat = sea.harbours[1] + Vector2(1, 1)
	keep(SEA_SAVE, sea.snapshot())
	var set_up := await stage("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	var land := shown_button(set_up[1], "LAND KNUCKLEMERE")
	check(land != null and not land.disabled, "the dock button lights up in the harbour mouth")
	if land != null: land.pressed.emit()
	for i in 3: await process_frame
	check(set_up[1].logbook.port == 1 and shown_button(set_up[1], "LEAVE PORT") != null, "and it lands you ashore")
	await strike(set_up[0])
	keep(SEA_SAVE, {})
	var captain: RefCounted = duel_with("watcher", 0)
	var tale := LastWatch.new()
	tale.begin(finished_sea(), captain.snapshot())
	tale.pick("steel")
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		check(tale.interact(action), "walk to the duel line")
	tale.rival_foot = tale.foot + Vector2(0, -1.1)
	keep(WATCH_SAVE, tale.snapshot())
	set_up = await stage("res://scenes/pirate/finale.tscn", Vector2i(1560, 720))
	var play = set_up[1]
	var full: int = play.story.duel.rival_vigour
	for tick in 200:
		if play.story.duel.sword_telegraph(): break
		play._physics_process(1.0 / 60.0)
	check(not shown_button(play, "PARRY").disabled, "PARRY lights up on her warning")
	shown_button(play, "PARRY").pressed.emit()
	for tick in 90:
		if play.story.duel.rival_open(): break
		play._physics_process(1.0 / 60.0)
	play._physics_process(1.0 / 60.0)
	shown_button(play, "ATTACK").pressed.emit()
	check(play.story.duel.rival_vigour < full, "the CUT button hurts the Commodore: %d of %d" % [play.story.duel.rival_vigour, full])
	await strike(set_up[0])
	keep(WATCH_SAVE, {})


# ---- Codex's review of 9c11b0b (PR #4, comment 8004970622) ----

func old_save(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/saves/%s.json" % name))


## tests/saves/ holds what the older builds themselves wrote (README there). None may cost a player anything.
func test_salt_real_old_saves_keep_what_was_earned() -> void:
	# The deck: every later step of the opening, from every step an old build could have saved.
	for step in ["fight", "charter", "cast_off", "answer"]:
		var raw := old_save("deck_" + step)
		var game := Sword.new()
		check(game.restore(raw) and game.step == step and game.bounty == int(raw["bounty"]), "the old deck save loads at " + step)
		duel_out(game)
		var high: int = maxi(game.bounty, int(raw["bounty"]))
		for action in ["charter", "cast_off", "answer"]:
			if game.act(action):
				check(game.bounty >= high, "%s from an old %s save pulled the price from %d to %d" % [action, step, high, game.bounty])
				high = game.bounty
	for version in [1, 2, 3, 4, 5]:
		for place in ["ashore", "battle"]:
			var where := "version %d, %s" % [version, place]
			var raw := old_save("sea_v%d_%s" % [version, place])
			check(int(raw["nearwater"]) == version, where + " is the real thing")
			var sea := Waters.new()
			check(sea.restore(raw), where + " loads")
			var chapters := {1: 130, 3: 330}
			for port in chapters:
				if int(raw["stories"][port]) >= 3: check(sea.bounty >= chapters[port], "%s keeps the price of chapter %d: %d" % [where, port, sea.bounty])
			check(sea.bounty >= int(raw.get("bounty", 0)) and sea.reputation == int(raw["rep"]) and sea.silver == int(raw["silver"]), where + " keeps price, name and silver")
			check(sea.crew.size() == raw["crew"].size() and sea.quarrels.is_empty(), where + " keeps the crew, and nobody is cross yet")
			sea.sync_bounty(660)
			check(sea.bounty >= 660, where + " takes the old deck price")
			if place == "battle":
				check(sea.battle == "fleet" and sea.battle_hp == int(raw["battle_hp"]), where + " is still mid-fight")
				for tick in 3600:
					if sea.battle.is_empty(): break
					Bot.battle_tick(sea, 1.0 / 60.0)
				check(sea.capture == "fleet", where + " can still be won")
			var again := Waters.new()
			check(again.restore(JSON.parse_string(JSON.stringify(sea.snapshot()))) and int(again.snapshot()["nearwater"]) == Waters.SAVE_VERSION and again.bounty == sea.bounty, where + " saves on as the new version")


func test_salt_a_volley_in_the_air_survives_a_save() -> void:
	for id in ["fleet", "monster"]:
		var sea := Waters.new()
		sea.open(0, 0, 130)
		sea.begin(id)
		sea.boat = sea.target + Vector2(14, 0)
		for tick in 600:
			sea.steer(1.0 / 60.0, 0.4, 0.6)
			if sea.volley_incoming(): break
		check(sea.volley_incoming(), id + " has its guns laid")
		var cold := Waters.new()
		check(cold.restore(JSON.parse_string(JSON.stringify(sea.snapshot()))), "restore mid-warning")
		check(cold.volley_incoming() and cold.aim_spot.distance_to(sea.aim_spot) < 0.01 and is_equal_approx(cold.foe_yaw, sea.foe_yaw), "same warning, same ring, same heading")
		var before: int = sea.hull
		for tick in 120:
			for ship in [sea, cold]: ship.steer(1.0 / 60.0, 0.0, 0.6)
			check(cold.hull == sea.hull and cold.volley_set == sea.volley_set, "%s tick %d plays out the same" % [id, tick])
		check(cold.target.distance_to(sea.target) < 0.05, "and the foe is in the same water")
		check(sea.enemy_wait > 0 and before >= sea.hull, "the volley came down")


func same_save(path: String, before: Dictionary) -> bool:
	var now := kept(path)
	for stamp in ["_saved_at"]:
		now.erase(stamp)
		before.erase(stamp)
	return JSON.stringify(now) == JSON.stringify(before)


func test_salt_back_at_a_crippled_ship_pauses() -> void:
	var sea := Waters.new()
	sea.open(0, 0, 200)
	sea.capture = "fleet"
	sea.target = sea.boat + Vector2(9, 0)
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	check(shown_button(play, "BOARD ·") != null, "the choice is up")
	for way in [Node.NOTIFICATION_WM_GO_BACK_REQUEST, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		play.propagate_notification(way)
		for i in 3: await process_frame
		check(play.pause and shown_button(play, "RESUME") != null and shown_button(play, "SAVE AND QUIT") != null, "it pauses and offers the title")
		check(shown_button(play, "BOARD ·") == null, "with the choice put away")
		var state := JSON.stringify(play.logbook.snapshot())
		var file := kept(SEA_SAVE)
		for tick in 60: play._physics_process(1.0 / 60.0)
		check(JSON.stringify(play.logbook.snapshot()) == state and same_save(SEA_SAVE, file), "nothing moves while it's paused")
		var resume := shown_button(play, "RESUME")
		if resume != null: await finger(resume.get_global_rect().get_center())
		play._physics_process(1.0 / 60.0)
		for i in 3: await process_frame
		check(not play.pause and play.logbook.capture == "fleet" and shown_button(play, "BOARD ·") != null, "RESUME brings the same choice back")
	play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 3: await process_frame
	play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 3: await process_frame
	play._physics_process(1.0 / 60.0)
	check(not play.pause and shown_button(play, "BOARD ·") != null, "Back twice is back to the choice")
	await leave_window(play)
	keep(SEA_SAVE, {})


## The big warning and the caption bar come up mid-fight, so neither may lie over the words, a button
## or the stick, at any text size.
func test_salt_warnings_and_captions_cover_nothing() -> void:
	var duel: RefCounted = duel_with("watcher", 0)
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel.snapshot())
	tale.pick("steel")
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "fleet"
	deck.boarding = true
	deck.board_state = {"state": duel.snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
	var battle := Waters.new()
	battle.open(0, 0, 200)
	battle.begin("fleet")
	battle.boat = battle.target + Vector2(12, 0)
	var settings: Node = root.get_node("Settings")
	var subs: Node = root.get_node("Subs")
	var looked := 0
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			for view in [["spine", VOYAGE_SAVE, duel.snapshot(), "PARRY NOW"], ["nearwater", SEA_SAVE, deck.snapshot(), "OPEN · ATTACK NOW"],
				["nearwater", SEA_SAVE, battle.snapshot(), "IT’S DIVING · TURN OR BRAKE"], ["finale", WATCH_SAVE, tale.snapshot(), "DODGE NOW"]]:
				keep(VOYAGE_SAVE, duel.snapshot())
				keep(view[1], view[2])
				var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], canvas)
				play._physics_process(1.0 / 60.0)
				play.set_physics_process(false)
				play.set_process(false)
				var frame: Control = play.canvas if view[0] == "nearwater" else play.overlay
				frame.shout(view[3])
				# Mid-fight the words at top left run longer than they do as a scene opens.
				var words: Control = frame._held.filter(func(n): return n is PanelContainer and n.is_visible_in_tree() and n.position.y < 100)[0]
				var line: Label = words.find_children("*", "Label", true, false)[-1]
				line.text = "Target left 20° · 13 m · Line up a broadside. The cutter must be off your left or right rail, not ahead. · You sat still for it. 2 planks gone." if view[3].begins_with("IT’S") \
					else "Their guard blocks every cut: parry the quick cuts, dodge the heavy one."
				subs.clear()
				subs.say("[The captain winds up a heavy blow]")
				for i in 5: await process_frame
				var where := "%s %s, %s text, %s" % [view[0], view[3], settings.TEXT_NAMES[size], canvas]
				var big: Rect2 = frame._shout.get_global_rect()
				var bar: Rect2 = subs._bg.get_global_rect()
				check(frame._shout.is_visible_in_tree() and subs._bg.is_visible_in_tree(), "both are up: " + where)
				check(not big.intersects(bar), "the warning and the caption keep apart: " + where)
				var screen := Rect2(Vector2.ZERO, canvas)
				check(screen.encloses(big) and screen.encloses(bar), "both on screen: %s %s %s" % [where, big, bar])
				var things: Array[Control] = []
				for b in shown_buttons(play): things.append(b)
				things.append(play.thumb if view[0] == "finale" else play.stick)
				if dial_of(play) != null: things.append(dial_of(play))
				things.append_array(frame._held.filter(func(n): return n is PanelContainer and n.is_visible_in_tree()))
				check(things.has(words) and things.size() >= 5, "the words, the stick and the buttons are all looked at: " + where)
				for thing in things:
					var box: Rect2 = thing.get_global_rect()
					var called: String = thing.text if thing is Button else ("the words" if thing is PanelContainer else ("the compass" if thing.is_in_group("compass") else "the stick"))
					check(not big.grow(-1).intersects(box), "the warning covers %s: %s" % [called, where])
					check(not bar.grow(-1).intersects(box), "the caption covers %s: %s" % [called, where])
				looked += 1
				await leave_window(play)
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	subs.clear()
	check(looked == 32, "four fights, four sizes, two screens: %d" % looked)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## A phone that kills the app halfway through a save leaves the old voyage or the new one, and either is found.
func test_salt_a_save_survives_a_kill() -> void:
	var file := preload("res://scripts/save_game.gd").new()
	file.path = "user://test_voyage.json"
	file.clear()
	check(file.write({"islands": 12}) and int(file.read().get("islands", 0)) == 12, "an ordinary save works")
	var tmp := ProjectSettings.globalize_path(file.path + ".tmp")
	var good := FileAccess.get_file_as_string(file.path)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(file.path), tmp)
	check(file.exists() and int(file.read().get("islands", 0)) == 12, "a save caught between two names is found")
	var broken := FileAccess.open(file.path, FileAccess.WRITE)
	broken.store_string(good.left(9))
	broken.close()
	check(int(file.read().get("islands", 0)) == 12, "a cut-off file falls back to the finished one beside it")
	file.clear()
	check(not file.exists() and file.read().is_empty(), "clearing takes both")
	for end in ["", ".tmp"]:
		var part := FileAccess.open(file.path + end, FileAccess.WRITE)
		part.store_string("old" + end)
		part.close()
	file.set_aside()
	check(FileAccess.get_file_as_string(file.path + ".kept") == "old" and FileAccess.get_file_as_string(file.path + ".kept.tmp") == "old.tmp", "setting aside keeps both files")
	for end in [".kept", ".kept.tmp"]: wipe_file(file.path + end)
	file.free()


## The temp file can be the only good copy. It is given the real name before that name is written again.
func test_salt_a_recovered_save_is_not_spent_on_the_next_one() -> void:
	var file := preload("res://scripts/save_game.gd").new()
	file.path = "user://test_recovered.json"
	file.clear()
	file.write({"islands": 12})
	var real := ProjectSettings.globalize_path(file.path)
	DirAccess.rename_absolute(real, real + ".tmp")
	# A folder has the real name, so nothing can take it.
	DirAccess.make_dir_absolute(real)
	check(not file.write({"islands": 13}), "with no way to protect it, the new save is refused")
	check(int(file.read().get("islands", 0)) == 12, "and the only good copy is not touched")
	DirAccess.remove_absolute(real)
	check(file.write({"islands": 13}) and int(file.read().get("islands", 0)) == 13, "saving goes on once it can")
	file.clear()
	file.free()


func put_file(path: String, words: String) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(words)
	out.close()


## Every file set aside keeps its own name, however often it happens, and a move that fails changes nothing.
func test_salt_setting_aside_never_loses_a_file() -> void:
	var file := preload("res://scripts/save_game.gd").new()
	file.path = "user://test_aside.json"
	var ends := [".kept", ".kept.tmp", ".kept2", ".kept2.tmp", ".kept3", ".kept3.tmp"]
	for end in ends: wipe_file(file.path + end)
	for turn in ["first", "second", "third"]:
		put_file(file.path, turn)
		if turn != "second": put_file(file.path + ".tmp", turn + ".tmp")
		check(file.set_aside(), turn + " time it says it worked")
		check(not file.exists(), turn + " time the way is clear")
	var found := ends.map(func(end): return FileAccess.get_file_as_string(file.path + end) if FileAccess.file_exists(file.path + end) else "")
	check(found == ["first", "first.tmp", "second", "", "third", "third.tmp"], "all of them are still there: %s" % [found])
	for end in ends: wipe_file(file.path + end)
	# The longest name a disk takes: there is no room to add ".kept", so the move really fails.
	var long := "user://" + "x".repeat(253)
	put_file(file.path, "deck")
	put_file(long, "sea")
	var one := file.path
	file.path = long
	check(not file.set_aside() and FileAccess.get_file_as_string(long) == "sea", "a move that fails says so and leaves the file")
	check(not file.keep_aside([one, long]), "one bad move in a set fails the set")
	check(FileAccess.get_file_as_string(one) == "deck" and not FileAccess.file_exists(one + ".kept"), "and puts the others back")
	# The card stays put when the move fails.
	var told: Node = root.get_node("Subs")
	told.clear()
	root.set_meta("stuck_save", long)
	root.set_meta("stuck_scene", "res://scenes/pirate/nearwater.tscn")
	var card = await in_window("res://scenes/pirate/stuck_save.tscn", Vector2i(1560, 720))
	await finger(shown_button(card, "START THIS PART AGAIN").get_global_rect().get_center())
	check(root.get_node("Loader")._path == "" and FileAccess.get_file_as_string(long) == "sea", "starting again stops if the old file can't be moved")
	check(told.showing().begins_with("That file couldn't be moved"), "and says why: " + told.showing())
	root.get_node("Loader")._path = ""
	await leave_window(card)
	told.clear()
	for path in [one, long]: wipe_file(path)
	file.free()


## Scenes load on another thread, so give them seconds, not a number of frames: frames here are as short as they can be.
func until(ready: Callable) -> void:
	var stop := Time.get_ticks_msec() + 8000
	while not ready.call() and Time.get_ticks_msec() < stop: await process_frame


func arrive() -> String:
	for i in 5: await process_frame
	await until(func(): return root.get_node("Loader")._path == "" and current_scene != null and current_scene.is_node_ready())
	return "" if current_scene == null else str(current_scene.name)


## The real road: CONTINUE on the title, out to sea, back to the deck. A deck save from a newer version is safe on it.
func test_salt_continue_checks_the_voyage_before_going_to_sea() -> void:
	var saves := [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
	tale.pick("steel")
	root.size = Vector2i(1560, 720)
	for place in ["nearwater", "finale"]:
		for version in [1, 99]:
			var where := "%s, version %d" % [place, version]
			for path in saves: wipe_file(path)
			var state: Dictionary = duel_with("watcher", 0).snapshot()
			state["pirate"] = version
			state["active_scene"] = place
			keep(VOYAGE_SAVE, state)
			keep(SEA_SAVE, finished_sea().snapshot())
			keep(WATCH_SAVE, tale.snapshot())
			var before := saves.map(func(path): return FileAccess.get_file_as_string(path))
			change_scene_to_file("res://scenes/title.tscn")
			await arrive()
			await finger(shown_button(current_scene, "CONTINUE").get_global_rect().get_center())
			var at := await arrive()
			if version == 1:
				check(current_scene.scene_file_path.ends_with(place + ".tscn"), where + ": CONTINUE goes there: " + at)
				continue
			if at != "StuckSave": at = await arrive()
			check(at == "StuckSave", where + ": the player is told: " + at)
			check(saves.map(func(path): return FileAccess.get_file_as_string(path)) == before, where + ": nothing is written")
			if at != "StuckSave": continue
			# A new pirate wipes the sea, so starting the deck again has to keep the whole voyage.
			current_scene._again()
			await arrive()
			current_scene.allocation.assign([1, 1, 1, 0, 0, 0])
			current_scene._sign()
			check(not FileAccess.file_exists(SEA_SAVE) and current_scene.voyage.step == "brief", where + ": a new voyage starts clean")
			check(saves.map(func(path): return FileAccess.get_file_as_string(path + ".kept")) == before, where + ": and the whole old one is kept")
			for path in saves: wipe_file(path + ".kept")
	# However the sea was reached, going back to the deck won't write over a voyage it can't read.
	for carry in [false, true]:
		var state: Dictionary = duel_with("watcher", 0).snapshot()
		state["pirate"] = 99
		for path in saves: wipe_file(path)
		keep(VOYAGE_SAVE, state)
		keep(SEA_SAVE, finished_sea().snapshot())
		var before := FileAccess.get_file_as_string(VOYAGE_SAVE)
		change_scene_to_file("res://scenes/pirate/nearwater.tscn")
		await arrive()
		current_scene._go_deck(carry)
		var at := await arrive()
		if at != "StuckSave": at = await arrive()
		check(FileAccess.get_file_as_string(VOYAGE_SAVE) == before and at == "StuckSave", "back to the deck, carry %s: %s" % [carry, at])
	unload_current_scene()
	for i in 2: await process_frame
	root.size = Vector2i(64, 64)
	for path in saves: wipe_file(path)


## Damaged, or from a newer version: the game says so, and the old file is never written over.
func test_salt_a_voyage_it_cannot_read_is_never_replaced() -> void:
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
	tale.pick("steel")
	var tried := 0
	for view in [["spine", VOYAGE_SAVE, duel_with("watcher", 0).snapshot(), "pirate"], ["nearwater", SEA_SAVE, finished_sea().snapshot(), "nearwater"], ["finale", WATCH_SAVE, tale.snapshot(), "finale"]]:
		for harm in ["newer", "damaged"]:
			var where: String = view[0] + " " + harm
			for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)
			var state: Dictionary = view[2].duplicate(true)
			state[view[3]] = 99
			var words := JSON.stringify(state)
			if harm == "damaged": words = words.left(words.length() / 2)
			var out := FileAccess.open(view[1], FileAccess.WRITE)
			out.store_string(words)
			out.close()
			var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
			play.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await until(func(): return current_scene != null and current_scene.name == "StuckSave")
			check(FileAccess.get_file_as_string(view[1]) == words, where + ": the file is untouched")
			check(current_scene != null and current_scene.name == "StuckSave", where + ": the player is told")
			await leave_window(play)
			if current_scene == null or current_scene.name != "StuckSave": continue
			check(shown_button(current_scene, "BACK TO TITLE") != null, where + ": there is a way out that changes nothing")
			current_scene._again()
			check(FileAccess.get_file_as_string(view[1] + ".kept") == words and not FileAccess.file_exists(view[1]), where + ": starting again keeps the old file")
			for i in 4: await process_frame
			root.get_node("Loader")._path = ""
			unload_current_scene()
			wipe_file(view[1] + ".kept")
			tried += 1
	check(tried == 6, "three saves, two kinds of trouble: %d" % tried)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)


func test_salt_a_save_that_fails_says_so() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	keep(SEA_SAVE, finished_sea().snapshot())
	var subs: Node = root.get_node("Subs")
	for view in [["spine", VOYAGE_SAVE], ["nearwater", SEA_SAVE]]:
		var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
		var before := FileAccess.get_file_as_bytes(view[1])
		# A folder where the temp file goes: the write can't even start.
		var tmp := ProjectSettings.globalize_path(view[1] + ".tmp")
		DirAccess.make_dir_absolute(tmp)
		subs.clear()
		root.set_meta("missed_save", 0)
		for i in 5: play._save()
		for i in 3: await process_frame
		check(subs.showing().begins_with("That didn't save") and subs._queue.is_empty(), view[0] + ": told once: " + subs.showing())
		check(FileAccess.get_file_as_bytes(view[1]) == before, view[0] + ": and the old save stands")
		DirAccess.remove_absolute(tmp)
		await leave_window(play)
	subs.clear()
	root.set_meta("missed_save", 0)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)


func wipe_file(path: String) -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_salt_new_game_asks_before_ending_a_voyage() -> void:
	for old in [false, true]:
		for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)
		if old:
			keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
			keep(SEA_SAVE, finished_sea().snapshot())
		var before := FileAccess.get_file_as_string(SEA_SAVE) if old else ""
		root.set_meta("pirate_fresh_creator", true)
		var play = await in_window("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
		play.allocation.assign([1, 1, 1, 0, 0, 0])
		play._creator()
		for i in 2: await process_frame
		await finger(shown_button(play, "NEXT").get_global_rect().get_center())
		for i in 2: await process_frame
		await finger(shown_button(play, "START MY VOYAGE").get_global_rect().get_center())
		for i in 2: await process_frame
		if old:
			check(shown_button(play, "KEEP MY OLD VOYAGE") != null, "it asks first")
			check(FileAccess.get_file_as_string(SEA_SAVE) == before, "and nothing is lost yet")
			var yes := shown_button(play, "START A NEW ONE")
			if yes != null: await finger(yes.get_global_rect().get_center())
			for i in 2: await process_frame
		check(play.voyage.step == "brief" or play.voyage.step != "unstarted", "the new voyage begins")
		check(not FileAccess.file_exists(SEA_SAVE), "on a clean sea")
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)


## Godot's license, and those of the parts inside it, ask for their words to travel with every copy of the game.
func test_salt_the_licenses_come_with_the_game() -> void:
	for row in LastWatch.new().storybook["credits"]:
		check(not str(row).to_lower().contains("private"), "the last credits don't call a public game private: " + str(row))
	var settings: Node = root.get_node("Settings")
	for canvas in [Vector2i(1560, 720), Vector2i(1280, 720)]:
		for text_size in 4:
			settings.values["text_size"] = text_size
			var where := "%s at text size %d" % [canvas, text_size]
			var play = await in_window("res://scenes/title.tscn", canvas)
			for name in ["SETTINGS", "CREDITS"]:
				var next := shown_button(play, name)
				if next == null: check(false, where + ": no " + name); continue
				next.pressed.emit()
				for i in 3: await process_frame
			var words := shown_text(play)
			check(words.contains("Godot Engine") and words.contains(Engine.get_license_text().strip_edges()), where + ": Godot's notice is there whole")
			check(done_is_in_reach(play, canvas), where + ": the credits can be shut")
			check(await reads_to_the_end(play), where + ": a thumb gets to the end of the license")
			var more := shown_button(play, "OTHER LICENSES")
			check(more != null, where + ": and the way to the rest")
			# Both screens are as tall, so the long list is laid out once per text size.
			if more != null and canvas.x == 1560:
				more.pressed.emit()
				for i in 3: await process_frame
				words = shown_text(play)
				var missing := []
				for part in Engine.get_copyright_info():
					if not words.contains(str(part["name"])): missing.append(part["name"])
				for kind in Engine.get_license_info():
					if not words.contains(str(Engine.get_license_info()[kind]).strip_edges()): missing.append(kind)
				check(missing.is_empty(), where + ": every part and every license: %s" % [missing])
				check(done_is_in_reach(play, canvas), where + ": the licenses can be shut")
				if text_size in [1, 3]: check(await reads_to_the_end(play), where + ": and to the end of the licenses")
			await leave_window(play)
	settings.values["text_size"] = settings.DEFAULTS["text_size"]


## Settings is longer than a phone. A thumb landing on its buttons has to scroll it, and must not press them,
## or move a slider it passes over, not even for a moment.
func test_salt_a_swipe_reaches_the_end_of_settings() -> void:
	var settings: Node = root.get_node("Settings")
	var before: Dictionary = settings.values.duplicate(true)
	for text_size in [1, 3]:
		var where := "text size %d" % text_size
		settings.values["text_size"] = text_size
		var play = await in_window("res://scenes/title.tscn", Vector2i(1560, 720))
		shown_button(play, "SETTINGS").pressed.emit()
		for i in 3: await process_frame
		var sheet: Node = get_nodes_in_group("sheet")[-1]
		var kept: Dictionary = settings.values.duplicate(true)
		var touched := []
		for button in play.find_children("*", "Button", true, false):
			button.pressed.connect(func(): touched.append("pressed " + button.text))
		for slider in sheet.find_children("*", "HSlider", true, false):
			slider.value_changed.connect(func(to): touched.append("%s to %s" % [slider.name, to]))
		var note := func(key): touched.append("set " + str(key))
		settings.changed.connect(note)
		var scroll: ScrollContainer = shown_button(play, "CREDITS").get_parent().get_parent()
		var glass := scroll.get_global_rect()
		for turn in 24:
			# On whichever button is lowest in view, like a thumb does.
			var under: Array = shown_buttons(scroll).filter(func(b): return glass.encloses(b.get_global_rect()))
			if under.is_empty(): break
			var from: Vector2 = under[-1].get_global_rect().get_center()
			var far := 0.0
			await thumb(1, from, true)
			for step in 10:
				far = 18.0 * (step + 1)
				await slide(from - Vector2(0, far), Vector2(0, -18))
			await thumb(1, from - Vector2(0, far), false)
			for i in 6: await physics_frame
			check(touched.is_empty() and settings.values == kept, "%s, swipe %d touches nothing: %s" % [where, turn, touched])
			check(get_nodes_in_group("sheet")[-1] == sheet, "%s, swipe %d: Settings is still on top" % [where, turn])
			if not touched.is_empty() or glass.encloses(shown_button(play, "CREDITS").get_global_rect()): break
		check(glass.encloses(shown_button(play, "CREDITS").get_global_rect()), "%s: swiping gets to CREDITS, at %s of %s" % [where, shown_button(play, "CREDITS").get_global_rect(), glass])
		# The list moves with the thumb, so a slider only passes under it when the list can't move: pulling down at the top.
		scroll.scroll_vertical = 0
		for i in 2: await process_frame
		var start := shown_button(scroll, "GAME MUSIC").get_global_rect().get_center()
		var sfx: Rect2 = sheet.find_child("sfx", true, false).get_global_rect()
		var over := false
		await thumb(1, start, true)
		for step in 10:
			var at := start.lerp(Vector2(start.x + 60, sfx.end.y + 20), (step + 1) / 10.0)
			await slide(at, (Vector2(start.x + 60, sfx.end.y + 20) - start) / 10.0)
			over = over or sheet.find_child("sfx", true, false).get_global_rect().has_point(at)
		await thumb(1, Vector2(start.x + 60, sfx.end.y + 20), false)
		for i in 6: await physics_frame
		check(over, where + ": a swipe really ran over a slider")
		check(touched.is_empty() and settings.values == kept, where + ": and the slider stayed put: %s" % [touched])
		check(get_nodes_in_group("sheet")[-1] == sheet, where + ": with Settings still on top")
		scroll.scroll_vertical = 100000
		for i in 2: await process_frame
		check(glass.encloses(shown_button(play, "CREDITS").get_global_rect()), where + ": CREDITS is in view")
		await finger(shown_button(play, "CREDITS").get_global_rect().get_center())
		for i in 3: await process_frame
		check(touched == ["pressed CREDITS"] and shown_button(play, "OTHER LICENSES") != null, where + ": one tap opens it, once: %s" % [touched])
		settings.changed.disconnect(note)
		await leave_window(play)
	settings.values = before


func slide(at: Vector2, by: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = root.get_final_transform() * at
	drag.relative = by
	Input.parse_input_event(drag)
	await physics_frame   # a thumb takes time, and the list works out its glide from it
	await process_frame


## The last line on the newest sheet can be brought onto the glass.
func reads_to_the_end(under: Node) -> bool:
	var sheets := get_nodes_in_group("sheet").filter(func(one): return under.is_ancestor_of(one) and not one.is_queued_for_deletion())
	var pages: ScrollContainer = sheets[-1].find_children("*", "ScrollContainer", true, false)[0]
	var glass := pages.get_global_rect()
	var bar := pages.get_v_scroll_bar()
	for turn in 60:
		var was := pages.scroll_vertical
		# The license list is hundreds of swipes long. Three from the top, then the last few pages, all by thumb.
		if turn == 3: pages.scroll_vertical = maxi(was, int(bar.max_value - bar.page * 4.0))
		# From near the foot of the page to near its head, and the page is told exactly how far the thumb went.
		var from := Vector2(glass.get_center().x, glass.end.y - 30)
		var by := Vector2(0, -(glass.size.y - 60) / 4.0)
		await thumb(1, from, true)
		for step in 4: await slide(from + by * (step + 1), by)
		await thumb(1, from + by * 4, false)
		await process_frame
		if turn < 3 and pages.scroll_vertical <= was and was < int(bar.max_value - bar.page): return false
		if turn > 3 and pages.scroll_vertical == was: break
	var last: Control = pages.get_child(0).get_child(-1)
	return last.get_global_rect().end.y <= pages.get_global_rect().end.y + 1.0 and last.get_global_rect().end.y > pages.get_global_rect().position.y


## The newest sheet's DONE is on the glass, whole.
func done_is_in_reach(under: Node, canvas: Vector2i) -> bool:
	var sheets := get_nodes_in_group("sheet").filter(func(one): return under.is_ancestor_of(one) and not one.is_queued_for_deletion())
	if sheets.is_empty(): return false
	for button in sheets[-1].find_children("*", "Button", true, false):
		if button.text == "DONE": return Rect2(Vector2.ZERO, canvas).encloses(button.get_global_rect())
	return false


## The update offer and the dev menu both cover the screen while the fight runs on underneath.
func test_salt_nothing_pops_up_over_a_fight() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var menu: Node = root.get_node("DebugMenu")
	var was: bool = menu.enabled
	menu.enabled = true
	change_scene_to_file("res://scenes/pirate/spine.tscn")
	await process_frame
	await until(func(): return current_scene != null and current_scene.is_node_ready())
	check(current_scene != null and current_scene.scene_file_path.ends_with("spine.tscn"), "in a duel: %s" % current_scene)
	check(root.get_node("Updater")._in_play(), "an update waits for the title")
	for i in 3: await thumb(i, Vector2(300 + i * 60, 300), true)
	check(menu.box == null, "two thumbs and a palm don't open the dev menu")
	for i in 3: await thumb(i, Vector2(300 + i * 60, 300), false)
	if menu.box != null: menu.close()
	menu.enabled = was
	unload_current_scene()
	for i in 2: await process_frame
	wipe_file(VOYAGE_SAVE)


## The public phone app is a debug export, so "debug build" can't be what lets the dev menu in.
func test_salt_exported_builds_have_no_dev_menu() -> void:
	check(Config.dev_build(false), "the editor keeps its dev tools")
	check(not Config.dev_build(true), "a build players install has none, debug export or not")
	var menu: Node = root.get_node("DebugMenu")
	var was: bool = menu.enabled
	check(was == Config.dev_build(), "the menu starts out as the build rule says")
	check(not "get_cmdline" in FileAccess.get_file_as_string("res://scripts/debug_menu.gd"), "and no launch switch turns it on")
	menu.enabled = Config.dev_build(true)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await until(func(): return current_scene != null and current_scene.is_node_ready())
	check(current_scene != null and current_scene.scene_file_path.ends_with("title.tscn"), "on the title")
	for i in 3: await thumb(i, Vector2(300 + i * 60, 300), true)
	check(menu.box == null, "three fingers on the title open nothing")
	for i in 3: await thumb(i, Vector2(300 + i * 60, 300), false)
	if menu.box != null: menu.close()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	var version: Control = current_scene.find_child("Version", true, false)
	for i in 5: version.gui_input.emit(tap)
	check(menu.box == null, "nor do five taps on the version")
	if menu.box != null: menu.close()
	var key := InputEventKey.new()
	key.keycode = KEY_F1
	key.pressed = true
	Input.parse_input_event(key)
	for i in 2: await process_frame
	check(menu.box == null, "nor does F1")
	if menu.box != null: menu.close()
	menu.enabled = was
	unload_current_scene()
	for i in 2: await process_frame


func test_salt_silver_and_signs_tell_the_truth() -> void:
	# What a crippled ship's card offers is what the purse gets.
	var ids: Array = ["fleet"]
	var info: Dictionary = Waters.new().data
	for id in info["contracts"]:
		if info["contracts"][id]["category"] == "ship": ids.append(id)
	ids.append_array(info["watch"].keys())
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	for id in ids:
		for choice in ["sink", "rob", "board"]:
			var sea := Waters.new()
			sea.open(0, 0, 400)
			sea.capture = id
			keep(SEA_SAVE, sea.snapshot())
			var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
			var offer := shown_button(play, choice.to_upper())
			check(offer != null, "%s offers %s" % [id, choice])
			var said := int(RegEx.create_from_string("[0-9]+").search(offer.text + " 0").get_string())
			var had: int = play.logbook.silver
			check(play.logbook.finish_capture(choice), "%s %s" % [id, choice])
			check(play.logbook.silver - had == said, "%s %s says %d and pays %d" % [id, choice, said, play.logbook.silver - had])
			await leave_window(play)
	# Going back to the deck doesn't quietly empty the ship purse.
	var rich := Waters.new()
	rich.open(0)
	rich.silver = 30
	keep(SEA_SAVE, rich.snapshot())
	var sea_scene = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	sea_scene._deck()
	for i in 2: await process_frame
	check(sea_scene.logbook.ship_purse() == 30 and shown_button(sea_scene, "LEAVE IT ON THE SHIP") != null, "the captain is asked about the purse")
	sea_scene._go_deck(false)
	check(sea_scene.logbook.ship_purse() == 30, "left aboard, it stays aboard")
	sea_scene._go_deck(true)
	check(sea_scene.logbook.ship_purse() == 0 and int(kept(VOYAGE_SAVE).get("coin", 0)) == 8 + 30, "taken ashore, it arrives")
	root.get_node("Loader")._path = ""
	await leave_window(sea_scene)
	# A harbour that won't have you says why.
	var early := Waters.new()
	early.open(0)
	early.boat = early.harbours[4] + Vector2(1, 1)
	keep(SEA_SAVE, early.snapshot())
	var barred = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	barred._physics_process(1.0 / 60.0)
	check(barred.dock.disabled and barred.aside.text == barred.logbook.route_lock(4) and not barred.aside.text.is_empty(), "the reason is on screen: " + barred.aside.text)
	await leave_window(barred)
	# The deck's chart knows where you have been, and calls the waters what the sea does.
	keep(SEA_SAVE, finished_sea().snapshot())
	var deck = await in_window("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
	deck._chart()
	var marked: int = deck.scroll_menu.find_children("*", "Label", true, false).filter(func(l): return l.text.begins_with("◊  ")).size()
	check(marked == 12, "all twelve harbours are marked: %d" % marked)
	check(deck.voyage.data["regions"] == Waters.new().data["sectors"], "one name for each water")
	await leave_window(deck)
	# Mending never hurts.
	var mended := 0
	for seed in 60:
		var blade: RefCounted = duel_with("watcher", 4)
		blade.rng.seed = seed
		blade.vigour = 7
		for i in 3:
			if blade.trick_preview(i).get("effect", "") != "mend": continue
			var had: int = blade.vigour
			var got: Dictionary = blade.use_trick(i)
			if got.get("passed", false): mended += 1; check(blade.vigour >= had, "a mend that works never costs guard")
	check(mended > 5, "a surgeon mended some of the time: %d" % mended)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: wipe_file(path)


## The name under the icon and in the browser tab, without moving anybody's saves. The package id is what
## a phone goes by, so it never changes.
func test_salt_goes_by_its_own_name() -> void:
	check(ProjectSettings.get_setting("application/config/name") == "Salt & Articles", "the game says its name")
	var preset := ConfigFile.new()
	check(preset.load("res://export_presets.cfg") == OK, "the phone preset opens")
	check(preset.get_value("preset.0.options", "package/name") == "Salt & Articles", "so does the phone icon")
	check(preset.get_value("preset.0.options", "package/unique_name") == "com.duffpowell.piraterpg", "the package id stays put")
	check(OS.get_user_data_dir().ends_with("app_userdata/Pirate RPG"), "saves stay where they were: " + OS.get_user_data_dir())
	for name in DirAccess.get_files_at("res://scripts/pirate"):
		if name.get_extension() == "gd": check(not FileAccess.get_file_as_string("res://scripts/pirate/" + name).contains("Pirate RPG"), name + " still uses the working name")


## A browser has only the font inside the game, so a mark that font can't draw shows as an empty box.
func test_salt_every_mark_can_be_drawn_in_a_browser() -> void:
	var face := ThemeDB.fallback_font
	check(not face.has_char("◆".unicode_at(0)), "the check can tell a missing mark")
	var read := 0
	for folder in ["res://scripts/pirate", "res://scripts", "res://assets"]:
		for name in DirAccess.get_files_at(folder):
			if name.get_extension() not in ["gd", "json"]: continue
			read += 1
			for line in FileAccess.get_file_as_string(folder.path_join(name)).split("\n"):
				if line.strip_edges().begins_with("#"): continue
				for i in line.length():
					var mark := line.unicode_at(i)
					check(mark < 127 or face.has_char(mark), "%s uses %s, which a browser can't draw" % [name, line[i]])
	check(read > 10, "read the scripts and the words: %d" % read)


## START MY VOYAGE starts the game, so it stays whole and on screen however big the text is.
func test_salt_the_first_screen_can_always_be_signed() -> void:
	var settings: Node = root.get_node("Settings")
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			root.set_meta("pirate_fresh_creator", true)
			var play = await in_window("res://scenes/pirate/spine.tscn", canvas)
			for prefix in ["BACK TO TITLE", "NEXT", "GO BACK", "START MY VOYAGE"]:
				if prefix == "GO BACK":
					shown_button(play, "NEXT").pressed.emit()
					for i in 2: await process_frame
				var where := "%s, %s text, %s" % [prefix, settings.TEXT_NAMES[size], canvas]
				var b := shown_button(play, prefix)
				check(b != null, "there: " + where)
				if b == null: continue
				var box := b.get_global_rect()
				check(root.get_visible_rect().encloses(box) and box.size.y >= 48, "on screen: %s %s" % [where, box])
				var above: Node = b.get_parent()
				while above != play:
					if above is ScrollContainer: check(above.get_global_rect().encloses(box), "not cut off by the card: " + where)
					above = above.get_parent()
			await leave_window(play)
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	keep(VOYAGE_SAVE, {})


## A warning lasts well under a second, so a blade or a gun answers when the thumb lands, not when it
## lifts. The left thumb is steering the whole time, as it is on a phone.
func test_salt_fight_buttons_answer_the_thumb_landing() -> void:
	var duel: RefCounted = duel_with("watcher", 0)
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel.snapshot())
	tale.pick("steel")
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "fleet"
	deck.boarding = true
	deck.board_state = {"state": duel.snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
	var battle := Waters.new()
	battle.open(0, 0, 200)
	battle.begin("fleet")
	battle.boat = battle.target + Vector2(12, 0)
	battle.yaw = PI
	var tried := 0
	for view in [["spine", VOYAGE_SAVE, duel.snapshot(), "ATTACK"], ["nearwater", SEA_SAVE, deck.snapshot(), "ATTACK"], ["finale", WATCH_SAVE, tale.snapshot(), "ATTACK"]]:
		for move in ["PARRY", "DODGE", view[3]]:
			keep(VOYAGE_SAVE, duel.snapshot())
			keep(view[1], view[2])
			var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
			var fight: RefCounted = play.story.duel if view[0] == "finale" else (play.board if view[0] == "nearwater" else play.voyage)
			var rudder: Control = play.thumb if view[0] == "finale" else play.stick
			var hold := rudder.get_global_rect().get_center()
			await thumb(0, hold, true)
			check(rudder._touch == 0, view[0] + ": the left thumb holds the stick")
			await steer(0, hold + Vector2(40, 0))
			check(rudder.axis.x > 0.3, view[0] + ": and is pushing it")
			fight.set_rival("watcher")
			fight.danger_clock = float(fight.rival_profile()["telegraph"]) - 0.05
			play._physics_process(1.0 / 60.0)
			var button := shown_button(play, move)
			check(button != null and not button.disabled, "%s shows %s" % [view[0], move])
			await thumb(1, button.get_global_rect().get_center(), true)
			var wait: float = {"PARRY": fight.parry_wait, "DODGE": fight.evade_wait}.get(move, fight.swing_wait)
			check(wait > 0.0, "%s: %s waits for the thumb to lift" % [view[0], move])
			await thumb(1, Vector2(700, 300), false)
			await thumb(0, hold, false)
			tried += 1
			await leave_window(play)
	keep(VOYAGE_SAVE, duel.snapshot())
	keep(SEA_SAVE, battle.snapshot())
	var sea = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	sea._physics_process(1.0 / 60.0)
	var guns: Button = sea.starboard_fire if sea.port_fire.disabled else sea.port_fire
	check(not guns.disabled, "a broadside bears")
	var helm: Vector2 = sea.stick.get_global_rect().get_center()
	await thumb(0, helm, true)
	await steer(0, helm + Vector2(20, -40))
	check(sea.stick.axis.length() > 0.3, "the left thumb is steering")
	check(not guns.disabled, "a broadside still bears")
	await thumb(1, guns.get_global_rect().get_center(), true)
	check(sea.logbook.guns_wait > 0.0, "the guns wait for the thumb to lift")
	check(sea.stick._touch == 0 and sea.stick.axis.length() > 0.3, "firing doesn't let go of the helm")
	await thumb(0, helm, false)
	await thumb(1, Vector2(700, 300), false)
	await leave_window(sea)
	check(tried == 9, "three moves in three duels: %d" % tried)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## Pause each kind of play, then open an ordinary card over it, and each time press everything
## underneath: by finger, by each button's own signal (which no shade can stop), and by each handler.
func test_salt_paused_means_paused() -> void:
	var duel: RefCounted = duel_with("watcher", 0)
	duel._open_rival(5.0)
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel.snapshot())
	tale.pick("steel")
	var walking: Dictionary = tale.snapshot()
	walking["foot"] = [tale.marker().x, tale.marker().y]
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	tale.rival_foot = tale.foot + Vector2(0, -1.0)
	tale.duel._open_rival(5.0)
	var fighting: Dictionary = tale.snapshot()
	var battle := Waters.new()
	battle.open(0, 0, 200)
	battle.begin("fleet")
	battle.boat = battle.target + Vector2(12, 0)
	battle.yaw = PI
	var mouth := Waters.new()
	mouth.open(0)
	mouth.boat = mouth.harbours[1] + Vector2(1, 1)
	var ashore := Waters.new()
	ashore.open(0)
	ashore.arrive(0)
	ashore.port = 1
	ashore.stories[1] = 1
	ashore.foot = ashore.marker()
	var leaving := Waters.new()
	leaving.open(0)
	leaving.arrive(0)
	leaving.foot = Vector2(0, 5)
	var fitting := Waters.new()
	fitting.open(0)
	fitting.arrive(0)
	fitting.silver = 9
	fitting.take_room(0)
	fitting.room_foot = Vector2(0, -1.4)
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "fleet"
	deck.boarding = true
	deck.board_state = {"state": duel.snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
	var sea_acts := ["_fire:port", "_dock", "_cast", "_land", "_room_fit", "_room_leave", "_board_parry", "_board_evade", "_board_cut", "_board_tricks",
		"_jobs", "_shipyard", "_world_chart", "_crew_button", "_log", "_deck_button", "_show_shore_check", "_show_signature"]
	var watch_acts := ["_objective", "_parry", "_dodge", "_strike", "_tricks", "_help"]
	var quay_acts := ["_interact", "_sail", "_chart", "_poster", "_title_button", "_check_button"]
	var asking := Sword.new()
	asking.create(0, 0, [1, 1, 1, 0, 0, 0], 12)
	asking.act("brief")
	var on_deck := Sword.new()
	on_deck.create(0, 0, [1, 1, 1, 0, 0, 0], 12)
	on_deck.step = "answer"
	var views := [["finale", WATCH_SAVE, fighting, watch_acts], ["finale", WATCH_SAVE, walking, watch_acts],
		["spine", VOYAGE_SAVE, duel.snapshot(), ["_swing", "_parry", "_dodge", "_tricks"] + quay_acts],
		["spine", VOYAGE_SAVE, asking.snapshot(), quay_acts], ["spine", VOYAGE_SAVE, on_deck.snapshot(), quay_acts]]
	var cursed := Waters.new()
	cursed.open(0)
	cursed.accept_contract("ebb_thread")
	cursed.boat = cursed.cleanse_point()
	for sea in [battle, mouth, ashore, leaving, fitting, deck, cursed]: views.append(["nearwater", SEA_SAVE, sea.snapshot(), sea_acts])
	var looked := 0
	for view in views:
		for over in ["pause", "card"]:
			if over == "card" and view[2].get("stage", "") == "objectives": continue   # no other card opens there
			keep(VOYAGE_SAVE, duel.snapshot())
			keep(view[1], view[2])
			var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
			play._physics_process(1.0 / 60.0)
			var there := shown_buttons(play)
			if over == "pause": play.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			elif view[0] == "spine": play._chart()
			elif view[0] == "finale": play._tricks()
			else: play._modal("A CARD", "Something to read.")
			for i in 3: await process_frame
			var where: String = "%s %s%s%s, %s up" % [view[0], view[2].get("step", ""), view[2].get("battle", ""), view[2].get("stage", ""), over]
			var slot := "scroll_menu" if view[0] == "spine" else "panel"
			var modal: Control = play.get(slot)
			check(is_instance_valid(modal) and modal.is_visible_in_tree(), where + ": there is a card")
			if over == "pause": check(shown_button(play, "RESUME") != null, where + " pauses on Back")
			var rules: RefCounted = play.get("story") if play.get("story") != null else (play.get("logbook") if play.get("logbook") != null else play.voyage)
			var state := JSON.stringify(rules.snapshot())
			var blade: String = JSON.stringify(play.board.snapshot()) if view[0] == "nearwater" else ""
			var file := kept(view[1])
			there = there.filter(func(b): return is_instance_valid(b) and not b.is_queued_for_deletion() and not modal.is_ancestor_of(b))
			check(there.size() > 0, where + " still has its controls on screen")
			for b in there:
				# The card's own buttons lie over some of them. Those are the card's to answer.
				var spot := b.get_global_rect().get_center()
				if not shown_buttons(modal).any(func(own): return own.get_global_rect().has_point(spot)): await finger(spot)
			for b in there:
				if is_instance_valid(b): b.pressed.emit()
			for act in view[3]:
				var parts: PackedStringArray = act.split(":")
				check(play.has_method(parts[0]), "%s has a handler called %s" % [view[0], parts[0]])
				if parts.size() > 1: play.call(parts[0], parts[1])
				else: play.call(parts[0])
			for tick in 60: play._physics_process(1.0 / 60.0)
			check(JSON.stringify(rules.snapshot()) == state, where + ": a press underneath changed the game")
			if view[0] == "nearwater": check(JSON.stringify(play.board.snapshot()) == blade, where + ": a press underneath changed the deck fight")
			check(same_save(view[1], file), where + ": a press underneath changed the save")
			check(is_instance_valid(modal) and play.get(slot) == modal and not modal.is_queued_for_deletion(), where + ": the same card is still up")
			check(not root.get_node("Loader").busy() and play.is_inside_tree(), where + ": nobody left the scene")
			root.get_node("Loader")._path = ""
			looked += 1
			await leave_window(play)
	check(looked == views.size() * 2 - 1, "every view was tried under both: %d" % looked)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


# ---- Duff, Dec 29: bigger buttons, plain words for each action and why, and a compass to the objective ----

func dial_of(play: Node) -> Control:
	for dial in play.find_children("*", "Control", true, false):
		if dial.is_in_group("compass") and dial.is_visible_in_tree(): return dial
	return null


## The needle has to agree with the picture: where the goal really is on the screen, seen from the player.
func needle_agrees(play: Node, eye: Camera3D, me: Vector3, goal: Vector2, where: String) -> void:
	var dial := dial_of(play)
	check(dial != null, "a compass is up: " + where)
	if dial == null: return
	var away := Vector2(goal.x - me.x, goal.y - me.z)
	check(absf(dial.metres - away.length()) < 0.6, "%s: says %.1f m, is %.1f m" % [where, dial.metres, away.length()])
	if away.length() < 0.5: return
	# A step toward the goal, as the camera draws it.
	var from := eye.unproject_position(Vector3(me.x, 0, me.z))
	var step := eye.unproject_position(Vector3(me.x + away.normalized().x * 0.5, 0, me.z + away.normalized().y * 0.5)) - from
	var shown := Vector2.from_angle(dial.heading - PI * 0.5)
	# The camera looks down at a slant, so up and down are squashed. Put that back before comparing.
	var ahead := -eye.global_basis.z
	step.y /= absf(ahead.y)
	check(absf(shown.angle_to(step)) < 0.35, "%s: the needle is %.0f degrees off the picture" % [where, rad_to_deg(shown.angle_to(step))])


func test_salt_compass_agrees_with_the_picture() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var seen := 0
	# Ashore: every story mark on every island, then the way back to the ship.
	for port in range(1, 12):
		for beat in 4:
			var sea: RefCounted = finished_sea()
			sea.port = port
			sea.last_port = port
			for i in range(port + 1, 12):
				sea.stories[i] = 0
				sea.visited.erase(i)
			sea.stories[port] = beat
			sea.foot = Vector2(1.5, -1.0)
			keep(SEA_SAVE, sea.snapshot())
			var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
			play.set_physics_process(false)
			play.logbook.crew_news.clear()
			play._camera(1.0)
			play._update()
			var where := "%s, step %d" % [sea.port_data(port)["name"], beat]
			if port == 11 and beat == 3: check(dial_of(play) == null, "nothing left to walk to: " + where)
			else:
				needle_agrees(play, play.camera, play.driver.position, sea.marker() if beat < 3 else Vector2(0, 5.05), where)
				check(dial_of(play).goal == (str(sea.port_data(port)["labels"][beat]) if beat < 3 else "Sail to " + str(sea.port_data(port + 1)["name"])), "%s: it says %s" % [where, dial_of(play).goal])
			seen += 1
			await leave_window(play)
	# At sea, facing every way.
	for turn in 8:
		var sea := Waters.new()
		sea.open(0)
		sea.visited.append(0)
		sea.boat = Vector2(4, -20)
		sea.yaw = turn * TAU / 8.0 + 0.2
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		play._camera(1.0)
		play._update()
		needle_agrees(play, play.camera, Vector3(4, 0, -20), sea.harbours[1], "at sea, heading %d" % turn)
		seen += 1
		await leave_window(play)
	# On the quay, and on the last pier.
	var landing := Sword.new()
	landing.create(0, 0, [1, 1, 1, 0, 0, 0], 12)
	var state: Dictionary = landing.snapshot()
	state["world_position"] = [-3.0, 1.0]
	keep(VOYAGE_SAVE, state)
	var quay = await in_window("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
	quay.set_physics_process(false)
	quay._camera(1.0)
	quay._sync_hud()
	needle_agrees(quay, quay.camera, quay.hero.position, Vector2(quay.mark_position.x, quay.mark_position.z), "the first quay")
	await leave_window(quay)
	for route in ["words", "water", "steel"]:
		var tale := LastWatch.new()
		tale.begin(finished_sea(), landing.snapshot())
		tale.pick(route)
		keep(WATCH_SAVE, tale.snapshot())
		var pier = await in_window("res://scenes/pirate/finale.tscn", Vector2i(1560, 720))
		pier.set_physics_process(false)
		pier._camera(1.0)
		pier._status()
		needle_agrees(pier, pier.lens, pier.hero.position, tale.marker(), "the last pier, " + route)
		await leave_window(pier)
	check(seen == 52, "every mark was looked at: %d" % seen)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## Whatever the story needs next, the compass has to name it, or a player who trusts it gets stuck.
func test_salt_compass_never_points_at_a_locked_door() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var cases := []
	var no_brace: RefCounted = finished_sea()
	no_brace.hold_upgraded = false
	cases.append([no_brace, "Caulk Key", "no brace yet"])
	var no_purse: RefCounted = finished_sea()
	no_purse.prize = false
	cases.append([no_purse, "Three Pennies", "treasure still buried"])
	cases.append([finished_sea(), "Skelffin", "everything done"])
	for case in cases:
		var sea: RefCounted = case[0]
		if case[1] != "Skelffin":
			for i in range(4, 12): sea.stories[i] = 0
			sea.visited.assign([0, 1, 2, 3])
		sea.port = -1
		sea.boat = Vector2(0, -60)
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play._update()
		check(dial_of(play) != null and dial_of(play).goal == case[1], "%s: it points to %s" % [case[2], dial_of(play).goal if dial_of(play) != null else "nothing"])
		await leave_window(play)
	# A job you took, then the cure for a curse, come before the next harbour. A foe comes before all of them.
	var busy := Waters.new()
	busy.open(0, 0, 200)
	busy.boat = Vector2(0, -30)
	busy.accept_contract("bell_scrap")
	keep(SEA_SAVE, busy.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play._update()
	check(dial_of(play).goal == "The Bell Scrap", "it points to the job")
	play.logbook.accept_contract("ebb_thread")
	play._update()
	check(dial_of(play).goal == "Ebb Thread", "it points to the cure")
	play.logbook.begin("fleet")
	play._update()
	check(dial_of(play).goal == "The Measured Fleet cutter", "it points to the fight")
	await leave_window(play)
	# An optional dig stays a riddle until the clue is earned.
	for knows in [false, true]:
		var sea: RefCounted = finished_sea()
		sea.port = 4
		sea.stories[11] = 0
		if knows: sea.chart_aids["4"] = "earned"
		keep(SEA_SAVE, sea.snapshot())
		play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.logbook.crew_news.clear()
		play._update()
		check((dial_of(play).goal == "Dig up the treasure") == knows, "the riddle is %s: %s" % ["solved" if knows else "left alone", dial_of(play).goal])
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## A tap lasts several frames. A button that is switched off and on in between forgets the finger.
func test_salt_gold_button_keeps_the_finger_on_it() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	keep(SEA_SAVE, finished_sea().snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play.logbook.crew_news.clear()
	play._update()
	var gold := shown_button(play, "FACE THE NAVY")
	check(gold != null and not gold.disabled, "the last button is ready")
	var spot := gold.get_global_rect().get_center()
	await thumb(1, spot, true)
	for i in 4: play._physics_process(1.0 / 60.0)
	await thumb(1, spot, false)
	check(shown_button(play, "SAIL TO THE LAST WATCH") != null, "a slow tap opens the card")
	await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Codex's review of 7c1b8c7 (PR #17): sail round a fight you can't skip and the compass used to say you had
## arrived at a harbour that wouldn't open. For every such fight, come in from the far side of the harbour.
func test_salt_compass_leads_to_the_fight_that_bars_the_harbour() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var info: Dictionary = Waters.new().data
	var gates := {2: ["fleet", info["fleet"], 18.0], 3: ["monster", info["monster"], 18.0]}
	for id in info["watch"]: gates[int(info["watch"][id]["gate"])] = [id, info["watch"][id], 19.0]
	check(gates.size() == 5, "five fights bar a harbour: %d" % gates.size())
	var arrived_far := 0
	for gate: int in gates:
		var id: String = gates[gate][0]
		var spot := Waters.point(gates[gate][1]["at"])
		for beaten in [false, true]:
			var sea: RefCounted = finished_sea()
			for i in range(gate, 12):
				sea.stories[i] = 0
				sea.visited.erase(i)
			if gate <= 3:
				sea.prize = false
				sea.hold_upgraded = gate > 2
			if gate == 2: sea.fleet_done = beaten
			elif gate == 3: sea.monster_done = beaten
			elif not beaten: sea.contracts_done.erase(id)
			sea.port = -1
			# In the harbour mouth, as far from the fight as the mouth allows.
			sea.boat = sea.harbours[gate] + (sea.harbours[gate] - spot).normalized() * 3.9
			var where := "%s, %s" % [sea.port_data(gate)["name"], "beaten" if beaten else "not beaten"]
			var out_of_reach: bool = sea.boat.distance_to(spot) >= float(gates[gate][2])
			if out_of_reach and not beaten: arrived_far += 1
			keep(SEA_SAVE, sea.snapshot())
			var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
			play.logbook.crew_news.clear()
			play.set_physics_process(false)
			play.logbook.steer(1.0 / 60.0, 0.0, 0.0)
			play._update()
			var dial := dial_of(play)
			if beaten:
				check(dial.goal == sea.port_data(gate)["name"] and dial.here, where + ": now it says you are here: " + dial.goal)
				check(not play.dock.disabled, where + ": and you can land")
			else:
				check((play.logbook.battle == id) == not out_of_reach, where + ": the fight starts only in its own range: " + play.logbook.battle)
				check(dial.goal == gates[gate][1]["name"] and not dial.here, where + ": the needle stays on the fight: " + dial.goal)
				check(play.dock.disabled, where + ": the harbour is shut")
				needle_agrees(play, play.camera, Vector3(play.logbook.boat.x, 0, play.logbook.boat.y), play.logbook.target if play.logbook.battle != "" else spot, where)
				if out_of_reach:
					# Follow the needle and the fight begins.
					for step in 400:
						if play.logbook.battle != "": break
						var way := wrapf(atan2(spot.x - play.logbook.boat.x, spot.y - play.logbook.boat.y) - play.logbook.yaw, -PI, PI)
						play.logbook.steer(1.0 / 60.0, clampf(way * 2.0, -1, 1), 1.0 if absf(way) < 0.5 else 0.0)
					check(play.logbook.battle == id, where + ": following it starts the fight")
			await leave_window(play)
	check(arrived_far > 0, "at least one harbour can be reached without the fight: %d" % arrived_far)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Every action says what it does and why, in a line short enough to read at a glance.
func test_salt_every_action_says_why() -> void:
	var sea := Waters.new()
	for port in range(1, 12):
		var d: Dictionary = sea.port_data(port)
		check(d["whys"].size() == 3 and d.get("steps", []).size() == d.get("step_whys", []).size(), "%s: a reason for each step" % d["name"])
		for words in d["labels"] + d["whys"] + d.get("steps", []) + d.get("step_whys", []): check(str(words).length() in range(4, 35), "%s: %s" % [d["name"], words])
	var tale := LastWatch.new()
	for route in tale.storybook["routes"]: check(tale.storybook["routes"][route]["whys"].size() == tale.storybook["routes"][route]["actions"].size(), "a reason for each step: " + route)
	# In the scenes, only the plainest buttons get by without a second line.
	var plain := ["MAP", "MENU", "PAUSE"]
	var battle := Waters.new()
	battle.open(0, 0, 200)
	battle.begin("fleet")
	battle.boat = battle.target + Vector2(12, 0)
	var ashore: RefCounted = finished_sea()
	ashore.port = 1
	ashore.stories[1] = 1
	ashore.foot = ashore.marker()
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	for view in [["spine", {}], ["nearwater", battle.snapshot()], ["nearwater", ashore.snapshot()]]:
		if not view[1].is_empty(): keep(SEA_SAVE, view[1])
		var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
		play._physics_process(1.0 / 60.0)
		for b in shown_buttons(play):
			var why := b.get_node_or_null("Why") as Label
			check(plain.has(b.text) or (why != null and why.text.length() > 3), "%s says why" % b.text)
			if why != null:
				check(b.get_global_rect().encloses(why.get_global_rect()), "%s: the reason fits inside: %s in %s" % [b.text, why.get_global_rect(), b.get_global_rect()])
				check(absf(why.get_global_rect().get_center().x - b.get_global_rect().get_center().x) < 1.0, "%s: the reason sits in the middle" % b.text)
		play._menu()
		for i in 3: await process_frame
		for b in shown_buttons(play): check(b.size.y >= 84, "%s is big enough for a thumb: %s" % [b.text, b.size])
		check(shown_button(play, "SAVE AND QUIT") != null, "the menu is up")
		await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## The phone's home screen shows the game's own picture (Duff, Jan 1 2027, from the icon sheet: "2, 7 and 10"). Leave one of these out
## and the export quietly cuts up the square project icon, and ships the engine's robot as the one-colour version.
func test_the_app_has_its_own_icon() -> void:
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "export presets open")
	var art := {}
	for want in [["main_192x192", 192], ["adaptive_foreground_432x432", 432], ["adaptive_background_432x432", 432], ["adaptive_monochrome_432x432", 432]]:
		var path := str(presets.get_value("preset.0.options", "launcher_icons/" + want[0], ""))
		var image := Image.new()
		var read := path != "" and image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK
		check(read, "%s has a picture: '%s'" % [want[0], path])
		if not read: continue
		check(image.get_size() == Vector2i(want[1], want[1]), "%s is %s" % [want[0], image.get_size()])
		art[want[0]] = image
	check(str(ProjectSettings.get_setting("application/config/icon")) == str(presets.get_value("preset.0.options", "launcher_icons/main_192x192", "none")), "the browser tab shows the same one")
	if art.size() < 4: return
	check(art["adaptive_background_432x432"].detect_alpha() == Image.ALPHA_NONE, "the back layer fills the whole shape")
	# Phones show the middle two thirds, in a shape of their own. A blank or solid one-colour layer shows up as a plain disc.
	for layer in ["adaptive_foreground_432x432", "adaptive_monochrome_432x432"]:
		var solid := 0
		for y in range(72, 360, 4):
			for x in range(72, 360, 4):
				if art[layer].get_pixel(x, y).a > 0.5: solid += 1
		var part := solid / 5184.0
		check(part > 0.10 and part < 0.90, "%s draws something: %.0f%% of what shows is solid" % [layer, part * 100.0])


# ---- Duff, Jan 1: sword fights, ship fights and talking each get controls of their own, in one look ----

## The round button that is lit is the one the rules are asking for, in every duel, and never two at once.
func test_salt_the_lit_button_is_the_right_one() -> void:
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "fleet"
	deck.boarding = true
	deck.board_state = {"state": duel_with("hunter", 0).snapshot(), "hero": [0, 0], "foe": [0, -1.0], "dash": [0, 0]}
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
	tale.pick("steel")
	for action in ["set_receipt", "take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	var seen := {}
	for view in [["spine", VOYAGE_SAVE, duel_with("watcher", 0).snapshot()], ["spine", VOYAGE_SAVE, duel_with("breaker", 0).snapshot()],
		["nearwater", SEA_SAVE, deck.snapshot()], ["finale", WATCH_SAVE, tale.snapshot()]]:
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		keep(view[1], view[2])
		var play = await in_window("res://scenes/pirate/%s.tscn" % view[0], Vector2i(1560, 720))
		play.set_physics_process(false)
		var fight: RefCounted = play.story.duel if view[0] == "finale" else (play.board if view[0] == "nearwater" else play.voyage)
		for tick in 900:
			fight.vigour = 6
			if tick % 300 == 200: fight._open_rival(0.6)
			play._physics_process(1.0 / 60.0)
			var on := shown_buttons(play).filter(func(b): return b.get("lit") == true and not b.disabled).map(func(b): return b.text)
			var asked: String = fight.cue()
			var right := "ATTACK" if asked.begins_with("OPEN") else asked.trim_suffix(" NOW")
			check(on.size() <= 1, "%s: one at a time: %s" % [view[0], on])
			if on.is_empty(): continue
			check(on[0] == right, "%s: %s is lit and the rules want %s" % [view[0], on[0], right])
			seen[view[0] + on[0]] = true
		await leave_window(play)
	for want in ["spineATTACK", "spinePARRY", "spineDODGE", "nearwaterATTACK", "nearwaterPARRY", "nearwaterDODGE", "finalePARRY", "finaleDODGE", "finaleATTACK"]:
		check(seen.has(want), want + " lit up at least once")
	for path in [VOYAGE_SAVE, SEA_SAVE, WATCH_SAVE]: keep(path, {})


## A round button is round to a thumb too, and its words stay on the disc at every text size.
func test_salt_round_buttons_are_round() -> void:
	var settings: Node = root.get_node("Settings")
	var Round = load("res://scripts/pirate/round.gd")
	var face := ThemeDB.fallback_font
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for what in [["ATTACK", "wait for it", 168], ["TRICKS", "4 left", 126], ["DODGE", "heavy blow", 126], ["FIRE RIGHT", "not lined up", 140], ["FIRE LEFT", "under water", 140]]:
			var b: Button = Round.make(what[0], "sword", func(): pass, what[1], what[2])
			root.add_child(b)
			b.size = b.custom_minimum_size
			await process_frame
			var where := "%s, %s text" % [what[0], settings.TEXT_NAMES[size]]
			check(b.size == Vector2.ONE * what[2], where + ": it keeps its size: %s" % b.size)
			check(b.size.x >= 84.0, where + ": big enough for a thumb")
			check(b._has_point(b.size * 0.5) and not b._has_point(Vector2(3, 3)) and not b._has_point(b.size - Vector2(3, 3)), where + ": the corners are not the button")
			var r: float = b.across * 0.5
			for line in [[face.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.spelled).x, 0.655 * b.across], [face.get_string_size(what[1], HORIZONTAL_ALIGNMENT_LEFT, -1, b._when.get_theme_font_size("font_size")).x, 0.80 * b.across]]:
				var room := 2.0 * sqrt(maxf(0.0, r * r - (line[1] - r) * (line[1] - r)))
				check(line[0] <= room, "%s: %.0f wide on a disc %.0f across there" % [where, line[0], room])
			check(b.spelled >= 15, where + ": readable: %d" % b.spelled)
			b.queue_free()
	settings.values["text_size"] = settings.DEFAULTS["text_size"]


## The dial of a ship fight shows the enemy where the picture does, and its bright wedge is where a gun really bears.
func test_salt_the_helm_tells_the_truth() -> void:
	var sea := Waters.new()
	sea.open(0, 0, 200)
	sea.begin("fleet")
	sea.boat = sea.target + Vector2(12, 0)
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	keep(SEA_SAVE, sea.snapshot())
	var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	play.set_physics_process(false)
	check(play.helm.visible and not play.compass.visible, "the helm is up in place of the compass")
	var lit := {"port": 0, "starboard": 0, "": 0}
	for far in [6.0, 14.0, 21.0, 26.0]:
		for turn in 24:
			play.logbook.boat = play.logbook.target + Vector2(far, 0)
			play.logbook.yaw = turn * TAU / 24.0 + 0.05
			play._update()
			var helm: Control = play.helm
			var side: String = play.logbook.aim_side()
			lit[side] += 1
			var off: float = absf(absf(wrapf(helm.heading, -PI, PI)) - PI * 0.5)
			var in_wedge: bool = off < helm.WEDGE and helm.metres <= helm.reach
			check(in_wedge == (side != ""), "%.0f m, turn %d: the wedge says %s, the guns say '%s'" % [far, turn, in_wedge, side])
			if side != "": check((side == "starboard") == (sin(helm.heading) > 0.0), "%.0f m, turn %d: on the right side" % [far, turn])
			check(play.port_fire.lit == (side == "port") and play.starboard_fire.lit == (side == "starboard"), "%.0f m, turn %d: only the gun that bears is lit" % [far, turn])
	check(lit["port"] > 5 and lit["starboard"] > 5 and lit[""] > 5, "both sides and neither were tried: %s" % lit)
	check(play.port_fire.get_global_rect().end.x < play.helm.get_global_rect().get_center().x and play.starboard_fire.get_global_rect().position.x > play.helm.get_global_rect().get_center().x, "each gun is on its own side of the ship")
	play.logbook.yaw = 0.7
	play._camera(1.0)
	play._update()
	needle_agrees(play, play.camera, Vector3(play.logbook.boat.x, 0, play.logbook.boat.y), play.logbook.target, "the helm")
	await leave_window(play)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Somebody talking has a face, a name and your answers, along the bottom. A bargain shows exactly what it costs and pays.
func test_salt_talk_and_bargains_have_their_own_sheets() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var Deal = load("res://scripts/pirate/deal.gd")
	var settings: Node = root.get_node("Settings")
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			for port in range(1, 12):
				var sea: RefCounted = finished_sea()
				sea.port = port
				sea.stories[port] = 2
				sea.foot = sea.marker()
				sea.silver = 9
				keep(SEA_SAVE, sea.snapshot())
				var set_up := await stage("res://scenes/pirate/nearwater.tscn", canvas)
				var play = set_up[1]
				play.logbook.crew_news.clear()
				play._choice()
				for i in 4: await process_frame
				var d: Dictionary = sea.port_data(port)
				var where := "%s, %s text, %s" % [d["name"], settings.TEXT_NAMES[size], canvas]
				var box: Rect2 = play.panel.get_global_rect()
				check(Rect2(Vector2.ZERO, canvas).encloses(box) and absf(box.end.y - canvas.y) < 20.0, where + ": along the bottom, whole: %s" % box)
				check(shown_text(play.panel).contains(str(d["lines"][2])), where + ": what they say is there")
				var who: String = play._speaker()
				if not who.is_empty(): check(shown_text(play.panel).contains(who.to_upper()), where + ": and who says it")
				# Dolle, Linch and Soss have no portrait yet, so they get their name alone.
				check(play.panel.face.visible == (port not in [6, 8, 11]) and (not play.panel.face.visible or play.panel.face.texture != null), where + ": with their face, if it has been painted")
				check(shown_button(play.panel, str(d["share"])) != null and shown_button(play.panel, str(d["keep"])) != null, where + ": and both answers")
				check(not play.slate.visible, where + ": the words at the top step aside")
				play._close()
				check(play.slate.visible, where + ": and come back")
				await strike(set_up[0])
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	# The table names the same price the rules charge, and its dice are the ones that were rolled.
	var paid := 0
	for purse in [0, 1, 9]:
		var sea: RefCounted = finished_sea()
		sea.port = 5
		sea.foot = Vector2.ZERO
		sea.silver = purse
		keep(SEA_SAVE, sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		play.logbook.crew_news.clear()
		var facts: Dictionary = play.logbook.shore_facts(play.captain_sheet)
		play._show_shore_check()
		for i in 2: await process_frame
		var said := shown_text(play.panel)
		check(said.contains("YOU RISK\n" + ("%d silver" % facts["cost"] if int(facts["cost"]) > 0 else "Nothing")), "with %d silver it risks %d: %s" % [purse, facts["cost"], said])
		check(said.contains("YOU COULD GET\n3 silver"), "and could pay 3")
		var had: int = play.logbook.ship_purse()
		shown_button(play.panel, "ROLL THE DICE").pressed.emit()
		for i in 2: await process_frame
		var result: Dictionary = play.logbook.shore_rolls["5"]
		check(play.logbook.ship_purse() - had == (3 if result["passed"] else -int(result["cost"])), "the purse moved by what the table said")
		var pictures: Array = play.panel.find_children("*", "TextureRect", true, false).map(func(t): return t.texture)
		for n in result["dice"]: check(pictures.has(Deal.DICE[int(n) - 1]), "a die shows %d" % n)
		paid += 1
		await leave_window(play)
	check(paid == 3, "three purses")
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## Duff, Jan 1: explain the stats and bonuses. Every promise on the first screens is checked against the real dice:
## give each number one more point, see which rolls in the whole game get easier, and compare with what it says.
func test_salt_the_stats_do_what_the_first_screens_say() -> void:
	var Gifts = load("res://scripts/pirate/gifts.gd")
	var book: Dictionary = Waters.new().data
	var voyage: Dictionary = Sword.new().data
	var told := 0
	for role in 7:
		for origin in 5:
			for stat in 6:
				var plain := [1, 1, 1, 1, 1, 1]
				var more := plain.duplicate()
				more[stat] += 1
				var moved := {"skills": 0, "tricks": 0, "ways": [], "deals": 0}
				# The sword tricks and the way past the clerk.
				var odds := []
				for sheet in [plain, more]:
					var game := Sword.new()
					game.create(origin, role, [1, 1, 1, 0, 0, 0], 3)
					game.stats.assign(sheet)
					var row := {}
					for way in ["talk", "sneak", "climb"]: row[way] = game.trial_preview(way, false)["pairs"]
					game.step = "challenge"
					game.act("challenge")
					for i in 4: row["trick%d" % i] = game.trick_preview(i)["pairs"]
					odds.append(row)
				for key: String in odds[0]:
					if odds[1][key] <= odds[0][key]: continue
					if key.begins_with("trick"): moved["tricks"] += 1
					else: moved["ways"].append(key)
				# Every island: its class skill and its deal.
				for port in range(1, 12):
					var sea: RefCounted = finished_sea()
					sea.class_choice = role
					sea.origin_choice = origin
					sea.port = port
					sea.foot = Vector2.ZERO
					var one: Dictionary = sea.shore_facts(plain)
					if not one.is_empty() and sea.shore_facts(more)["pairs"] > one["pairs"]: moved["deals"] += 1
					var skill: Dictionary = sea.signature_here()
					if skill.is_empty(): continue
					sea.foot = Waters.point(skill["at"])
					if sea.signature_facts(more)["pairs"] > sea.signature_facts(plain)["pairs"]: moved["skills"] += 1
				var said: Array = Gifts.uses(role, origin, stat)
				var line := ", ".join(said)
				var where := "%s from %s, %s: %s" % [voyage["classes"][role], voyage["origins"][origin]["name"], voyage["stats"][stat], line]
				var words: Array = Gifts.WORDS
				check(said.size() == int(moved["skills"] > 0) + int(moved["tricks"] > 0) + moved["ways"].size() + int(moved["deals"] > 0), "%s, and really %s" % [where, moved])
				if moved["skills"] > 0: check(line.contains("all your class skills" if moved["skills"] == 5 else words[moved["skills"]] + " class skills"), where + ": class skills %d" % moved["skills"])
				if moved["tricks"] > 0: check(line.contains(words[moved["tricks"]] + " of your four sword tricks"), where + ": tricks %d" % moved["tricks"])
				for way in moved["ways"]: check(line.contains({"talk": "talking", "sneak": "sneaking", "climb": "climbing"}[way]), where + ": " + way)
				if moved["deals"] > 0: check(line.contains("deals on " + words[moved["deals"]]), where + ": deals %d" % moved["deals"])
				if said.is_empty(): check(Gifts.uses_line(role, origin, stat).begins_with("Nothing uses this"), where + ": it says so")
				told += 1
	check(told == 210, "every class, hometown and number: %d" % told)
	# Hometowns: the points you start with, and who makes a deal easier or harder.
	for origin in 5:
		var line: String = Gifts.home_line(origin)
		for i in 6:
			var n := int(voyage["origins"][origin]["stats"][i])
			check(line.contains("+%d %s" % [n, voyage["stats"][i]]) == (n > 0), "%s: %s" % [line, voyage["stats"][i]])
		for port in range(1, 12):
			var deltas := []
			for who in [origin, (origin + 1) % 5]:
				var sea: RefCounted = finished_sea()
				sea.origin_choice = who
				sea.port = port
				sea.foot = Vector2.ZERO
				deltas.append(int(sea.shore_facts([0, 0, 0, 0, 0, 0]).get("origin_effect", 0)))
			check(line.contains(str(book["ports"][port]["name"])) == (deltas[0] != 0), "%s: %s moves the odds by %d" % [line, book["ports"][port]["name"], deltas[0]])
			if deltas[0] != 0: check(line.contains("easier" if deltas[0] < 0 else "harder"), line)
	check(Gifts.worth(10, 0) == 17 and Gifts.worth(10, 1) == 28 and Gifts.worth(10, 2) == 42, "the example on the page is right")
	# And the page shows all of it.
	root.set_meta("pirate_fresh_creator", true)
	var play = await in_window("res://scenes/pirate/spine.tscn", Vector2i(1560, 720))
	check(shown_text(play).contains(Gifts.home_line(0)) and shown_text(play).contains(Gifts.class_line(0)), "page one explains the picked hometown and class")
	shown_button(play, "NEXT").pressed.emit()
	for i in 2: await process_frame
	for stat in 6: check(shown_text(play).contains(Gifts.uses_line(0, 0, stat)), "page two explains " + str(voyage["stats"][stat]))
	await leave_window(play)
	keep(VOYAGE_SAVE, {})


## Stopping a ship gives three pictures to choose from, and each does what it says to your purse and your name.
func test_salt_a_stopped_ship_has_its_own_sheet() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	var settings: Node = root.get_node("Settings")
	for size in settings.TEXT_NAMES.size():
		settings.values["text_size"] = size
		for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
			var sea := Waters.new()
			sea.open(0, 0, 400)
			sea.capture = "courier"
			keep(SEA_SAVE, sea.snapshot())
			var set_up := await stage("res://scenes/pirate/nearwater.tscn", canvas)
			var where := "%s text, %s" % [settings.TEXT_NAMES[size], canvas]
			var box: Rect2 = set_up[1].panel.get_global_rect()
			check(set_up[1].panel.name == "Prize" and Rect2(Vector2.ZERO, canvas).encloses(box) and absf(box.end.y - canvas.y) < 20.0, where + ": its own sheet along the bottom: %s" % box)
			for prefix in ["SINK", "ROB ·", "BOARD ·"]:
				var b := shown_button(set_up[1].panel, prefix)
				check(b != null and box.encloses(b.get_global_rect()), "%s: %s is all there" % [where, prefix])
				if b == null or size > 2: continue
				var pic: Control = b.get_node("Picture")
				var why: Control = b.get_node("Why")
				check(pic.texture != null and pic.size.y > 90.0 and pic.get_global_rect().end.y < why.get_global_rect().position.y and b.get_global_rect().encloses(why.get_global_rect()), "%s: %s has its picture over its words" % [where, prefix])
			await strike(set_up[0])
	settings.values["text_size"] = settings.DEFAULTS["text_size"]
	for choice in [["sink", -2], ["rob", 0], ["board", 1]]:
		var sea := Waters.new()
		sea.open(0, 0, 400)
		sea.capture = "courier"
		sea.finish_capture(choice[0])
		check(sea.reputation == choice[1], "%s moves your name by %d" % [choice[0], sea.reputation])
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## A real finger on a real fight: the middle and the edge of each round button work, the corners of its square don't.
func test_salt_a_finger_finds_the_round_buttons() -> void:
	keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
	for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
		var play = await in_window("res://scenes/pirate/spine.tscn", canvas)
		play.set_physics_process(false)
		var pressed := []
		for b: Button in [play.action, play.parry_button, play.dodge_button, play.trick_button]:
			for old in b.pressed.get_connections(): b.pressed.disconnect(old["callable"])
			b.pressed.connect(func(): pressed.append(b.text))
			b.disabled = false
		for b: Button in [play.action, play.parry_button, play.dodge_button, play.trick_button]:
			var box := b.get_global_rect()
			var mid := box.get_center()
			for way in [Vector2.ZERO, Vector2(0.46, 0), Vector2(0, -0.46), Vector2(-0.32, 0.32)]:
				pressed.clear()
				await finger(mid + way * box.size.x)
				check(pressed == [b.text], "%s at %s, %s: %s" % [b.text, way, canvas, pressed])
			for corner in [box.position + Vector2(4, 4), box.end - Vector2(4, 4), Vector2(box.end.x - 4, box.position.y + 4), Vector2(box.position.x + 4, box.end.y - 4)]:
				pressed.clear()
				await finger(corner)
				check(pressed.is_empty(), "%s: its corner pressed %s, %s" % [b.text, pressed, canvas])
		await leave_window(play)
	# A class skill is gone once tried, so the sheet has to say so before you roll.
	var sea: RefCounted = finished_sea()
	sea.port = 1
	sea.foot = Waters.point(sea.signature_here()["at"])
	keep(SEA_SAVE, sea.snapshot())
	var shore = await in_window("res://scenes/pirate/nearwater.tscn", Vector2i(1560, 720))
	shore.set_physics_process(false)
	shore.logbook.crew_news.clear()
	shore._show_signature()
	check(shown_text(shore.panel).contains("only get one try"), "the class skill warns it is one try")
	shore._close()
	shore.logbook.foot = Vector2.ZERO
	shore.logbook.port = 5
	shore._show_shore_check()
	check(shown_text(shore.panel).contains("only get one try"), "so does a deal")
	await leave_window(shore)
	for path in [VOYAGE_SAVE, SEA_SAVE]: keep(path, {})


## The last duel, finished the way a player finishes it: the last cut, a trick, and the blow that beats you.
## Codex's review of fc6d1f5a (PR #21): the hearts on screen have to say who fell, in all three.
func test_salt_the_last_duel_shows_who_fell() -> void:
	for how in ["cut", "trick", "beaten"]:
		var tale := LastWatch.new()
		tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
		tale.pick("steel")
		for action in ["set_receipt", "take_guard"]:
			tale.foot = tale.marker()
			tale.interact(action)
		tale.rival_foot = tale.foot + Vector2(0, -1.1)
		keep(VOYAGE_SAVE, duel_with("watcher", 0).snapshot())
		keep(WATCH_SAVE, tale.snapshot())
		var play = await in_window("res://scenes/pirate/finale.tscn", Vector2i(1560, 720))
		play.set_physics_process(false)
		var fight: RefCounted = play.story.duel
		fight.vigour = 1 if how == "beaten" else 4
		fight.rival_vigour = 5 if how == "beaten" else 1
		play._physics_process(1.0 / 60.0)
		match how:
			"cut":
				fight._open_rival(3.0)
				play._physics_process(1.0 / 60.0)
				play.cut.pressed.emit()
			"trick":
				for seed in 400:               # a roll that works, found the honest way
					fight.rng.seed = seed
					var luck := RandomNumberGenerator.new()
					luck.seed = seed
					if luck.randi_range(1, 6) + luck.randi_range(1, 6) == 12: break
				play._tricks()
				var narrow := shown_button(play.panel, "Narrow cut")
				check(narrow != null, "the trick that cuts is offered")
				narrow.pressed.emit()
			"beaten":
				for tick in 900:
					if play.curtain > 0.0: break
					play._physics_process(1.0 / 60.0)
		for i in 2: await process_frame
		check(play.curtain > 0.0, how + ": it ends the duel")
		var hearts: Control = play.score
		check(hearts.is_visible_in_tree(), how + ": the hearts are up")
		if how == "beaten": check(hearts.you == ["YOU", 0, 6] and hearts.them[1] == 5, "beaten: none left for you, theirs as they were: %s %s" % [hearts.you, hearts.them])
		else: check(hearts.you[1] == 4 and hearts.them[1] == 0, "%s: none left for them, yours as they were: %s %s" % [how, hearts.you, hearts.them])
		check(hearts.them[2] == int(fight.rival_profile()["vigour"]), how + ": out of as many as there were")
		await leave_window(play)
	for path in [VOYAGE_SAVE, WATCH_SAVE]: keep(path, {})


# A successful heavy dodge is judged at the start of the roll. Its whole point
# is to leave the enemy's reach before their blade arrives.
func test_salt_counter_needs_a_real_dodge() -> void:
	for role in 7:
		var v = duel_with("breaker", role)
		v.danger_clock = 0.21
		v.fight_tick(0.01, 1.2)
		v.dodge()
		for i in 3: v.fight_tick(0.08, 3.1)
		check(v.cue().contains("COUNTER"), "show the earned counter after dodging Pell")
		var before: int = v.rival_vigour
		var damage: int = v.role_profile()["damage"]
		check(v.swing(1.2) and before - v.rival_vigour == damage + 2, "class %d gets just one extra point over a riposte" % role)
		check(is_equal_approx(v.swing_wait, float(v.role_profile()["cooldown"])) and not v.swing(1.2), "no repeat through recovery")
		for i in 7: v.fight_tick(0.1, 1.2)
		check(v.swing(1.2) and before - v.rival_vigour == damage * 2 + 2, "second cut is ordinary")
	for case in ["idle","far","quick","trick","early","expired","parry"]:
		var v = duel_with("watcher" if case in ["quick","parry"] else "breaker", 0)
		var gap := 8.0 if case in ["idle","far"] else 1.2
		v.danger_clock = 0.9 if case == "early" else 0.18
		v.fight_tick(0.01, gap)
		match case:
			"trick": v.slip = 1.0
			"parry": v.parry()
			"idle": pass
			_: v.dodge()
		for i in (21 if case == "expired" else (10 if case == "early" else 2)): v.fight_tick(0.1, gap)
		check(not v.cue().contains("COUNTER"), case + " earns no bonus")
		var hp: int = v.rival_vigour
		v.swing(1.2)
		check(hp - v.rival_vigour <= 2, case + " cannot cash a hidden bonus")


func test_salt_counter_reach_and_recovery() -> void:
	var follow := preload("res://scripts/pirate/return_cut.gd").new()
	root.add_child(follow)
	check(follow.is_in_group("tunable") and follow.TUNE.has("bonus_damage") and follow.TUNE.has("step_speed") and follow.TUNE.has("step_metres"),"the phone can tune the counter")
	for gap in [1.2,2.25,8.0]:
		var v = duel_with("breaker", 0)
		v.danger_clock = 0.12
		v.fight_tick(0.02,1.2)
		v.dodge()
		v.swing_wait = 0.25
		v.fight_tick(0.1,gap)
		check(v.counter and v.cue().is_empty() and not follow.begin(v,gap),"no order to attack before recovery is over")
		v.fight_tick(0.1,gap)
		v.fight_tick(0.1,gap)
		follow.bonus_damage = 2
		follow.step_metres = 0.6
		follow.step_speed = 6.0
		var hp: int = v.rival_vigour
		var closing: bool = follow.begin(v,gap)
		if gap == 1.2:
			check(not closing and v.swing(gap) and hp-v.rival_vigour==4,"tuned bonus without sliding inside reach")
		elif gap == 2.25:
			check(closing and is_equal_approx(follow.stride(v,0.05,gap),0.3),"use the tune speed")
			var loaded := Sword.new()
			check(loaded.restore(v.snapshot()) and loaded.closing==0 and not loaded.counter and loaded.riposte,"a reload keeps the opening without replaying the press")
			follow.stride(v,0.05,gap)
			check(follow.arrived(v,gap) and not follow.begin(v,gap) and not v.swing(gap),"a blocked approach ends in one miss")
		else:
			check(not closing and not v.swing(gap) and v.rival_vigour==hp and not v.counter,"an earned counter cannot chase an unreachable rival")
	follow.free()


func test_salt_counter_touch() -> void:
	var deck := Waters.new()
	deck.open(0)
	deck.capture = "fleet"
	deck.boarding = true
	deck.board_state = {"state":duel_with("hunter", 0).snapshot(),"hero":[0,0],"foe":[0,-1.1],"dash":[0,0]}
	var tale := LastWatch.new()
	tale.begin(finished_sea(), duel_with("watcher", 0).snapshot())
	tale.pick("steel")
	for action in ["set_receipt","take_guard"]:
		tale.foot = tale.marker()
		tale.interact(action)
	tale.foot = Vector2.ZERO
	tale.rival_foot = Vector2(0,-1.1)
	var quay: Dictionary = duel_with("breaker",0).snapshot()
	quay["world_position"] = [0,0]
	quay["opponent_position"] = [0,-1.1]
	for canvas in [Vector2i(1280,720),Vector2i(1560,720)]:
		for view in [["spine",VOYAGE_SAVE,quay],["nearwater",SEA_SAVE,deck.snapshot()],["finale",WATCH_SAVE,tale.snapshot()]]:
			keep(VOYAGE_SAVE,quay)
			keep(view[1],view[2])
			var play = await in_window("res://scenes/pirate/%s.tscn" % view[0],canvas)
			play.set_physics_process(false)
			var fight: RefCounted = play.story.duel if view[0]=="finale" else (play.board if view[0]=="nearwater" else play.voyage)
			var hero: Node3D = play.driver if view[0]=="nearwater" else play.hero
			var foe: Node3D = play.cast if view[0]=="finale" else (play.board_enemy if view[0]=="nearwater" else play.actor)
			var where := "%s %s" % [view[0],canvas]
			fight.strike_n = 2 if view[0]=="finale" else 0
			fight.danger_clock = 0.42
			play._physics_process(0.016)
			check(fight.answer_due()=="dodge" and hero.position.distance_to(foe.position)<float(fight.rival_profile()["reach"]), where+" real threat")
			await finger(shown_button(play,"DODGE").get_global_rect().get_center())
			for i in 25: play._physics_process(1.0/60)
			var attack := shown_button(play,"ATTACK")
			check(attack.lit and attack.get_node("Why").text.to_lower().contains("counter"),where+" button tells you about the return")
			var start := hero.position
			var hp: int = fight.rival_vigour
			await finger(attack.get_global_rect().get_center())
			await finger(attack.get_global_rect().get_center())
			check(hero.position == start,where+" no teleport on tap")
			for i in 24:
				var old := hero.position
				play._physics_process(1.0/60)
				check(old.distance_to(hero.position)<0.21,where+" bounded step")
				if fight.rival_vigour < hp:
					check(hero.position.distance_to(foe.position)<float(fight.role_profile()["reach"]),where+" real weapon reach")
					break
			check(hp - fight.rival_vigour == int(fight.role_profile()["damage"])+2 and fight.cuts_left==1,where+" one boosted cut")
			await leave_window(play)
	for path in [VOYAGE_SAVE,SEA_SAVE,WATCH_SAVE]: keep(path,{})


func test_salt_blade_contact_has_weight() -> void:
	var v = duel_with("breaker", 0)
	var pair := _swordsmen(1.2, "weapon_duelist")
	var stage = load("res://scripts/salt/duel.gd").new(pair[0],pair[1])
	var feel := root.get_node("Feel")
	var hits: int = feel.sounds
	v._open_rival(1.7)
	stage.tick(v)
	pair[0].act("cut")
	v.swing(1.2)
	var due: float = pair[0].lands_in()
	var first := -1.0
	var recoil := 0
	for i in 48:
		v.fight_tick(1.0/60,1.2)
		stage.tick(v)
		for who in pair: who._process(1.0/60)
		if feel.sounds>hits and first<0: first=(i+1)/60.0
		if pair[1].action in ["reel","jolt"]: recoil+=1
	check(absf(first-due)<0.025 and feel.sounds==hits+1,"one impact on blade contact, no early sound")
	check(recoil>=17 and pair[1].action=="stagger","the body absorbs the blow and recovers into the opening")
	for who in pair: who.free()


func test_salt_sea_hud_is_compact() -> void:
	var sea := Waters.new()
	sea.open(0)
	sea.boat = Vector2.ZERO
	keep(VOYAGE_SAVE,duel_with("watcher",0).snapshot())
	for canvas in [Vector2i(1280,720),Vector2i(1560,720)]:
		keep(SEA_SAVE,sea.snapshot())
		var play = await in_window("res://scenes/pirate/nearwater.tscn",canvas)
		play.set_physics_process(false)
		var chart := shown_button(play,"MAP")
		var menu := shown_button(play,"MENU")
		check(play.slate.size.x<=760 and play.slate.size.y<145,"sea banner leaves more water visible: %s" % play.slate.size)
		check(play.aside.get_theme_font_size("font_size")>play.task.get_theme_font_size("font_size"),"destination leads steering help")
		check(chart.size==menu.size and chart.size.y>=84,"balanced thumb targets")
		check(play.compass.visible and not play.compass.get_global_rect().intersects(menu.get_global_rect()),"compass has room")
		await finger(chart.get_global_rect().get_center())
		check(play.panel!=null,"MAP opens on its painted centre")
		await leave_window(play)
	for path in [VOYAGE_SAVE,SEA_SAVE]: keep(path,{})


func _winning_narrow_cut(v: RefCounted) -> void:
	var dice := RandomNumberGenerator.new()
	for seed in 400:
		dice.seed = seed
		if dice.randi_range(1,6)+dice.randi_range(1,6)==12:
			v.rng.seed = seed
			return


## Narrow Cut has no swing cooldown. A second tap can arrive between jab and slash.
func test_salt_narrow_cut_overlap() -> void:
	var Duel = load("res://scripts/salt/duel.gd")
	var feel := root.get_node("Feel")
	for outcome in ["open","guard","warning","finish","roll","parry"]:
		var v = duel_with("watcher" if outcome=="parry" else "breaker",0)
		var pair := _swordsmen(1.2,"weapon_duelist")
		var stage = Duel.new(pair[0],pair[1])
		var hero = pair[0]
		var foe = pair[1]
		var hits: int = feel.sounds
		var attack: bool = outcome in ["open","finish"]
		if attack: v._open_rival(2.0)
		v.rival_vigour = 3 if outcome=="finish" else 8
		v.danger_clock = 9.0
		stage.tick(v)
		var start: int = v.rival_vigour
		_winning_narrow_cut(v)
		var said: Dictionary = v.use_trick(2)
		check(said.passed and v.swing_wait==0 and v.rival_vigour==start-2,"Narrow Cut commits once")
		stage.trick(2,said.passed)
		stage.tick(v)
		var seen := []
		var rebound := false
		var uninterrupted := true
		var monotone := true
		for i in 72:
			if i == 9:
				if outcome == "roll": v.dodge()
				elif outcome == "parry":
					v.danger_clock=0.48
					check(v.parry(),"parry can interrupt Narrow Cut")
				else:
					Duel.cut(hero,root)
					check(v.swing(1.2)==attack,outcome+" follow-up obeys guard")
					if outcome=="finish": stage.close(true,"kneel")
			if i==14 and outcome=="warning": v.danger_clock=0.5
			if v.step=="fight":
				v.fight_tick(1.0/60,1.2)
				stage.tick(v)
			var prev: float = hero._t
			var move: String = hero.action
			var count: int = feel.sounds
			for who in pair: who._process(1.0/60)
			if hero.action==move and hero._t<prev-0.0001: monotone=false
			if count!=feel.sounds:
				seen.append(hero.action)
				if outcome not in ["roll","parry"]:
					check(absf(hero._t-hero._touch)<0.022,outcome+" impact on its own blade frame")
			if outcome=="warning" and v.sword_telegraph() and foe.action!="heavy_blow": uninterrupted=false
			if outcome=="roll" and i>=9 and i<35 and (hero.action!="roll" or hero._stop>0): uninterrupted=false
			if outcome=="parry" and i>=9 and i<35 and (hero.action!="block" or hero._stop>0): uninterrupted=false
			if hero.action=="rebound": rebound=true
			if outcome=="warning" and i==41: break
		check(monotone and uninterrupted,outcome+" new action clock and warning stay intact")
		check(feel.sounds-hits==1+int(attack) and v.rival_vigour==start-2-int(attack),outcome+" every committed impact exactly once")
		if outcome not in ["roll","parry"]:
			check(seen==(["slash_up","thrust"] if attack else ["slash_up"]),outcome+" impacts belong to the right clips "+str(seen))
		if outcome=="guard": check(rebound,"blocked second cut rebounds")
		if outcome=="finish": check(foe.action=="kneel","final pose survives all earlier contacts")
		for who in pair: who.free()


func test_salt_quay_first_warning_reach() -> void:
	var snap: Dictionary = duel_with("breaker",0).snapshot()
	snap["world_position"] = [0,0]
	snap["opponent_position"] = [0,-1.1]
	keep(VOYAGE_SAVE,snap)
	var play = await in_window("res://scenes/pirate/spine.tscn",Vector2i(1280,720))
	play.set_physics_process(false)
	var v = play.voyage
	var reach: float = v.rival_profile()["reach"]
	play.hero.position = Vector3.ZERO
	play.actor.position = Vector3(0,0,-reach-0.01)
	v.danger_clock = float(v.rival_profile()["telegraph"])+0.01
	check(not v.sword_telegraph(),"outside warning before step")
	play._physics_process(1.0/60)
	check(v.cue()=="DODGE NOW" and play.actor.position.distance_to(play.hero.position)<reach,"rival crossed reach as warning appeared")
	await finger(shown_button(play,"DODGE").get_global_rect().get_center())
	for i in 50: play._physics_process(1.0/60)
	check(v.counter,"first visible warning tap earns the same counter as the next frame")
	await leave_window(play)
	keep(VOYAGE_SAVE,{})


## Both button events can land before the next physics tick.
func test_salt_narrow_cut_then_attack_same_frame() -> void:
	var v = duel_with("breaker",0)
	v._open_rival(2.0)
	var snap: Dictionary = v.snapshot()
	snap["world_position"] = [0,0]
	snap["opponent_position"] = [0,-1.1]
	keep(VOYAGE_SAVE,snap)
	var play = await in_window("res://scenes/pirate/spine.tscn",Vector2i(1280,720))
	play.set_physics_process(false)
	play.voyage.rival_vigour = 6
	play._physics_process(1.0/60)
	_winning_narrow_cut(play.voyage)
	play._tricks()
	var feel := root.get_node("Feel")
	var hits: int = feel.sounds
	shown_button(play.scroll_menu,"Narrow cut").pressed.emit()
	shown_button(play,"ATTACK").pressed.emit()
	for i in 60:
		play._physics_process(1.0/60)
		play.hero._process(1.0/60)
		play.actor._process(1.0/60)
	check(play.voyage.rival_vigour==3,"both presses committed damage")
	check(feel.sounds==hits+2,"same-frame presses keep both contacts")
	await leave_window(play)
	keep(VOYAGE_SAVE,{})
