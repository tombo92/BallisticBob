class_name Tutorial
extends RefCounted
## Step-by-step guide for a level whose JSON says "guide": "build". Walks the
## build goal in its order: which building comes next, where it fits best
## (the free tile nearest to the capsule) and a sentence on why.

const WHY := {
	"well": "It brings drinking water from the lake.",
	"farm": "Food grows here as long as there is water.",
	"woodcutter": "It fells giant mushrooms at the forest's edge.",
	"quarry": "It breaks stone from the rocks.",
	"sawmill": "It turns logs into new planks.",
	"mine": "It digs ore from the rocks.",
	"smelter": "It turns ore into metal.",
	"outpost": "It shoots at Fizzers.",
	"wall": "It holds Fizzers up.",
}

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
			var text := Lang.t("Tap the beam of light and build: %s. %s") % [Lang.t(Names.BUILDINGS[type]),
				Lang.t(WHY.get(type, ""))]
			return {"index": i, "count": types.size(), "type": type, "tile": suggest(type), "text": text, "done": false}
	if level.result == "won":
		return {"index": types.size(), "count": types.size(), "type": "", "tile": -1, "text": "", "done": true}
	return {
		"index": types.size(), "count": types.size(), "type": "", "tile": -1, "done": false,
		"text": Lang.t("All planned! The watch post still needs material: your sawmill and your quarry supply it."),
	}


## The free tile closest to the capsule (in steps) where `type` fits, or -1.
func suggest(type: String) -> int:
	var eco := level.eco
	var key := "%s:%d:%d:%d" % [type, eco.buildings.size(), eco.flags.size(), eco.roads.size()]
	if key == _cache_key:
		return _cache_tile
	_cache_key = key
	_cache_tile = -1
	var start: int = eco.capsule()["tile"]
	var seen := {start: true}
	var queue := [start]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		if eco.site_problem(type, t) == "" and Upkeep.way_length(eco, eco.flag_for(type, t)) in range(DemoLevel.DETOUR + 1):
			_cache_tile = t
			break
		var ns := Array(eco.planet.neighbours[t])
		ns.sort()
		for n in ns:
			if not seen.has(n):
				seen[n] = true
				queue.append(n)
	return _cache_tile
