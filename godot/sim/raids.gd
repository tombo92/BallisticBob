class_name Raids
extends RefCounted
## Small parties that the Fizzer camps send out on their own, between the waves.
## Each goes for the watch post that is easiest to take. If it falls to them
## they move in: the tower is theirs until a squad wins it back.
##
## Same rules as Economy: fixed tick, no randomness.

const AGAIN := 10.0  ## seconds until they try again when something was in the way
const STEP := 0.25  ## what a step more to a post weighs, in warriors
const CLOSE := 2  ## tiles; raiders this close to the fallen post move in

var every := 0.0  ## seconds between two parties
var size := 0  ## Fizzers in a party, 0: they stay at home
var heavy := 0  ## how many of them wear armour
var gone := 0  ## parties sent so far
var taken := 0  ## watch posts they have taken
var next_at := INF

var _army: Army
var _combat: Combat


func _init(army: Army, combat: Combat, seconds: float) -> void:
	_army = army
	_combat = combat
	every = seconds


## From now on parties have `count` Fizzers, `armoured` of them in armour.
func grow(count: int, armoured: int) -> void:
	size = count
	heavy = armoured
	if size > 0 and next_at == INF:
		next_at = _army.eco.time + every


## Call right after Combat.tick().
func tick() -> void:
	for tower: int in _combat.seized:
		_move_in(tower)
	_combat.seized.clear()
	if size == 0 or _army.eco.time < next_at:
		return
	# One thing at a time: while a wave is here they wait.
	next_at = _army.eco.time + (every if _combat.enemies.is_empty() and _set_out() else AGAIN)


## The next camp in turn that can reach a post sends its party.
func _set_out() -> bool:
	var camps := _army.camps.filter(func(c: Dictionary) -> bool:
		return not c["razed"] and not c.get("stolen", false) and _target(c["tile"]) != -1)
	if camps.is_empty():
		return false
	var camp: Dictionary = camps[gone % camps.size()]
	gone += 1
	var goal := _target(camp["tile"])
	var steps := _combat._steps_to(goal)
	var doors := Array(_army.eco.planet.neighbours[camp["tile"]]).filter(func(t: int) -> bool: return steps.has(t))
	for i in size:
		var big := i < heavy
		_combat.enemies.append({"id": _combat._next_enemy, "tile": doors[i % doors.size()], "next": -1, "step": 0.0,
			"hp": Combat.ENEMY_HP * (Combat.HEAVY["hp"] if big else 1.0), "heavy": big,
			"phase": Combat.Phase.WALKING, "timer": 0.0, "target": -1,
			"raid": camp["id"], "from": camp["tile"], "goal": goal})
		_combat._next_enemy += 1
	return true


## The post with the fewest warriors, and of those the nearest; -1 if no way leads to one.
func _target(from: int) -> int:
	var best := -1
	var least := INF
	for b in _army.eco.buildings:
		if b["type"] != "outpost" or b["state"] != Economy.State.ACTIVE:
			continue
		var steps := _combat._steps_to(b["id"])
		if not steps.has(from) or steps[from] == 0:
			continue
		var cost: float = Garrison.inside(b) + steps[from] * STEP
		if cost < least - 1e-6:
			least = cost
			best = b["id"]
	return best


## Where the danger comes from right now: the landing place, or the camp whose
## party is on its way. While nobody has found that camp, the post they are after.
static func alarm_tile(combat: Combat) -> int:
	var here := combat.enemies
	if here.is_empty() or combat._wave_here():
		return combat.landing_tile
	var from: int = here[0]["home"] if here[0].has("ink") else here[0]["from"]
	var eco := combat.eco
	if eco.sight == null or eco.sight.knows(from):
		return from
	var goal: int = here[0].get("goal", -1)
	return eco.buildings[goal if goal >= 0 and goal < eco.buildings.size() else eco.capsule()["id"]]["tile"]


## The raiders hold the tower that stood on `tile` from now on.
func _move_in(tile: int) -> void:
	var near := _army.eco.planet.tiles_within(tile, CLOSE)
	var party := _combat.enemies.filter(func(e: Dictionary) -> bool: return e.has("raid") and e["tile"] in near)
	if party.is_empty() or _army.eco.tile_use(tile) != "":
		return
	for e: Dictionary in party:
		_combat.enemies.erase(e)
	taken += 1
	var guards := []
	for i in party.size():
		guards.append({"kind": Army.GUARDS[(taken + i) % Army.GUARDS.size()], "hp": Army.HP})
	var id := _army.camps.size()
	_army.camps.append({"id": id, "tile": tile, "guards": guards, "loot": {}, "razed": false, "hit_at": -INF,
		"reload": 0.0, "shot_at": -INF, "shot_to": Vector3.ZERO, "stolen": true})
	_army.eco._occupied[tile] = "camp"
	if _army.eco.blight != null:
		_army.eco.blight.claim(tile, id)


func state_hash() -> int:
	return str([gone, taken, size, snappedf(next_at, 0.01)]).hash()
