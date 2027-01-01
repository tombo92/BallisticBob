class_name Fords
extends RefCounted
## Which river tile a bridge has to span before anybody from the village can walk
## to a place behind the water. Worked out once and again when ground changes.

var _eco: Economy
var _known := {}  ## tile behind the water -> tile for the bridge, -1: none needed
var _for := -1  ## how much ground had changed by then


func _init(eco: Economy) -> void:
	_eco = eco


## Where a bridge has to go before anybody can walk from the ship to `tile`, or -1.
func to(tile: int) -> int:
	var ground := _eco.bridged.size() + _eco.thaws
	if ground != _for:
		_for = ground
		_known.clear()
	if not _known.has(tile):
		_known[tile] = _find(tile)
	return _known[tile]


## The river tile nearest to the ship that touches land on both sides.
func _find(tile: int) -> int:
	var planet := _eco.planet
	var home: int = _eco.capsule()["tile"]
	var here := planet.steps_from(home)
	if here.has(tile):
		return -1
	var there := planet.steps_from(tile)
	var best := -1
	var near := INF
	for t: int in planet.river:
		if not planet.is_open_river(t) or (_eco.blight != null and _eco.blight.holds(t)):
			continue
		var beside := Array(planet.neighbours[t])
		if not beside.any(func(n: int) -> bool: return here.has(n)) \
				or not beside.any(func(n: int) -> bool: return there.has(n)):
			continue
		var gap := planet.centers[t].distance_to(planet.centers[home])
		if gap < near - 1e-6:
			near = gap
			best = t
	return best
