class_name Tutorial
extends RefCounted
## Step-by-step guide for a level whose JSON says "guide": "build". Walks the
## build goal in its order: which building comes next, where it fits best
## (the free tile nearest to the capsule) and a sentence on why.

const WHY := {
	"well": "It brings drinking water from the lake.",
	"hunter": "Animals live where giant mushrooms stand. Fell them all and the hunt is over.",
	"farm": "Food grows here as long as there is water.",
	"woodcutter": "It fells giant mushrooms at the forest's edge.",
	"grower": "Felled woods take very long to come back. He plants new mushrooms where you want them.",
	"quarry": "It breaks stone from the rocks.",
	"dryer": "Fresh mushrooms are soft. Dried ones can be sawn.",
	"sawmill": "It turns dried stalks into new planks.",
	"mine": "It digs ore from the rocks.",
	"smelter": "It turns ore into metal.",
	"outpost": "It widens your border and shoots at Fizzers.",
	"barracks": "It drills Glimmers who go and attack.",
	"house": "More room, so that more Glimmers can come to a feast.",
	"lab": "Here the Glimmers turn practice into a masterpiece, and a new age begins.",
	"wall": "It holds Fizzers up.",
	"bridge": "It opens the other bank.",
	"stove": "It warms the ground around it, as long as it gets dried stalks.",
	"heatwell": "It brings warmth up from the deep, without any fuel.",
}

## Where these go is the player's puzzle: the beam of light shows them only for
## the very first house of a level.
const OWN_CHOICE := ["house", "well", "hunter", "farm", "woodcutter", "dryer", "quarry", "sawmill", "mine",
		"smelter", "pit", "enricher", "stove"]
const LOOK_AT := 6  ## places it compares
const FURTHER := 0.05  ## what each place further away costs

var level: Level
var _cache_key := ""
var _cache_tile := -1


func _init(lv: Level) -> void:
	level = lv


## Goes on after a step that has a button; the plain guide has none.
func read(_id: String) -> void:
	pass


## {"index", "count", "type", "tile", "text"}; "type" is "" once everything
## is placed, and "done" is true when the goal is reached.
func step() -> Dictionary:
	var need: Dictionary = level.goal.get("buildings", {})
	var types := need.keys()
	for i in types.size():
		var type: String = types[i]
		if level.count_placed(type) < int(need[type]):
			var own := left_to_player(type)
			var line := Lang.t("Tap the beam of light and build: %s. %s")
			if own:
				line = Lang.t("Pick a good spot and build: %s. %s")
			var text := line % [Lang.t(Names.BUILDINGS[type]), Lang.t(WHY.get(type, ""))]
			return {"index": i, "count": types.size(), "type": type, "tile": suggest(type), "text": text, "done": false,
					"own": own}
	if level.result == "won":
		return {"index": types.size(), "count": types.size(), "type": "", "tile": -1, "text": "", "done": true}
	return {
		"index": types.size(), "count": types.size(), "type": "", "tile": -1, "done": false,
		"text": Lang.t("All planned! The watch post still needs material: your sawmill and your quarry supply it."),
	}


## Whether the player is to find the place for `type` alone.
func left_to_player(type: String) -> bool:
	return type in OWN_CHOICE and level.eco.buildings.size() > 1


## A free tile close to the capsule where `type` fits and has good neighbours, or -1.
func suggest(type: String) -> int:
	var eco := level.eco
	var key := "%s:%d:%d:%d:%d" % [type, eco.buildings.size(), eco.flags.size(), eco.roads.size(), eco.thaws]
	if key == _cache_key:
		return _cache_tile
	_cache_key = key
	_cache_tile = -1
	if type == "outpost" and eco.border != null:
		_cache_tile = _frontier()
		return _cache_tile
	var start := _start_for(type)
	var seen := {start: true}
	var queue := [start]
	var head := 0
	var best := -INF
	var tried := 0
	var kept := _kept_free(type)
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		if not kept.has(t) and eco.site_problem(type, t) == "" and Upkeep.way_length(eco, eco.flag_for(type,
				t)) in range(DemoLevel.DETOUR + 1):
			# The first ones are the nearest; good neighbours are worth a few steps.
			var worth := eco.sites.worth(type, eco.planet.centers[t]) - FURTHER * tried
			if worth > best + 1e-6:
				best = worth
				_cache_tile = t
			tried += 1
			if tried == LOOK_AT:
				break
		var ns := Array(eco.planet.neighbours[t])
		ns.sort()
		for n in ns:
			if not seen.has(n):
				seen[n] = true
				queue.append(n)
	return _cache_tile


## The uranium and the tiles round it: nothing else is advised there while the
## level still wants its mine, for there may be no second vein.
func _kept_free(type: String) -> Dictionary:
	var out := {}
	if type != "pit" and "pit" in level.allowed and level.count_placed("pit") == 0:
		var ground := level.eco.planet.terrain
		for t in ground.size():
			if ground[t] == Planet.Terrain.VEIN:
				for n in level.eco.planet.tiles_within(t, Economy.TYPES["pit"]["reach"]):
					out[n] = true
	return out


## Where the search for a place begins: at the ship, for a gardener at the
## cutter that runs out of mushrooms first.
func _start_for(type: String) -> int:
	var best: int = level.eco.capsule()["tile"]
	var least := INF
	for b in level.eco.buildings if type == "grower" else []:
		if b["type"] != "woodcutter" or b["state"] == Economy.State.DESTROYED:
			continue
		var wood := 0
		for t in level.eco.planet.tiles_within(b["tile"], Land.REACH + Land.FURTHER):
			wood += int(level.eco.planet.terrain[t] == Planet.Terrain.FOREST and not level.eco.cleared.has(t))
		if wood < least:
			least = wood
			best = b["tile"]
	return best


## Where a watch post wins the most new land, not too far from the village.
func _frontier() -> int:
	var eco := level.eco
	var held := eco.border.tiles()
	var home := eco.planet.centers[eco.capsule()["tile"]]
	var best := -1
	var most := -INF
	var sorted := held.keys()
	sorted.sort()
	var kept := _kept_free("outpost")
	for t: int in sorted:
		if kept.has(t) or eco.site_problem("outpost", t) != "":
			continue
		var gain := -eco.planet.centers[t].distance_to(home)
		for n in eco.planet.tiles_within(t, Territory.POST_RADIUS):
			gain += 0.1 * int(not held.has(n))
		if gain > most:
			most = gain
			best = t
	return best
