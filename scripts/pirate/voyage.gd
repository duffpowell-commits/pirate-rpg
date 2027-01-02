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
var nearwater_silver := 0
var origins_choice := 0
var class_choice := 0
var stats: Array[int] = [0,0,0,0,0,0]
var vigour := 6
var rival_vigour := 0
var swing_wait := 0.0
var danger_clock := 0.0
var last_roll: Dictionary = {}
var check_kind := "talk"
var guest := false
var enemy := "watcher"
var evade := 0.0
var evade_wait := 0.0
var guard_up := 0.0
var parry_wait := 0.0
var stagger := 0.0
var riposte := false
# Local input only. Loading a checkpoint never replays a thumb press.
var _gap := INF
var _dodging_blow := false
var counter := false
var closing := 0.0
var counter_bonus := 1
var braced := 0.0
var slip := 0.0
var cuts_left := 0
var strike_n := 0
var tricks_spent: Array[int] = []
var exchange := ""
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
	nearwater_silver = 0
	bounty = 0
	vigour = 6
	rival_vigour = 0
	last_roll.clear()
	check_kind = "talk"
	guest = false
	enemy = "watcher"
	exchange = ""
	rng.seed = voyage_seed
	step = "brief"
	return true


static func winning_pairs(target: int, bonus: int) -> int:
	var count := 0
	for a in range(1, 7):
		for b in range(1, 7):
			count += int(a + b + bonus >= target)
	return count


func trial_preview(kind: String, bring_mate: bool) -> Dictionary:
	var profile: Dictionary = data["check_profiles"].get(kind,{})
	if profile.is_empty():
		return {}
	var stat := int(profile["stat"])
	var target := int(profile["target"])
	var side := int(data["guest"]["bonuses"].get(kind,0)) if bring_mate else 0
	return {"kind":kind,"target":target,"stat":stat,"bonus":stats[stat],"crew":side,"cost":int(profile["cost"]),
		"pairs":winning_pairs(target, stats[stat]+side), "label":profile["label"],"prompt":profile["prompt"]}


static func sample_check(shown: Dictionary, random: RandomNumberGenerator) -> Dictionary:
	var a := random.randi_range(1, 6)
	var b := random.randi_range(1, 6)
	var sum := a+b+int(shown["bonus"])+int(shown["crew"])
	return {"dice":[a,b],"total":sum,"target":shown["target"],"passed":sum>=int(shown["target"])}


func pick_check(kind: String, bring_mate: bool) -> bool:
	if step != "check" or kind not in ["talk","sneak","climb"]:
		return false
	check_kind = kind
	guest = bring_mate
	return true


func preview() -> Dictionary:
	return trial_preview(check_kind,guest) if step == "check" else {}


func roll() -> Dictionary:
	var shown := preview()
	if shown.is_empty():
		return {}
	last_roll = sample_check(shown,rng)
	var paid := 0 if last_roll["passed"] else mini(coin,int(shown["cost"]))
	coin -= paid
	last_roll["cost"] = paid
	step = "challenge"
	return last_roll.duplicate(true)


func set_rival(style: String) -> bool:
	if step != "challenge" or not data["enemies"].has(style):
		return false
	enemy = style
	return true


func rival_profile() -> Dictionary:
	return data["enemies"][enemy]


func role_profile() -> Dictionary:
	return data["combat_profiles"][class_choice]


func act(action: String) -> bool:
	match step:
		"brief":
			if action != "brief": return false
			step = "check"
		"challenge":
			if action != "challenge": return false
			# Choosing the public duel is a separate decision, not an automatic consolation for a bad roll.
			rival_vigour = int(rival_profile()["vigour"])
			vigour = 6
			swing_wait = 0
			danger_clock = float(rival_profile()["cadence"])
			stagger = 0
			evade = 0
			evade_wait = 0
			guard_up = 0
			parry_wait = 0
			_clear_counter()
			riposte = false
			braced = 0
			slip = 0
			cuts_left = 0
			strike_n = 0
			tricks_spent.clear()
			exchange = ""
			step = "fight"
		"charter":
			if action != "charter": return false
			step = "cast_off"
			_post(90)
		"cast_off":
			if action != "cast_off": return false
			step = "answer"
			# The first rank up. The rest of the price is earned at sea (nearwater_rules.gd).
			_post(130)
		"answer":
			if action != "answer": return false
			step = "ending"
			_post(1000)
		"ending":
			if action != "credits": return false
			step = "credits"
		_:
			return false
	return true


## A posted price only goes up. Saves from before the sea counted it can already be past these.
func _post(price: int) -> void:
	bounty = maxi(bounty,price)


func sword_telegraph() -> bool:
	return step == "fight" and stagger <= 0 and danger_clock <= float(rival_profile()["telegraph"])


## What beats the blow he is winding up: "parry" or "dodge". Each rival has their own pattern.
func answer_due() -> String:
	var order: Array = rival_profile().get("answers",["parry"])
	return str(order[strike_n % order.size()])


## A rival with a set guard blocks every cut. Only a right answer or a trick opens them.
func rival_open() -> bool:
	return step == "fight" and stagger > 0 and cuts_left > 0


## The one thing worth doing right now, for every duel screen.
func cue() -> String:
	if counter and rival_open():
		if closing > 0.0 or swing_wait > 0.0: return ""
		return "OPEN · COUNTER"
	if rival_open(): return "OPEN · ATTACK NOW"
	if sword_telegraph(): return "%s NOW" % answer_due().to_upper()
	return ""


## A rival who has been opened stumbles in after their own blow, so you needn't chase them.
func rival_pace() -> float:
	return float(rival_profile()["pace"])*(float(data["duel"]["stumble"]) if rival_open() else 1.0)


func _clear_counter() -> void:
	_gap = INF
	_dodging_blow = false
	counter = false
	closing = 0.0


func _open_rival(seconds: float) -> void:
	counter = false
	closing = 0.0
	stagger = maxf(stagger,seconds)
	cuts_left = int(data["duel"]["cuts_per_opening"])


func parry() -> bool:
	if step != "fight" or parry_wait > 0 or not sword_telegraph():
		return false
	if answer_due() != "parry":
		exchange = "Too heavy to parry. Dodge it!"
		return false
	guard_up = float(rival_profile()["telegraph"]) + 0.08
	parry_wait = 0.72
	return true


func dodge() -> float:
	if step != "fight" or evade_wait > 0:
		return 0.0
	# Measure the real threat before the roll moves us away. A trick can
	# grant slip too, so slip alone is never evidence of a dodge press.
	_dodging_blow = sword_telegraph() and answer_due() == "dodge" and _gap < float(rival_profile()["reach"])
	counter = false
	closing = 0.0
	evade = 0.32
	evade_wait = 0.83
	# A dodge made on the warning covers that blow, however early the thumb was.
	if sword_telegraph():
		slip = danger_clock + 0.06
	return evade


func fight_tick(dt: float, distance: float) -> void:
	if step != "fight":
		return
	_gap = distance
	var elapsed := clampf(dt,0,0.1)
	swing_wait = maxf(0,swing_wait-elapsed)
	evade_wait = maxf(0,evade_wait-elapsed)
	parry_wait = maxf(0,parry_wait-elapsed)
	if stagger > 0:
		stagger = maxf(0,stagger-elapsed)
		if stagger <= 0:
			cuts_left = 0
			_clear_counter()
			riposte = false
	else:
		danger_clock -= elapsed
	if danger_clock <= 0:
		danger_clock += float(rival_profile()["cadence"])
		_blow_lands(distance < float(rival_profile()["reach"]))
	guard_up = maxf(0,guard_up-elapsed)
	braced = maxf(0,braced-elapsed)
	slip = maxf(0,slip-elapsed)
	evade = maxf(0,evade-elapsed)


func _blow_lands(in_reach: bool) -> void:
	var wanted := answer_due()
	strike_n += 1
	var slipped := evade > 0 or slip > 0 or not in_reach
	if in_reach and (braced > 0 or (guard_up > 0 and wanted == "parry")):
		_open_rival(float(rival_profile()["opening"]))
		riposte = true
		exchange = "Parried! Their guard is broken. Attack twice."
	elif slipped and wanted == "dodge":
		_open_rival(float(rival_profile()["opening"]))
		riposte = true
		counter = _dodging_blow and slip > 0.0
		exchange = "Dodged! Attack twice." if counter else "They missed and their guard is broken. Attack twice."
	elif slipped:
		exchange = "They missed you, but their guard is still up."
	else:
		exchange = "You got hit. You lose 1 health."
		vigour = maxi(0,vigour-1)
		if vigour == 0:
			step = "challenge"
			rival_vigour = 0
	_dodging_blow = false
	guard_up = 0
	slip = 0


func _hurt_rival(amount: int) -> void:
	rival_vigour = maxi(0,rival_vigour-amount)
	if rival_vigour == 0:
		step = "charter"
		_post(60)


func swing(distance: float) -> bool:
	if step != "fight" or swing_wait > 0:
		return false
	var profile := role_profile()
	var bonus := counter_bonus if counter and riposte and rival_open() else 0
	counter = false
	closing = 0.0
	swing_wait = float(profile["cooldown"])
	if distance < float(profile["reach"]):
		if not rival_open():
			exchange = "Blocked. First, %s." % str(rival_profile().get("teach","break their guard"))
			return false
		var damage := int(profile["damage"]) + (1 if riposte else 0) + bonus
		riposte = false
		cuts_left -= 1
		if cuts_left == 0:
			stagger = minf(stagger,float(data["duel"]["reset"]))
		_hurt_rival(damage)
		exchange = ("Counter! They lose %d health." if bonus > 0 else "Good hit! They lose %d health.") % damage
		return true
	exchange = "Too far away. Step closer."
	return false


func trick_preview(index: int) -> Dictionary:
	if step != "fight" or index < 0 or index > 3 or tricks_spent.has(index):
		return {}
	if index == 3:
		return trial_preview("fight",guest)
	var move: Dictionary = role_profile()["tricks"][index]
	var stat := int(move["stat"])
	return {"target":int(move["target"]),"stat":stat,"bonus":stats[stat],"crew":0,"cost":int(move["cost"]),
		"pairs":winning_pairs(int(move["target"]),stats[stat]),"label":move["name"],"effect":move["effect"],"strength":move["strength"]}


## A brace or a feint-step is a plan for the next blow, so it lasts until that blow comes.
func _until_blow() -> float:
	return stagger + maxf(0,danger_clock)


func use_trick(index: int) -> Dictionary:
	var details := trick_preview(index)
	if details.is_empty():
		return {}
	_clear_counter()
	tricks_spent.append(index)
	var result := sample_check(details,rng)
	result["cost"] = 0
	if result["passed"]:
		if index == 3:
			_open_rival(0.9)
		else:
			match details["effect"]:
				"stagger": _open_rival(float(details["strength"]))
				"brace": braced = maxf(braced,_until_blow()+float(details["strength"]))
				"evasion": slip = maxf(slip,_until_blow()+float(details["strength"]))
				"mend": vigour = maxi(vigour,mini(6,vigour+int(details["strength"])))
				"cut": _hurt_rival(int(details["strength"]))
	else:
		var cost := mini(maxi(0,vigour-1),int(details["cost"]))
		vigour -= cost
		result["cost"] = cost
	exchange = "You rolled %d and %d, plus %d. That makes %d and you needed %d. %s" % [result["dice"][0],result["dice"][1],int(details["bonus"])+int(details["crew"]),result["total"],result["target"],"It worked!" if result["passed"] else "It failed, and you lose %d health." % result["cost"]]
	return result


func snapshot() -> Dictionary:
	return {
		"pirate":SAVE_VERSION,"step":step,"bounty":bounty,"coin":coin,"nearwater_silver":nearwater_silver,"origin":origins_choice,"class":class_choice,
		"stats":stats.duplicate(),"vigour":vigour,"rival":rival_vigour,"swing_ms":roundi(swing_wait * 1000),
		"danger_ms":roundi(danger_clock * 1000),"roll":last_roll.duplicate(true),"rng":str(rng.state),
		"check_kind":check_kind,"guest":guest,"enemy":enemy,"exchange":exchange,"riposte":riposte,
		"evade_ms":roundi(evade*1000),"evade_wait_ms":roundi(evade_wait*1000),"guard_ms":roundi(guard_up*1000),
		"parry_wait_ms":roundi(parry_wait*1000),"stagger_ms":roundi(stagger*1000),
		"braced_ms":roundi(braced*1000),"slip_ms":roundi(slip*1000),"cuts_left":cuts_left,"strike_n":strike_n,"tricks":tricks_spent.duplicate()
	}


## Can this build carry on from `raw`? Asked before anything is written over it.
static func opens(raw: Variant) -> bool:
	return new().restore(raw)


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
	_clear_counter()
	step = phase
	origins_choice = origin
	class_choice = role
	for i in ORIGIN_STATS:
		stats[i] = int(points[i])
	bounty = int(raw.get("bounty",0))
	coin = int(raw.get("coin",0))
	nearwater_silver = int(raw.get("nearwater_silver",0))
	vigour = int(raw.get("vigour",6))
	rival_vigour = int(raw.get("rival",0))
	swing_wait = int(raw.get("swing_ms",0)) / 1000.0
	danger_clock = int(raw.get("danger_ms",0)) / 1000.0
	last_roll = saved_roll.duplicate(true)
	check_kind = str(raw.get("check_kind","talk"))
	if not data["check_profiles"].has(check_kind): check_kind = "talk"
	guest = bool(raw.get("guest",false))
	enemy = str(raw.get("enemy","watcher"))
	if not data["enemies"].has(enemy): enemy = "watcher"
	exchange = str(raw.get("exchange",""))
	riposte = bool(raw.get("riposte",false))
	evade = int(raw.get("evade_ms",0)) / 1000.0
	evade_wait = int(raw.get("evade_wait_ms",0)) / 1000.0
	guard_up = int(raw.get("guard_ms",0)) / 1000.0
	parry_wait = int(raw.get("parry_wait_ms",0)) / 1000.0
	stagger = int(raw.get("stagger_ms",0)) / 1000.0
	braced = int(raw.get("braced_ms",0)) / 1000.0
	slip = int(raw.get("slip_ms",0)) / 1000.0
	cuts_left = maxi(0,int(raw.get("cuts_left",0)))
	strike_n = maxi(0,int(raw.get("strike_n",0)))
	tricks_spent.clear()
	for value in raw.get("tricks",[]):
		tricks_spent.append(int(value))
	rng.state = int(random_state)
	return true
