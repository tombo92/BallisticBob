class_name WarGuide
extends Tutorial
## The guide of the first conquest level: from the cannon to the first
## captured tower, and from there to the reactor. "foe" in a step means that its tile is on the other planet.

var over_there := false  ## the player looks at the other planet, set by GameUI


func step() -> Dictionary:
	var war := level.conquest
	for type in ["cannon", "shipyard"]:
		if level.count_placed(type) == 0:
			var why := "Sie bricht drüben die Schilde." if type == "cannon" else "Sie baut Landungsschiffe."
			return _say("Tippe auf den Lichtstrahl und baue: %s. %s" % [Names.BUILDINGS[type], why], type, suggest(type))
	if level.result != "":
		return _say("", "", -1, false, true)
	return _lead_to_power(war) if war.captured() > 0 else _lead(war)


## The keep's shield breaks only with power: from the uranium to the reactor.
func _lead_to_power(war: Conquest) -> Dictionary:
	var why := {
		"pit": "Den harten Schild der Festung brechen nur Kanonen mit Strom. Baue die Uranmine am leuchtenden Felsen.",
		"enricher": "Jetzt die Zentrifuge: Sie macht aus Uran Brennstäbe.",
		"reactor": "Nun der Reaktor. Stell ihn geschützt auf: Fällt er, platzt er.",
	}
	for type in why:
		if level.count_placed(type) == 0:
			return _say(why[type], type, suggest(type))
	var next := war.next_fort()
	if level.power.is_on() and war.charge <= 1.0 and next != -1 and war.needs_power(next):
		for b in level.eco.buildings:
			if Power.is_burning(b):
				var text := "Jetzt die Festung: Tippe auf den Reaktor und leite den Strom zu den Kanonen."
				return _say(text, "", b["tile"]).merged({"hand": "tap", "point": "cannons"})
	return _say("", "", -1, false, true)


## Everything is placed: over to the first tower.
func _lead(war: Conquest) -> Dictionary:
	var first := war.forts[0]
	var text := "Schiffe sind bereit: Tippe auf den Turm und dann auf „Landen“."
	if not over_there:
		text = "Schiffe sind bereit: Fliege hinüber und lande beim Turm."
	var over := true  # shows the way to the tower
	if level.count_active("cannon") == 0:
		text = "Die Träger bringen das Material. Danach ist die Kanone bereit."
		over = false
	elif war.target == -1:
		text = "Fliege hinüber: Tippe oben auf den Planeten der Rauscher."
		if over_there:
			text = "Tippe auf den Turm im Lichtstrahl. Dann feuert deine Kanone auf ihn."
	elif first["shield"] > 0.0:
		text = "Deine Kanone feuert. Sie braucht Steine, bis der Schild bricht."
		over = false
	elif war.on_the_way(0) > 0:
		text = "Sie kommen! Schau zu, wie deine Glimmer den Turm stürmen."
		over = false
	elif war.force_for(0) == 0:
		text = "Der Schild ist weg. Jetzt braucht die Werft drei Platten für ein Schiff."
		over = false
	return _say(text, "", first["tile"] if over else -1, over)


func _say(text: String, type := "", tile := -1, foe := false, done := false) -> Dictionary:
	return {"index": 0, "count": 1, "type": type, "tile": tile, "text": text, "done": done, "foe": foe}
