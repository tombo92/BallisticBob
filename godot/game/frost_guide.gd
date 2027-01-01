class_name FrostGuide
extends Tutorial
## The guide of the frozen moon: the first stove, then warmth towards the
## Glimmers in the ice. After that the player is on their own.


func step() -> Dictionary:
	var out := {"index": 0, "count": 1, "type": "", "tile": -1, "text": "", "done": true}
	if level.result != "":
		return out
	var type := ""
	var text := ""
	if level.count_placed("dryer") == 0:
		type = "dryer"
		text = Lang.t("Stoves burn dried stalks. Put drying racks on the warm ground, near the cutter.")
	elif level.count_placed("stove") < 2:
		type = "stove"
		text = Lang.t("A stove may stand at the edge of the warm ground. Put one here, and two more rings thaw.")
	elif level.chapter == 1 and level.count_placed("heatwell") == 0:
		type = "heatwell"
		if suggest(type) == -1:
			return out  # no spring has been reached yet: the objective says what to do
		text = Lang.t("A hot spring! A heat well beside it warms three rings and never needs fuel.")
	else:
		return out
	out.merge({"type": type, "tile": suggest(type), "text": text, "done": false}, true)
	return out


func suggest(type: String) -> int:
	if type == "outpost" and beyond() != -1:
		return _closest("outpost", [beyond()])
	return _next_fire() if type == "stove" else super(type)


## A group in the ice that no stove can reach from the land one has, or -1.
func beyond() -> int:
	for s in level.eco.frost.sleepers:
		if not s["freed"] and not level.eco.frost.in_reach(s["tile"]):
			return s["tile"]
	return -1


## Where a stove brings the warmth closest to the next group in the ice, or the
## next hot spring if none is left.
func _next_fire() -> int:
	var eco := level.eco
	var goals := []
	for s in eco.frost.sleepers:
		if not s["freed"]:
			goals.append(s["tile"])
	if goals.is_empty():
		for t in eco.planet.tile_count():
			if eco.planet.terrain[t] == Planet.Terrain.SPRING and not eco.frost.warm(t):
				goals.append(t)
	return super.suggest("stove") if goals.is_empty() else _closest("stove", goals)


## The place for a `type` nearest to one of `goals`, or -1.
func _closest(type: String, goals: Array) -> int:
	var eco := level.eco
	var best := -1
	var far := INF
	for t in eco.planet.tile_count():
		if not eco.frost.takes(type, t) or eco.site_problem(type, t) != "":
			continue
		for goal: int in goals:
			var gap := eco.planet.centers[t].distance_to(eco.planet.centers[goal])
			if gap < far - 1e-6:
				far = gap
				best = t
	return best
