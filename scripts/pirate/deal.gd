extends VBoxContainer
## The bargaining table: what you put down on the left, the dice in the middle, what you could walk away with
## on the right, and a bar for the chance. The same table shows how it came out.

const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const Big = preload("res://scripts/pirate/big.gd")
const COIN := preload("res://assets/salt/ui/ui_coin.png")
const DICE := [preload("res://assets/salt/ui/ui_die_1.png"),preload("res://assets/salt/ui/ui_die_2.png"),preload("res://assets/salt/ui/ui_die_3.png"),
	preload("res://assets/salt/ui/ui_die_4.png"),preload("res://assets/salt/ui/ui_die_5.png"),preload("res://assets/salt/ui/ui_die_6.png")]
var dice: Array[TextureRect] = []


## `risk` and `win` are [words, how many coins to draw].
static func table(risk: Array, win: Array, facts: Dictionary, stat: String) -> VBoxContainer:
	var t := _lay(risk,win,"YOU RISK","YOU COULD GET",[3,4])
	t.add_child(Chance.new(float(facts["pairs"])/36.0))
	t.add_child(_words(Big.sums(facts,stat),20))
	return t


## Only the side that came true stays bright.
static func outcome(risk: Array, win: Array, result: Dictionary) -> VBoxContainer:
	var t := _lay(risk,win,"YOU PAY","YOU GET",result["dice"])
	var row := t.get_child(0)
	row.get_child(0 if result["passed"] else 2).modulate.a = 0.28
	t.add_child(_words("Your total is %d. You needed %d." % [result["total"],result["target"]],22))
	return t


static func _lay(risk: Array, win: Array, left: String, right: String, faces: Array) -> VBoxContainer:
	var t: VBoxContainer = (load("res://scripts/pirate/deal.gd") as GDScript).new()
	t.add_theme_constant_override("separation",14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	t.add_child(row)
	row.add_child(_side(left,risk,"#f0a890"))
	var middle := HBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation",12)
	for n in faces:
		var die := TextureRect.new()
		die.texture = DICE[clampi(int(n),1,6)-1]
		die.custom_minimum_size = Vector2(76,76)
		die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		die.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		die.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		die.mouse_filter = Control.MOUSE_FILTER_IGNORE
		middle.add_child(die)
		t.dice.append(die)
	row.add_child(middle)
	row.add_child(_side(right,win,"#b8e0a0"))
	return t


static func _side(title: String, what: Array, tone: String) -> PanelContainer:
	var pad := PanelContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UI.contrast():
		var box := StyleBoxFlat.new()
		box.bg_color = Color.BLACK
		box.border_color = Color.WHITE
		box.set_border_width_all(2)
		box.set_content_margin_all(12)
		pad.add_theme_stylebox_override("panel",box)
	else: pad.add_theme_stylebox_override("panel",Board.cut("plank_dead",Vector2(18,12)))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",4)
	pad.add_child(col)
	col.add_child(_words(title,18,tone))
	if int(what[1]) > 0:
		var coins := HBoxContainer.new()
		coins.alignment = BoxContainer.ALIGNMENT_CENTER
		coins.add_theme_constant_override("separation",2)
		for i in mini(int(what[1]),6):
			var c := TextureRect.new()
			c.texture = COIN
			c.custom_minimum_size = Vector2(36,36)
			c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			coins.add_child(c)
		col.add_child(coins)
	col.add_child(_words(str(what[0]),21))
	return pad


static func _words(t: String, size: int, tone: String = "#fff0ce") -> Label:
	var l := UI.label(t,size,Color(tone))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


class Chance extends Control:
	var odds := 0.5
	func _init(how: float) -> void:
		odds = how
		custom_minimum_size.y = UI.font_size(26)+14
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var bar := Rect2(Vector2.ZERO,size)
		draw_rect(bar,Color("1c1a24"))
		draw_rect(Rect2(0,0,size.x*odds,size.y),Color("7a2e26") if odds < 0.35 else (Color("8a5a1c") if odds < 0.6 else Color("3d6b34")))
		draw_rect(bar,Color.WHITE if UI.contrast() else Color("#b98f65"),false,2.0)
		var words := "%.0f%% chance" % (odds*100.0)
		var face := get_theme_default_font()
		var points := UI.font_size(24)
		var wide := face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		draw_string(face,Vector2((size.x-wide)*0.5,size.y*0.5+points*0.36),words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color("fff3dc"))
