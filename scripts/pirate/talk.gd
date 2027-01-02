extends "res://scripts/pirate/card.gd"
## Somebody is talking to you: their face and name on the left, what they say beside it, and your answers
## under that. It sits along the bottom like a conversation, so the place and the person stay in sight.

const UI = preload("res://scripts/ui.gd")
const Art = preload("res://scripts/pirate_assets.gd")
const FACE := 196.0
var face: TextureRect


func _init(who: String, mood: String = "", look: StyleBox = null) -> void:
	super(Vector2(1180,0),look,24)
	name = "Talk"
	var rows := get_child(0)
	remove_child(rows)
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation",26)
	add_child(across)
	var who_is := VBoxContainer.new()
	who_is.custom_minimum_size.x = FACE
	who_is.alignment = BoxContainer.ALIGNMENT_CENTER
	across.add_child(who_is)
	face = Art.picture("portraits",picture_of(who,mood),Vector2(FACE,FACE))
	who_is.add_child(face)
	var plate := UI.label(who.to_upper(),22,Color("#edc589"))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.name = "Speaker"
	who_is.add_child(plate)
	who_is.visible = not who.is_empty()
	face.visible = has_face(who,mood)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(rows)


static func picture_of(who: String, mood: String) -> String:
	var all: Dictionary = Art.catalog()["portraits"]
	for id in [who+"/"+mood,who,who+"/smirk"]:
		if all.has(id): return id
	return who


static func has_face(who: String, mood: String = "") -> bool:
	return not who.is_empty() and not str(Art.catalog()["portraits"].get(picture_of(who,mood),"")).is_empty()


func fit() -> void:
	super()
	if is_inside_tree(): position.y = (get_parent() as Control).size.y-size.y-EDGE


## What you say, as quiet rows the eye reads down. Left aligned, like lines in a script.
static func line(words: String, size: int, tone: String = "#fff0ce") -> Label:
	var l := UI.label(words,size,Color(tone))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
