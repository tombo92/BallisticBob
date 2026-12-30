class_name Orders
extends RefCounted
## An ordered stage of a house: carriers bring the wares, a builder comes over,
## and only then the time of the upgrade runs (see Upgrades).

## Wares of `w` that the ordered stage still waits for.
static func missing(b: Dictionary, w: int) -> int:
	if not Upgrades.is_ordered(b):
		return 0
	return maxi(0, Upgrades.cost(b["order"]["to"]).get(w, 0) - b["order"]["got"].get(w, 0))


## Whether everything is there and the builder can begin.
static func ready(eco: Economy, b: Dictionary) -> bool:
	var to: int = b["order"]["to"]
	return Upgrades.cost(to).keys().all(func(w: int) -> bool: return missing(b, w) == 0) \
			and not Upgrades.lacks_power(eco, to)


## Orders the next stage of `b`: carriers bring the wares, then a builder comes,
## and only then the time runs. Nothing has to be in the store yet.
static func order(b: Dictionary) -> String:
	var to := Upgrades.next(b)
	if to == 0:
		return "no upgrade"
	b["order"] = {"to": to, "got": {}}
	for w: int in Upgrades.cost(to):
		b["wanted"][w] += Upgrades.cost(to)[w]
	return ""


## Takes the order back: what was delivered or is on its way goes to the store.
static func cancel(eco: Economy, b: Dictionary) -> void:
	if not Upgrades.is_ordered(b):
		return
	var price := Upgrades.cost(b["order"]["to"])
	var coming := {}
	for id in eco.wares:
		var ware: Dictionary = eco.wares[id]
		if ware["dest"] == b["id"] and price.has(ware["type"]):
			ware["dest"] = eco.capsule_id
			coming[ware["type"]] = coming.get(ware["type"], 0) + 1
	for w: int in price:
		b["wanted"][w] = maxi(0, b["wanted"][w] + coming.get(w, 0) - missing(b, w))
		eco.capsule()["stock"][w] += b["order"]["got"].get(w, 0)
	b.erase("order")
	b.erase("first")
	b.erase("builder_called")
	b["builder_here"] = true
	eco.builders = eco.builders.filter(func(one: Dictionary) -> bool: return one["building"] != b["id"])


## The builder has arrived at a house whose wares are all there.
static func begin(b: Dictionary) -> void:
	b["growing"] = true
	b["upgrade_left"] = Upgrades.takes(b["order"]["to"])
	b.erase("order")


## Wares for `b` are fetched before those for others. One house at a time.
static func put_first(eco: Economy, b: Dictionary) -> void:
	var on: bool = not b.get("first", false)
	for other in eco.buildings:
		other.erase("first")
	if on:
		b["first"] = true
