class_name FrostGuide
extends Tutorial
## The guide of the frozen moon: the first stove, then warmth towards the
## Glimmers in the ice. After that the player is on their own.


var _found := {}  ## what was looked for since the last change -> tile
var _found_at := ""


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
		text = Lang.t("A stove may stand at the edge of the warm ground. Put one here, and three more rings thaw.")
	elif level.chapter == 1 and level.count_placed("heatwell") == 0:
		type = "heatwell"
		if suggest(type) == -1:
			return out  # no spring has been reached yet: the objective says what to do
		text = Lang.t("A hot spring! A heat well on it warms four rings and never needs fuel.")
	elif level.chapter > 0 and crossing() != -1:
		type = "bridge"
		text = Lang.t("The thaw cuts off this bank. A bridge leads your people over, and the Fizzers too.")
	else:
		return out
	out.merge({"type": type, "tile": suggest(type), "text": text, "done": false}, true)
	return out


func suggest(type: String) -> int:
	return _look(type, _suggest.bind(type))


## Searches the whole moon, so once for all who ask until something changes.
func _look(what: String, search: Callable) -> int:
	var eco := level.eco
	var now := "%d:%d:%d:%d:%d" % [eco.buildings.size(), eco.roads.size(), eco.thaws, level.chapter, int(eco.time / 4.0)]
	if now != _found_at:
		_found_at = now
		_found = {}
	if not _found.has(what):
		_found[what] = search.call()
	return _found[what]


func _suggest(type: String) -> int:
	if type == "bridge":
		return crossing()
	if type == "outpost" and beyond() != -1:
		return _closest("outpost", [beyond()])
	if type == "heatwell":
		return _widest(type)
	return _next_fire() if type == "stove" else super.suggest(type)


## Where a bridge opens the way to ground that nobody can reach since the river
## has thawed, or -1. One at a time.
func crossing() -> int:
	return _look("crossing", _crossing)


func _crossing() -> int:
	var eco := level.eco
	if level.count_placed("bridge") > 0:
		return -1
	var goals := _goals()
	var cut := -1
	var near := INF
	for t in eco.planet.tile_count():
		var problem := eco.site_problem("stove", t)
		if not problem in ["", "no way there"]:
			continue
		for goal: int in goals:
			var gap := eco.planet.centers[t].distance_to(eco.planet.centers[goal])
			if gap < near - 1e-6:
				near = gap
				cut = t if problem != "" else -1
	return _closest("bridge", [cut]) if cut != -1 else -1


## Who or what the warmth should reach next: the groups in the ice, then the springs.
func _goals() -> Array:
	var eco := level.eco
	var goals := []
	for s in eco.frost.sleepers:
		if not s["freed"]:
			goals.append(s["tile"])
	if goals.is_empty():
		for t in eco.planet.tile_count():
			if eco.planet.terrain[t] == Planet.Terrain.SPRING and not eco.frost.warm(t):
				goals.append(t)
	return goals


## A group in the ice that no stove can reach from the land one has, or -1.
func beyond() -> int:
	for s in level.eco.frost.sleepers:
		if not s["freed"] and not level.eco.frost.in_reach(s["tile"]):
			return s["tile"]
	return -1


## Where a stove brings the warmth closest to the next group in the ice, or the
## next hot spring if none is left.
func _next_fire() -> int:
	var goals := _goals()
	var tile := _closest("stove", goals) if not goals.is_empty() else -1
	return tile if tile != -1 and level.chapter < 2 else _widest("stove")


## Where one more stove makes room for a `type` that fits nowhere on the warm
## ground: towards what it lives from, or wherever most is won. -1 if it fits.
func make_room(type: String) -> int:
	return -1 if suggest(type) != -1 else _look("room for " + type, _make_room.bind(type))


func _make_room(type: String) -> int:
	var eco := level.eco
	var goals := []
	for t in eco.planet.tile_count():
		if Sites.FED_BY.get(type, -1) == eco.planet.terrain[t] and not eco.cleared.has(t) and not eco.frost.warm(t):
			goals.append(t)
	var tile := _closest("stove", goals) if not goals.is_empty() else -1
	return tile if tile != -1 else _widest("stove")


## Where a `type` warms the most ground that is still cold, or -1.
func _widest(type: String) -> int:
	var eco := level.eco
	var best := -1
	var most := 0
	for t in eco.planet.tile_count():
		if not eco.frost.takes(type, t):
			continue
		var gain := 0
		for near in eco.planet.tiles_within(t, Frost.REACH[type]):
			gain += int(not eco.frost.warm(near) and not eco.frost.cursed(near))
		if gain > most and eco.site_problem(type, t) == "":
			most = gain
			best = t
	return best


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
