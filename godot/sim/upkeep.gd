class_name Upkeep
extends RefCounted
## What the player can do with a building that already stands: repair it with
## stones from the capsule, or tear it down and get material back.

const REPAIR_STONES := 3  ## stones a repair from (nearly) zero costs
const REPAIR_CALM := 3.0  ## seconds without a hit before a building can be repaired


## What the player gets back for tearing `b` down: half (rounded down) of what
## was built in, and all that still waits for an ordered stage.
static func refund(b: Dictionary) -> Dictionary:
	var back := {}
	var cost: Dictionary = Economy.TYPES[b["type"]]["cost"]
	for w in cost:
		var n: int = b["delivered"][w] if b["state"] == Economy.State.CONSTRUCTION else cost[w]
		if n / 2 > 0:
			back[w] = n / 2
	if Upgrades.is_ordered(b):
		for w: int in b["order"]["got"]:
			back[w] = back.get(w, 0) + b["order"]["got"][w]
	return back


## Tears a building down and puts the refund into the capsule. Returns "" or
## the problem.
static func demolish(eco: Economy, b: Dictionary) -> String:
	if b["id"] == eco.capsule_id or b["state"] == Economy.State.DESTROYED:
		return "cannot demolish"
	var back := refund(b)
	eco.remove(b)
	for w in back:
		eco.capsule()["stock"][w] += back[w]
	return ""


## Stones a repair of `b` costs, 0 if it is unhurt.
static func repair_cost(b: Dictionary) -> int:
	return ceili((1.0 - Combat.health(b)) * REPAIR_STONES - 1e-6)


## Why `b` cannot be repaired right now, or "" if it can.
static func repair_problem(eco: Economy, b: Dictionary) -> String:
	if b["state"] != Economy.State.ACTIVE or repair_cost(b) == 0:
		return "not hurt"
	if eco.time - b["hit_at"] < REPAIR_CALM:
		return "under attack"
	return "" if eco.stored(Economy.Ware.STONE) >= repair_cost(b) else "no stone"


## Makes a hurt building whole again. Returns "" or the problem.
static func repair(eco: Economy, b: Dictionary) -> String:
	var problem := repair_problem(eco, b)
	if problem == "":
		eco.capsule()["stock"][Economy.Ware.STONE] -= repair_cost(b)
		b["hp"] = Forge.full_hp(b)
	return problem


## Whether a builder is on his way to the construction site `b`.
static func builder_coming(eco: Economy, b: Dictionary) -> bool:
	return eco.builders.any(func(w: Dictionary) -> bool: return w["building"] == b["id"])


## Steps of the road that a flag on `tile` would get, 0 if one stands there
## already, -1 if there is no way.
static func way_length(eco: Economy, tile: int) -> int:
	if eco.flags.has(tile) and eco._on_network(tile):
		return 0
	var path := eco.pathways.to_ship(tile)
	if path.is_empty():
		return -1
	var steps := 0
	for part in eco.pathways.missing(path):
		steps += part.size() - 1
	return steps
