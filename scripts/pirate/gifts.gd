extends RefCounted
## What each number, class and hometown does for a player, worked out from the same data the rules roll
## with, so the first screens can't promise something the game doesn't do.

const Voyage = preload("res://scripts/pirate/voyage.gd")
const Waters = preload("res://scripts/pirate/nearwater_rules.gd")
const Art = preload("res://scripts/pirate_assets.gd")
const WORDS := ["no","one","two","three","four","five","six","seven","eight"]


static func _book() -> Dictionary:
	return Art.catalog()["voyage"]


## Islands where a deal is offered, and the number each one uses.
static func deals(origin: int) -> Dictionary:
	var sea: Dictionary = _book()["nearwater"]
	var open := {}
	for port in range(1,sea["ports"].size()):
		var known: bool = sea["factions"].any(func(f): return int(f["origin"]) == origin and f["ports"].any(func(p): return int(p) == port))
		if port >= 4 or known: open[port] = Waters.deal_stat(Waters.deal_kind(sea,port))
	return open


## Every roll this number is added to, for this class and hometown. Empty means it is never used.
static func uses(role: int, origin: int, stat: int) -> Array[String]:
	var book := _book()
	var out: Array[String] = []
	var skills: int = book["nearwater"]["signatures"][role].filter(func(s): return int(s["stat"]) == stat).size()
	if skills > 0: out.append("all your class skills" if skills == 5 else "%s class skills" % WORDS[skills])
	var tricks: int = book["combat_profiles"][role]["tricks"].filter(func(t): return int(t["stat"]) == stat).size()+int(int(book["check_profiles"]["fight"]["stat"]) == stat)
	if tricks > 0: out.append("%s of your four sword tricks" % WORDS[tricks])
	for way in [["talk","talking your way past the first clerk"],["sneak","sneaking past the first clerk"],["climb","climbing in to the first clerk"]]:
		if int(book["check_profiles"][way[0]]["stat"]) == stat: out.append(way[1])
	var bargains: int = deals(origin).values().count(stat)
	if bargains > 0: out.append("deals on %s island%s" % [WORDS[bargains],"" if bargains == 1 else "s"])
	return out


static func uses_line(role: int, origin: int, stat: int) -> String:
	var all := uses(role,origin,stat)
	if all.is_empty(): return "Nothing uses this if you’re a %s." % str(_book()["classes"][role]).to_lower()
	return "Helps with: %s." % ", ".join(all)


## The two numbers a class leans on most: its skills first, then its tricks.
static func best(role: int) -> Array[int]:
	var book := _book()
	var score := [0,0,0,0,0,0]
	for s in book["nearwater"]["signatures"][role]: score[int(s["stat"])] += 1
	for t in book["combat_profiles"][role]["tricks"]: score[int(t["stat"])] += 1
	var order: Array[int] = []
	for n in 2:
		var top := -1
		for i in 6:
			if not order.has(i) and score[i] > 0 and (top < 0 or score[i] > score[top]): top = i
		if top >= 0: order.append(top)
	return order


static func class_line(role: int) -> String:
	var book := _book()
	var p: Dictionary = book["combat_profiles"][role]
	var names := PackedStringArray()
	for i in best(role): names.append(str(book["stats"][i]))
	var pace := "slow" if float(p["pace"]) < 0.95 else ("fast" if float(p["pace"]) > 1.1 else "normal speed")
	var reach := "short reach" if float(p["reach"]) < 1.6 else ("long reach" if float(p["reach"]) > 2.0 else "medium reach")
	return "Each hit takes %d health. %s, %s.\nPut points in %s." % [int(p["damage"]),pace.capitalize() if pace != "normal speed" else "Normal speed",reach," or ".join(names)]


static func home_line(origin: int) -> String:
	var book := _book()
	var gifts := PackedStringArray()
	for i in 6:
		var n := int(book["origins"][origin]["stats"][i])
		if n > 0: gifts.append("+%d %s" % [n,book["stats"][i]])
	var line := "You start with %s." % " and ".join(gifts)
	for f in book["nearwater"]["factions"]:
		if int(f["origin"]) != origin: continue
		var places := PackedStringArray()
		for p in f["ports"]: places.append(str(book["nearwater"]["ports"][int(p)]["name"]))
		line += "\n"+("They know you at %s, so deals are easier there." if int(f["delta"]) < 0 else "They double-check you at %s, so deals are harder there.") % " and ".join(places)
	return line


## What one more point is worth on an ordinary roll, in words a player can weigh.
static func worth(target: int, value: int) -> int:
	return roundi(Voyage.winning_pairs(target,value)*100.0/36.0)
