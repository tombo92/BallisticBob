class_name Objective
extends RefCounted
## The one thing to do next, for the bar at the top of the screen: a short line
## and the tile it is about. Read from the level alone, so it is right however
## the player got there.

const IDLE := 12  ## carriers without work until the bar says so

## {"kind", "text", "tile", "type"}; empty once the level is decided. `kind` is "build",
## "wait", "ship", "waves", "finds", "scout" or "conquer"; `tile` is -1 where there is no place to show.
static func of(level: Level, guide: Tutorial) -> Dictionary:
	if level.result != "" or level.endless != null:
		return {}  # in the open world nobody says what to do
	if level.goal["type"] == "chapters":
		return _chapter(level, guide) if not _short_of_hands(level.eco) \
				else _out("crew", Lang.t("Nobody is free: give carriers other work"), -1)
	var need: Dictionary = level.goal.get("buildings", {})
	for type: String in need:
		var placed := level.count_placed(type)
		if placed < int(need[type]):
			var text := Lang.t("Build: %s") % Lang.t(Names.BUILDINGS[type])
			if int(need[type]) > 1:
				text += " (%d/%d)" % [placed, int(need[type])]
			return _out("build", text, _place_for(level, guide, type), type)
	if level.ship != null and not level.ship.is_whole():
		return _ship(level)
	for b in level.eco.buildings:
		if need.has(b["type"]) and b["state"] == Economy.State.CONSTRUCTION:
			return _wait_for(b)
	return _fight(level)


## The first open task of the running chapter.
static func _chapter(level: Level, guide: Tutorial) -> Dictionary:
	var tasks := Chapters.tasks(level)
	if tasks.is_empty():
		return {}
	var task := tasks[0]
	var key: String = task["key"]
	match task["kind"]:
		"buildings":
			return _chapter_build(level, guide, task)
		"camps", "freed", "warm", "inkwood":
			return _out_there(level, guide, task)
		"forts":
			return _out("conquer", Lang.t("Capture the towers: %d/%d") % [task["have"], task["need"]], -1)
		"store":
			var ware: int = Level.WARE_KEYS[key]
			var text := Lang.t("Store up: %s %d/%d") % [Lang.t(Names.WARES[ware]), task["have"], task["need"]]
			return _out("wait", text, level.eco.capsule()["tile"])
	var ruins: bool = task["kind"] == "finds"
	var goal := Lang.t("Find the ruins: %d/%d") if ruins else Lang.t("Survive the attacks: %d/%d")
	return _out("finds" if ruins else "waves", goal % [task["have"], task["need"]],
			level.finds.nearest(level.eco.capsule()["tile"]) if ruins else level.combat.landing_tile)


## A house or a barracks waits for somebody, no more than one could still come,
## and carriers sit at the ship.
static func _short_of_hands(eco: Economy) -> bool:
	var people := eco.people
	return Crew.manned(eco) and people.free == 0 and (people.cap == 0 or people.count() >= people.room() - 1) \
			and eco.buildings.any(_wants_somebody) and eco.porters.filter(Porters.is_idle).size() >= IDLE


static func _wants_somebody(b: Dictionary) -> bool:
	return People.needs_somebody(b) \
			or (b["type"] == "barracks" and b["state"] == Economy.State.ACTIVE and b["drill"] != "")


## What has to be done beyond the village.
static func _out_there(level: Level, guide: Tutorial, task: Dictionary) -> Dictionary:
	if task["kind"] == "inkwood":
		return _inkwood(level, guide)
	return _camps(level, guide) if task["kind"] == "camps" else _thaw(level, guide, task)


## The nearest Glimmers in the ice.
static func _thaw(level: Level, guide: Tutorial, task: Dictionary) -> Dictionary:
	if task["kind"] == "warm" and guide is FrostGuide and guide.suggest("stove") == -1:
		return _out("build", Lang.t("Widen the border: Watch Post"), guide.suggest("outpost"), "outpost")
	if task["kind"] == "warm":
		return _out("thaw", Lang.t("Warm the moon: %d%% of %d%%") % [task["have"], task["need"]], -1, "stove")
	var home := level.eco.planet.centers[level.eco.capsule()["tile"]]
	var best := -1
	for s in level.eco.frost.sleepers:
		var gap := home.distance_to(level.eco.planet.centers[s["tile"]])
		if not s["freed"] and (best == -1 or gap < home.distance_to(level.eco.planet.centers[best])):
			best = s["tile"]
	if not level.eco.frost.in_reach(best):
		return _out("build", Lang.t("Widen the border towards the ice: Watch Post"), best, "outpost")
	if guide is FrostGuide and (guide as FrostGuide).crossing() != -1:
		return _out("build", Lang.t("Build: %s") % Lang.t(Names.BUILDINGS["bridge"]), guide.suggest("bridge"), "bridge")
	return _out("thaw", Lang.t("Thaw the Glimmers in the ice: %d/%d") % [task["have"], task["need"]], best, "stove")


static func _chapter_build(level: Level, guide: Tutorial, task: Dictionary) -> Dictionary:
	var key: String = task["key"]
	if int(task["have"]) >= int(task["need"]):
		return _out("wait", Lang.t("Wait: %s") % Lang.t(Names.BUILDINGS[key]), -1)
	if guide is FrostGuide and guide.suggest(key) == -1:
		return _no_room(guide, key)
	if guide != null and Economy.TYPES[key].get("needs_terrain", -1) == Planet.Terrain.VEIN and guide.suggest(key) == -1:
		return _out("wait", Lang.t("No room for: %s. Tear something down") % Lang.t(Names.BUILDINGS[key]),
				_beside_the_vein(level), "")
	var text := Lang.t("Build: %s") % Lang.t(Names.BUILDINGS[key])
	if int(task["need"]) > 1:
		text += " (%d/%d)" % [task["have"], task["need"]]
	return _out("build", text, _place_for(level, guide, key), key)


## Warm ground is short on the moon: what makes more of it.
static func _no_room(guide: FrostGuide, type: String) -> Dictionary:
	var fire := guide.make_room(type)
	if fire != -1:
		return _out("build", Lang.t("No room for: %s. One more stove") % Lang.t(Names.BUILDINGS[type]), fire, "stove")
	var post := guide.suggest("outpost")
	if post != -1:
		return _out("build", Lang.t("No room for: %s. Widen the border") % Lang.t(Names.BUILDINGS[type]), post, "outpost")
	return _out("wait", Lang.t("No room for: %s. Tear something down") % Lang.t(Names.BUILDINGS[type]), -1)


## A house of Bob's that stands in the way at the only uranium there is.
static func _beside_the_vein(level: Level) -> int:
	var vein := Array(level.eco.planet.terrain).find(Planet.Terrain.VEIN)
	for t in level.eco.planet.tiles_within(vein, 2) if vein != -1 else PackedInt32Array():
		if level.eco.tile_use(t) == "building":
			return t
	return vein


static func _place_for(level: Level, guide: Tutorial, type: String) -> int:
	if guide == null:
		return -1
	# Where the choice is the player's, show the ground it lives from, not the best spot.
	return _nearest_ground(level, type) if guide.left_to_player(type) else guide.suggest(type)


## Once everything stands, the enemy is what is left.
static func _fight(level: Level) -> Dictionary:
	if level.goal["type"] == "conquer":
		return _out("conquer", Lang.t("Capture the towers: %d/%d") % level.progress(), -1)
	if level.army != null and level.army.camps_left() > 0:
		return _camps(level, null)
	return _out("waves", Lang.t("Beat the waves: %d/%d") % [level.combat.waves_beaten(), level.combat.waves.size()],
			level.combat.landing_tile)


## Drill warriors first, then send them.
static func _camps(level: Level, guide: Tutorial) -> Dictionary:
	var army := level.army
	var target := army.next_camp()
	if not target.is_empty() and army.fords.to(target["tile"]) != -1:
		return _cross(level, army.fords.to(target["tile"]))
	if not target.is_empty() and not Sight.clear(level.eco, target["tile"]):
		return _seek(level, target)
	if army.at_home() == 0 and army.squads.is_empty():
		return _drill(level, guide, target["tile"])
	var done := army.goal_camps - army.camps_left()
	if target.get("last", false):
		return _out("army", Lang.t("Storm the cold machine"), target["tile"])
	var text := Lang.t("Take the cold towers: %d/%d") if target.has("cold") else Lang.t("Destroy the Fizzer camps: %d/%d")
	return _out("army", text % [done, army.goal_camps], target["tile"])


static func _drill(level: Level, guide: Tutorial, tile: int) -> Dictionary:
	for b in level.eco.buildings:
		if b["type"] == "barracks" and b["state"] == Economy.State.ACTIVE:
			return _out("army", Lang.t("Drill attackers at the barracks"), b["tile"])
	if guide is FrostGuide and level.count_placed("barracks") == 0 and guide.suggest("barracks") == -1:
		return _no_room(guide, "barracks")
	return _out("army", Lang.t("Build a barracks to attack the camps"), tile)


## Nobody has seen `camp` yet: the bar leads to where the fog begins on the way there.
static func _seek(level: Level, camp: Dictionary) -> Dictionary:
	var text := Lang.t("Find the Fizzer camp: send a patrol")
	if camp.has("ink"):
		text = Lang.t("Find the Inkcaps: send a patrol")
	elif camp.has("cold"):
		text = Lang.t("Find the cold tower: send a patrol")
	return _out("scout", text, level.eco.sight.rim_towards(camp["tile"]))


## The camp lies behind a river: a bridge first, on `tile`.
static func _cross(level: Level, tile: int) -> Dictionary:
	if level.eco.site_problem("bridge", tile) == "outside border":
		return _out("build", Lang.t("Widen the border to the river: Watch Post"), tile, "outpost")
	for b in level.eco.buildings:
		if b["type"] == "bridge" and b["state"] == Economy.State.CONSTRUCTION:
			return _wait_for(b)
	return _out("build", Lang.t("Build a bridge to the last camp"), tile, "bridge")


## The Inkcaps: the way the player has shown, the pact or their Great Hall.
static func _inkwood(level: Level, guide: Tutorial) -> Dictionary:
	var ink := level.eco.ink
	var hall: int = ink.hall()["tile"]
	if ink.course != "war" and not Sight.clear(level.eco, hall):
		return _seek(level, ink.hall())
	if ink.course == "":
		return _out("ink", Lang.t("War or peace? Talk at the Great Hall"), hall)
	if ink.course == "war":
		return _storm(level, guide)
	var points := ink.open_points()
	return _out("ink", Lang.t("Make the pact at the Great Hall"), hall) if points.is_empty() \
			else _for_a_pact(level, guide, points)


## The first thing a pact still asks for that can be done now.
static func _for_a_pact(level: Level, guide: Tutorial, points: Array) -> Dictionary:
	var ink := level.eco.ink
	var hall: int = ink.hall()["tile"]
	var point: Dictionary = points[0]
	if point["kind"] == "gifts" and ink.gift_problem() == "resting" and points.size() > 1:
		point = points[1]
	match point["kind"]:
		"gifts":
			return _out("ink", Lang.t("Bring the Inkcaps gifts: %d/%d") % [point["have"], point["need"]], hall)
		"trees":
			return _plant(level, guide, Lang.t("Grow mushrooms: %d/%d") % [point["have"], point["need"]])
	return _plant(level, guide, Lang.t("Calm the Inkcaps: plant more than you fell"))


## More gardeners first, then a new bed for one who has nothing left to plant.
static func _plant(level: Level, guide: Tutorial, text: String) -> Dictionary:
	if level.count_placed("grower") < 2:
		return _out("build", text, guide.suggest("grower") if guide != null else -1, "grower")
	var idle := Grove.idler(level.eco)
	if idle.is_empty():
		return _out("wait", text, -1)
	return _out("wait", Lang.t("Lay out a new bed for the gardener"), idle["tile"], "grower")


static func _storm(level: Level, guide: Tutorial) -> Dictionary:
	var army := level.army
	if army.at_home() == 0 and army.squads.is_empty():
		return _camps(level, guide)
	var target := army.next_camp()
	if not target.is_empty() and not Sight.clear(level.eco, target["tile"]):
		return _seek(level, target)
	if target.get("last", false):
		return _out("army", Lang.t("Storm the Great Hall"), target["tile"])
	return _out("army", Lang.t("Take the posts of the Inkcaps: %d left") % (army.camps_left() - 1), target["tile"])


static func _ship(level: Level) -> Dictionary:
	var ship := level.ship
	var home: int = level.eco.capsule()["tile"]
	var step: String = Lang.t(Names.SHIP[ship.done][1])
	if ship.working:
		return _out("wait", Lang.t("Wait: %s") % step, home)
	if ship.problem() == "":
		return _out("ship", Lang.t("Tap the ship: %s") % step, home)
	if not ship.allowed:
		for b in level.eco.buildings:
			if level.goal["buildings"].has(b["type"]) and b["state"] == Economy.State.CONSTRUCTION:
				return _wait_for(b)
	var parts := []
	var cost: Dictionary = ship.steps[ship.done]
	for w in cost:
		parts.append("%s %d/%d" % [Lang.t(Names.WARES[w]), mini(level.eco.stored(w), cost[w]), cost[w]])
	return _out("wait", "%s: %s" % [step, ", ".join(parts)], home)


## The nearest tile of what a `type` lives from, else Bob's capsule.
static func _nearest_ground(level: Level, type: String) -> int:
	var home: int = level.eco.capsule()["tile"]
	var best := home
	var far := INF
	for t in level.eco.planet.tile_count():
		if Sites.FED_BY.get(type, -1) != level.eco.planet.terrain[t] or level.eco.cleared.has(t):
			continue
		var gap := level.eco.planet.centers[t].distance_to(level.eco.planet.centers[home])
		if gap < far:
			far = gap
			best = t
	return best


static func _wait_for(b: Dictionary) -> Dictionary:
	return _out("wait", Lang.t("Wait: %s") % Lang.t(Names.BUILDINGS[b["type"]]), b["tile"])


static func _out(kind: String, text: String, tile: int, type := "") -> Dictionary:
	return {"kind": kind, "text": text, "tile": tile, "type": type}
