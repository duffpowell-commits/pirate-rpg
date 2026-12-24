extends RefCounted
## Turns the duel's own clock (scripts/pirate/voyage.gd) into sword work. It reads the rules and never
## changes them, so odds, timings and saves are exactly what they were.
##   Duel.arm(hero, "weapon_gunner")          before a fight
##   stage = Duel.new(hero, foe)              when it starts
##   stage.tick(voyage)                       every frame, after voyage.fight_tick()
const Art = preload("res://scripts/pirate_assets.gd")
const CLEAR := 0.72                    # radians between the camera and the line of the two swords
var hero: Node3D
var foe: Node3D
var _mine := -1                        # guard points last seen
var _theirs := -1
var _blows := -1
var _open := false
var _evading := false
var _side := -1.0


## Is this one of the carved people, or an older stand-in someone swapped in?
static func moves(who: Node) -> bool:
	return who != null and who.has_method("wind_up")


## Which carved look a rival wears (assets/pirate.json "rivals"; anyone new is a plain rival).
static func look_of(enemy: String) -> String:
	return str(Art.catalog().get("rivals", {}).get(enemy, "rival"))


## Everyone who isn't in a fight: assets/pirate.json "people", by name, then by "anyone".
static func look_for(person: String) -> String:
	var people: Dictionary = Art.catalog().get("people", {})
	return str(people.get(person, people.get("anyone", "townsfolk")))


static func wear(who: Node3D, look: String) -> void:
	if who != null and who.has_method("set_look") and who.look != look: who.set_look(look)


## Put a class weapon in hand. Older stand-ins keep the box they always had.
static func arm(who: Node3D, asset: String) -> void:
	if who == null or asset.is_empty(): return
	if who.has_method("wield"):
		who.wield(asset)
		return
	var scene := Art.asset("models", asset) as PackedScene
	if scene == null or not who.get("blade") is Node3D: return
	who.blade.hide()
	var grip: Node3D = scene.instantiate()
	who.add_child(grip)
	grip.position = Vector3(0.51, 0.86, 0.09)
	who.blade = grip


## The colour an older stand-in's coat takes. Carved people wear their side already.
static func recolour(who: Node3D, tone: String) -> void:
	if who == null or moves(who): return
	for part in who.get_children():
		if part is MeshInstance3D and part.get_meta("tone", "") == "coat" and part.material_override is StandardMaterial3D:
			var paint: StandardMaterial3D = part.material_override.duplicate()
			paint.albedo_color = Art.color(tone)
			part.material_override = paint


## The player's cut, the moment the button is pressed.
static func cut(who: Node3D, tween_on: Node) -> void:
	if who.has_method("act"):
		who.act("cut")
	elif who.get("blade") is Node3D:
		var stroke := tween_on.create_tween()
		stroke.tween_property(who.blade, "rotation:y", 1.2, 0.10)
		stroke.tween_property(who.blade, "rotation:y", 0.0, 0.14)


func _init(player: Node3D, rival: Node3D) -> void:
	hero = player
	foe = rival
	for pair in [[hero, foe], [foe, hero]]:
		if moves(pair[0]):
			pair[0].foe = pair[1]
			pair[0].duelling = true


## Where to watch from: close, and swung round just far enough that neither of them hides the other.
func eye() -> Vector3:
	var mid := hero.position.lerp(foe.position, 0.42)
	var line := foe.position - hero.position
	var apart := line.length()
	var along := atan2(line.x, -line.z)
	if absf(along) > PI * 0.5: along -= signf(along) * PI
	var swing := 0.0
	if absf(along) < CLEAR:
		if absf(along + CLEAR * _side) > CLEAR * 1.35: _side = -_side
		swing = along + CLEAR * _side
	var back := 3.7 + apart * 0.5
	return mid + Vector3(-sin(swing) * back, 2.25 + apart * 0.26, cos(swing) * back)


func look() -> Vector3:
	return hero.position.lerp(foe.position, 0.45) + Vector3(0.0, 1.10, 0.0)


func finish() -> void:
	for who in [hero, foe]:
		if is_instance_valid(who) and moves(who): who.duelling = false


func tick(v: RefCounted) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(foe): return
	if not moves(foe) or not moves(hero):
		foe.scale = Vector3.ONE * (0.92 if v.rival_open() else (1.05 if v.sword_telegraph() else 1.0))
		return
	if _mine < 0:
		_mine = v.vigour
		_theirs = v.rival_vigour
		_blows = v.strike_n
	var open: bool = v.rival_open()
	var warned: bool = v.sword_telegraph()
	# His side: the arm goes back as the warning shows and arrives as the blow lands.
	if v.strike_n != _blows:
		_blows = v.strike_n
		foe.follow_through()
		if v.vigour < _mine: foe.mood("laugh", 0.9)
		elif hero.action == "block": hero.act("clash")
	if open and not _open: foe.stagger(maxf(v.stagger, 0.5))
	elif _open and not open: foe.release("stagger")
	elif open and foe.action == "": foe.stagger(maxf(v.stagger, 0.3))
	elif warned and not open:
		foe.wind_up(v.answer_due() == "dodge", maxf(v.danger_clock, 0.0), float(v.rival_profile()["telegraph"]))
	if v.rival_vigour < _theirs and v.rival_vigour > 0: foe.act("hurt_head" if v.rival_vigour % 2 == 0 else "hurt")
	# Your side.
	if v.evade > 0.0 and not _evading: hero.act("roll")
	elif v.guard_up > 0.0 and hero.action != "clash": hero.hold("block")
	elif hero.action == "block": hero.release("block")
	if v.vigour < _mine: hero.act("knock" if _mine - v.vigour > 1 else "hurt")
	_evading = v.evade > 0.0
	_open = open
	_mine = v.vigour
	_theirs = v.rival_vigour
