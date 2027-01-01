class_name Workpieces
extends RefCounted
## The machines of level 1 and the masterpieces of the ages. Nothing is locked in the build menu: the house is
## placed, and at its building site the machine is still missing. Whoever taps
## the site puts it together with the glimmers (scenes/work_screen.gd); until
## then the house is not finished (Craft.HOLD). What was learned stays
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

## The masterpieces that are built in the researchers' hut, one for each age
## (sim/practice.gd). `unlocks` is the key of the age in Puzzles.AGES. What Bob
## says: `first` at the start, `turns` once the wheel is driven, `back` if it
## ends up turning the wrong way, `done`.
const MASTER: Array[Dictionary] = [
	{"id": "hammer", "unlocks": "gears:2", "backdrop": "bg_gears", "name": "The hammer mill",
		"first": "Water shall swing the hammer! First the pipes from the lake to the wheel, then the gears.",
		"turns": "The wheel turns! Now lead its power to the hammer with the gears.",
		"back": "Backwards! The hammer only rises the other way round.",
		"done": "Clang, clang! Water works for us now.",
		"learned": "The Craft age begins", "more": "Every house may grow to its second stage now."},
	{"id": "furnace", "unlocks": "seesaw:3", "backdrop": "bg_molecule", "name": "The blast furnace",
		"first": "A furnace needs wind and crushed ore. Lead the water to the wheel and to the cooling trough.",
		"turns": "The wheel turns! Bellows and crusher both hang on it, and both the same way round.",
		"back": "Backwards! That way the bellows suck the fire out.",
		"done": "Hot enough! The first metal flows.",
		"learned": "The Metal age begins", "more": "Every house may grow to its third stage now."},
	{"id": "dynamo", "unlocks": "pipes:3", "backdrop": "bg_circuit", "name": "The steam dynamo",
		"first": "Light makes steam, steam makes power! Turn the mirrors until the light hits the boiler.",
		"turns": "The turbine turns! Now gears to the dynamo.",
		"back": "Backwards! The dynamo only gives power the other way round.",
		"done": "Light! The first lamp of this planet!",
		"learned": "The Power age begins", "more": "Every house may grow to its last stage where there is power."},
]


static func for_type(type: String) -> Dictionary:
	for w in ALL + MASTER:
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


## The masterpiece of `age`.
static func master(age: int) -> Dictionary:
	return for_type(Puzzles.AGES[age])


static func make(type: String) -> Workpiece:
	var entry := for_type(type)
	var work: Workpiece = load("res://puzzles/works/%s.gd" % entry["id"]).new()
	work.entry = entry
	return work
