class_name Fords
extends RefCounted
## Which river tile a bridge has to span before anybody from the village can walk
## to a place behind the water. Worked out once and again when ground changes.

var _eco: Economy
var _known := {}  ## tile behind the water -> river tiles for a bridge, none: no need
var _for := -1  ## how much ground had changed by then


func _init(eco: Economy) -> void:
	_eco = eco


## Where a bridge has to go before anybody can walk from the ship to `tile`, or -1.
## The first place where one fits, else the first beyond the border, else the nearest.
func to(tile: int) -> int:
	var ground := _eco.bridged.size() + _eco.thaws
	if ground != _for:
		_for = ground
		_known.clear()
	if not _known.has(tile):
		_known[tile] = _find(tile)
	var places: PackedInt32Array = _known[tile]
	var beyond := -1
	for t in places:
		var problem := _eco.site_problem("bridge", t)
		if problem == "":
			return t
		if beyond == -1 and problem == "outside border":
			beyond = t
	return beyond if beyond != -1 or places.is_empty() else places[0]


## The river tiles that touch land on both sides, those near the ship first.
func _find(tile: int) -> PackedInt32Array:
	var planet := _eco.planet
	var home: int = _eco.capsule()["tile"]
	var here := planet.steps_from(home)
	if here.has(tile):
		return PackedInt32Array()
	var there := planet.steps_from(tile)
	var out := []
	for t: int in planet.river:
		if not planet.is_open_river(t) or (_eco.blight != null and _eco.blight.holds(t)):
			continue
		var beside := Array(planet.neighbours[t])
		if beside.any(func(n: int) -> bool: return here.has(n)) and beside.any(func(n: int) -> bool: return there.has(n)):
			out.append(t)
	out.sort_custom(func(a: int, b: int) -> bool:
		var far := planet.centers[a].distance_to(planet.centers[home]) - planet.centers[b].distance_to(planet.centers[home])
		return far < 0.0 if absf(far) > 1e-6 else a < b)
	return PackedInt32Array(out)
