class_name Porters
extends RefCounted
## Which road each carrier serves. A glimmer keeps its road; it walks over to
## another one only when goods have been waiting there while its own lies
## quiet. So nobody hops about, and no road is forgotten.
##
## Same rules as Economy: fixed tick, no randomness.

const QUIET := 6.0  ## seconds without work before a carrier may leave its road
const WAITED := 4.0  ## seconds goods wait before a quiet carrier comes over
const LONG := 15.0  ## after this even a busy one comes, once its hands are free


static func tick(eco: Economy) -> void:
	if not Crew.manned(eco):
		return
	for walker: Dictionary in eco.porters.duplicate():
		_walk(eco, walker)
	var coming := {}
	for walker: Dictionary in eco.porters:
		coming[walker["road"]] = true
	var served: Array[Dictionary] = []
	var open: Array[Dictionary] = []
	for road in eco.roads:
		if road["gone"]:
			continue
		var c: Dictionary = road["carrier"]
		var waits := eco._waiting_for(road, road["a"]) + eco._waiting_for(road, road["b"]) > 0
		if c.get("manned", false):
			served.append(road)
			c["quiet"] = c.get("quiet", 0.0) + Economy.TICK if c["target"] < 0.0 and not waits else 0.0
		elif not coming.has(road["id"]):
			open.append(road)
			c["waited"] = c.get("waited", 0.0) + Economy.TICK if waits else 0.0
	_balance(eco, served, open)


## As many at work as the player assigned; then one may change its road.
static func _balance(eco: Economy, served: Array[Dictionary], open: Array[Dictionary]) -> void:
	# Who cannot put a load down does not count, or full flags would block all.
	var at_work := eco.porters.size() + served.filter(func(r: Dictionary) -> bool:
		return not r["carrier"].get("stuck", false)).size()
	var limit := Crew.limit(eco, "carrier")
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [-a["carrier"].get("waited", 0.0), a["id"]] < [-b["carrier"].get("waited", 0.0), b["id"]])
	if at_work < limit and not open.is_empty():
		_send(eco, eco.capsule()["flag"], open[0])
		return
	var spare := served.filter(func(r: Dictionary) -> bool: return r["carrier"]["target"] < 0.0)
	if spare.is_empty():
		return
	spare.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [-a["carrier"].get("quiet", 0.0), -a["id"]] < [-b["carrier"].get("quiet", 0.0), -b["id"]])
	var free: Dictionary = spare[0]["carrier"]
	if at_work > limit:
		free["manned"] = false
		return
	var waited: float = open[0]["carrier"].get("waited", 0.0) if not open.is_empty() else 0.0
	if waited >= LONG or (waited >= WAITED and free.get("quiet", 0.0) >= QUIET):
		free["manned"] = false
		_send(eco, spare[0]["a"], open[0])


## A glimmer sets off from the flag `from` to take over `road`.
static func _send(eco: Economy, from: int, road: Dictionary) -> void:
	var route := eco._walk_route(from, road["a"])
	if route.size() < 2:
		_arrive(road)
	else:
		eco.porters.append({"road": road["id"], "route": route, "pos": 0.0})


static func _walk(eco: Economy, walker: Dictionary) -> void:
	var road: Dictionary = eco.roads[walker["road"]]
	var last: float = (walker["route"] as PackedInt32Array).size() - 1
	walker["pos"] = minf(last, walker["pos"] + eco.carrier_speed * eco.vigor * Economy.TICK)
	if road["gone"] or walker["pos"] >= last:
		eco.porters.erase(walker)
		if not road["gone"]:
			_arrive(road)


static func _arrive(road: Dictionary) -> void:
	road["carrier"]["manned"] = true
	road["carrier"]["pos"] = 0.0
	road["carrier"]["quiet"] = 0.0
	road["carrier"]["waited"] = 0.0
