class_name InkGuide
extends WaveGuide
## The guide of the Ink Forest: watch posts as ever, then what the Inkcaps are
## about. War or peace is the player's to decide, so it only shows where.


func step() -> Dictionary:
	var out := {"index": 0, "count": 1, "id": "", "type": "", "tile": -1, "text": "", "done": true}
	var ink := level.eco.ink
	if level.result != "" or ink.settled():
		return out
	if level.combat.fizzers() == 0 and level.count_placed("outpost") > 1:
		if level.count_placed("grower") == 0:
			var text := Lang.t("The dark land is theirs, and every felled mushroom angers them. A gardener plants new ones.")
			out.merge({"id": "grower", "type": "grower", "tile": suggest("grower"), "hand": "tap", "done": false,
				"text": text}, true)
			return out
		if level.chapter == 2 and ink.course == "" and not _read.has("ink"):
			if not Sight.clear(level.eco, ink.hall()["tile"]):
				out.merge({"id": "scout", "tile": level.eco.sight.rim_towards(ink.hall()["tile"]), "hand": "tap",
					"done": false, "text": Lang.t("The Inkcaps live somewhere out there. Tap the fog and send a patrol.")}, true)
				return out
			out.merge({"id": "ink", "tile": ink.hall()["tile"], "hand": "tap", "next": true, "done": false,
				"text": Lang.t("This is their Great Hall. Tap it to talk or to fight.")}, true)
			return out
	return super.step()
