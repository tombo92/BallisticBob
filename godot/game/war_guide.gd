class_name WarGuide
extends Tutorial
## The guide of the first conquest level: from the cannon to the first
## captured tower, and from there to the reactor. "foe" in a step means that its tile is on the other planet.

var over_there := false  ## the player looks at the other planet, set by GameUI


func step() -> Dictionary:
	var war := level.conquest
	for type in ["cannon", "shipyard"]:
		if level.count_placed(type) == 0:
			var why := Lang.t("It breaks the shields over there.") if type == "cannon" else Lang.t("It builds landing ships.")
			return _say(Lang.t("Tap the beam of light and build: %s. %s") % [Lang.t(Names.BUILDINGS[type]), why],
				type, suggest(type))
	if level.result != "":
		return _say("", "", -1, false, true)
	return _lead_to_power(war) if war.captured() > 0 else _lead(war)


## The keep's shield breaks only with power: from the uranium to the reactor.
func _lead_to_power(war: Conquest) -> Dictionary:
	var why := {
		"pit": Lang.t("Only powered cannons break the fortress's hard shield. Build the uranium mine at the glowing rock."),
		"enricher": Lang.t("Now the centrifuge: it turns uranium into fuel rods."),
		"reactor": Lang.t("Now the reactor. Put it somewhere safe: if it falls, it blows up."),
	}
	for type in why:
		if level.count_placed(type) == 0:
			if type == "pit" and towards() != -1 and level.count_placed("outpost") > level.count_active("outpost"):
				return _say("", "", -1, false, true)  # first see how far the post that is being built reaches
			if type == "pit" and towards() != -1:
				return _say(Lang.t("Uranium glows out in the fog. Put watch posts towards the glow until your border reaches it."),
					"outpost", suggest("outpost"))
			return _say(why[type], type, suggest(type))
	var next := war.next_fort()
	if level.power.is_on() and war.charge <= 1.0 and next != -1 and war.needs_power(next):
		for b in level.eco.buildings:
			if Power.is_burning(b):
				var text := Lang.t("Now the fortress: tap the reactor and send its power to the cannons.")
				return _say(text, "", b["tile"]).merged({"hand": "tap", "point": "cannons"})
	return _say("", "", -1, false, true)


## Everything is placed: over to the first tower.
func _lead(war: Conquest) -> Dictionary:
	var first := war.forts[0]
	var text := Lang.t("Ships are ready: tap the tower and then “Land”.")
	if not over_there:
		text = Lang.t("Ships are ready: fly over and land at the tower.")
	var over := true  # shows the way to the tower
	if level.count_active("cannon") == 0:
		text = Lang.t("The carriers bring the material. Then the cannon is ready.")
		over = false
	elif war.target == -1:
		text = Lang.t("Fly over: tap the Fizzers' planet at the top.")
		if over_there:
			text = Lang.t("Tap the tower in the beam of light. Then your cannon fires at it.")
	elif first["shield"] > 0.0:
		text = Lang.t("Your cannon is firing. It needs stones until the shield breaks.")
		over = false
	elif war.on_the_way(0) > 0:
		text = Lang.t("Here they come! Watch your Glimmers storm the tower.")
		over = false
	elif war.force_for(0) == 0:
		text = Lang.t("The shield is gone. Now the shipyard needs three planks for a ship.")
		over = false
	return _say(text, "", first["tile"] if over else -1, over)


func _say(text: String, type := "", tile := -1, foe := false, done := false) -> Dictionary:
	return {"index": 0, "count": 1, "type": type, "tile": tile, "text": text, "done": done, "foe": foe}
