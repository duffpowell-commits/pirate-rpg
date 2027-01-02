extends Node3D
## One of Salt's people: a carved body on the shared skeleton, playing real clips.
## The scenes only move and turn this node. It works out walking and running from how far it moved,
## and scripts/salt/duel.gd asks for the sword work.
##   set_look("commodore")      who this is (assets/pirate.json "looks")
##   wield("weapon_gunner")     put a class weapon in the sword hand
##   act("cut")                 a one-shot move; hold() and wind_up() for moves the fight clock drives
const Art = preload("res://scripts/pirate_assets.gd")
const Look = preload("res://scripts/salt/look.gd")
const CLIPS = preload("res://assets/salt/clips.res")
const BLOB = preload("res://shaders/salt/blob.gdshader")
const TAILS := ["a", "b", "c", "d", "e"]
const UPPER := ["spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
## clip, first second, last second, seconds it takes on screen, and the second of the clip that touches (0: nothing does)
const MOVES := {
	"slash_up": ["cut_a", 0.10, 0.43, 0.26, 0.25], "slash_back": ["cut_b", 0.12, 0.53, 0.30, 0.23], "spin": ["cut_c", 0.42, 1.30, 0.52, 0.70], "twirl": ["cut_c", 0.44, 1.24, 0.45, 0.70],
	"thrust": ["dash", 0.06, 0.71, 0.34, 0.36], "jab": ["thrust_l", 0.14, 0.55, 0.26, 0.28], "hook": ["hook", 0.04, 0.47, 0.30, 0.26],
	"slam": ["throw", 0.22, 0.85, 0.46, 0.44], "hew": ["hew", 0.0, 0.35, 0.36, 0.16], "chop": ["chop", 0.24, 0.90, 0.42, 0.42],
	"scoop": ["heavy", 0.39, 1.18, 0.50, 0.79], "fell": ["heavy", 2.40, 3.35, 0.72, 2.80], "charge": ["charge", 0.05, 0.80, 0.55, 0.36],
	"throw": ["throw", 0.0, 1.10, 0.70, 0.44], "cast": ["cast", 0.0, 0.50, 0.55, 0.10], "whirl": ["cut_c", 0.20, 1.60, 0.80, 0.0],
	"feint": ["cut_a", 0.02, 0.20, 0.16, 0.0], "flourish": ["salute", 0.0, 0.30, 0.30, 0.0], "yield": ["kneel", 0.0, 0.62, 0.42, 0.0],
	"shove": ["shove", 0.05, 0.75, 0.62, 0.0], "ward": ["block", 0.10, 0.55, 0.34, 0.0], "ward_long": ["block", 0.08, 0.70, 0.70, 0.0],
	"duck": ["land", 0.06, 0.90, 0.62, 0.0], "leap": ["leap", 0.0, 0.40, 0.30, 0.0], "land": ["land", 0.0, 0.80, 0.50, 0.0],
	"bind": ["kneel", 0.0, 1.0, 0.80, 0.0], "sip": ["sip", 0.05, 1.25, 0.90, 0.0], "call": ["yes", 0.23, 1.60, 0.90, 0.0],
	"roll": ["roll", 0.08, 1.05, 0.52, 0.0], "hurt": ["hurt", 0.0, 0.33, 0.34, 0.0], "hurt_head": ["hurt_head", 0.0, 0.43, 0.40, 0.0],
	"reel": ["hurt", 0.0, 0.33, 0.32, 0.0], "jolt": ["knock", 0.0, 0.28, 0.39, 0.0], "fumble": ["stagger", 0.08, 0.80, 0.70, 0.0], "clash": ["block", 0.62, 1.20, 0.42, 0.0],
	"fall": ["fall", 0.25, 1.75, 1.05, 0.0], "rise": ["rise", 0.0, 1.53, 1.25, 0.0], "kneel": ["kneel", 0.0, 0.95, 0.75, 0.0],
	"salute": ["salute", 0.0, 0.60, 1.10, 0.0], "take": ["take", 0.0, 2.0, 1.6, 0.0], "yes": ["yes", 0.0, 2.5, 2.2, 0.0]}
## A rival's blow, driven by the fight's own clock: clip, start, arm right back, steel arrives, end.
const BLOWS := {
	"slash": ["cut_a", 0.0, 0.165, 0.262, 0.43], "back": ["cut_b", 0.0, 0.12, 0.23, 0.53], "thrust": ["dash", 0.0, 0.20, 0.36, 0.71],
	"fell": ["heavy", 2.20, 2.58, 2.80, 3.35], "chop": ["chop", 0.0, 0.24, 0.42, 0.90], "slam": ["throw", 0.0, 0.22, 0.44, 0.85]}
const CUTS := ["slash_up", "slash_back", "spin", "twirl", "thrust", "jab", "hook", "slam", "hew", "chop", "scoop", "fell"]
const FEET_FREE := ["slash_up", "slash_back", "spin", "twirl", "jab", "hook", "hew", "slam", "block", "clash", "ward", "rebound", "hurt", "hurt_head", "salute"]
const FAR_REACH := ["scoop", "hook", "whirl", "chop", "thrust"]      # these start with the arm a long way from guard
const OFF_FEET := ["roll", "fall", "rise", "leap", "land", "jolt", "reel", "charge"]
const DOWN := ["fall", "kneel"]         # these stay where they end until something else is asked
const WALK_SPEED := 1.45               # ground each clip covers in a second at its own pace
const RUN_SPEED := 3.7
const ELBOW_ROOM := 1.55
## What a carved face does with each mood: how much of each of its shapes (tools/salt/faces.py), all at once.
const FEEL := {
	"shout": {"jaw": 0.95, "down": 0.85, "grit": 0.4}, "hurt": {"blink": 0.85, "grit": 1.0, "worry": 0.75, "jaw": 0.22},
	"laugh": {"smile": 1.0, "jaw": 0.6, "up": 0.45, "blink": 0.35}, "strain": {"down": 0.9, "grit": 0.75, "jaw": 0.12, "blink": 0.15},
	"brace": {"down": 0.6, "grit": 0.5, "blink": 0.25}, "guard": {"down": 0.45, "blink": 0.1}, "glad": {"smile": 0.45}}
const EARSHOT := 3.4
const CUT_FROM := {"tails": "coat", "ribbon": "scarf"}      # same cloth, but a look can leave them off

@export var look := "captain"
var _stop := 0.0
var blade: Node3D                      # the old pieces moved a box here; the clips do it now
var duelling := false                  # sword up, chest on `foe`
var foe: Node3D
var talking := false
var face := ""
var speed := 0.0
var sk: Skeleton3D
var body: Node3D
var action := ""                       # what the sword arm is doing now (tests read this)
var _bones: Array[int] = []
var _names: Array[String] = []
var _upper: Array[bool] = []
var _pelvis := -1
var _spine: Array[int] = []
var _tracks := {}
var _now: Array[Quaternion] = []       # the pose last shown
var _off: Array[Quaternion] = []       # what is left of the last change of move, fading out
var _hip := Vector3.ZERO
var _hip_off := Vector3.ZERO
var _fade := 0.0
var _fade_for := 0.12
var _clip := ""
var _from := 0.0
var _to := 0.0
var _for := 0.0
var _t := 0.0
var _seek := -1.0                      # >= 0: the fight clock is driving this move
var _hold := false
var _legs_free := false
var _stride := 0.0
var _gait := 0.0                       # 0 standing, 1 on the move
var _idle := 0.0
var _last := Vector3.INF
var _vel := Vector3.ZERO
var _heading := 0.0
var _twist := 0.0
var _combo := 0
var _combo_t := 0.0
var _move_id := 0
var _contacts := {}                    # one committed outcome per numbered blade motion
var _next: Array = []                  # the rest of a move made of several
var _due: Array = []                   # [seconds, what then]: a hit is felt when the blade arrives, not when the thumb lands
var _style := {}                       # this class's own cuts and tricks (assets/pirate.json "fight_moves")
var _touch := 0.0                      # seconds into the move that something is touched
var _blow := ""
var _legs := []                        # [thigh, calf, foot, where it is planted (world), how firmly it is held, letting go]
var _blows_n := 0
var _mood := ""
var _mood_t := 0.0
var _flash := 0.0
var watch: Node3D                      # out of a fight, whoever they are listening to
var feel := ""                         # the mood on a carved face now (tests read this)
var _live: MeshInstance3D              # the part of the head that moves
var _shapes := {}
var _showing := {}
var _lid := 1.5                        # seconds to the next blink
var _winks := 0
var _said := ""
var _talk_t := 0.0
var _stand := "idle"                   # how they stood last frame
var _parts: Array[MeshInstance3D] = []
var _held: Node3D
var _gear := ""                        # the class weapon whose whole outfit is on
var _cup := {}


func _ready() -> void:
	set_look(look)


func set_look(id: String) -> void:
	if id != look: _gear = ""
	look = id
	var spec: Dictionary = Art.catalog().get("looks", {}).get(id, {}).duplicate(true)
	if _gear != "":                    # a class: its hat, its weapon and what hangs off its coat, over the captain
		var kit: Dictionary = Art.catalog()["class_gear"][_gear]
		spec["hide"] = spec.get("hide", []) + ["blade"] + kit.get("hide", [])
		spec["borrow"] = {kit["kit"]: ["worn_gear", "blade_gear"]}
		spec["tint"] = kit.get("tint", {})
		spec["lift"] = kit.get("lift", {})
	if body != null:
		remove_child(body)
		body.queue_free()
	_parts.clear()
	_tracks.clear()
	_live = null
	_shapes.clear()
	_showing.clear()
	_held = null
	body = _kit(str(spec.get("kit", "captain")))
	add_child(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	var tall: float = spec.get("height", 1.0)
	var broad: float = spec.get("width", 1.0) * tall
	body.scale = Vector3(broad, tall, broad)
	face = str(spec.get("face", "smirk"))
	_dress(str(spec.get("kit", "captain")), body, spec)
	# Anything borrowed from the other kit: same bones, so its skin fits this skeleton too.
	for other in spec.get("borrow", {}):
		var from := _kit(str(other))
		for want in spec["borrow"][other]:
			var piece: MeshInstance3D = from.find_child(str(want), true, false)
			if piece == null: continue
			piece.get_parent().remove_child(piece)
			piece.owner = null
			sk.add_child(piece)
			piece.skeleton = NodePath("..")
			_wear(str(other), piece, spec)
		from.queue_free()
	_bind()
	_cloth(str(spec.get("kit", "captain")))
	_cup = _carved_arm() if spec.get("cup", false) else {}
	if Look.light(): _shade_patch()
	_pose(0.0)
	_show_face(face)


func _kit(id: String) -> Node3D:
	return (Look.piece(id + ".glb") as PackedScene).instantiate()


func _dress(kit: String, root: Node3D, spec: Dictionary) -> void:
	var hide: Array = spec.get("hide", [])
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var id := str(piece.name)          # "smirk_hat" goes by its whole name, or all smirks, or all hats
		if hide.has(id) or hide.has(id.get_slice("_", 0)) or hide.has(id.get_slice("_", 1)):
			piece.get_parent().remove_child(piece)
			piece.queue_free()
		else:
			_wear(kit, piece, spec)


func _wear(kit: String, piece: MeshInstance3D, spec: Dictionary) -> void:
	var part := str(piece.name).get_slice("_", 0)
	var group := str(piece.name).get_slice("_", 1)
	group = CUT_FROM.get(group, group)
	var tint: String = str(spec.get("tint", {}).get(group, "ffffff"))
	var glare: float = spec.get("lift", {}).get(group, 1.0)
	var c := Color.html(tint)
	piece.material_override = Look.paint("%s_%s" % [kit, part], Color(c.r * glare, c.g * glare, c.b * glare))
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mine: Array = spec.get("faces", ["smirk", "shout", "hurt"] if kit == "captain" else ["sneer", "laugh"])
	piece.set_meta("face", part if mine.has(part) else "")
	piece.extra_cull_margin = 0.6
	_parts.append(piece)
	if group == "live":
		_live = piece
		for i in piece.mesh.get_blend_shape_count(): _shapes[str(piece.mesh.get_blend_shape_name(i))] = i


func _show_face(want: String) -> void:
	var there := false
	for p in _parts: there = there or p.get_meta("face") == want
	if not there: want = face
	for p in _parts:
		if p.get_meta("face") != "": p.visible = p.get_meta("face") == want


## A look that lasts a moment: a shout on a cut, a wince on a hit, his laugh when he lands one.
func mood(want: String, seconds: float) -> void:
	_mood = want
	_mood_t = seconds
	_show_face(want)


## Near enough to talk to: they look at you, and say the line when it's a new one. Walk off and they stop.
func attend(other: Node3D, line: String) -> void:
	watch = other if is_instance_valid(other) and global_position.distance_to(other.global_position) < EARSHOT else null
	if watch == null:
		_talk_t = 0.0
		talking = false
		return
	if line == _said: return
	_said = line
	if line != "": _talk_t = clampf(line.length() * 0.055, 1.2, 5.5)


## One carved head, every mood: the shapes ease from one to the next, it blinks by itself, and it talks.
func _express(dt: float) -> void:
	_talk_t = 0.0 if duelling else maxf(0.0, _talk_t - dt)
	talking = _talk_t > 0.0
	if _live == null: return
	feel = ""
	if _mood_t > 0.0 and FEEL.has(_mood): feel = _mood
	elif action in ["fall", "stagger", "reel", "jolt", "fumble"]: feel = "hurt"
	elif action.ends_with("_blow"): feel = "strain"
	elif action in ["block", "clash", "roll", "ward", "ward_long", "shove", "duck"]: feel = "brace"
	elif duelling: feel = "guard"
	elif action in ["yes", "take", "salute"]: feel = "glad"
	var want: Dictionary = (FEEL[feel] as Dictionary).duplicate() if feel != "" else {}
	if talking:                        # syllables, and a brow that goes with them
		var beat := absf(sin(_idle * 8.3) + 0.6 * sin(_idle * 13.7)) / 1.6
		want["jaw"] = 0.08 + 0.42 * beat * beat
		want["up"] = 0.35 * maxf(0.0, sin(_idle * 1.7))
		want["smile"] = 0.22 * maxf(0.0, sin(_idle * 0.9 + 1.0))
	_lid -= dt
	if _lid < -0.16:
		_winks += 1
		_lid = 1.8 + 3.4 * fposmod(sin(_winks * 12.9898 + look.hash() % 97) * 43758.5, 1.0)
	for id in _shapes:
		var to: float = want.get(id, 0.0)
		_showing[id] = lerpf(_showing.get(id, 0.0), to, minf(1.0, dt * (20.0 if id == "jaw" or feel in ["shout", "hurt"] else 9.0)))
		var now: float = _showing[id]
		if id == "blink" and _lid < 0.0: now = maxf(now, 1.0 - absf(_lid + 0.08) / 0.08)
		_live.set_blend_shape_value(_shapes[id], now)


func _bind() -> void:
	_bones.clear(); _names.clear(); _upper.clear(); _spine.clear(); _now.clear(); _off.clear()
	for i in sk.get_bone_count():
		var id := sk.get_bone_name(i)
		if id == "root" or id.begins_with("tail") or id.begins_with("hair") or id.begins_with("scarf"): continue
		_bones.append(i)
		_names.append(id)
		_upper.append(UPPER.has(id))
		_now.append(sk.get_bone_rest(i).basis.get_rotation_quaternion())
		_off.append(Quaternion.IDENTITY)
	_pelvis = sk.find_bone("pelvis")
	_legs.clear()
	for side in ["_l", "_r"]: _legs.append([sk.find_bone("thigh" + side), sk.find_bone("calf" + side), sk.find_bone("foot" + side), Vector3.INF, 0.0, false])
	for id in ["spine_01", "spine_02", "spine_03"]: _spine.append(sk.find_bone(id))
	for id in CLIPS.get_animation_list():
		var clip: Animation = CLIPS.get_animation(id)
		var row: Array[int] = []
		for n in _names: row.append(clip.find_track(NodePath("Skeleton3D:" + n), Animation.TYPE_ROTATION_3D))
		_tracks[id] = [clip, row, clip.find_track(NodePath("Skeleton3D:pelvis"), Animation.TYPE_POSITION_3D)]
	_hip = sk.get_bone_rest(_pelvis).origin


## Coat tails, hair and scarf swing on their own, off the shape they were carved in.
func _cloth(kit: String) -> void:
	var swing := SpringBoneSimulator3D.new()
	swing.name = "Cloth"
	sk.add_child(swing)
	var rows := []
	for t in TAILS: rows.append(["tail_%s1" % t, "tail_%s4" % t, 1.1, 0.42, 0.055])
	rows.append(["hair_1", "hair_4", 1.5, 0.38, 0.02])
	if kit == "captain": rows.append(["scarf_1", "scarf_4", 1.0, 0.34, 0.02])
	swing.set_setting_count(rows.size())
	for i in rows.size():
		var r: Array = rows[i]
		swing.set_root_bone_name(i, r[0])
		swing.set_end_bone_name(i, r[1])
		swing.set_stiffness(i, r[2])
		swing.set_drag(i, r[3])
		swing.set_radius(i, r[4])
		swing.set_gravity(i, 0.0)
		swing.set_enable_all_child_collisions(i, i < TAILS.size())
	for side in ["l", "r"]:
		for bone in [["thigh_" + side, 0.085, 0.42], ["calf_" + side, 0.07, 0.40]]:
			var leg := SpringBoneCollisionCapsule3D.new()
			leg.radius = bone[1]
			leg.height = bone[2]
			swing.add_child(leg)
			leg.bone_name = bone[0]
			leg.position_offset = Vector3(0, bone[2] * 0.5, 0)


func _shade_patch() -> void:
	var patch := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.05, 1.05)
	patch.mesh = quad
	patch.position.y = 0.025
	var m := ShaderMaterial.new()
	m.shader = BLOB
	patch.material_override = m
	body.add_child(patch)


# ---------------------------------------------------------------- what they hold

## Class weapons that have no carved model yet still sit in the fist and follow the arm.
func wield(asset: String) -> void:
	_style = Art.catalog().get("fight_moves", {}).get(asset, {})
	var gear := asset if look == "captain" and Art.catalog().get("class_gear", {}).has(asset) else ""
	if gear != _gear:
		_gear = gear
		set_look(look)
	if gear != "": return
	if is_instance_valid(_held): _held.queue_free()
	_held = null
	var carved: Array = Art.catalog().get("carved_weapons", [])
	for p in _parts: if str(p.name) == "body_blade": p.visible = carved.has(asset)
	if carved.has(asset): return
	var scene := Art.asset("models", asset) as PackedScene
	if scene == null: return
	var hand := BoneAttachment3D.new()
	sk.add_child(hand)
	hand.bone_name = "hand_r"
	var grip: Node3D = scene.instantiate()
	hand.add_child(grip)
	# In the hand's own space the fist closes 7 cm past the wrist and the blade leaves by the thumb.
	var rest := sk.get_bone_global_rest(sk.find_bone("hand_r")).basis.inverse()
	grip.transform = Transform3D(rest * Basis(Vector3.UP, PI), rest * Vector3(-0.07, 0, 0.11))
	_held = hand


# ---------------------------------------------------------------- moves

func act(move: String) -> void:
	if move == "cut":
		var cuts: Array = _style.get("cuts", ["slash_up", "slash_back", "spin"])
		move = cuts[_combo % cuts.size()]
		_combo = (_combo + 1) % cuts.size()
		_combo_t = 1.1
		if not _contacts.is_empty():
			_next.append(move)
			return
	_start(move,false)


func _start(move: String, continuing: bool) -> void:
	if not MOVES.has(move): return
	var m: Array = MOVES[move]
	_begin(move, m[0], m[1], m[2], m[3], {"rise": 0.22, "scoop": 0.17}.get(move, 0.11 if move in FAR_REACH else 0.07),continuing)
	_touch = _touch_of(move)
	if CUTS.has(move): mood("shout", 0.45)
	if move in ["hurt", "hurt_head", "reel", "jolt"]:
		mood("hurt", 0.6)
		_flash = 1.0


## One move after another, as one: a feint and then the thrust.
func play(moves: Array) -> void:
	if moves.is_empty(): return
	if not _contacts.is_empty():
		_next.append_array(moves)
		return
	act(str(moves[0]))
	_next = moves.slice(1)


## This class's own trick, 0 to 2; 3 is a shout for the crew. One that fails starts the same and stumbles.
func trick(index: int, works: bool) -> void:
	var own: Array = _style.get("tricks", [])
	var moves: Array = own[index] if index < own.size() else ["call"]
	play(moves if works else [moves[0], "fumble"])


func _touch_of(move: String) -> float:
	var m: Array = MOVES[move]
	return m[3] * (m[4] - m[1]) / (m[2] - m[1]) if m[4] > 0.0 else 0.0


## Seconds until the last thing this move will hit is hit. 0 when nothing is on its way.
func lands_in() -> float:
	if _clip == "" or _seek >= 0.0: return 0.0
	var last := maxf(0.0, _touch - _t)
	var so_far := _for - _t
	for move in _next:
		var at := _touch_of(move)
		if at > 0.0: last = so_far + at
		so_far += MOVES[move][3]
	return last


## A trick can include a jab and a slash. Bind damage to the last contact
## in this sequence before later taps append their own moves.
func on_contact(what: Callable) -> void:
	for i in range(_next.size()-1,-1,-1):
		if _touch_of(_next[i]) > 0.0:
			_contacts[_move_id+i+1] = what
			return
	if _clip != "" and _touch > _t:
		_contacts[_move_id] = what
	else:
		what.call(false)


func soon(wait: float, what: Callable) -> void:
	if wait <= 0.0: what.call()
	else: _due.append([wait, what])


func waiting() -> bool:
	return not _due.is_empty()


## Take the place of someone who looks the same, mid-breath.
func carry_on(other: Node3D) -> void:
	_idle = other._idle
	_heading = other._heading
	rotation.y = other.rotation.y
	_last = Vector3.INF


## A new fight: nothing left over from the last one.
func fresh() -> void:
	_stop = 0.0
	_due.clear()
	_contacts.clear()
	_next = []
	_combo = 0
	if action != "": _end()


## The blade met another one: back the way it came.
func rebound() -> void:
	if not CUTS.has(action) or not _contacts.is_empty(): return
	var at := _clip_time()
	_begin("rebound", _clip, at, maxf(_from, at - 0.17), 0.20, 0.03)


## A move whose end is the fight's clock: the warning before a blow. `left` is seconds to contact.
func wind_up(heavy: bool, left: float, whole: float) -> void:
	var id := "heavy_blow" if heavy else "quick_blow"
	if action != id or _seek < 0.0:
		var all: Dictionary = Art.catalog().get("rival_moves", {})
		var mine: Array = (all.get(look, all.get("anyone", {})) as Dictionary).get("heavy" if heavy else "quick", ["fell" if heavy else "slash"])
		_blow = str(mine[_blows_n % mine.size()])
		_blows_n += 1
		_begin(id, BLOWS[_blow][0], BLOWS[_blow][1], BLOWS[_blow][4], 1.0, 0.12)
	var b: Array = BLOWS[_blow]
	var u := 1.0 - clampf(left / maxf(whole, 0.01), 0.0, 1.0)
	var tell := 1.0 - 0.13 / maxf(whole, 0.2)
	_seek = lerpf(b[1], b[2], ease(clampf(u / tell, 0, 1), 0.35)) if u < tell else lerpf(b[2], b[3], (u - tell) / (1.0 - tell))


## The blow has landed (or been stopped): let the arm finish.
func follow_through() -> void:
	if _seek < 0.0: return
	# A physics tick can jump across the last slice of the wind-up.
	# Begin recovery at the authored contact frame, never short of it.
	_from = BLOWS[_blow][3]
	_t = 0.0
	_for = 0.42 if action == "heavy_blow" else 0.30
	_seek = -1.0


func hold(move: String) -> void:
	if action == move and _hold: return
	_begin(move, "block", 0.10, 0.36, 0.09, 0.05)
	_hold = true


func release(move: String) -> void:
	if action == move: _end()


## Off balance and open. After a hit it carries on swaying instead of starting again.
func stagger(seconds: float, already := false) -> void:
	_begin("stagger", "stagger", 0.42 if already else 0.0, 1.05, maxf(seconds, 0.4), 0.14 if already else 0.08)
	mood("hurt", seconds)


## Hold contact in clip time only. A new action or warning always wins.
func absorb(seconds: float, striking: bool) -> void:
	if striking and _touch > 0.0 and not is_equal_approx(_t,_touch): return
	_stop = seconds


func _begin(move: String, clip: String, from: float, to: float, seconds: float, fade: float, continuing := false) -> void:
	if not continuing and not _contacts.is_empty():
		# A roll, guard or incoming hit takes priority. Settle committed
		# damage feedback now, without freezing or seeking the new move.
		var pending := _contacts.values()
		_contacts.clear()
		for contact in pending: contact.call(false)
	_move_id += 1
	_stop = 0.0
	action = move
	_clip = clip
	_from = from
	_to = to
	_for = seconds
	_t = 0.0
	_seek = -1.0
	_touch = 0.0
	_next = []
	_hold = move in DOWN
	_legs_free = FEET_FREE.has(move)
	_blend(fade)


func _end() -> void:
	var slow := action in ["reel", "jolt"]
	action = ""
	_clip = ""
	_seek = -1.0
	_hold = false
	_blend(0.26 if slow else 0.16)


func _blend(seconds: float) -> void:
	_fade = 1.0
	_fade_for = seconds


# ---------------------------------------------------------------- every frame

func _process(dt: float) -> void:
	if sk == null or dt <= 0.0: return
	_travel(dt)
	if _mood_t > 0.0:
		_mood_t -= dt
		if _mood_t <= 0.0: _show_face(face)
	if _combo_t > 0.0:
		_combo_t -= dt
		if _combo_t <= 0.0: _combo = 0
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 7.0)
		for p in _parts: p.set_instance_shader_parameter("flash", _flash * 0.12)
	for i in range(_due.size() - 1, -1, -1):
		_due[i][0] -= dt
		if _due[i][0] <= 0.0: (_due.pop_at(i)[1] as Callable).call()
	if _clip != "" and _seek < 0.0:
		_t += maxf(0.0,dt-_stop)
		_stop = maxf(0.0,_stop-dt)
		if _t >= _touch and _contacts.has(_move_id):
			_t = _touch
			var contact: Callable = _contacts[_move_id]
			_contacts.erase(_move_id)
			contact.call(true)
		if _t >= _for and not _hold:
			if _next.is_empty(): _end()
			else:
				var rest := _next
				_start(str(rest.pop_front()),true)
				_next = rest
	_express(dt)
	_pose(dt)


func _travel(dt: float) -> void:
	var here := global_position
	if _last == Vector3.INF or here.distance_to(_last) > 1.2: _last = here
	_vel = _vel.lerp((here - _last) / dt, minf(1.0, dt * 16.0))
	_last = here
	speed = Vector2(_vel.x, _vel.z).length()
	if speed < 0.12: speed = 0.0
	var want := global_rotation.y
	var chest := want
	var back := 1.0
	if duelling and is_instance_valid(foe):
		var d := foe.global_position - here
		chest = atan2(d.x, d.z)
		want = chest
		if speed > 0.25 and action != "roll":
			var way := atan2(_vel.x, _vel.z)
			var side := wrapf(way - chest, -PI, PI)
			if absf(side) > deg_to_rad(100):         # giving ground: same steps, played backwards
				back = -1.0
				side = wrapf(side + PI, -PI, PI)
			want = chest + clampf(side, -1.25, 1.25)
		elif action == "roll" and speed > 0.25:
			want = atan2(_vel.x, _vel.z)
			chest = want
	_heading = lerp_angle(_heading, want, minf(1.0, dt * 14.0))
	_twist = lerpf(_twist, clampf(wrapf(chest - _heading, -PI, PI), -1.3, 1.3), minf(1.0, dt * 14.0))
	body.global_rotation.y = _heading
	# The rules let two swords stand closer than two coats fit, so the bodies give each other room.
	var room := Vector3.ZERO
	if duelling and is_instance_valid(foe):
		var gap := here - foe.global_position
		if gap.length() > 0.05: room = gap.normalized() * maxf(0.0, ELBOW_ROOM - gap.length()) * 0.5
	body.position = body.position.lerp(global_basis.inverse() * room, minf(1.0, dt * 9.0))
	var pace := speed / (WALK_SPEED * 1.33) if speed < 2.4 else speed / (RUN_SPEED * 0.93)
	_stride = fposmod(_stride + pace * dt * back, 1.0)
	_idle += dt


func _sample(id: String, t: float, out: Array[Quaternion]) -> Vector3:
	var row: Array = _tracks[id]
	var clip: Animation = row[0]
	var ids: Array[int] = row[1]
	for i in ids.size():
		out[i] = clip.rotation_track_interpolate(ids[i], t) if ids[i] >= 0 else sk.get_bone_rest(_bones[i]).basis.get_rotation_quaternion()
	return clip.position_track_interpolate(row[2], t) if row[2] >= 0 else sk.get_bone_rest(_pelvis).origin


func _mix(a: Array[Quaternion], b: Array[Quaternion], w: float, only_upper := false) -> void:
	for i in a.size():
		if not only_upper or _upper[i]: a[i] = a[i].slerp(b[i], w)


func _pose(dt: float) -> void:
	var n := _bones.size()
	var out: Array[Quaternion] = []
	var alt: Array[Quaternion] = []
	out.resize(n); alt.resize(n)
	# Legs first: stand, walk or run by real ground speed.
	var stand := "ready" if duelling else ("talk" if talking else "idle")
	# The hands ease in and out of a talk. They end in different places, so a straight swap would jump.
	if stand != _stand and "talk" in [stand, _stand] and _clip == "" and dt > 0.0: _blend(0.28)
	_stand = stand
	var hip := _sample(stand, fmod(_idle, (_tracks[stand][0] as Animation).length), out)
	# Setting off and pulling up each take a sixth of a second, so no leg snaps from standing to full stride.
	_gait = move_toward(_gait, smoothstep(0.1, 0.9, speed), dt * 6.0)
	if _gait > 0.0:
		var go := _gait
		var fast := smoothstep(1.9, 3.1, speed)
		var step: Array[Quaternion] = []
		step.resize(n)
		var h := _sample("walk", _stride * 1.333, step)
		if fast > 0.0:
			h = h.lerp(_sample("run", _stride * 0.933, alt), fast)
			_mix(step, alt, fast)
		if duelling: _keep_guard(step, out)
		_mix(out, step, go)
		hip = hip.lerp(h, go)
	if _clip != "":
		var t := _clip_time()
		var h := _sample(_clip, t, alt)
		var legs_keep := _legs_free and speed > 0.6
		_mix(out, alt, 1.0, legs_keep)
		if not legs_keep: hip = h
	# A change of move starts from the pose on screen and lets the difference die away.
	if _fade >= 1.0:
		for i in n: _off[i] = _now[i] * out[i].inverse()
		_hip_off = _hip - hip
	if _fade > 0.0:
		var w := _fade * _fade * (3.0 - 2.0 * _fade)
		for i in n: out[i] = Quaternion.IDENTITY.slerp(_off[i], w) * out[i]
		hip += _hip_off * w
		_fade = maxf(0.0, _fade - dt / maxf(_fade_for, 0.01)) if dt > 0.0 else 0.0
	var tall := sk.get_bone_rest(_pelvis).origin.length() / 0.917
	for i in n:
		_now[i] = out[i].normalized()
		sk.set_bone_pose_rotation(_bones[i], _now[i])
	_hip = hip
	sk.set_bone_pose_position(_pelvis, hip * tall)
	if absf(_twist) > 0.01 and action != "roll":
		for id in _spine:
			var g := sk.get_bone_global_pose(id)
			sk.set_bone_global_pose(id, Transform3D(Basis(Vector3.UP, _twist / 3.0) * g.basis, g.origin))
	if dt > 0.0: _plant(dt)
	_look_up()
	if not _cup.is_empty() and not action in ["fall", "rise", "roll", "stagger"]: _carry_cup()


## A boot that is on the ground stays there. Every bit of motion is the clip's own: this only holds a planted
## foot to its spot, and lets go, one foot at a time, once the move has gone on without it.
func _plant(dt: float) -> void:
	var free := action in OFF_FEET
	var out := sk.global_transform
	for f in _legs.size():
		var leg: Array = _legs[f]
		var at: Vector3 = out * sk.get_bone_global_pose(leg[2]).origin
		var low: bool = at.y - global_position.y < 0.15
		if leg[3] == Vector3.INF: leg[3] = at
		var gap := Vector2(at.x - leg[3].x, at.z - leg[3].z).length()
		if free or not low or gap > 0.9 or (gap > 0.24 and not _legs[1 - f][5]): leg[5] = true
		leg[4] = move_toward(leg[4], 0.0 if leg[5] else 1.0, dt * 9.0)
		if leg[5] and leg[4] <= 0.0:       # let go of; it is where the clip has it, and holds there next
			leg[3] = at
			leg[5] = free or not low
		if leg[4] > 0.0: _reach(leg, out.affine_inverse() * at.lerp(Vector3(leg[3].x, at.y, leg[3].z), leg[4]))


## Hip, knee and ankle turned just enough to put the ankle at `to` (skeleton space). The boot keeps its own angle.
func _reach(leg: Array, to: Vector3) -> void:
	var thigh := sk.get_bone_global_pose(leg[0])
	var calf := sk.get_bone_global_pose(leg[1])
	var foot := sk.get_bone_global_pose(leg[2])
	if foot.origin.distance_to(to) < 0.002: return
	var a := calf.origin - thigh.origin
	var b := foot.origin - calf.origin
	var bend := a.cross(b)
	if bend.length() < 0.0001: return
	var far := clampf(to.distance_to(thigh.origin), absf(a.length() - b.length()) + 0.01, (a.length() + b.length()) * 0.998)
	var want := acos(clampf((far * far - a.length_squared() - b.length_squared()) / (2.0 * a.length() * b.length()), -1.0, 1.0))
	var knee := Basis(bend.normalized(), want - a.angle_to(b))
	var end := calf.origin + knee * b - thigh.origin
	var aim := Basis(Quaternion(end.normalized(), (to - thigh.origin).normalized()))
	sk.set_bone_global_pose(leg[0], Transform3D(aim * thigh.basis, thigh.origin))
	sk.set_bone_global_pose(leg[1], Transform3D(aim * knee * calf.basis, thigh.origin + aim * a))
	sk.set_bone_global_pose(leg[2], Transform3D(foot.basis, thigh.origin + aim * end))


## Where in its clip the move is. A stagger rocks at its most off balance until the opening is nearly over,
## so for as long as they can be hit they look it.
func _clip_time() -> float:
	if _seek >= 0.0: return _seek
	if action == "stagger":
		var reeling := minf(_t / 0.2, 1.0) * 0.30 if _from == 0.0 else 0.30
		var up := smoothstep(_for - 0.28, _for, _t)
		return lerpf(reeling + 0.07 * (1.0 - cos(maxf(0.0, _t - 0.2) * 7.0)), _to, up)
	return lerpf(_from, _to, clampf(_t / maxf(_for, 0.01), 0.0, 1.0))


## Moving in a duel, the arms stay on guard.
func _keep_guard(step: Array[Quaternion], guard: Array[Quaternion]) -> void:
	for i in step.size():
		if _upper[i] and _names[i] != "spine_02": step[i] = step[i].slerp(guard[i], 0.75)


## The clips watch the floor. In a duel the eyes stay on the other sword; otherwise the chin comes up.
func _look_up() -> void:
	if action in ["roll", "fall", "rise", "kneel", "stagger", "reel", "jolt", "fumble"]: return
	var head := sk.find_bone("Head")
	var g := sk.get_bone_global_pose(head)
	var now := (g.basis * sk.get_bone_global_rest(head).basis.inverse() * Vector3.BACK).normalized()
	var want := Vector3(now.x, 0.0, now.z).normalized()
	var eyes := foe if duelling else watch
	if is_instance_valid(eyes):
		var there := sk.global_transform.affine_inverse() * (eyes.global_position + Vector3(0, 1.5, 0))
		want = (there - g.origin).normalized()
	var axis := now.cross(want)
	if axis.length() < 0.01: return
	var turn := Quaternion(axis.normalized(), minf(now.angle_to(want), 0.75) * 0.8)
	sk.set_bone_global_pose(head, Transform3D(Basis(turn) * g.basis, g.origin))


## He brought his tea. The carved left arm holds it out, and the hand stays level whatever he does.
func _carved_arm() -> Dictionary:
	var skin: Skin
	for p in _parts: if str(p.name) == "body_body": skin = p.skin
	var at := {}
	for b in skin.get_bind_count(): at[str(skin.get_bind_name(b))] = skin.get_bind_pose(b).affine_inverse().basis.orthonormalized()
	return {"clavicle_l": at["spine_03"].inverse() * at["clavicle_l"], "upperarm_l": at["clavicle_l"].inverse() * at["upperarm_l"],
		"lowerarm_l": at["upperarm_l"].inverse() * at["lowerarm_l"], "hand": at["hand_l"]}


func _carry_cup() -> void:
	for id in ["clavicle_l", "upperarm_l", "lowerarm_l"]:
		sk.set_bone_pose_rotation(sk.find_bone(id), (_cup[id] as Basis).get_rotation_quaternion())
	var arm := sk.find_bone("lowerarm_l")
	var hand := sk.find_bone("hand_l")
	var g := sk.get_bone_global_pose(arm)
	var ahead := g.basis * (sk.get_bone_rest(hand).origin.normalized())
	var level: Basis = _cup["hand"]
	var carved := level * (sk.get_bone_global_rest(hand).basis.inverse() * Vector3.RIGHT)
	var yaw := atan2(ahead.x, ahead.z) - atan2(carved.x, carved.z)
	sk.set_bone_pose_rotation(hand, (g.basis.inverse() * (Basis(Vector3.UP, yaw) * level)).get_rotation_quaternion())
