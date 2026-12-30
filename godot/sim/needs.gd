class_name Needs
extends RefCounted
## What a settlement needs to live: every so often everybody eats and drinks
## from the store in Bob's ship. Where something is missing all work and walk
## at half speed until it is there again. Nobody dies and no level is lost.

const WARES := [Economy.Ware.WATER, Economy.Ware.FOOD]
const EVERY := 24.0  ## seconds between two meals
const WEAK := 0.5  ## speed of everybody while something is missing
const LOW := 2  ## a store below this asks before the workshops do

var every := EVERY
var missing: Array = []  ## wares of WARES that are missing right now
var next_at := EVERY

var _next_miss := 0.0  ## when the hunger counts again, 0 while everybody is fed

var _eco: Economy


func _init(eco: Economy) -> void:
	_eco = eco
	eco.reserve = {}
	for w in WARES:
		eco.reserve[w] = LOW


func tick() -> void:
	var was_missing := not missing.is_empty()
	if not missing.is_empty():
		missing = missing.filter(func(w: int) -> bool: return not _take(w))
	elif _eco.time >= next_at:
		missing = WARES.filter(func(w: int) -> bool: return not _take(w))
	else:
		return
	_eco.vigor = 1.0 if missing.is_empty() else WEAK
	if missing.is_empty():
		_next_miss = 0.0
	elif _eco.people != null and _eco.time >= _next_miss:
		# The first call only starts the clock: a late meal is no reason to leave.
		if _next_miss > 0.0:
			_eco.people.starve()
		_next_miss = _eco.time + every
	if missing.is_empty():
		next_at = _eco.time + every
		if _eco.people != null:
			_eco.people.grow(not was_missing)


## Seconds until `ware` runs out if nothing new comes in.
func lasts(ware: int) -> float:
	if ware in missing:
		return 0.0
	return maxf(0.0, next_at - _eco.time) + _eco.stored(ware) * every


func _take(ware: int) -> bool:
	# Without food in the store, fresh mushrooms fill the bowls. Dried ones are timber.
	if ware == Economy.Ware.FOOD and _eco.stored(ware) < 1:
		ware = Economy.Ware.LOG
	if _eco.stored(ware) < 1:
		return false
	_eco.capsule()["stock"][ware] -= 1
	return true
