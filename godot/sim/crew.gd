class_name Crew
extends RefCounted
## The glimmers who carry and build. The player decides how many do which: only
## so many roads can be walked at once, and only so many sites have a builder.
## A level without a "crew" (and every test settlement) has no limit.

const ROLES := ["carrier", "builder", "cleaner"]
const FEWEST := {"carrier": 1, "builder": 1, "cleaner": 0}
const ENDLESS := 1 << 30


static func manned(eco: Economy) -> bool:
	return eco.people != null and not eco.people.crew.is_empty()


static func limit(eco: Economy, role: String) -> int:
	return eco.people.crew[role] if manned(eco) else ENDLESS


## How many of `role` have something to do right now.
static func busy(eco: Economy, role: String) -> int:
	if role == "carrier":
		return eco.roads.filter(func(r: Dictionary) -> bool:
			return not r["gone"] and r["carrier"]["target"] >= 0.0 and not r["carrier"].get("stuck", false)).size()
	if role == "cleaner":
		return limit(eco, role) if eco.blight != null and eco.blight.cleaning != -1 else 0
	return eco.builders.size() + eco.buildings.filter(func(b: Dictionary) -> bool:
		if b["state"] == Economy.State.CONSTRUCTION:
			return b["builder_here"]
		return Upgrades.is_growing(b) or (b.get("builder_called", false) and b["builder_here"])).size()


## Moves a free glimmer into `role` (+1) or sends one back (-1).
static func assign(eco: Economy, role: String, delta: int) -> bool:
	var people := eco.people
	if not manned(eco) or (delta > 0 and people.free < delta) or people.crew[role] + delta < FEWEST[role]:
		return false
	people.crew[role] += delta
	people.hand_over(delta)
	return true
