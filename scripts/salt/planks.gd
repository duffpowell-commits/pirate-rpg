extends RefCounted
## Where there is floor in a carved place. `room` is a row of [how far along, half the width there],
## from the far end to the near one: "port_walk" and "deck_walk" in assets/pirate.json.


static func keep(at: Vector2, room: Array) -> Vector2:
	if room.is_empty(): return at
	at.y = clampf(at.y, float(room[0][0]), float(room[-1][0]))
	for i in range(1, room.size()):
		if at.y <= float(room[i][0]):
			var wide := remap(at.y, float(room[i - 1][0]), float(room[i][0]), float(room[i - 1][1]), float(room[i][1]))
			at.x = clampf(at.x, -wide, wide)
			break
	return at
