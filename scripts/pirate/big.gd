extends RefCounted
## Buttons for the voyage scenes. The canvas is 720 tall in landscape, so on Duff's phone one canvas
## unit is about 0.57 dp and a 48 dp thumb needs 84 of them. No button here is shorter than that.
## A button says what it does, and a smaller line under it says why you would press it.

const UI = preload("res://scripts/ui.gd")
const Board = preload("res://scripts/salt/board.gd")
const TALL := 84
const WORDS := 25
const WHY := 17
const GOLD := Color(1.32,1.14,0.62)


# The project's built-in face, with a little more weight on short headings.
static var _heading: FontVariation


static func heading() -> Font:
	if _heading == null:
		_heading = FontVariation.new()
		_heading.base_font = ThemeDB.fallback_font
		_heading.variation_embolden = 0.45
		_heading.spacing_glyph = 1
	return _heading


## Match the compass and ledger on the playing surface. Keep the stained
## wood and gold of the original main action and pressed states.
static func navigation(b: Button) -> Button:
	b.set_meta("navigation",true)
	b.add_theme_font_override("font",heading())
	if not UI.contrast():
		b.add_theme_color_override("font_color",Color("fff0ce"))
		b.add_theme_color_override("font_hover_color",Color("ffdc93"))
		b.add_theme_color_override("font_disabled_color",Color("d9d1c2"))
	_dress(b)
	return b


static func button(words: String, on_press: Callable, why: String = "") -> Button:
	var b := UI.button(words,on_press,TALL)
	b.add_theme_font_size_override("font_size",UI.font_size(WORDS))
	if not why.is_empty(): explain(b,why)
	return b


## The small line stops growing at LARGE, so HUGE text still leaves room for the button's own words.
static func _why_size() -> int:
	return mini(UI.font_size(WHY),roundi(WHY*1.2))


## Set or change the line under a button's words. "" takes it away.
static func explain(b: Button, why: String) -> void:
	if b.has_method("say"):
		b.say(why)
		return
	var note := b.get_node_or_null("Why") as Label
	if note == null:
		if why.is_empty(): return
		note = Label.new()
		note.name = "Why"
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size",_why_size())
		note.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color("f0e2c4"))
		b.add_child(note)
		note.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	if note.text == why: return
	note.text = why
	_dress(b)


## Nothing left to press: greyed, and the line under each one no longer says when to.
static func rest(pads: Array) -> void:
	for b: Button in pads:
		b.disabled = true
		explain(b,"")
		if b.has_method("wait"):
			b.lit = false
			b.wait(0.0)


## Stand a picture on top of a button's words, for a choice worth stopping to look at.
static func picture(b: Button, what: Texture2D, tall: float) -> Button:
	var icon := TextureRect.new()
	icon.texture = what
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.name = "Picture"
	b.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_TOP_WIDE)
	icon.offset_top = 14
	icon.offset_bottom = 14+tall
	b.set_meta("above",tall+6.0)
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y,tall+TALL+6.0)
	_dress(b)
	return b


## The one button that moves the story on. It turns gold when it can be pressed.
static func main(b: Button) -> Button:
	b.set_meta("main",true)
	_dress(b)
	return b


static func _dress(b: Button) -> void:
	var note := b.get_node_or_null("Why") as Label
	var under := 0.0
	if note != null and not note.text.is_empty():
		var tall := note.get_minimum_size().y
		under = tall-2.0
		# The two lines sit together in the middle, however tall the button is.
		note.offset_left = 0
		note.offset_right = 0
		note.offset_top = UI.font_size(WORDS)*0.68-under*0.5+float(b.get_meta("above",0.0))*0.5
		note.offset_bottom = note.offset_top+tall
		b.custom_minimum_size.x = note.get_minimum_size().x+28.0
	for state in ["normal","hover","pressed","focus","disabled"]:
		var side := _face(state,b.has_meta("main"),under)
		if b.has_meta("navigation") and not UI.contrast():
			side = Board.cut("board",Vector2(20,10))
			side.content_margin_bottom += under
			if state == "disabled": side.tint = Color(0.66,0.69,0.74,0.96)
			elif state == "pressed": side.tint = Color(0.7,0.75,0.82)
			elif b.has_meta("main"): side.tint = GOLD
			elif state == "hover": side.tint = Color(1.18,1.15,1.08)
		side.content_margin_top += float(b.get_meta("above",0.0))
		b.add_theme_stylebox_override(state,side)


## The locked look's plank, or plain black and white in high contrast, with room for the second line.
static func _face(state: String, gold: bool, under: float) -> StyleBox:
	var lit := gold and state in ["normal","hover","focus"]
	if not UI.contrast():
		var plank := Board.cut({"hover":"plank_over","pressed":"plank_down","disabled":"plank_dead"}.get(state,"plank"),Vector2(20,10))
		plank.content_margin_bottom += under
		if lit: plank.tint = GOLD
		return plank
	var plain := UI.theme().get_stylebox(state,"Button").duplicate() as StyleBoxFlat
	plain.content_margin_bottom += under
	if lit: plain.set_border_width_all(7)
	return plain


## "72% chance" and where it comes from, in one sentence each. `facts` is a rules preview.
static func chance(facts: Dictionary) -> String:
	return "%.0f%% chance" % (float(facts["pairs"])*100.0/36.0)


static func sums(facts: Dictionary, stat: String) -> String:
	var parts := "Roll two dice"
	if int(facts["bonus"]) != 0: parts += ", add %d for %s" % [int(facts["bonus"]),stat]
	if int(facts["crew"]) != 0: parts += ", add %d for your crewmate" % int(facts["crew"])
	return "%s. You need %d or more." % [parts,int(facts["target"])]


## What a sword trick does for you if it works.
static func trick(facts: Dictionary) -> String:
	var gain: String = {"stagger":"breaks their guard so you can attack","brace":"blocks the next hit","evasion":"makes the next hit miss",
		"mend":"heals %d health" % int(facts.get("strength",0)),"cut":"takes %d health, even through their guard" % int(facts.get("strength",0))}.get(str(facts.get("effect","stagger")),"")
	return "%s  ·  %s" % [chance(facts),gain]


static func miss(cost: int, money: String) -> String:
	return "If it fails, you pay %d %s." % [cost,money] if cost > 0 else "If it fails, you don’t lose anything."
