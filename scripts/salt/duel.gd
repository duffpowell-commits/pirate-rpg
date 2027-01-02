extends RefCounted
## Turns the duel's own clock (scripts/pirate/voyage.gd) into sword work. It reads the rules and never
## changes them, so odds, timings and saves are exactly what they were.
##   Duel.arm(hero, "weapon_gunner")          before a fight
##   stage = Duel.new(hero, foe)              when it starts
##   stage.tick(voyage)                       every frame, after voyage.fight_tick()
##   stage.trick(0, true)                     a trick was tried, and whether it worked
##   stage.close(true)                        the rules say it's over: someone goes down, someone salutes
## Every reaction waits for the blade that causes it. The rules have already decided; only the picture waits.
const Art = preload("res://scripts/pirate_assets.gd")
const Puff = preload("res://scripts/salt/puff.gd")
const CLEAR := 0.72                    # radians between the camera and the line of the two swords
var hero: Node3D
var foe: Node3D
var _mine := -1                        # guard points last seen
var _theirs := -1
var _blows := -1
var _open := false
var _evading := false
var _swing := 0.0
var _side := -1.0
var _kick := Vector3.ZERO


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
			pair[0].fresh()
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
	return mid + _kick + Vector3(-sin(swing) * back, 2.25 + apart * 0.26, cos(swing) * back)


func look() -> Vector3:
	return hero.position.lerp(foe.position, 0.45) + Vector3(0.0, 1.10, 0.0)


func finish() -> void:
	for who in [hero, foe]:
		if is_instance_valid(who) and moves(who): who.duelling = false


## Where the two blades cross, for the chips that fly off them.
func _clash(hard := 1.0) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(foe): return
	var a := hero.global_position
	var b := foe.global_position
	Puff.burst(hero.get_parent(), a.lerp(b, 0.5) + Vector3(0, 1.28, 0), Vector3.UP + (a - b).normalized() * 0.4, "chips", hard)


## One event at the same contact as the recoil. The fighters keep their
## rule positions. Feel shares the existing vibration, quality and TUNE settings.
func _impact(target: Node3D, power: float, connected := true) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(foe): return
	var source := hero if target == foe else foe
	var feel := target.get_node("/root/Feel")
	var away := (target.global_position-source.global_position).normalized()
	var where := target.global_position + Vector3.UP*1.2 - away*0.35
	var space := target.get_parent() as Node3D
	feel.impact(where,power,space if space != null else target)
	# Interrupted hits keep their sound and particles. Never hide the next
	# warning or transplant a hold onto a different action.
	if not connected or target._seek >= 0.0: return
	var pause: float = 0.06*feel.stop_scale*power
	target.absorb(pause,false)
	source.absorb(pause,true)
	_kick = away * (0.12*power*feel.shake_scale)
	# Replace a warning instead of queuing a stale sound past the bout.
	if target.action not in ["fall","kneel"]:
		target.get_node("/root/Subs").warn("[Heavy hit]" if power >= 0.5 else "[Blade hits]")


func trick(index: int, works: bool) -> void:
	if not is_instance_valid(hero) or not moves(hero): return
	hero.trick(index, works)
	if works and hero.action == "cast":                        # a fistful of silt in the eyes
		hero.soon(hero.lands_in(), func(): if is_instance_valid(foe): Puff.burst(hero.get_parent(), foe.global_position + Vector3(0, 1.35, 0) + (hero.global_position - foe.global_position).normalized() * 0.45, Vector3.UP, "silt"))
	if not works: _mine = -1           # the stumble is the hit you took


func tick(v: RefCounted) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(foe): return
	if not moves(foe) or not moves(hero):
		foe.scale = Vector3.ONE * (0.92 if v.rival_open() else (1.05 if v.sword_telegraph() else 1.0))
		return
	if _mine < 0: _mine = v.vigour
	_kick *= 0.75
	if _theirs < 0:
		_theirs = v.rival_vigour
		_blows = v.strike_n
	var open: bool = v.rival_open()
	var warned: bool = v.sword_telegraph()
	var lands: float = hero.lands_in()  # a cut or a trick still on its way
	# His side: the arm goes back as the warning shows and arrives as the blow lands.
	var struck: bool = v.strike_n != _blows
	if struck:
		_blows = v.strike_n
		foe.follow_through()
		if v.vigour < _mine: foe.mood("laugh", 0.9)
		elif hero.action == "block":
			hero.act("clash")
			_clash()
	if open and not _open:
		# Let a missed blow carry through the target. Never overwrite a
		# quicker player's fresh hit with a delayed stagger.
		var delay: float = foe._for * 0.35 if struck and foe.action in ["quick_blow","heavy_blow"] else lands
		foe.soon(delay, func():
			if is_instance_valid(foe) and v.rival_open() and foe.action not in ["reel","jolt"]:
				foe.stagger(maxf(v.stagger, 0.5)))
	elif _open and not open: foe.release("stagger")
	elif open and foe.action == "" and not foe.waiting(): foe.stagger(maxf(v.stagger, 0.3), true)
	elif warned and not open:
		foe.wind_up(v.answer_due() == "dodge", maxf(v.danger_clock, 0.0), float(v.rival_profile()["telegraph"]))
	if v.rival_vigour < _theirs and v.rival_vigour > 0:
		var heavy: bool = _theirs - v.rival_vigour > 1
		hero.on_contact(func(connected: bool):
			if not is_instance_valid(foe): return
			if connected and foe._seek < 0.0: foe.act("jolt" if heavy else "reel")
			_impact(foe,0.85 if heavy else 0.45,connected))
	elif v.swing_wait > _swing + 0.001 and not open and hero.position.distance_to(foe.position) < float(v.role_profile()["reach"]):
		# Their guard is up: they turn it aside and your blade comes back. Never over a wind-up you need to see.
		if not warned: foe.soon(maxf(0.0, lands - 0.07), func(): if is_instance_valid(foe) and foe.action == "": foe.act("ward"))
		hero.on_contact(func(connected: bool):
			if not connected: return
			hero.rebound()
			_clash())
	# Your side.
	if v.closing > 0.0: hero.release("roll")
	elif v.evade > 0.0 and not _evading: hero.act("roll")
	elif v.guard_up > 0.0 and hero.action != "clash": hero.hold("block")
	elif hero.action == "block": hero.release("block")
	if v.vigour < _mine and v.vigour > 0:
		hero.act("jolt" if foe.action == "heavy_blow" else "reel")
		_impact(hero,0.85 if foe.action == "heavy_blow" else 0.45)
	_evading = v.evade > 0.0
	_swing = v.swing_wait
	_open = open
	_mine = v.vigour
	_theirs = v.rival_vigour


## The rules have ended it. The last blade arrives, the loser goes down and the winner salutes. `then` is what
## the loser does next: "rise" and carry on ashore, stay in the "fall" till the scene changes, or only "kneel".
## Nobody dies here: everyone in a harbour is somebody you'll meet tomorrow. Returns how long there is to watch.
func close(won: bool, then := "rise") -> float:
	if not is_instance_valid(hero) or not is_instance_valid(foe) or not moves(hero) or not moves(foe): return 0.0
	var up := hero if won else foe
	var down := foe if won else hero
	var lands: float = hero.lands_in() if won else 0.0
	var alive := func(who: Node3D, what: String): if is_instance_valid(who): who.act(what)
	down._due.clear()
	var finish_hit := func(connected: bool):
		if not is_instance_valid(down): return
		alive.call(down, "kneel" if then == "kneel" else "fall")
		down.mood("hurt", 1.6)
		_impact(down,1.0,connected)
	if won: hero.on_contact(finish_hit)
	else: finish_hit.call(true)
	if then == "rise": down.soon(lands + 1.75, func(): alive.call(down, "rise"))
	up.soon(lands + (0.55 if won else 0.65), func(): alive.call(up, "salute"))
	if not won: up.mood("laugh", 1.4)
	return lands + (3.05 if then == "rise" else 1.9)
