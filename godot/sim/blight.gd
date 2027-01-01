class_name Blight
extends RefCounted
## Ground the Fizzers have poisoned: round their camps and where they land.
## Nothing can be built on it. Once the Fizzers there are beaten, the Glimmers
## clean it tile by tile, from the village outwards, and stop while one is near.
##
## Same rules as Economy: fixed tick, no randomness.

const RADIUS := 2  ## tiles round a camp
const LANDING_RADIUS := 1  ## and round the place where they land
const CLEAN := 2.5  ## seconds for one tile
const DANGER := 3  ## a Fizzer this close chases the cleaners away
const LANDING := -1
const FALLEN := -2  ## where a watch post was lost
const RIPEN := 120.0  ## seconds until a spot of a lost post becomes a nest
const NESTS := 3  ## so many nests at most send Fizzers along

var cleaning := -1  ## the tile being cleaned, or -1
var _eco: Economy
var _combat: Combat
var _army: Army
var _foul := {}  ## tile -> id of the camp it came from, or LANDING
var _done := 0.0
var _spots := {}  ## tile of a lost post -> seconds it has lain there


func _init(eco: Economy, combat: Combat, army: Army) -> void:
	_eco = eco
	_combat = combat
	_army = army
	if _army != null:
		for camp in _army.camps.filter(func(c: Dictionary) -> bool: return not c.has("ink")):
			_poison(camp["tile"], camp["id"])
	_land()


func holds(tile: int) -> bool:
	return _foul.has(tile)


## All poisoned tiles, as tile -> true or its camp.
func tiles() -> Dictionary:
	return _foul


## The ground where a watch post was lost.
func foul(center: int) -> void:
	_poison(center, FALLEN)
	_spots[center] = 0.0


## The ground round a tower that the Fizzers hold now as camp `id`.
func claim(center: int, id: int) -> void:
	_spots.erase(center)
	_poison(center, id)


## Spots left so long that a nest has grown in them: each adds a Fizzer to
## every attack, out of the spot itself, until its middle is cleaned.
func nests() -> Array:
	return _spots.keys().filter(func(t: int) -> bool: return _spots[t] >= RIPEN - 1e-6).slice(0, NESTS)


func _ripen() -> void:
	for t: int in _spots.keys():
		if _foul.has(t):
			_spots[t] += Economy.TICK
		else:
			_spots.erase(t)


## Every glimmer of the cleaning crew speeds the work; with none it rests.
func tick() -> void:
	_land()
	_ripen()
	var hands := Crew.limit(_eco, "cleaner") if Crew.manned(_eco) else 1
	if cleaning == -1 or not _safe(cleaning):
		cleaning = _next()
		_done = 0.0
	if cleaning == -1 or hands == 0:
		return
	_done += Economy.TICK * _eco.vigor * hands
	if _done >= CLEAN - 1e-6:
		_foul.erase(cleaning)
		cleaning = -1


## The landing place is poisoned as long as Fizzers are there or still to come.
func _land() -> void:
	if _busy_landing() and _foul.get(_combat.landing_tile, LANDING) < 0:  # a camp poisons its own ground
		_poison(_combat.landing_tile, LANDING)


func _busy_landing() -> bool:
	return _combat._wave_here() or _combat.time_to_next_wave() >= 0.0


func _poison(center: int, source: int) -> void:
	_foul[center] = source
	# Round a cold tower the frost does most of it.
	var wide := RADIUS if source >= 0 and not _army.camps[source].has("cold") else LANDING_RADIUS
	for t in _eco.planet.tiles_within(center, wide):
		_foul[t] = source
	# Right at the ship Bob sees to it that nothing takes hold: all roads start there.
	for t in _eco.planet.tiles_within(_eco.capsule()["tile"], 1):
		_foul.erase(t)


func _next() -> int:
	var home: Vector3 = _eco.planet.centers[_eco.capsule()["tile"]]
	var best := -1
	var near := INF
	for t: int in _foul:
		var d := home.distance_to(_eco.planet.centers[t])
		if d < near and _safe(t):
			best = t
			near = d
	return best


## Whether the Glimmers can work on `tile`: whoever poisoned it is beaten and
## no Fizzer is about.
func _safe(tile: int) -> bool:
	if not _foul.has(tile):
		return false
	var source: int = _foul[tile]
	if source == LANDING:
		# A place they have left for another one is cleaned at once.
		if _busy_landing() and tile in _eco.planet.tiles_within(_combat.landing_tile, LANDING_RADIUS):
			return false
	elif source != FALLEN and not _army.camps[source]["razed"]:
		return false
	if _combat.enemies.is_empty():
		return true
	var about := _eco.planet.tiles_within(tile, DANGER)
	return not _combat.enemies.any(func(e: Dictionary) -> bool: return e["tile"] in about)


func state_hash() -> int:
	return str([_foul, cleaning, snappedf(_done, 0.001), _spots.keys()]).hash()
