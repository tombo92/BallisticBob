class_name Upgrades
extends RefCounted
## A workshop grows in two stages after it is built, and each takes its time:
## stage 2 in one of two directions (the drying racks become an oven instead),
## stage 3 makes a master workshop of it. It keeps working meanwhile.
## Watch posts have their fittings instead, see Forge.

const ALL := {
	"swift": {"name": "Swift", "text": "Works 40% faster, but only half as tough", "work": 1.4, "hp": 0.5},
	"sturdy": {"name": "Sturdy", "text": "Twice as tough, but only 10% faster", "work": 1.1, "hp": 2.0},
	"oven": {"name": "Drying oven", "text": "Electric heat instead of sun: dries twice as fast", "work": 2.0, "hp": 1.0},
	"master": {"name": "Master workshop", "text": "Another 30% faster and a bit tougher", "work": 1.3, "hp": 1.25},
}
const COST := {Economy.Ware.PLANK: 2, Economy.Ware.STONE: 2}
const OVEN_COST := {Economy.Ware.PLANK: 2, Economy.Ware.STONE: 2, Economy.Ware.METAL: 2}
const MASTER_COST := {Economy.Ware.PLANK: 4, Economy.Ware.STONE: 4, Economy.Ware.METAL: 3}
const MORE_INPUT := 2  ## wares more that a stage holds in the house
const TAKES := 60.0  ## seconds for stage 2
const MASTER_TAKES := 180.0  ## and for stage 3


## The directions `b` can take next, empty if none.
static func options(b: Dictionary) -> Array:
	if b["state"] != Economy.State.ACTIVE or b.get("upgrading", "") != "" \
			or Economy.TYPES[b["type"]]["output"] == -1 or b.get("master", false):
		return []
	if b.get("upgrade", "") != "":
		return ["master"]
	return ["oven"] if b["type"] == "dryer" else ["swift", "sturdy"]


## Whether `b` offers a next stage at all.
static func offers(b: Dictionary) -> bool:
	return not options(b).is_empty()


static func cost(id: String) -> Dictionary:
	if id == "oven":
		return OVEN_COST
	return MASTER_COST if id == "master" else COST


static func takes(id: String) -> float:
	return MASTER_TAKES if id == "master" else TAKES


## Why `b` cannot start `id` right now, or "" if it can.
static func problem(eco: Economy, b: Dictionary, id: String) -> String:
	if not id in options(b):
		return "no upgrade"
	var price := cost(id)
	if price.keys().all(func(w: int) -> bool: return eco.stored(w) >= price[w]):
		return ""
	return "no metal yet" if lacks_metal(eco, id) else "no material"


## `id` wants metal, and the village has not learned to win it.
static func lacks_metal(eco: Economy, id: String) -> bool:
	return cost(id).has(Economy.Ware.METAL) and eco.stored(Economy.Ware.METAL) < cost(id)[Economy.Ware.METAL] \
			and not eco.known.has("smelter")


## Pays for `id` and starts the work.
static func apply(eco: Economy, b: Dictionary, id: String) -> String:
	var why := problem(eco, b, id)
	if why != "":
		return why
	for w: int in cost(id):
		eco.capsule()["stock"][w] -= cost(id)[w]
	b["upgrading"] = id
	b["upgrade_left"] = takes(id)
	return ""


## `seconds` of work on the next stage have passed.
static func advance(b: Dictionary, seconds: float) -> void:
	var id: String = b.get("upgrading", "")
	if id == "" or b["state"] != Economy.State.ACTIVE:
		return
	b["upgrade_left"] -= seconds
	if b["upgrade_left"] > 1e-6:
		return
	b["upgrading"] = ""
	b["hp"] *= ALL[id]["hp"]
	if id == "master":
		b["master"] = true
	else:
		b["upgrade"] = id
	if Economy.TYPES[b["type"]]["input"] != -1:
		b["wanted"][Economy.TYPES[b["type"]]["input"]] += MORE_INPUT


## How many stages have been added to `b`.
static func stages(b: Dictionary) -> int:
	return int(b.get("upgrade", "") != "") + int(b.get("master", false))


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
			room += stages(b) * more_room(ware)
	return room


static func work(b: Dictionary) -> float:
	var one: float = ALL[b["upgrade"]]["work"] if b.get("upgrade", "") != "" else 1.0
	return one * (ALL["master"]["work"] if b.get("master", false) else 1.0)


static func hp(b: Dictionary) -> float:
	var one: float = ALL[b["upgrade"]]["hp"] if b.get("upgrade", "") != "" else 1.0
	return one * (ALL["master"]["hp"] if b.get("master", false) else 1.0)
