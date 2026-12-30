extends SceneTree
## Animates the four sea monsters and saves the result as real clips: assets/salt/beast_clips.res, a track for
## every bone tools/salt/beasts.py gave them. The game only plays these clips (scripts/salt/beast.gd).
## Each monster has six: swim (loops), rise, rear, snap, hurt and sink. Run after changing anything here:
##   godot --headless --path . --script tools/salt/make_beast_clips.gd
const FPS := 15.0
const KINDS := ["ravel", "drake", "coil", "lantern"]
const LONG := {"rise": 1.0, "rear": 1.2, "snap": 0.6, "hurt": 0.6, "sink": 1.9}
const SWIM := {                        # seconds for two strokes, side to side, up and down, waves along the body
	"ravel": [4.84, 0.26, 0.42, 1.55], "drake": [5.98, 0.34, 0.07, 0.85], "coil": [5.24, 0.17, 0.15, 2.6], "lantern": [6.28, 0.0, 0.0, 0.0]}
var kind := ""
var body: Node3D
var sk: Skeleton3D
var clock := 0.0                       # runs through the swim, so a loop closes on itself
var ready := 0.0                       # reared right back
var strike := 0.0                      # 1 as the blow goes out, 0 when it's spent
var out_there := 0.0                   # how far the head is thrown forward
var up := 0.0
var gape := 0.0
var flinch := 0.0
var drowned := 0.0
var _rest: Array[Transform3D] = []
var _chain: Array[int] = []
var _line: Array[Vector3] = []
var _bones := {}


func _init() -> void:
	var lib := AnimationLibrary.new()
	for id in KINDS:
		kind = id
		body = (load("res://assets/salt/lo/beast_%s.glb" % id) as PackedScene).instantiate()
		root.add_child(body)
		sk = body.find_children("*", "Skeleton3D", true, false)[0]
		_rest.clear(); _chain.clear(); _line.clear(); _bones.clear()
		for i in sk.get_bone_count():
			_bones[sk.get_bone_name(i)] = i
			_rest.append(sk.get_bone_global_rest(i))
		while _bones.has("b%d" % _chain.size()):
			_chain.append(_bones["b%d" % _chain.size()])
			_line.append(_rest[_chain[-1]].origin)
		for move in ["swim", "rise", "rear", "snap", "hurt", "sink"]: lib.add_animation("%s_%s" % [id, move], _record(move))
		body.free()
	print("BEAST CLIPS ", ResourceSaver.save(lib, "res://assets/salt/beast_clips.res", ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list().size())
	quit()


func _record(move: String) -> Animation:
	var clip := Animation.new()
	clip.length = SWIM[kind][0] if move == "swim" else LONG[move]
	clip.loop_mode = Animation.LOOP_LINEAR if move == "swim" else Animation.LOOP_NONE
	var where := str(body.get_path_to(sk))
	var rows := [[NodePath("."), -1]]
	for i in sk.get_bone_count(): rows.append([NodePath(where + ":" + sk.get_bone_name(i)), i])
	var tracks := []
	for r in rows:
		var set := []
		for type in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			var n := clip.add_track(type)
			clip.track_set_path(n, r[0])
			set.append(n)
		tracks.append(set)
	var frames := ceili(clip.length * FPS)
	for f in frames + 1:
		var u := f / float(frames)
		_act(move, u, clip.length)
		_pose()
		for r in rows.size():
			var i: int = rows[r][1]
			var t := u * clip.length
			clip.position_track_insert_key(tracks[r][0], t, body.position if i < 0 else sk.get_bone_pose_position(i))
			clip.rotation_track_insert_key(tracks[r][1], t, body.quaternion if i < 0 else sk.get_bone_pose_rotation(i))
			clip.scale_track_insert_key(tracks[r][2], t, Vector3.ONE if i < 0 else sk.get_bone_pose_scale(i))
	# A track that never changes and only repeats the carved shape is dead weight, and the two graphics sets
	# are carved a few centimetres apart, so a part that only turns keeps the place its own set gave it.
	for n in range(clip.get_track_count() - 1, -1, -1):
		var first = clip.track_get_key_value(n, 0)
		var still := true
		for k in clip.track_get_key_count(n): still = still and (first as Variant).is_equal_approx(clip.track_get_key_value(n, k))
		if still and clip.track_get_type(n) != Animation.TYPE_ROTATION_3D and clip.track_get_path(n).get_subname_count() > 0: clip.remove_track(n)
		elif still:
			while clip.track_get_key_count(n) > 1: clip.track_remove_key(n, 1)
	return clip


## What the whole animal is doing at u (0 to 1) of a move.
func _act(move: String, u: float, seconds: float) -> void:
	clock = u * seconds
	ready = 0.0; strike = 0.0; out_there = 0.0; up = 0.0; gape = 0.0; flinch = 0.0; drowned = 0.0
	match move:
		"rise":                        # up out of the water with its mouth open
			var peak := sin(PI * pow(u, 0.6))
			up = 0.8 * peak
			gape = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.55, 0.95, u))
			out_there = -0.25 * peak
			if kind == "ravel":        # its blow comes from under you, so it breaks the surface biting
				up = peak
				out_there = 1.1 * sin(PI * smoothstep(0.1, 0.9, u))
		"rear":                        # the warning: back and up, and it holds there until the blow is due
			ready = ease(u, 0.5)
			gape = ready
			out_there = -0.55 * ready
		"snap":                        # all of it goes out through the head
			clock += LONG["rear"]
			strike = 1.0 - smoothstep(0.0, 1.0, u)
			ready = 1.0 - smoothstep(0.0, 0.3, u)
			out_there = lerpf(-0.55, 0.0, smoothstep(0.0, 0.18, u)) + 1.25 * sin(PI * smoothstep(0.04, 1.0, u))
			gape = 1.0 - smoothstep(0.2, 0.45, u)
		"hurt":
			flinch = smoothstep(0.0, 0.1, u) * pow(1.0 - u, 1.2) * 1.15
			gape = 0.7 * flinch
		"sink":
			clock = seconds * (u - 0.35 * u * u)
			drowned = u
			gape = minf(u * 3.0, 0.6)


func _wave(times: int, lag := 0.0) -> float:
	return sin(TAU * times * clock / SWIM[kind][0] + lag)


func _turn(id: String, turn: Quaternion, grow := 1.0) -> void:
	sk.set_bone_pose_rotation(_bones[id], turn)
	sk.set_bone_pose_scale(_bones[id], Vector3.ONE * grow)


func _pose() -> void:
	var over := smoothstep(0.0, 0.55, drowned)
	var shake := sin(clock * 34.0) * flinch * flinch
	body.rotation = Vector3(0.0, 0.0, over * 2.5 + shake * 0.09)
	body.position = Vector3(shake * 0.10, -3.4 * smoothstep(0.35, 1.0, drowned) - 0.25 * flinch, 0.0)
	if not _chain.is_empty(): _swim()
	match kind:
		"ravel": _ravel()
		"drake": _drake()
		"lantern": _lantern()


func _swim() -> void:
	var how: Array = SWIM[kind]
	var n := _chain.size()
	var at: Array[Vector3] = []
	var lift := maxf(ready, up) - 0.25 * strike * (1.0 - ready)
	for j in n:
		var u := j / float(n - 1)
		var p := _line[j]
		var along: float = TAU * how[3] * u           # the wave runs from the head back to the tail
		var loose := 1.0 - 0.72 * u * u               # the tail swings, the head stays on you
		var front := smoothstep(0.5, 1.0, u)
		if kind == "coil":
			var out := Vector3(p.x, 0.0, p.z).normalized()
			p += out * how[1] * _wave(2, along) * (1.0 - 0.6 * front) - out * (0.22 * ready + 0.12 * flinch) * (1.0 - front)
			p.y += how[2] * _wave(2, along * 0.8 + PI * 0.5) * (1.0 - 0.5 * front)
		else:
			p.x += how[1] * _wave(2, along) * loose
			if kind == "ravel": p.y = lerpf(p.y, 0.05, 0.55 * (1.0 - u)) + how[2] * _wave(2, along * 1.1 + 0.8) * loose
			else: p.y += how[2] * _wave(2, along) * loose
			p.z += 0.18 * flinch * (0.5 - u)
		p.y += (1.0 if kind != "drake" else 0.62) * lift * front * front
		p.z += (1.0 if kind != "drake" else 0.75) * out_there * front * front
		at.append(p)
	for j in n:
		var was := (_line[mini(j + 1, n - 1)] - _line[maxi(j - 1, 0)]).normalized()
		var now := (at[mini(j + 1, n - 1)] - at[maxi(j - 1, 0)]).normalized()
		sk.set_bone_pose_position(_chain[j], at[j])
		sk.set_bone_pose_rotation(_chain[j], Quaternion(was, now))
	# The head rides the end of the neck, but keeps its own eyes level.
	var end := Transform3D(Basis(sk.get_bone_pose_rotation(_chain[-1])), at[-1])
	var head: int = _bones["head"]
	var sits := _rest[head].origin - _line[-1]
	var nod := Quaternion(Vector3.RIGHT, 0.10 * _wave(1) - 0.30 * maxf(ready, up * 0.75) + 0.35 * strike * (1.0 - ready))
	sk.set_bone_pose_position(head, end * sits)
	sk.set_bone_pose_rotation(head, end.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, 0.6) * nod * Quaternion(Vector3.UP, 0.12 * _wave(1, 1.1)))


func _ravel() -> void:
	_turn("jaw", Quaternion(Vector3.RIGHT, 0.06 + 0.05 * _wave(1) + 0.72 * gape))
	for j in 3:
		_turn("mane%d" % j, Quaternion(Vector3.UP, 0.13 * _wave(2, -0.9 * j)) * Quaternion(Vector3.RIGHT, 0.09 * _wave(2, 1.0 - 0.7 * j) - 0.28 * gape / (j + 1)))


func _drake() -> void:
	for side in ["l", "r"]:
		var m := -1.0 if side == "l" else 1.0
		for j in 3:
			_turn("fin_%s%d" % [side, j], Quaternion(Vector3.BACK, m * ((0.26 + 0.08 * j) * _wave(2, -0.8 * j) + (0.42 - 0.16 * j) * maxf(ready, up) - 0.3 * strike * (1.0 - ready))) * Quaternion(Vector3.UP, m * 0.14 * _wave(2, 1.2 - 0.8 * j)))
	for i in range(4, 31):             # the plates ruffle as it swims and stand up when it means it
		_turn("pl%d" % i, Quaternion(Vector3.RIGHT, 0.05 * _wave(2, -i * 0.42) + 0.34 * maxf(ready, up * 0.75) + 0.2 * flinch), 1.0 + 0.16 * maxf(ready, up * 0.6))


func _lantern() -> void:
	var angry := maxf(ready, up)
	var spent := strike * (1.0 - ready)
	var b: int = _bones["basket"]
	_turn("basket", Quaternion(Vector3.RIGHT, 0.07 * _wave(1) - 0.30 * angry + 0.50 * spent) * Quaternion(Vector3.BACK, 0.09 * _wave(1, 1.3)) * Quaternion(Vector3.UP, 0.10 * _wave(1, 2.4)))
	sk.set_bone_pose_position(b, _rest[b].origin + Vector3(0.0, 0.09 * _wave(1, 0.6) + 0.34 * angry - 0.30 * spent, out_there * 0.7))
	sk.set_bone_pose_scale(b, Vector3.ONE + Vector3(0.025, -0.02, 0.025) * _wave(2))
	_turn("mouth", Quaternion.IDENTITY, 1.0 + 0.05 * _wave(2) + 0.34 * gape)
	for i in range(66, 77):
		var d := _rest[_bones["r%d_3" % i]].origin - _rest[_bones["r%d_0" % i]].origin
		var hinge := Vector3(d.x, 0.0, d.z).normalized().cross(Vector3.UP)      # turning about it lifts the root
		for j in 4:
			_turn("r%d_%d" % [i, j], Quaternion(hinge, (0.10 + 0.05 * j) * _wave(2, i * 1.7 - 0.95 * j) + (0.34 - 0.12 * j) * angry - 0.42 * spent / (j + 1)) * Quaternion(Vector3.UP, (0.08 + 0.05 * j) * _wave(1, i * 2.3 - 0.7 * j)))
