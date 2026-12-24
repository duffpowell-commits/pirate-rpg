extends Control
## Salt & Articles: approved painted title over the live ship diorama.

const Art = preload("res://scripts/pirate_assets.gd")
const Voyage = preload("res://scripts/pirate/spine.gd")
const UI = preload("res://scripts/ui.gd")
const Config = preload("res://scripts/config.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const BANNER = preload("res://assets/art/salt_and_articles_banner_lantern_free.jpg")
const FOX = preload("res://branding/studio_logo.webp")

var _ver_taps := 0
var _banner: Node2D
var _diorama: Control
var _menu: BoxContainer
var _mark: TextureRect
var _version: Label
var _buttons: Array[Button] = []

func _ready() -> void:
	get_node("/root/Settings").changed.connect(_on_setting)
	get_node("/root/Audio").stop_music()
	theme = UI.theme()
	_diorama = Art.preview()
	add_child(_diorama)
	_diorama.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner = Node2D.new()
	_banner.name = "Banner"
	add_child(_banner)
	# Mask the baked scenery out of the original JPEG; keep its approved sign pixels
	# and suspension hardware. The ship behind it belongs to the live viewport.
	_cutout(PackedVector2Array([Vector2(257,214),Vector2(264,201),Vector2(277,195),Vector2(341,195),Vector2(351,202),Vector2(365,201),Vector2(367,193),Vector2(419,193),Vector2(431,203),Vector2(471,200),Vector2(509,204),Vector2(810,202),Vector2(851,206),Vector2(906,200),Vector2(917,193),Vector2(976,193),Vector2(987,198),Vector2(1072,196),Vector2(1087,204),Vector2(1087,277),Vector2(1080,290),Vector2(1083,355),Vector2(1080,418),Vector2(1086,490),Vector2(1087,558),Vector2(1076,577),Vector2(998,577),Vector2(990,571),Vector2(795,575),Vector2(480,570),Vector2(349,578),Vector2(271,578),Vector2(257,561),Vector2(257,491),Vector2(263,481),Vector2(263,397),Vector2(260,352),Vector2(265,313),Vector2(261,280),Vector2(257,280)]))
	_cutout(PackedVector2Array([Vector2(341,0),Vector2(403,0),Vector2(405,32),Vector2(421,53),Vector2(425,68),Vector2(423,92),Vector2(411,106),Vector2(411,151),Vector2(423,165),Vector2(424,195),Vector2(369,195),Vector2(371,173),Vector2(379,157),Vector2(380,112),Vector2(370,98),Vector2(369,67),Vector2(351,57),Vector2(342,35)]))
	_cutout(PackedVector2Array([Vector2(928,0),Vector2(964,0),Vector2(961,28),Vector2(970,45),Vector2(970,61),Vector2(969,88),Vector2(963,99),Vector2(961,150),Vector2(974,168),Vector2(977,194),Vector2(921,194),Vector2(922,174),Vector2(932,157),Vector2(930,107),Vector2(922,96),Vector2(922,73),Vector2(927,61),Vector2(922,47),Vector2(929,32)]))
	_menu = BoxContainer.new()
	_menu.name = "PlankMenu"
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	var resume := Voyage.has_save()
	if "--autoplay" in OS.get_cmdline_user_args():
		resume = get_node("/root/Save").exists()
	_plank("NewGame", "NEW GAME", func(): _play(false))
	_plank("Continue", "CONTINUE", func(): _play(true)).disabled = not resume
	_plank("Settings", "SETTINGS", func(): SettingsSheet.open(self))
	_mark = TextureRect.new()
	_mark.name = "StudioMark"
	_mark.texture = FOX
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mark)
	_version = UI.label(Config.version_label(), 18, Color("f5e2c5"))
	_version.name = "Version"
	_version.add_theme_color_override("font_shadow_color", Color.BLACK)
	_version.add_theme_constant_override("shadow_offset_x", 2)
	_version.add_theme_constant_override("shadow_offset_y", 2)
	_version.mouse_filter = Control.MOUSE_FILTER_STOP
	_version.gui_input.connect(func(e: InputEvent):
		if Config.dev_build() and e is InputEventMouseButton and e.pressed:
			_ver_taps += 1
			if _ver_taps >= 5:
				_ver_taps = 0
				get_node("/root/DebugMenu").open())
	add_child(_version)
	resized.connect(_layout)
	_layout()

func _cutout(points: PackedVector2Array) -> void:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.uv = points
	polygon.texture = BANNER
	_banner.add_child(polygon)

func _plank(node_name: String, label: String, action: Callable) -> Button:
	var button := UI.button(label, action)
	button.name = node_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	_menu.add_child(button)
	_buttons.append(button)
	return button

func _style_plank(button: Button, font: int) -> void:
	var hc := UI.contrast()
	button.add_theme_font_size_override("font_size", UI.font_size(font))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal": Color("56321e"), "hover": Color("70462c"), "pressed": Color("382313"), "disabled": Color("352923"), "focus": Color("56321e")}[state]
		if hc: style.bg_color = Color.BLACK
		style.border_color = Color.WHITE if hc else (Color("66554a") if state == "disabled" else Color("be9251"))
		style.set_border_width_all(3)
		style.border_width_bottom = 6
		style.set_corner_radius_all(5)
		style.shadow_color = Color(0.05,0.02,0.01,0.8)
		style.shadow_size = 6
		style.shadow_offset = Vector2(0, 4)
		style.content_margin_left = 12
		style.content_margin_right = 12
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color.WHITE if hc else Color("f8e0ad"))
	button.add_theme_color_override("font_disabled_color", Color("c2aa91"))
	# Brass fasteners are part of the plank surface, not extra controls.
	if not button.has_meta("fittings"):
		button.set_meta("fittings", true)
		button.draw.connect(func():
			if not UI.contrast():
				for y in [10.0, 15.0, button.size.y - 17.0]:
					button.draw_line(Vector2(18,y), Vector2(button.size.x - 18,y + 1), Color(0.15,0.07,0.02,0.45), 2.0)
			for x in [12.0, button.size.x - 12.0]:
				button.draw_circle(Vector2(x, button.size.y * 0.5), 4.0, Color("ba8a4b") if not button.disabled else Color("776354")))

func _layout() -> void:
	if size.x < 1.0 or size.y < 1.0: return
	var portrait := size.x < size.y
	var pixel_scale := maxf(0.1, get_viewport().get_final_transform().get_scale().x)
	var button_height := maxf(100, ceilf(48.0 / pixel_scale))
	var font := maxi(30, ceili(16.0 / pixel_scale))
	var gap := maxf(16, ceilf(8.0 / pixel_scale))
	var sign_width := minf(size.x * (0.87 if portrait else 0.42), size.y * 1.07)
	var sign_scale := sign_width / 834.0
	var sign_top := size.y * 0.10 if portrait else minf(size.y * 0.22, 195.0 * sign_scale)
	var sign_center := size.x * (0.50 if portrait else 0.255)
	_banner.scale = Vector2.ONE * sign_scale
	_banner.position = Vector2(sign_center - 672.0 * sign_scale, sign_top - 195.0 * sign_scale)
	_menu.vertical = portrait
	_menu.add_theme_constant_override("separation", int(gap))
	for button in _buttons:
		_style_plank(button, font)
		button.custom_minimum_size = Vector2(0, button_height)
	var menu_width := size.x * (0.80 if portrait else 0.70)
	var menu_height := button_height * 3 + gap * 2 if portrait else button_height
	_menu.position = Vector2((size.x - menu_width) / 2, size.y - menu_height - size.y * 0.055)
	_menu.size = Vector2(menu_width, menu_height)
	# The approved sign pixels and cutout are untouched. Reserve a distinct
	# 3D hero-ship slot, then let the actual camera projection fit the asset.
	var ship_top := (sign_top + 386.0 * sign_scale) / size.y + 0.018 if portrait else 0.045
	var ship_bottom := _menu.position.y / size.y - 0.022
	var ship_left := 0.025 if portrait else (sign_center + sign_width * 0.5) / size.x + 0.018
	_diorama.set_ship_frame(Rect2(ship_left, ship_top, 0.977 - ship_left, maxf(0.12, ship_bottom - ship_top)))
	var mark_width := maxf(140, 54.0 / pixel_scale)
	_mark.position = Vector2(16, 16)
	_mark.size = Vector2(mark_width, mark_width * 0.60)
	_version.position = Vector2(16, 16 + _mark.size.y)
	_version.add_theme_font_size_override("font_size", UI.font_size(maxi(17, ceili(10.0 / pixel_scale))))
	_version.size = Vector2(mark_width, maxf(38, 28.0 / pixel_scale))

func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast"]:
		theme = UI.theme()
		_layout()


func _play(resume: bool) -> void:
	if "--autoplay" in OS.get_cmdline_user_args():
		if not resume:
			get_node("/root/Save").clear()
		get_node("/root/Loader").go("res://scenes/game.tscn")
		return
	if resume:
		var state: Dictionary = Voyage.read_save()
		# Its other fields only mean something if this build can read it. The deck says so when it can't.
		if not Voyage.Rules.opens(state): state = {}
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
