class_name Upgrades
extends RefCounted
## A workshop can be upgraded once, in one of two directions, and stays so.
## Watch posts have their fittings instead, see Forge.

const ALL := {
	"swift": {"name": "Swift", "text": "Works 40% faster, but only half as tough", "work": 1.4, "hp": 0.5},
	"sturdy": {"name": "Sturdy", "text": "Twice as tough, but only 10% faster", "work": 1.1, "hp": 2.0},
}
const COST := {Economy.Ware.PLANK: 2, Economy.Ware.STONE: 2}


## Whether `b` offers the choice at all.
static func offers(b: Dictionary) -> bool:
	return b["state"] == Economy.State.ACTIVE and b.get("upgrade", "") == "" \
			and Economy.TYPES[b["type"]]["output"] != -1


## Why `b` cannot be upgraded right now, or "" if it can.
static func problem(eco: Economy, b: Dictionary) -> String:
	if not offers(b):
		return "no upgrade"
	return "" if COST.keys().all(func(w: int) -> bool: return eco.stored(w) >= COST[w]) else "no material"


static func apply(eco: Economy, b: Dictionary, id: String) -> String:
	var why := problem(eco, b)
	if why != "":
		return why
	for w: int in COST:
		eco.capsule()["stock"][w] -= COST[w]
	b["upgrade"] = id
	b["hp"] *= ALL[id]["hp"]
	return ""


static func work(b: Dictionary) -> float:
	return ALL[b["upgrade"]]["work"] if b.get("upgrade", "") != "" else 1.0


static func hp(b: Dictionary) -> float:
	return ALL[b["upgrade"]]["hp"] if b.get("upgrade", "") != "" else 1.0
