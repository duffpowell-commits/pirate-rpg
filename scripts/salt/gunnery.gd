extends Node3D
## What a sea fight looks like: guns that smoke and kick, shot that lands somewhere, hulls that feel it and go down.
## The rules (scripts/pirate/nearwater_rules.gd) have settled every shot before any of this is drawn, and never hear back.
const Art = preload("res://scripts/pirate_assets.gd")
const Puff = preload("res://scripts/salt/puff.gd")
const PORTS := [-0.9, 0.0, 0.9]        # along the hull, metres from the middle
const FLIGHT := 0.30                   # seconds a shot is in the air
const GO_DOWN := 2.4
static var _ball: SphereMesh
static var _iron: StandardMaterial3D
var busy := 0.0                        # seconds until the last of it has landed
var _rock := {}                        # hull: [how far it leans, how fast that's changing]
var _shots: Array = []                 # [node, from, to, seconds so far, seconds in all, what then, whose]
var _waits: Array = []                 # [seconds left, what then, whose]


func _physics_process(dt: float) -> void:
	busy = maxf(0.0, busy - dt)
	for i in range(_waits.size() - 1, -1, -1):
		_waits[i][0] -= dt
		if _waits[i][0] <= 0.0: (_waits.pop_at(i)[1] as Callable).call()
	for i in range(_shots.size() - 1, -1, -1):
		var s: Array = _shots[i]
		s[3] += dt
		var u := minf(s[3] / s[4], 1.0)
		var reach: float = (s[1] as Vector3).distance_to(s[2])
		s[0].position = (s[1] as Vector3).lerp(s[2], u) + Vector3.UP * sin(PI * u) * reach * 0.07
		if u >= 1.0:
			s[0].queue_free()
			_shots.remove_at(i)
			(s[5] as Callable).call()
	for hull in _rock.keys():
		if not is_instance_valid(hull):
			_rock.erase(hull)
			continue
		var r: Array = _rock[hull]
		r[1] += (-46.0 * r[0] - 5.2 * r[1]) * dt
		r[0] += r[1] * dt


func _after(wait: float, what: Callable, whose: Node3D = null) -> void:
	busy = maxf(busy, wait)
	if wait <= 0.0: what.call()
	else: _waits.append([wait, what, whose])


## Take back everything this hull still has in the air or was about to fire.
func hush(hull: Node3D) -> void:
	for i in range(_waits.size() - 1, -1, -1):
		if _waits[i][2] == hull: _waits.remove_at(i)
	for i in range(_shots.size() - 1, -1, -1):
		if _shots[i][6] == hull:
			_shots[i][0].queue_free()
			_shots.remove_at(i)


## A shove to one side. It rolls back on its own.
func rock(hull: Node3D, push: float) -> void:
	if not is_instance_valid(hull): return
	if not _rock.has(hull): _rock[hull] = [0.0, 0.0]
	_rock[hull][1] += push


## On top of the swell, after the sea has placed it.
func lean(hull: Node3D) -> void:
	if _rock.has(hull): hull.rotate_object_local(Vector3.BACK, _rock[hull][0])


## +1 when `spot` is on the hull's own +x side, else -1.
func _side(hull: Node3D, spot: Vector3) -> float:
	return 1.0 if hull.global_basis.x.dot(spot - hull.global_position) > 0.0 else -1.0


## Three guns, one after another. Each shot flies for `flight` seconds (or whatever is left), then `lands` is called with where.
func broadside(from: Node3D, toward: Vector3, flight: float, lands: Callable, wide := 0.7) -> void:
	var side := _side(from, toward)
	var ahead := from.global_basis.z.normalized()
	var out := from.global_basis.x.normalized() * side
	rock(from, side * 0.62)
	for n in PORTS.size():
		var late: float = 0.055 * n
		_after(late, func():
			if not is_instance_valid(from): return
			var mouth: Vector3 = from.global_position + ahead * PORTS[n] + out * 0.75 + Vector3.UP * 0.62
			Puff.burst(self, mouth, out, "flash")
			Puff.burst(self, mouth, out + Vector3.UP * 0.25, "smoke")
			_throw(mouth, toward + ahead * PORTS[n] * wide, maxf(0.08, flight - late), lands, from), from)
	busy = maxf(busy, flight + 0.05)


func _throw(from: Vector3, to: Vector3, seconds: float, lands: Callable, whose: Node3D) -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 0.13
		_ball.height = 0.26
		_ball.radial_segments = 8
		_ball.rings = 4
		_iron = StandardMaterial3D.new()
		_iron.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_iron.albedo_color = Color("2b2d38")
	var shot := MeshInstance3D.new()
	shot.mesh = _ball
	shot.material_override = _iron
	add_child(shot)
	shot.position = from
	_shots.append([shot, from, to, 0.0, seconds, func(): lands.call(to), whose])


func splash(at: Vector3, size := 1.0) -> void:
	Puff.burst(self, Vector3(at.x, 0.05, at.z), Vector3.UP, "spray", size)


## Shot going home in timber (or in hide: pass splinters = false).
func strike(hull: Node3D, at: Vector3, from: Vector3, splinters := true) -> void:
	Puff.burst(self, at, (from - at).normalized() + Vector3.UP * 0.8, "splinters" if splinters else "spray", 1.0 if splinters else 0.6)
	if is_instance_valid(hull): rock(hull, -_side(hull, from) * 0.42)


## Over on her side and under, stern last. Returns true once there's nothing left to see.
func founder(hull: Node3D, dt: float) -> bool:
	var t: float = hull.get_meta("going", 0.0)
	if t == 0.0: hull.set_meta("rest", hull.transform)
	var was := int(t / 0.45)
	t += dt
	hull.set_meta("going", t)
	var u := clampf(t / GO_DOWN, 0.0, 1.0)
	var rest: Transform3D = hull.get_meta("rest")
	var over := smoothstep(0.0, 0.75, u)
	hull.transform = Transform3D(rest.basis * Basis(Vector3.BACK, over * 1.15) * Basis(Vector3.RIGHT, over * 0.38), rest.origin + Vector3.DOWN * (4.2 * u * u))
	if int(t / 0.45) != was: splash(rest.origin + rest.basis.z.normalized() * (1.4 - was % 3 * 1.2), 1.2)
	return t >= GO_DOWN
