class_name Sight
extends RefCounted
## What the village knows of its planet. All else lies in thick fog: nobody sees
## the ground there, what lives on it or who comes out of it. The land inside
## the border and a little beyond is known, and so is whatever squads, posted
## warriors and patrols (sim/patrols.gd) have walked past. Known once is known
## for good.
##
## Same rules as Economy: fixed tick, no randomness.

const EDGE := 1  ## tiles beyond the border that one still sees
const SQUAD := 2  ## and around a squad or a warrior lying in wait

var changes := 0  ## counts up whenever the fog gives way
var _eco: Economy
var _known := {}  ## tile -> true
var _from := {}  ## who looks round -> the tile he did it from last
var _rims := {}  ## goal -> its answer of rim_towards() while `changes` stays "for"
var _held := {}  ## the land of the border when last looked at


func _init(eco: Economy) -> void:
	_eco = eco


func knows(tile: int) -> bool:
	return _known.has(tile)


## Whether `tile` is known, or the planet has no fog at all.
static func clear(eco: Economy, tile: int) -> bool:
	return eco.sight == null or eco.sight.knows(tile)


## Known part of the planet, 0..1.
func share() -> float:
	return float(_known.size()) / _eco.planet.tile_count()


## Everything within `radius` of `tile` is known from now on.
func look(tile: int, radius: int) -> void:
	var before := _known.size()
	for t in _eco.planet.tiles_within(tile, radius):
		_known[t] = true
	changes += int(_known.size() > before)


func lift_all() -> void:
	look(0, _eco.planet.tile_count())


## Call once all others have moved.
func tick() -> void:
	if _eco.border != null:
		_look_from_the_border()
	if _eco.army == null:
		return
	for squad in _eco.army.squads:
		var path: PackedInt32Array = squad["path"]
		_look_as("s%d" % squad["id"], path[clampi(roundi(squad["pos"]), 0, path.size() - 1)], SQUAD)
	for post in _eco.army.posts:
		_look_as("p%d" % post["id"], post["tile"], SQUAD)


func _look_as(who: String, tile: int, radius: int) -> void:
	if _from.get(who, -1) != tile:
		_from[who] = tile
		look(tile, radius)


func _look_from_the_border() -> void:
	var held := _eco.border.tiles()
	if is_same(held, _held):
		return
	_held = held
	var before := _known.size()
	for t: int in held:
		for n in _eco.planet.tiles_within(t, EDGE):
			_known[n] = true
	changes += int(_known.size() > before)


## Where the unknown begins on the way from the ship to `goal`: as much as the
## village can guess about a place nobody has seen. `goal` itself once it is known.
func rim_towards(goal: int) -> int:
	if knows(goal):
		return goal
	if _rims.get("for", -1) != changes:
		_rims = {"for": changes}
	if not _rims.has(goal):
		_rims[goal] = goal
		for t in _eco.planet.way(_eco.capsule()["tile"], goal):
			if not knows(t):
				_rims[goal] = t
				break
	return _rims[goal]


func state_hash() -> int:
	return str([_known.size(), _known.keys().hash()]).hash()
