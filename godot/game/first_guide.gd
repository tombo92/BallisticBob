class_name FirstGuide
extends Tutorial
## Bob's guide through level 1, one small thing at a time: who lives here,
## look around, what is left in the wreck, the first building with every tap
## shown, that Bob shows and the glimmers learn, what everybody lives on, and
## how the ship is rebuilt. The interface reports what the player did
## (`turned`, `zoomed`, read()); everything else is read from the level, so
## building ahead of the guide is fine and it catches up.
##
## More fields of a step: "next" shows a button to go on, "hand" is the
## gesture to show ("tap", "turn", "zoom"), "point" the part of the interface
## it means, "hold" stops the clock while Bob talks.

const TURN := 0.7  ## radians that count as having looked around
const ZOOM := 0.3
const OPENING := ["hello", "natives", "turn", "zoom", "stock"]
const TALKS := {
	"hello": "Ouch! Hi, I'm Bob. My ship is a wreck. Oh, and who are you?",
	"natives": "These are Glimmers, they live here. They know no technology, but they are curious and learn fast!",
	"turn": "Have a look around first: swipe across the planet to turn it.",
	"zoom": "You can get closer too: spread two fingers or turn the mouse wheel.",
	"stock": "This is all I could save from the wreck: water, food, planks and stone. Survive first, repair later!",
	"watch": "I show it once and everyone watches. After that they can do it themselves, a little faster every time.",
	"speed": "With nothing to do, time runs faster by itself. Tap 1x to change the speed yourself.",
	"people": "Free Glimmers are precious: every building needs one who learns the job there. The well fed bring friends.",
	"chain": "This is the chain: cutter, racks, sawmill, store. If one link is missing, everything stops.",
	"around": "Good pairs: cutter and mill. But their noise scares the animals, so hunt further off!",
	"border": "A guard moves in and the border grows: now you may build further out.",
	"supper": "Everyone eats and drinks from this store. If something runs out, we work only half as fast.",
}
const PLACES := {
	"well": "Water first! Tap the beam of light by the lake, that's where we build a pump.",
	"woodcutter": "Now wood. Find a meadow with many giant mushrooms around: the more, the more you get.",
	"dryer": "Fresh mushrooms are too soft to saw. Set up drying racks near the cutter and let the sun do it.",
	"sawmill": "Now build a sawmill close by, it turns the dried stalks into planks.",
	"quarry": "We still need stone. The more rocks around the quarry, the more it breaks.",
	"house": "Glimmers need a roof. A mushroom house gives three more of them room.",
	"hunter": "Food first! Skitterlings live in the mushroom woods. Put a hunting lodge next to them.",
	"farm": "And now food! A garden wants open meadow and the pump close by, but no dust.",
	"outpost": "The yellow posts are your border. A watch post widens it and guards us. Build one near the edge.",
}
## The machine that is still missing at a building site.
const WORKS := {
	"well": "A pump needs pipes! Tap the building site and let's put them together. Or let the Glimmers tinker alone.",
	"sawmill": "The saw doesn't turn yet. Tap the building site, we need gears!",
	"quarry": "How do we lift such heavy rocks? Tap the building site and help with the crane.",
	"outpost": "The beacon is still dark. Tap the building site and turn the mirrors.",
}
## What Bob talks about once a building is placed.
const AFTER := {
	"well": ["watch", "speed"], "woodcutter": ["people"], "sawmill": ["chain", "around"],
	"hunter": ["supper"], "farm": ["supper"], "outpost": ["border"],
}

var turned := 0.0  ## radians the player has turned the planet
var zoomed := 0.0
var speed_used := false
var at_ship := false  ## the panel of the ship is open
var choosing := ""  ## building type picked in the open build menu, "" if it is closed

var _read := {}


## The player has tapped "Continue".
func read(id: String) -> void:
	_read[id] = true


func step() -> Dictionary:
	var crowd := _more_hands()
	return crowd if not crowd.is_empty() else _lesson()


func _lesson() -> Dictionary:
	if level.result != "":
		return _tell("", "", {"done": true})
	if level.eco.buildings.size() == 1:
		for id in OPENING:
			if not _passed(id):
				return _talk(id)
	var need: Dictionary = level.goal["buildings"]
	for type: String in need:
		var first := _place(type) if level.count_placed(type) < int(need[type]) else _riddle(type)
		if not first.is_empty():
			return first
		for id in AFTER.get(type, []):
			if not _passed(id):
				return _talk(id)
	if level.ship.is_whole():
		var seen: String = Lang.t("The ship flies again, but the Fizzers have seen it! Your watch post holds them off.")
		return _tell("raid", seen, {})
	return _ship()


## The machine of a house that was just placed is still missing.
func _riddle(type: String) -> Dictionary:
	if not level.eco.unknown.has(type):
		return {}
	for b in level.eco.buildings:
		if b["type"] == type and b["state"] == Economy.State.CONSTRUCTION:
			return _tell("work_" + type, WORKS[type], {"tile": b["tile"], "hand": "tap"})
	return {}


## A job waits and nobody is free: a house if the village is full, then a feast.
func _more_hands() -> Dictionary:
	var people := level.eco.people
	if level.result != "" or people.free > 0 or not level.eco.buildings.any(People.needs_somebody):
		return {}
	if people.count() >= people.room():
		return _place("house") if level.count_placed("house") == level.count_active("house") else {}
	if people.feast_problem() != "":
		return {}
	return _tell("feast", Lang.t("Nobody is free. Hold a feast: the fire draws Glimmers out of the woods."),
		{"point": "feast"})


func _passed(id: String) -> bool:
	if _read.has(id):
		return true
	match id:
		"turn":
			return turned > TURN
		"zoom":
			return zoomed > ZOOM
		"speed":
			return speed_used
	return false


func _talk(id: String) -> Dictionary:
	var more := {"next": true, "hold": id in OPENING}
	match id:
		"turn", "zoom":
			more["hand"] = id
		"stock", "speed", "people", "supper":
			more["point"] = id
		"chain":
			more["chain"] = ["woodcutter", "log", "dryer", "dried", "sawmill", "plank", "capsule"]
	return _tell(id, TALKS[id], more)


func _place(type: String) -> Dictionary:
	var tile := suggest(type)
	if choosing != "":
		var text := Lang.t("That costs %s. Tap “Build”.") % Names.cost_text(type)
		if level.eco.buildings.size() < 3:
			text = Lang.t("That costs %s. Drag the house where you like it, then tap “Build”.") % Names.cost_text(type)
		if choosing != type:
			text = Lang.t("First choose: %s.") % Lang.t(Names.BUILDINGS[type])
		var id := "choose_" + type
		return _tell(id, text, {"type": type, "tile": tile, "point": "build" if choosing == type else type})
	var own := left_to_player(type)
	return _tell("place_" + type, PLACES[type], {"type": type, "tile": tile, "hand": "" if own else "tap", "own": own})


## Everything stands or is on its way: now the ship, step by step.
func _ship() -> Dictionary:
	var ship := level.ship
	if ship.working:
		return _tell("work%d" % ship.done, Lang.t("Look how everyone lends a hand!"), {})
	var step_name: String = Lang.t(Names.SHIP[ship.done][1])
	if ship.problem() == "":
		if at_ship:
			return _tell("start%d" % ship.done, Lang.t("It's all here! Tap “%s”.") % step_name, {"point": "ship"})
		return _tell("ship%d" % ship.done, Lang.t("Enough material for the ship! Tap it."),
			{"tile": level.eco.capsule()["tile"], "hand": "tap"})
	if not ship.allowed:
		return _tell("almost", Lang.t("All planned! Once every house stands, we'll see to the ship."), {})
	var missing := []
	for w in ship.short():
		missing.append(Lang.t(Names.WARES[w]))
	var text := Lang.t("Next: %s. Still missing: %s. Watch the Glimmers in the meantime.") % [step_name,
		Lang.t(" and ").join(missing) if missing.size() < 3 else ", ".join(missing)]
	return _tell("material%d%s" % [ship.done, ship.short()], text, {})


func _tell(id: String, text: String, more: Dictionary) -> Dictionary:
	var out := {"index": 0, "count": 1, "id": id, "type": "", "tile": -1, "text": text, "done": false}
	out.merge(more, true)
	return out
