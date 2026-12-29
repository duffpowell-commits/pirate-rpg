extends RefCounted
## Buttons for the voyage scenes. The canvas is 720 tall in landscape, so on Duff's phone one canvas
## unit is about 0.57 dp and a 48 dp thumb needs 84 of them. No button here is shorter than that.
## A button says what it does, and a smaller line under it says why you would press it.

const UI = preload("res://scripts/ui.gd")
const TALL := 84
const WORDS := 25
const WHY := 17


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
	var note := b.get_node_or_null("Why") as Label
	if note == null:
		if why.is_empty(): return
		note = Label.new()
		note.name = "Why"
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size",_why_size())
		note.add_theme_color_override("font_color",Color.WHITE if UI.contrast() else Color("d9c9a6"))
		b.add_child(note)
		note.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	if note.text == why: return
	note.text = why
	_dress(b)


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
		note.offset_top = UI.font_size(WORDS)*0.68-under*0.5
		note.offset_bottom = note.offset_top+tall
		b.custom_minimum_size.x = note.get_minimum_size().x+28.0
	var looks := UI.theme()
	for state in ["normal","hover","pressed","focus","disabled"]:
		var face := looks.get_stylebox(state,"Button").duplicate() as StyleBoxFlat
		face.content_margin_bottom += under
		if b.has_meta("main") and state in ["normal","hover"] and not UI.contrast():
			face.bg_color = Color("6b431c") if state == "normal" else Color("7d5023")
			face.border_color = UI.ACCENT
			face.set_border_width_all(3)
		b.add_theme_stylebox_override(state,face)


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
