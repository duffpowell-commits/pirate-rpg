extends Control
## Shown when a save is there but this build can't read it: a newer version wrote it, or it is damaged.
## Nothing is written until the player chooses, and even then the old file is only moved aside.

const UI = preload("res://scripts/ui.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const SafeFrame = preload("res://scripts/pirate/safe_frame.gd")
const Big = preload("res://scripts/pirate/big.gd")
const Card = preload("res://scripts/pirate/card.gd")
const SCENE := "res://scenes/pirate/stuck_save.tscn"
const WHOLE := ["user://pirate_voyage_v1.json", "user://pirate_nearwater_v1.json", "user://pirate_finale_v1.json"]
var path := ""
var again := ""


## True if `path` holds a save that `rules` can't take. Sends the player here instead of on.
static func caught(from: Node, path: String, raw: Dictionary, took: bool) -> bool:
	if took: return false
	# A save with nothing in it is a blank page, not a voyage to protect.
	if not raw.is_empty() and raw.keys().all(func(k): return str(k).begins_with("_")): return false
	var file := SaveFile.new()
	file.path = path
	var there := file.exists()
	file.free()
	if not there: return false
	var root := from.get_tree().root
	root.set_meta("stuck_save", path)
	root.set_meta("stuck_scene", from.scene_file_path)
	from.set_process(false)
	from.set_physics_process(false)
	from.set_process_input(false)
	from.set_process_unhandled_input(false)
	root.get_node("Loader").call_deferred("go", SCENE)
	return true


## A save that didn't take. The old one is safe, but the player should know, once a minute at most.
static func missed(from: Node) -> void:
	var root := from.get_tree().root
	var now := Time.get_ticks_msec()
	if now < int(root.get_meta("missed_save", 0)): return
	root.set_meta("missed_save", now + 60000)
	root.get_node("Subs").tell("That didn't save. Is this device out of space?")


func _ready() -> void:
	path = str(get_tree().root.get_meta("stuck_save", ""))
	again = str(get_tree().root.get_meta("stuck_scene", "res://scenes/title.tscn"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color("#1c1a29")
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SafeFrame.new()
	frame.theme = UI.theme()
	add_child(frame)
	var card := Card.new(Vector2(870, 420))
	frame.add_child(card)
	for line in [["THIS VOYAGE WON'T OPEN", 35], ["It was saved by a newer version of the game, or the file is damaged. Nothing has been changed.", 23],
		["If the game has an update, install it and come back. Starting again keeps the old file on this device.", 21]]:
		var words := UI.label(line[0], line[1])
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.column.add_child(words)
	card.foot.add_child(Big.button("BACK TO TITLE", _title, "Nothing changes"))
	card.foot.add_child(Big.button("START THIS PART AGAIN", _again, "The old file is kept"))


func _title() -> void:
	get_node("/root/Loader").go("res://scenes/title.tscn")


func _again() -> void:
	# A new pirate wipes the sea and the last watch, so a deck save takes the whole voyage aside with it.
	var together := WHOLE if path == WHOLE[0] else [path]
	if not SaveFile.keep_aside(together):
		get_node("/root/Subs").tell("That file couldn't be moved, so nothing was started. Is this device out of space?")
		return
	get_node("/root/Loader").go(again)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree(): _title.call_deferred()
