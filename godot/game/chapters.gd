class_name Chapters
extends RefCounted
## What the running chapter of a long level still asks for, see Level.chapters.


## What the running chapter still asks for, as {kind, key, have, need}. `kind`
## is "buildings", "either", "finds", "freed", "warm", "camps", "inkwood", "forts",
## "store" or "waves"; empty once all is done.
static func tasks(level: Level) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var want: Dictionary = level.chapters[level.chapter]["goal"]
	var houses: Dictionary = want.get("buildings", {})
	for type: String in houses:
		if level.count_active(type) < int(houses[type]):
			out.append({"kind": "buildings", "key": type, "have": level.count_placed(type), "need": int(houses[type])})
	var either: Array = want.get("either", [])
	if not either.is_empty() and not either.any(func(type: String) -> bool: return level.count_active(type) > 0):
		var placed := either.any(func(type: String) -> bool: return level.count_placed(type) > 0)
		out.append({"kind": "either", "key": "", "have": int(placed), "need": 1, "types": either})
	var camps := int(want.get("camps", 0))
	if level.army != null and level.army.goal_camps - level.army.camps_left() < camps:
		out.append({"kind": "camps", "key": "", "have": level.army.goal_camps - level.army.camps_left(), "need": camps})
	if want.has("inkwood") and not level.eco.ink.settled():
		out.append({"kind": "inkwood", "key": "", "have": 0, "need": 1})
	var forts := int(want.get("forts", 0))
	if level.conquest != null and level.conquest.captured() < forts:
		out.append({"kind": "forts", "key": "", "have": level.conquest.captured(), "need": forts})
	var iced := int(want.get("freed", 0))
	if level.eco.frost != null and level.eco.frost.freed() < iced:
		out.append({"kind": "freed", "key": "", "have": level.eco.frost.freed(), "need": iced})
	var warm := int(want.get("warm", 0))
	if level.eco.frost != null and level.eco.frost.share() < warm:
		out.append({"kind": "warm", "key": "", "have": level.eco.frost.share(), "need": warm})
	var ruins := int(want.get("finds", 0))
	if level.finds != null and level.finds.found() < ruins:
		out.append({"kind": "finds", "key": "", "have": level.finds.found(), "need": ruins})
	var store: Dictionary = want.get("store", {})
	for key: String in store:
		var have := level.eco.stored(Level.WARE_KEYS[key])
		if have < int(store[key]):
			out.append({"kind": "store", "key": key, "have": have, "need": int(store[key])})
	if not level.combat.waves_done():
		var count: int = level.chapters[level.chapter].get("waves", []).size()
		var before := level.combat.waves.size() - count
		out.append({"kind": "waves", "key": "", "have": maxi(0, level.combat.waves_beaten() - before), "need": count})
	return out


## One line on everything the running chapter asks for.
static func summary(level: Level) -> String:
	var parts := PackedStringArray()
	for task in tasks(level):
		var key: String = task["key"]
		match task["kind"]:
			"buildings":
				parts.append("%s %d/%d" % [Lang.t(Names.BUILDINGS[key]), task["have"], task["need"]])
			"either":
				parts.append("%s %d/%d" % [Names.either(task["types"]), task["have"], task["need"]])
			"store":
				parts.append("%s %d/%d" % [Lang.t(Names.WARES[Level.WARE_KEYS[key]]), task["have"], task["need"]])
			"camps":
				var name := Lang.t("Cold towers %d/%d") if level.eco.frost != null else Lang.t("Fizzer camps %d/%d")
				parts.append(name % [task["have"], task["need"]])
			"inkwood":
				parts.append(Lang.t("Great Hall taken, or a pact made"))
			"forts":
				parts.append(Lang.t("Towers %d/%d") % [task["have"], task["need"]])
			"freed":
				parts.append(Lang.t("Thawed out %d/%d") % [task["have"], task["need"]])
			"warm":
				parts.append(Lang.t("Moon thawed %d%% of %d%%") % [task["have"], task["need"]])
			"finds":
				parts.append(Lang.t("Ruins found %d/%d") % [task["have"], task["need"]])
			"waves":
				parts.append(Lang.t("Attacks survived %d/%d") % [task["have"], task["need"]])
	return " · ".join(parts)
