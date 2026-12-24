extends PanelContainer
## A centred card. `column` takes the words and choices and scrolls when text is big or the
## screen is short; `foot` stays on screen under it, for a button that must always be reachable.

const EDGE := 12.0
var want := Vector2(870,464)
var column := VBoxContainer.new()
var foot := VBoxContainer.new()
var scroll := ScrollContainer.new()


func _init(extent: Vector2 = Vector2(870,464), look: StyleBox = null, gap: int = 14) -> void:
	want = extent
	mouse_filter = Control.MOUSE_FILTER_STOP
	if look != null: add_theme_stylebox_override("panel",look)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",10)
	add_child(rows)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_deadzone = 12
	rows.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",gap)
	scroll.add_child(column)
	foot.add_theme_constant_override("separation",10)
	rows.add_child(foot)
	column.minimum_size_changed.connect(func(): fit.call_deferred())
	foot.minimum_size_changed.connect(func(): fit.call_deferred())


func _ready() -> void:
	(get_parent() as Control).resized.connect(fit)
	fit()
	fit.call_deferred()


func fit() -> void:
	if not is_inside_tree(): return
	var room := (get_parent() as Control).size-Vector2(EDGE,EDGE)*2
	var frame := get_theme_stylebox("panel").get_minimum_size()
	var words := column.get_combined_minimum_size().y
	var under := foot.get_combined_minimum_size().y
	foot.visible = foot.get_child_count() > 0
	var tall := words+frame.y+((under+10.0) if foot.visible else 0.0)
	size = Vector2(minf(want.x,room.x),clampf(tall,minf(want.y,room.y),room.y))
	position = ((get_parent() as Control).size-size)*0.5
	for choice in column.find_children("*","Button",true,false):
		# A thumb that lands on a button can still drag the card.
		choice.mouse_filter = Control.MOUSE_FILTER_PASS
