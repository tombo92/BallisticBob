class_name WaveGuide
extends Tutorial
## The guide of level 2: where a watch post does the most, that waves can be
## called early, and how to repair. After that the player is on their own.

var _called := false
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
	_called = _called or combat.next_wave > 0
	if combat.next_wave == 0 and posts < 2:
		out["text"] = "Die roten Punkte zeigen, wo die Rauscher laufen. Stell einen Wachposten daneben."
		if posts == 1:
			out["text"] = "Gut! Ein freier Glimmer wird dort Wächter. Ein zweiter Posten daneben, dann schießen beide zugleich."
		out.merge({"id": "post%d" % posts, "type": "outpost", "tile": best_post(), "hand": "tap", "done": false}, true)
	elif not _called and level.count_active("outpost") >= 2 and not _read.has("call"):
		out.merge({"id": "call", "point": "call", "next": true, "done": false,
			"text": "Bist du bereit? Hol die Welle früher, dann bekommst du Material geschenkt."}, true)
	elif combat.enemies.is_empty() and not _read.has("repair") and _hurt() != -1:
		out.merge({"id": "repair", "tile": _hurt(), "hand": "tap", "next": true, "done": false,
			"text": "Hier ist etwas kaputt. Tippe darauf, mit Gestein wird es wieder ganz."}, true)
	return out


func _hurt() -> int:
	for b in level.eco.buildings:
		if b["state"] == Economy.State.ACTIVE and Combat.health(b) < 0.9:
			return b["tile"]
	return -1


## The free tile near the village from which a post reaches most of the
## attackers' way, the nearest one if several do.
func best_post() -> int:
	var eco := level.eco
	var key := "%d:%d:%d" % [eco.buildings.size(), eco.flags.size(), eco.roads.size()]
	if key == _best_key:
		return _best
	_best_key = key
	_best = -1
	var way := {}
	for t in level.combat.attack_path():
		way[t] = true
	var most := 0
	for t in eco.planet.tiles_within(eco.capsule()["tile"], 6):
		if eco.site_problem("outpost", t) != "":
			continue
		var hits := 0
		for near in level.combat.reach_of("outpost", t):
			hits += int(way.has(near))
		if hits > most:
			most = hits
			_best = t
	return _best if _best != -1 else suggest("outpost")
