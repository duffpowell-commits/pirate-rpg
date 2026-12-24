extends Node
## Rides along inside a finished build (tools/test_export_menu.sh) and tries every way in to the
## testers' menu, with real input, on the real title screen. Then it lets the menu in on purpose
## and tries again: if they can't open it even then, this check is blind and must fail.
const WAYS := ["three fingers", "five taps on the version", "F1"]
var _bad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go.call_deferred()


func _go() -> void:
	_check(OS.has_feature("template"), "this is a finished build, not the editor")
	_check(OS.is_debug_build() == ("--debug-export" in OS.get_cmdline_user_args()), "and the kind of build it was said to be")
	var title := await _title()
	if title == null:
		_check(false, "the build reaches its title screen")
		return _done()
	_check(_words(get_tree().root).size() > 0, "the title has words on it")
	var landed := [0]
	(title.find_child("Version", true, false) as Control).gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed: landed[0] += 1)
	for way in WAYS:
		await _try(way)
		_check(not _menu_up(), "%s: nothing opens" % way)
		await _shut()
	_check(landed[0] == 5, "all five taps landed on the version")
	var menu := get_node_or_null("/root/DebugMenu")
	if menu != null:
		menu.enabled = true
		for way in ["three fingers", "F1"]:    # the version asks the build rule itself, so it is counted above
			await _try(way)
			_check(_menu_up(), "%s: opens once the menu is let in on purpose, so this check can see it" % way)
			await _shut()
	_done()


func _title() -> Control:
	for i in 1500:                         # the studio splash and a first-launch speed check come first
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == "res://scenes/title.tscn" and scene.find_child("Version", true, false) != null:
			for k in 30: await get_tree().process_frame
			return scene
		if i % 30 == 29: await _tap(get_viewport().get_visible_rect().size * 0.5)
	return null


func _try(way: String) -> void:
	match way:
		"three fingers":
			for down in [true, false]:
				for i in 3:
					var touch := InputEventScreenTouch.new()
					touch.index = i
					touch.position = _on_glass(Vector2(300 + i * 60, 240))
					touch.pressed = down
					Input.parse_input_event(touch)
				await get_tree().process_frame
		"five taps on the version":
			var version: Control = get_tree().current_scene.find_child("Version", true, false)
			for i in 5: await _tap(version.get_global_rect().get_center())
		"F1":
			for down in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_F1
				key.pressed = down
				Input.parse_input_event(key)
				await get_tree().process_frame
	for i in 6: await get_tree().process_frame


func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = _on_glass(at)
		click.global_position = click.position
		click.pressed = down
		Input.parse_input_event(click)
		await get_tree().process_frame


## Input arrives in window pixels; the game lays out on its own canvas.
func _on_glass(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


## What a player would see, whatever the menu's own flags say.
func _menu_up() -> bool:
	for word in _words(get_tree().root):
		if "DEV MENU" in word or "GOD MODE" in word or "SKIP LEVEL" in word: return true
	return false


func _words(at: Node) -> Array:
	var out := []
	for n in at.find_children("*", "Control", true, false):
		if (n is Label or n is Button) and n.is_visible_in_tree() and n.text != "": out.append(n.text)
	return out


func _shut() -> void:
	var menu := get_node_or_null("/root/DebugMenu")
	if menu != null and menu.box != null: menu.close()
	for i in 3: await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: _bad += 1


func _done() -> void:
	print("EXPORT MENU PASS" if _bad == 0 else "EXPORT MENU FAIL: %d" % _bad)
	get_tree().quit(mini(_bad, 1))
