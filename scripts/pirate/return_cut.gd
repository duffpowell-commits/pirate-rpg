extends Node
## Shared by the quay, boarding deck and last pier. An ATTACK tap spends at
## most one short step, then goes through the ordinary, reach-checked swing.
const TUNE := {"bonus_damage":[0,3,1], "step_metres":[0.0,2.5], "step_speed":[4.0,10.0]}
var bonus_damage := 1
var step_metres := 1.9
var step_speed := 8.0


func _ready() -> void:
	add_to_group("tunable")
	get_node("/root/DebugMenu").apply_tune(self)


func instruction(v: RefCounted, gap: float) -> String:
	if v.closing > 0.0: return "Closing in…"
	if v.counter and v.rival_open():
		if v.swing_wait > 0.0: return "Recovering…"
		if gap >= float(v.role_profile()["reach"]) + step_metres: return "Step closer to counter."
		return "Tap ATTACK to step in and counter."
	return "Break their guard, then attack."


func hint(v: RefCounted, gap: float) -> String:
	if v.closing > 0.0: return "closing"
	if v.counter and v.rival_open():
		if v.swing_wait > 0.0: return "recovering"
		return "counter" if gap < float(v.role_profile()["reach"]) + step_metres else "step closer"
	return "now!" if v.rival_open() else "wait for it"


## True means the press is owned by a pending step. Keep the normal miss
## and cooldown for a target beyond even the full step.
func begin(v: RefCounted, gap: float) -> bool:
	if v.closing > 0.0: return true
	if not v.counter or not v.rival_open() or v.swing_wait > 0: return false
	var reach := float(v.role_profile()["reach"])
	v.counter_bonus = bonus_damage
	if gap >= reach + step_metres: return false
	v.evade = 0.0
	if gap < reach: return false
	v.closing = step_metres
	return true


## Each route clamps the resulting position to its own walkable surface.
func stride(v: RefCounted, dt: float, gap: float) -> float:
	var step := minf(v.closing,step_speed * float(v.role_profile()["pace"]) * clampf(dt,0,0.1))
	step = minf(step,gap)
	v.closing -= step
	return step


func arrived(v: RefCounted, gap: float) -> bool:
	if gap >= float(v.role_profile()["reach"]):
		if v.closing > 0: return false
		# A boundary blocked the step. Resolve a normal miss, never start
		# a second approach with the same press.
		v.counter = false
		return v.rival_open()
	v.closing = 0
	return v.counter and v.rival_open()
