extends RefCounted
## Campaign's deterministic rules. The drawn scene and the no-render bot call the same reducers.
const Art = preload("res://scripts/pirate_assets.gd")
const STEPS := ["unstarted","brief","check","challenge","fight","charter","cast_off","answer","ending","credits"]
const ORIGIN_STATS := 6
const ALLOCATION := 3
const SAVE_VERSION := 1
var data: Dictionary = Art.catalog().get("voyage", {})
var step := "unstarted"
var bounty := 0
var coin := 8
var origins_choice := 0
var class_choice := 0
var stats: Array[int] = [0,0,0,0,0,0]
var vigour := 6
var rival_vigour := 0
var swing_wait := 0.0
var danger_clock := 0.0
var last_roll: Dictionary = {}
var rng := RandomNumberGenerator.new()


func create(origin: int, role: int, points: Array, voyage_seed: int) -> bool:
	if origin < 0 or origin >= data["origins"].size() or role < 0 or role >= data["classes"].size() or points.size() != ORIGIN_STATS:
		return false
	var total := 0
	for p in points:
		if not p is int or int(p) < 0 or int(p) > ALLOCATION:
			return false
		total += int(p)
	if total != ALLOCATION:
		return false
	origins_choice = origin
	class_choice = role
	for i in ORIGIN_STATS:
		stats[i] = int(data["origins"][origin]["stats"][i]) + int(points[i])
	coin = 8
	bounty = 0
	vigour = 6
	rival_vigour = 0
	last_roll.clear()
	rng.seed = voyage_seed
	step = "brief"
	return true


static func winning_pairs(target: int, bonus: int) -> int:
	var count := 0
	for a in range(1, 7):
		for b in range(1, 7):
			count += int(a + b + bonus >= target)
	return count


func preview() -> Dictionary:
	return {} if step != "check" else {
		"target":int(data["check"]["target"]), "stat":int(data["check"]["stat"]),
		"bonus":stats[int(data["check"]["stat"])], "crew":0, "cost":int(data["check"]["cost"]),
		"pairs":winning_pairs(int(data["check"]["target"]), stats[int(data["check"]["stat"])])
	}


func roll() -> Dictionary:
	var shown := preview()
	if shown.is_empty():
		return {}
	var a := rng.randi_range(1, 6)
	var b := rng.randi_range(1, 6)
	var sum := a + b + int(shown["bonus"]) + int(shown["crew"])
	var pass_roll := sum >= int(shown["target"])
	var paid := 0 if pass_roll else mini(coin, int(shown["cost"]))
	coin -= paid
	last_roll = {"dice":[a,b], "total":sum, "target":shown["target"], "passed":pass_roll, "cost":paid}
	step = "challenge"
	return last_roll.duplicate(true)


func act(action: String) -> bool:
	match step:
		"brief":
			if action != "brief": return false
			step = "check"
		"challenge":
			if action != "challenge": return false
			# Choosing the public duel is a separate decision, not an automatic consolation for a bad roll.
			rival_vigour = 3
			vigour = 6
			swing_wait = 0
			danger_clock = 1.45
			step = "fight"
		"charter":
			if action != "charter": return false
			step = "cast_off"
			bounty = 330
		"cast_off":
			if action != "cast_off": return false
			step = "answer"
			bounty = 660
		"answer":
			if action != "answer": return false
			step = "ending"
			bounty = 1000
		"ending":
			if action != "credits": return false
			step = "credits"
		_:
			return false
	return true


func sword_telegraph() -> bool:
	return step == "fight" and danger_clock <= 0.34


func fight_tick(dt: float, distance: float) -> void:
	if step != "fight":
		return
	var elapsed := clampf(dt, 0, 0.1)
	swing_wait = maxf(0, swing_wait - elapsed)
	danger_clock -= elapsed
	if danger_clock <= 0:
		danger_clock += 1.45
		if distance < 2.0:
			vigour = maxi(0, vigour - 1)
			if vigour == 0:
				step = "challenge"
				rival_vigour = 0


func swing(distance: float) -> bool:
	if step != "fight" or swing_wait > 0:
		return false
	swing_wait = 0.48
	if distance < 1.75:
		rival_vigour -= 1
		if rival_vigour <= 0:
			rival_vigour = 0
			step = "charter"
			bounty = 130
		return true
	return false


func snapshot() -> Dictionary:
	return {
		"pirate":SAVE_VERSION,"step":step,"bounty":bounty,"coin":coin,"origin":origins_choice,"class":class_choice,
		"stats":stats.duplicate(),"vigour":vigour,"rival":rival_vigour,"swing_ms":roundi(swing_wait * 1000),
		"danger_ms":roundi(danger_clock * 1000),"roll":last_roll.duplicate(true),"rng":str(rng.state)
	}


func restore(raw: Variant) -> bool:
	if not raw is Dictionary or int(raw.get("pirate",0)) != SAVE_VERSION:
		return false
	var phase: String = raw.get("step","unstarted")
	var origin := int(raw.get("origin",-1))
	var role := int(raw.get("class",-1))
	var points: Variant = raw.get("stats", [])
	var random_state := str(raw.get("rng",""))
	if not STEPS.has(phase) or phase == "unstarted" or origin < 0 or origin >= data["origins"].size() or role < 0 or role >= data["classes"].size() or not points is Array or points.size() != ORIGIN_STATS or not random_state.is_valid_int():
		return false
	var saved_roll: Variant = raw.get("roll", {})
	if not saved_roll is Dictionary:
		return false
	step = phase
	origins_choice = origin
	class_choice = role
	for i in ORIGIN_STATS:
		stats[i] = int(points[i])
	bounty = int(raw.get("bounty",0))
	coin = int(raw.get("coin",0))
	vigour = int(raw.get("vigour",6))
	rival_vigour = int(raw.get("rival",0))
	swing_wait = int(raw.get("swing_ms",0)) / 1000.0
	danger_clock = int(raw.get("danger_ms",0)) / 1000.0
	last_roll = saved_roll.duplicate(true)
	rng.state = int(random_state)
	return true
