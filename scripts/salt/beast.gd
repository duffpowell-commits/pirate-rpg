extends Node3D
## One of the four things under the salt, on its own bones (tools/salt/beasts.py). It swims by itself;
## the sea fight only says what is happening: drive() every tick, and it holds still when nobody drives it.
## Nothing here can change a rule. The picture stays over the spot the guns aim at.
const Look = preload("res://scripts/salt/look.gd")
const SWIM := {                        # how fast, and how the wave runs down it: side to side, up and down, waves
	"ravel": [2.6, 0.26, 0.42, 1.55], "drake": [2.1, 0.34, 0.07, 0.85], "coil": [2.4, 0.17, 0.15, 2.6], "lantern": [1.5, 0.0, 0.0, 0.0]}
const STRIKE := 0.5                    # seconds from the snap back to swimming
const RISE := 1.0
const FLINCH := 0.55
@export var kind := "ravel"
var sk: Skeleton3D
var skin: MeshInstance3D
var clock := 0.0
var ready_to_strike := 0.0             # 0 swimming, 1 reared right back (tests read this)
var gape := 0.0
var rise := 0.0
var flinch := 0.0
var drowned := 0.0
var _snap := 0.0
var _awake := 0.0
var _seen := false
var _rest: Array[Transform3D] = []
var _chain: Array[int] = []
var _line: Array[Vector3] = []
var _bones := {}


func _ready() -> void:
	var body: Node3D = (Look.piece("beast_%s.glb" % kind) as PackedScene).instantiate()
	add_child(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	skin = body.find_children("*", "MeshInstance3D", true, false)[0]
	skin.material_override = Look.paint(kind + "_beast", Color.WHITE, {"rim": 0.22})
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Look.light() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	skin.extra_cull_margin = 1.5
	for i in sk.get_bone_count():
		_bones[sk.get_bone_name(i)] = i
		_rest.append(sk.get_bone_global_rest(i))
	while _bones.has("b%d" % _chain.size()):
		_chain.append(_bones["b%d" % _chain.size()])
		_line.append(_rest[_chain[-1]].origin)
	_pose()


## Every tick of the sea fight. shown: on the surface. wind: 0 to 1 through the warning before a blow, or -1.
func drive(shown: bool, wind := -1.0) -> void:
	_awake = 0.12
	if shown and not _seen: rise = 1.0
	_seen = shown
	if wind >= 0.0: ready_to_strike = maxf(ready_to_strike, ease(clampf(wind, 0.0, 1.0), 0.5))
	elif ready_to_strike > 0.55 and _snap <= 0.0: _snap = 1.0


## A broadside went home.
func hurt() -> void:
	flinch = 1.0


## Beaten: over on its side and down. True once there is nothing left to see.
func sink() -> bool:
	_awake = 0.12
	drowned = maxf(drowned, 0.001)
	return drowned >= 1.0


func _process(dt: float) -> void:
	_awake -= dt
	if _awake <= 0.0: return
	clock += dt * (1.0 + 0.8 * ready_to_strike) * (1.0 - 0.7 * drowned)
	if _snap > 0.0:                    # the blow: whatever it had wound up goes out through the head
		_snap = maxf(0.0, _snap - dt / STRIKE)
		ready_to_strike = minf(ready_to_strike, _snap * 0.4)
	rise = maxf(0.0, rise - dt / RISE)
	flinch = maxf(0.0, flinch - dt / FLINCH)
	if drowned > 0.0: drowned = minf(1.0, drowned + dt / 1.9)
	var want := maxf(maxf(ready_to_strike, rise * 0.9), maxf(flinch * 0.7, minf(drowned * 3.0, 0.6)))
	if _snap > 0.55: want = 1.0
	elif _snap > 0.0: want = 0.0
	gape = lerpf(gape, want, minf(1.0, dt * (22.0 if _snap > 0.0 else 8.0)))
	skin.set_instance_shader_parameter("flash", flinch * flinch * 0.16)
	_pose()


# ---------------------------------------------------------------- the pose

func _turn(id: String, turn: Quaternion, grow := 1.0) -> void:
	var i: int = _bones[id]
	sk.set_bone_pose_rotation(i, turn)
	if grow != 1.0: sk.set_bone_pose_scale(i, Vector3.ONE * grow)


## How far the head is out in front of itself: back as it rears, forward as it snaps.
func _reach() -> float:
	return -0.55 * maxf(ready_to_strike, rise * 0.5) + (1.25 * sin(PI * minf(1.0, (1.0 - _snap) * 1.4)) if _snap > 0.0 else 0.0)


func _lift() -> float:
	return maxf(ready_to_strike, sin(PI * minf(1.0, rise)) * 0.8) - (0.25 * _snap)


func _pose() -> void:
	var over := smoothstep(0.0, 0.55, drowned)
	var shake := sin(clock * 34.0) * flinch * flinch
	get_child(0).rotation = Vector3(0.0, 0.0, over * 2.5 + shake * 0.09)
	get_child(0).position = Vector3(shake * 0.10, -3.4 * smoothstep(0.35, 1.0, drowned) - 0.25 * flinch, 0.0)
	if not _chain.is_empty(): _swim()
	match kind:
		"ravel": _ravel()
		"drake": _drake()
		"lantern": _lantern()


func _swim() -> void:
	var how: Array = SWIM[kind]
	var n := _chain.size()
	var at: Array[Vector3] = []
	var t: float = clock * how[0]
	var lift := _lift()
	var reach := _reach()
	for j in n:
		var u := j / float(n - 1)
		var p := _line[j]
		var phase: float = TAU * how[3] * u + t       # runs from the head back to the tail
		var loose := 1.0 - 0.72 * u * u               # the tail swings, the head stays on you
		var front := smoothstep(0.5, 1.0, u)
		if kind == "coil":
			var out := Vector3(p.x, 0.0, p.z).normalized()
			p += out * how[1] * sin(phase) * (1.0 - 0.6 * front) - out * (0.22 * ready_to_strike + 0.12 * flinch) * (1.0 - front)
			p.y += how[2] * cos(phase * 0.8) * (1.0 - 0.5 * front)
		else:
			p.x += how[1] * sin(phase) * loose
			if kind == "ravel": p.y = lerpf(p.y, 0.05, 0.55 * (1.0 - u)) + how[2] * sin(phase * 1.1 + 0.8) * loose
			else: p.y += how[2] * sin(phase) * loose
			p.z += 0.18 * flinch * (0.5 - u)
		p.y += (1.0 if kind != "drake" else 0.62) * lift * front * front
		p.z += (1.0 if kind != "drake" else 0.75) * reach * front * front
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
	var nod := Quaternion(Vector3.RIGHT, 0.10 * sin(t * 0.5) - 0.30 * maxf(ready_to_strike, rise * 0.6) + 0.35 * _snap)
	sk.set_bone_pose_position(head, end * sits)
	sk.set_bone_pose_rotation(head, end.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, 0.6) * nod * Quaternion(Vector3.UP, 0.12 * sin(t * 0.37)))


func _ravel() -> void:
	_turn("jaw", Quaternion(Vector3.RIGHT, 0.06 + 0.05 * sin(clock * 1.9) + 0.72 * gape))
	for j in 3:
		var lag := clock * 3.1 - 0.9 * j
		_turn("mane%d" % j, Quaternion(Vector3.UP, 0.13 * sin(lag)) * Quaternion(Vector3.RIGHT, 0.09 * sin(lag * 0.8 + 1.0) - 0.28 * gape / (j + 1)))


func _drake() -> void:
	for side in ["l", "r"]:
		var m := -1.0 if side == "l" else 1.0
		for j in 3:
			var beat := sin(clock * 2.6 - 0.8 * j)
			_turn("fin_%s%d" % [side, j], Quaternion(Vector3.BACK, m * ((0.26 + 0.08 * j) * beat + (0.42 - 0.16 * j) * maxf(ready_to_strike, rise * 0.7) - 0.3 * _snap)) * Quaternion(Vector3.UP, m * 0.14 * sin(clock * 2.6 + 1.2 - 0.8 * j)))
	# The plates ruffle as it swims and stand up when it means it.
	for i in range(4, 31):
		var ripple := 0.05 * sin(clock * 2.1 - i * 0.42)
		_turn("pl%d" % i, Quaternion(Vector3.RIGHT, ripple + 0.34 * maxf(ready_to_strike, rise * 0.6) + 0.2 * flinch), 1.0 + 0.16 * maxf(ready_to_strike, rise * 0.5))


func _lantern() -> void:
	var angry := maxf(ready_to_strike, rise * 0.7)
	var b: int = _bones["basket"]
	sk.set_bone_pose_position(b, _rest[b].origin + Vector3(0.0, 0.09 * sin(clock * 1.5) + 0.34 * angry - 0.30 * _snap, _reach() * 0.7))
	_turn("basket", Quaternion(Vector3.RIGHT, 0.07 * sin(clock * 1.1) - 0.30 * angry + 0.50 * _snap) * Quaternion(Vector3.BACK, 0.09 * sin(clock * 0.83)) * Quaternion(Vector3.UP, 0.10 * sin(clock * 0.61)))
	sk.set_bone_pose_scale(b, Vector3.ONE + Vector3(0.025, -0.02, 0.025) * sin(clock * 2.2))
	_turn("mouth", Quaternion.IDENTITY, 1.0 + 0.05 * sin(clock * 2.2) + 0.34 * gape)
	for i in range(66, 77):
		var d := _rest[_bones["r%d_3" % i]].origin - _rest[_bones["r%d_0" % i]].origin
		var hinge := Vector3(d.x, 0.0, d.z).normalized().cross(Vector3.UP)      # turning about it lifts the root
		for j in 4:
			var wave := sin(clock * 2.0 - 0.95 * j + i * 1.7)
			var curl := sin(clock * 1.3 - 0.7 * j + i * 2.3)
			_turn("r%d_%d" % [i, j], Quaternion(hinge, (0.10 + 0.05 * j) * wave + (0.34 - 0.12 * j) * angry - 0.42 * _snap / (j + 1)) * Quaternion(Vector3.UP, (0.08 + 0.05 * j) * curl))
