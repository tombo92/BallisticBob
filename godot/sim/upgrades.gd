class_name Upgrades
extends RefCounted
## A workshop or watch post grows through four stages, one for each age of the
## village: built, craft, metal and power. An age is opened for every house by
## solving its puzzle (see Puzzles.stage_lock); each house is then grown for
## itself and rests meanwhile.

const TOP := 4
## Stage -> what it brings, costs and how long it takes. `work` and `hp` are
## those of the whole stage, not an addition.
const STAGES := {
	2: {"name": "Craft age", "work": 1.3, "hp": 1.25, "takes": 30.0,
		"cost": {Economy.Ware.PLANK: 2, Economy.Ware.STONE: 2}},
	3: {"name": "Metal age", "work": 1.7, "hp": 1.5, "takes": 75.0,
		"cost": {Economy.Ware.PLANK: 3, Economy.Ware.STONE: 3, Economy.Ware.METAL: 2}},
	4: {"name": "Power age", "work": 2.2, "hp": 2.0, "takes": 150.0,
		"cost": {Economy.Ware.PLANK: 4, Economy.Ware.STONE: 4, Economy.Ware.METAL: 4}},
}
const MORE_INPUT := 2  ## wares more that a stage holds in the house


static func stage(b: Dictionary) -> int:
	return int(b.get("stage", 1))


## The age the village has reached: that of its most advanced house.
static func age(eco: Economy) -> int:
	var best := 1
	for b in eco.buildings:
		if b["state"] != Economy.State.DESTROYED:
			best = maxi(best, stage(b))
	return best


## Whether `b` is of a kind that grows at all.
static func grows(b: Dictionary) -> bool:
	return b["type"] in ["outpost", "house"] or Economy.TYPES[b["type"]]["output"] != -1


static func is_growing(b: Dictionary) -> bool:
	return b.get("growing", false)


## The stage `b` can grow to now, or 0 if none.
static func next(b: Dictionary) -> int:
	if b["state"] != Economy.State.ACTIVE or is_growing(b) or not grows(b) or stage(b) >= TOP:
		return 0
	return stage(b) + 1


static func cost(to: int) -> Dictionary:
	return STAGES[to]["cost"]


static func takes(to: int) -> float:
	return STAGES[to]["takes"]


## Why `b` cannot grow right now, or "" if it can.
static func problem(eco: Economy, b: Dictionary) -> String:
	var to := next(b)
	if to == 0:
		return "no upgrade"
	if lacks_metal(eco, to):
		return "no metal yet"
	if lacks_power(eco, to):
		return "no power yet"
	var price := cost(to)
	if price.keys().all(func(w: int) -> bool: return eco.stored(w) >= price[w]):
		return ""
	return "no material"


## Stage `to` wants metal, and the village has not learned to win it.
static func lacks_metal(eco: Economy, to: int) -> bool:
	var price := cost(to)
	return price.has(Economy.Ware.METAL) and eco.stored(Economy.Ware.METAL) < price[Economy.Ware.METAL] \
			and not eco.known.has("smelter")


## The last stage runs on electricity: a reactor has to burn.
static func lacks_power(eco: Economy, to: int) -> bool:
	return to == TOP and not eco.powered


## Pays for the next stage of `b` and starts the work.
static func apply(eco: Economy, b: Dictionary) -> String:
	var why := problem(eco, b)
	if why != "":
		return why
	var to := next(b)
	for w: int in cost(to):
		eco.capsule()["stock"][w] -= cost(to)[w]
	b["growing"] = true
	b["upgrade_left"] = takes(to)
	return ""


## `seconds` of work on the next stage have passed.
static func advance(b: Dictionary, seconds: float) -> void:
	if not is_growing(b) or b["state"] != Economy.State.ACTIVE:
		return
	b["upgrade_left"] -= seconds
	if b["upgrade_left"] > 1e-6:
		return
	var old := hp(b)
	b["growing"] = false
	b["stage"] = stage(b) + 1
	b["hp"] *= hp(b) / old
	if Economy.TYPES[b["type"]]["input"] != -1:
		b["wanted"][Economy.TYPES[b["type"]]["input"]] += MORE_INPUT


## How many stages have been added to `b`.
static func added(b: Dictionary) -> int:
	return stage(b) - 1


## What one stage of a workshop adds to the store for its ware.
static func more_room(ware: int) -> int:
	@warning_ignore("integer_division")
	return maxi(2, int(Economy.FULL[ware]) / 4)


## What the village stores of `ware` before its makers rest: every stage of a
## workshop that makes it adds room.
static func store_room(eco: Economy, ware: int) -> int:
	var room: int = Economy.FULL[ware]
	for b in eco.buildings:
		if b["state"] == Economy.State.ACTIVE and Economy.TYPES[b["type"]]["output"] == ware:
			room += added(b) * more_room(ware)
	return room


static func work(b: Dictionary) -> float:
	return STAGES[stage(b)]["work"] if stage(b) > 1 else 1.0


static func hp(b: Dictionary) -> float:
	return STAGES[stage(b)]["hp"] if stage(b) > 1 else 1.0
