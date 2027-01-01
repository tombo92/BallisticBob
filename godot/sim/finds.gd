class_name Finds
extends RefCounted
## What the quake left of the first village: ruins spread over the planet.
## Whoever brings a ruin inside the border (with watch posts) recovers what
## lies in it, and hears a piece of what happened.
##
## Same rules as Economy: fixed tick, no randomness.

var eco: Economy
var spots: Array[Dictionary] = []  ## {tile, loot, text, found}


func _init(economy: Economy, data: Array) -> void:
	eco = economy
	for spec: Dictionary in data:
		var loot := {}
		for key: String in spec.get("loot", {}):
			loot[Level.WARE_KEYS[key]] = int(spec["loot"][key])
		var tile := _site(int(spec.get("far", 9)), spec.get("valley", false))
		spots.append({"tile": tile, "loot": loot, "text": spec["text"], "found": false})


## A free tile about `far` steps from the ship, as far from other ruins and camps as possible.
## With `valley` it lies on a valley floor, at whatever distance there is one.
func _site(far: int, valley := false) -> int:
	var home: int = eco.capsule()["tile"]
	var taken := spots.map(func(s: Dictionary) -> int: return s["tile"])
	for t in eco.planet.centers.size():
		if eco.tile_use(t) == "camp":
			taken.append(t)
	var best := home
	var room := -1.0
	var reaches: Array = [far, far - 1, far + 1, far - 2]
	if valley:
		reaches.append_array([far + 2, far - 3, far + 3, far + 4, far + 5])
	for reach: int in reaches:
		var inner := eco.planet.tiles_within(home, reach - 1)
		for t in eco.planet.tiles_within(home, reach):
			if t in inner or t in taken or not eco.planet.is_buildable(t) or eco.tile_use(t) != "" \
					or (valley and not eco.planet.fertile.has(t)):
				continue
			var gap := 4.0
			for other: int in taken:
				gap = minf(gap, eco.planet.centers[t].distance_to(eco.planet.centers[other]))
			if gap > room + 1e-6:
				room = gap
				best = t
		if room >= 0.0:
			break
	return best


func found() -> int:
	return spots.filter(func(s: Dictionary) -> bool: return s["found"]).size()


## The tile of the ruin closest to `from` that is still to be found, or -1.
func nearest(from: int) -> int:
	var best := -1
	var near := INF
	for spot in spots:
		var gap := eco.planet.centers[spot["tile"]].distance_to(eco.planet.centers[from])
		if not spot["found"] and gap < near:
			near = gap
			best = spot["tile"]
	return best


func tick() -> void:
	if eco.border == null:
		return
	for spot in spots:
		if not spot["found"] and eco.border.holds(spot["tile"]):
			spot["found"] = true
			for w: int in spot["loot"]:
				eco.capsule()["stock"][w] += spot["loot"][w]
