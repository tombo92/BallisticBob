class_name Workpieces
extends RefCounted
## The machines of level 1. Nothing is locked in the build menu: the house is
## placed, and at its building site the machine is still missing. Whoever taps
## the site puts it together with the glimmers (scenes/work_screen.gd); left
## alone they find out by themselves (Craft.TINKER). What was learned stays
## for every level (Progress.researched, by building type).

const ALL: Array[Dictionary] = [
	{"id": "pump", "unlocks": "well", "backdrop": "bg_pipes", "learned": "The village can pump now",
		"more": "It builds every further pump without you."},
	{"id": "saw", "unlocks": "sawmill", "backdrop": "bg_gears", "learned": "The village can saw now",
		"more": "It builds every further sawmill without you."},
	{"id": "crane", "unlocks": "quarry", "backdrop": "bg_seesaw", "learned": "The village can lift stones now",
		"more": "It builds every further quarry without you."},
	{"id": "beacon", "unlocks": "outpost", "backdrop": "bg_light", "learned": "The village guards its border now",
		"more": "It builds every further watch post without you."},
]


static func for_type(type: String) -> Dictionary:
	for w in ALL:
		if w["unlocks"] == type:
			return w
	return {}


## The types of `level` whose machine nobody knows yet, as {type: true}.
static func unknown(level: Level, researched: Array) -> Dictionary:
	var out := {}
	for w in ALL:
		var type: String = w["unlocks"]
		if type in level.allowed and not type in researched and not type in level.start:
			out[type] = true
	return out


static func make(type: String) -> Workpiece:
	var entry := for_type(type)
	var work: Workpiece = load("res://puzzles/works/%s.gd" % entry["id"]).new()
	work.entry = entry
	return work
