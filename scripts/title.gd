extends Control
## Title: CONTINUE (when a run is saved), NEW GAME, SETTINGS, REPORT A BUG, version number.
## Tap the version number 5 times for the dev menu (dev builds only).

const Art = preload("res://scripts/pirate_assets.gd")
const Voyage = preload("res://scripts/pirate/spine.gd")
const UI = preload("res://scripts/ui.gd")
const Config = preload("res://scripts/config.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const BugReport = preload("res://scripts/bug_report.gd")

var _ver_taps := 0


func _ready() -> void:
	get_node("/root/Settings").changed.connect(_on_setting)
	get_node("/root/Audio").stop_music()
	_build()


func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast"]:
		_build()


func _build() -> void:
	for c in get_children():
		if not c.is_in_group("sheet"):
			c.queue_free()
	theme = UI.theme()
	var bg := ColorRect.new()
	bg.color = Art.color("menu_paper")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	var picture := Art.preview()
	if picture != null: add_child(picture)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	col.offset_left = 80
	col.custom_minimum_size = Vector2(380, 0)
	col.grow_horizontal = Control.GROW_DIRECTION_END
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", UI.GAP)
	add_child(col)
	col.add_child(UI.label(Config.game_title(), 58, Art.color("menu_ink")))
	col.add_child(UI.label(Art.line("title_subhead"), 21, Art.color("menu_ink")))
	col.add_child(Control.new())
	var old_fixture := "--autoplay" in OS.get_cmdline_user_args()
	var template_save: Node = get_node("/root/Save")
	var voyage_save: Dictionary = Voyage.read_save()
	var can_resume: bool = template_save.exists() if old_fixture else not voyage_save.is_empty()
	if can_resume:
		var label := ("CONTINUE  (LEVEL %d)" % int(template_save.read().get("level",1))) if old_fixture else "CONTINUE VOYAGE"
		col.add_child(UI.button(label, func(): _play(true), 88))
	col.add_child(UI.button("NEW GAME", func(): _play(false), 88 if not can_resume else UI.MIN_TOUCH))
	col.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(self)))
	col.add_child(UI.button("REPORT A BUG", func(): BugReport.open(self)))
	var ver := UI.label(Config.version_label(), 18, UI.DIM)
	ver.name = "Version"
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.anchor_right = 1.0
	ver.offset_top = -64
	ver.offset_bottom = -16
	ver.mouse_filter = Control.MOUSE_FILTER_STOP
	ver.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_ver_taps += 1
			if _ver_taps >= 5:
				_ver_taps = 0
				get_node("/root/DebugMenu").open())
	add_child(ver)
	for sh in get_tree().get_nodes_in_group("sheet"):
		if sh.get_parent() == self:
			move_child(sh, -1)


func _play(resume: bool) -> void:
	if "--autoplay" in OS.get_cmdline_user_args():
		if not resume:
			get_node("/root/Save").clear()
		get_node("/root/Loader").go("res://scenes/game.tscn")
		return
	if resume:
		var state: Dictionary = Voyage.read_save()
		if state.get("active_scene","spine") == "finale":
			get_node("/root/Loader").go("res://scenes/pirate/finale.tscn")
			return
		if state.get("active_scene","spine") == "nearwater":
			get_tree().root.set_meta("nearwater_role",int(state.get("class",0)))
			get_tree().root.set_meta("nearwater_origin",int(state.get("origin",0)))
			get_node("/root/Loader").go("res://scenes/pirate/nearwater.tscn")
			return
	get_tree().root.set_meta("pirate_fresh_creator",not resume)
	get_node("/root/Loader").go("res://scenes/pirate/spine.tscn")


func _notification(what: int) -> void:
	# Android back on the title closes the top sheet; it never quits by accident.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var sheets := get_tree().get_nodes_in_group("sheet")
		if sheets.size() > 0:
			sheets[-1].queue_free()


func bug_state() -> String:
	return "title, save=%s" % get_node("/root/Save").exists()
