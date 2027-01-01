class_name WaveGuide
extends Tutorial
## The guide of level 2: where a watch post does the most, that waves can be
## called early, what metal does and how to repair. After that the
## player is on their own.

var _read := {}
var _best_key := ""
var _best := -1


func read(id: String) -> void:
	_read[id] = true


func step() -> Dictionary:
	var out := {"index": 0, "count": 1, "id": "", "type": "", "tile": -1, "text": "", "done": true}
	var combat := level.combat
	if level.result != "" or combat.waves_done():
		return out
	var posts := level.count_placed("outpost")
	if combat.next_wave == 0 and posts < 2:
		out["text"] = Lang.t("The red dots show where the Fizzers walk. Put a watch post next to them.")
		if posts == 1:
			out["text"] = Lang.t("Good! A warrior from the ship moves in. A second post beside it and both shoot at once.")
		out.merge({"id": "post%d" % posts, "type": "outpost", "tile": best_post(), "hand": "tap", "done": false}, true)
	elif combat.enemies.is_empty() and _metal_step() != "":
		_lead_to_metal(out, _metal_step())
	elif combat.call_bonus() > 0 and level.count_active("outpost") >= 2 and not _read.has("call"):
		out.merge({"id": "call", "point": "call", "next": true, "done": false,
			"text": Lang.t("Are you ready? Call the wave early and you get free material.")}, true)
	elif combat.enemies.is_empty() and not _read.has("repair") and _hurt() != -1:
		out.merge({"id": "repair", "tile": _hurt(), "hand": "tap", "next": true, "done": false,
			"text": Lang.t("Something is broken here. Tap it, stone makes it whole again.")}, true)
	return out


## What is still missing on the way to the first fitted post: "mine",
## "smelter", "fit" or "" for nothing to do right now.
func _metal_step() -> String:
	if out_of_reach("mine") != -1:
		return ""
	for type in ["mine", "smelter"]:
		if level.count_placed(type) == 0:
			return type
	return "fit" if not _fitted() and level.eco.stored(Economy.Ware.METAL) >= Forge.COST and _post() != -1 else ""


func _lead_to_metal(out: Dictionary, what: String) -> void:
	var text := Lang.t("Tap the watch post: with metal it pierces any armour. You decide how.")
	if what == "mine":
		text = Lang.t("Armoured Fizzers are coming, and most shots bounce off. We need metal! An ore mine first.")
	elif what == "smelter":
		text = Lang.t("Now the smelter: it turns ore into metal.")
	out.merge({"id": what, "type": "" if what == "fit" else what, "tile": _post() if what == "fit" else suggest(what),
		"hand": "tap", "point": what, "text": text, "done": false}, true)


func _fitted() -> bool:
	return level.eco.buildings.any(func(b: Dictionary) -> bool: return b["fitting"] != "")


## A finished watch post, or -1.
func _post() -> int:
	for b in level.eco.buildings:
		if b["type"] == "outpost" and b["state"] == Economy.State.ACTIVE:
			return b["tile"]
	return -1


func _hurt() -> int:
	for b in level.eco.buildings:
		if b["state"] == Economy.State.ACTIVE and Combat.health(b) < 0.9:
			return b["tile"]
	return -1


## The free tile near the village from which a post reaches most of the
## attackers' way, the nearest one if several do.
func best_post() -> int:
	var eco := level.eco
	var key := "%d:%d:%d:%d:%d" % [eco.buildings.size(), eco.flags.size(), eco.roads.size(), eco.thaws,
		level.combat.landing_tile]
	if key == _best_key:
		return _best
	_best_key = key
	_best = -1
	var way := {}
	for t in level.combat.attack_path():
		way[t] = true
	var most := 0
	var kept := _kept_free("outpost")
	for t in eco.planet.tiles_within(eco.capsule()["tile"], 6):
		if kept.has(t) or eco.site_problem("outpost", t) != "":
			continue
		var hits := 0
		for near in level.combat.reach_of("outpost", t):
			hits += int(way.has(near))
		if hits > most:
			most = hits
			_best = t
	return _best if _best != -1 else suggest("outpost")
