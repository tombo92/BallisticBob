class_name Craft
extends RefCounted
## What the glimmers can do: who works in a building, which houses nobody has
## seen being built yet, and how much quicker they get.

const PRACTICE := 0.2  ## how much faster each building of a kind goes up than the one before
const MASTERY := 5  ## buildings of a kind after which nobody gets faster any more
const HOLD := 0.8  ## how far a house gets while nobody knows its machine


## Somebody who knows the job works in `b`, or it needs nobody.
static func is_manned(eco: Economy, b: Dictionary) -> bool:
	# A gardener is out in the woods anyway. Without him a cold moon would run out of fuel for good.
	if eco.frost != null and not b["type"] in ["outpost", "grower"] and not eco.frost.warm(b["tile"]):
		return false  # too cold to work
	if eco.garrison != null and b["type"] == "outpost":
		return Garrison.inside(b) > 0
	return eco.people == null or not People.JOBS.has(b["type"]) or b["skill"] >= 1.0 or People.runs_itself(b)


## Nobody here has built a `type` yet: Bob shows how it is done.
static func is_lesson(eco: Economy, type: String) -> bool:
	return not eco.known.has(type)


## How fast a `type` goes up by now: the more of them, the quicker.
static func practice(eco: Economy, type: String) -> float:
	return 1.0 + PRACTICE * mini(eco.known.get(type, 0), MASTERY)


## The store is full of what `b` makes and nobody else asks for it.
static func is_idle(eco: Economy, b: Dictionary) -> bool:
	var type: int = Economy.TYPES[b["type"]]["output"]
	return eco._in_store(type) >= Upgrades.store_room(eco, type) and eco._consumer_for(type, b["flag"]) == -1
