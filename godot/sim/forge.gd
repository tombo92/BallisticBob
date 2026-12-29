class_name Forge
extends RefCounted
## What metal does for a watch post: it is fitted with one of two things, for
## good. Each has a price as well, so a village needs both, or a plan.

const COST := 2  ## metal from the store for one fitting
const FITTINGS := {
	"plate": {"hp": 2.0, "wait": 1.25},
	"twin": {"hp": 0.6, "wait": 0.5},
}


## How long `b` waits between two shots, as a factor.
static func wait(b: Dictionary) -> float:
	return FITTINGS[b["fitting"]]["wait"] if b["fitting"] != "" else 1.0


## Hit points of `b` when nothing is broken.
static func full_hp(b: Dictionary) -> float:
	var fitted: float = FITTINGS[b["fitting"]]["hp"] if b["fitting"] != "" else 1.0
	return Economy.TYPES[b["type"]]["hp"] * fitted * Upgrades.hp(b)


## Why `b` cannot be fitted with anything right now, or "" if it can.
static func problem(eco: Economy, b: Dictionary) -> String:
	if b["type"] != "outpost" or b["state"] != Economy.State.ACTIVE or b["fitting"] != "":
		return "no fitting"
	return "" if eco.stored(Economy.Ware.METAL) >= COST else "no metal"


## Fits `b` with `fitting`; it stays as hurt as it was. Returns "" or the problem.
static func fit(eco: Economy, b: Dictionary, fitting: String) -> String:
	var why := problem(eco, b)
	if why == "":
		var share := Combat.health(b)
		eco.capsule()["stock"][Economy.Ware.METAL] -= COST
		b["fitting"] = fitting
		b["hp"] = full_hp(b) * share
	return why
