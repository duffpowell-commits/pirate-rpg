extends SceneTree
## Rule tests, headless: godot --headless --path . --script tests/run_tests.gd
## Last line is "ALL PASS (N)" or "FAILED k of N". Add a test_* function for every rule.
## A new test only counts once you've seen it fail (break the code, watch it go red, restore).

const Config = preload("res://scripts/config.gd")
const UI = preload("res://scripts/ui.gd")
const Updater = preload("res://scripts/updater.gd")
const BugReport = preload("res://scripts/bug_report.gd")

var n := 0
var bad := 0


func _initialize() -> void:
	await process_frame   # autoloads are ready after the first frame
	for m in get_method_list():
		if m.name.begins_with("test_"):
			n += 1
			var before := bad
			await call(m.name)
			print(("ok   " if bad == before else "FAIL ") + m.name)
	print("ALL PASS (%d)" % n if bad == 0 else "FAILED %d of %d" % [bad, n])
	quit(1 if bad > 0 else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("  failed: " + what)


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
	Q.apply(self, 2)
	check(st.get_value("low_graphics") == false and st.get_value("tier") == 2 and is_equal_approx(root.scaling_3d_scale, 1.0), "HIGH applies")
	check(Q.NAMES.size() == 3 and Q.SCALE.size() == 3, "three tiers")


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
		for tick in 150:
			if game.step != "fight":
				break
			game.fight_tick(1.0 / 60.0, 1.1)
			game.swing(1.1)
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
		for i in 300:
			if game.step != "fight": break
			game.fight_tick(1.0/60.0,1.05)
			game.swing(1.05)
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
					var bearing := atan2(trip.target.x-trip.boat.x,trip.target.y-trip.boat.y)
					var aim := wrapf(bearing-PI/2-trip.yaw,-PI,PI)
					trip.steer(1.0/60.0,clampf(aim*2.0,-1,1),0.0)
					if trip.surfaced(): trip.fire("port")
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
		for hit in 3:
			check(voyage.fire("port"),"broadside aligns")
			for tick in 90: voyage.steer(1.0/60.0,0,0)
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
	check(not coil.fire("port") and coil.battle_hp==3,"same side recoils after shell hardens")
	coil.yaw=0
	coil.guns_wait=0
	check(coil.fire("starboard") and coil.battle_hp==2,"opposite side damages")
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
				var heading:=atan2(trip.target.x-trip.boat.x,trip.target.y-trip.boat.y)
				var wanted:=wrapf(heading-PI/2-trip.yaw,-PI,PI)
				trip.steer(1.0/60.0,clampf(wanted*2.0,-1,1),0.0)
				if trip.surfaced(): trip.fire("port")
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
				for frame in 1500:
					story.fight_tick(1.0/60.0,1.1)
					if story.stage!="duel": break
					story.parry()
					story.strike(1.1)
				check(story.stage=="ending","actual duel tied to ending")
			check(story.stage=="ending" and not story.navy_result.is_empty(),"completed legitimate Navy outcome")
			check(story.fates().size()==8 and str(story.fates().get("Tern Low","")).contains("steps ashore"),"eight individual crew fates preserve actual departure")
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
	c["models"]["voyage_hero"]="res://scenes/pirate/finale_set.tscn"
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
