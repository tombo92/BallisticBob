class_name Porters
extends RefCounted
## The glimmers who carry. Each takes one ware at a time from where it waits
## all the way to where it is needed, over as many roads as that takes. So a
## single one keeps a whole village going, only slowly; more make it quicker.
##
## Same rules as Economy: fixed tick, no randomness.

const WANTED := 25.0  ## a ware somebody waits for counts as waiting so many seconds longer
const FAVOURED := 60.0  ## and the one the player put first
const STEP := 3.0  ## a step to the ware weighs as much as so many seconds of waiting
const REST := 3.0  ## seconds without work before a carrier walks home


static func tick(eco: Economy) -> void:
	if eco.capsule_id < 0:
		return
	_muster(eco)
	for p in eco.porters:
		_walk(eco, p)
	_give_work(eco)


## Whether `p` sits at the ship and waits for work.
static func is_home(eco: Economy, p: Dictionary) -> bool:
	return is_idle(p) and at(p) == eco.capsule()["flag"]


static func is_idle(p: Dictionary) -> bool:
	return p["ware"] == -1 and p["for"] == -1


## Where `p` stands or arrives next.
static func at(p: Dictionary) -> int:
	return p["route"][-1]


## As many as the player assigned; without a crew one per road.
static func _muster(eco: Economy) -> void:
	var many := Crew.limit(eco, "carrier") if Crew.manned(eco) \
			else maxi(1, eco.roads.filter(func(r: Dictionary) -> bool: return not r["gone"]).size())
	while eco.porters.size() < many:
		eco.porters.append({"id": eco.next_porter, "route": PackedInt32Array([eco.capsule()["flag"]]), "pos": 0.0,
			"roads": [], "leg": 0, "ware": -1, "for": -1, "rest": 0.0, "map": -1})
		eco.next_porter += 1
	for i in range(eco.porters.size() - 1, -1, -1):
		if eco.porters.size() <= many:
			return
		if is_idle(eco.porters[i]):  # the others bring home first what they have
			eco.porters.remove_at(i)


# --- Walking ----------------------------------------------------------------------------


static func _walk(eco: Economy, p: Dictionary) -> void:
	var last: float = p["route"].size() - 1
	if p["pos"] < last:
		var road: Dictionary = _road_under(eco, p)
		var pace: float = Roadworks.PACE[Roadworks.level_of(road)] if not road.is_empty() else 1.0
		p["pos"] = minf(last, p["pos"] + eco.carrier_speed * eco.vigor * pace * Economy.TICK)
		if not p["roads"].is_empty() and p["pos"] >= p["roads"][0][0]:
			_pass_flag(eco, p)
	if p["pos"] < p["route"].size() - 1:
		return
	if p["ware"] != -1:
		_arrive(eco, p)
	elif p["for"] != -1:
		_take(eco, p)
	elif at(p) != eco.capsule()["flag"]:
		p["rest"] += Economy.TICK
		if p["rest"] >= REST:
			_go(eco, p, eco.capsule()["flag"])


static func _road_under(eco: Economy, p: Dictionary) -> Dictionary:
	return eco.roads[p["roads"][0][1]] if not p["roads"].is_empty() else {}


## At the end of a road: feet have worn it in, and if the roads or the place
## to go to have changed meanwhile, there is a new way from here.
static func _pass_flag(eco: Economy, p: Dictionary) -> void:
	var done: Array = p["roads"].pop_front()
	if p["ware"] != -1:
		eco.roads[done[1]]["wear"] += 1
	var here: int = p["route"][int(done[0])]
	var goal := _goal(eco, p)
	if p["roads"].is_empty() or not eco.flags.has(here) or (p["map"] == eco.maps and goal == at(p)):
		return
	if not _go(eco, p, goal, here):
		_stop(p, here)


## The flag `p` has to go to.
static func _goal(eco: Economy, p: Dictionary) -> int:
	if p["ware"] != -1:
		return eco.buildings[eco.wares[p["ware"]]["dest"]]["flag"]
	if p["for"] != -1 and eco.wares.has(p["for"]) and eco.wares[p["for"]]["flag"] != -1:
		return eco.wares[p["for"]]["flag"]
	return at(p)


## Sends `p` from `from` (where it stands) to the flag `goal`. False if there is no way.
static func _go(eco: Economy, p: Dictionary, goal: int, from := -1) -> bool:
	from = at(p) if from == -1 else from
	var route := eco._walk_route(from, goal)
	var over := eco._roads_to(from, goal)
	if route.is_empty() and p["ware"] == -1 and p["for"] == -1:
		route = eco.planet.way(from, goal)  # cut off, and nothing to carry: across country
	if route.is_empty():
		return false
	_set_out(p, route, over)
	p["map"] = eco.maps
	return true


static func _set_out(p: Dictionary, route: PackedInt32Array, over: Array) -> void:
	p["route"] = route
	p["roads"] = over
	p["pos"] = 0.0
	p["rest"] = 0.0
	p["leg"] += 1


static func _stop(p: Dictionary, here: int) -> void:
	_set_out(p, PackedInt32Array([here]), [])


# --- Wares ------------------------------------------------------------------------------


## Puts the ware down. If it is not where it belongs, the next best carrier goes on.
static func _arrive(eco: Economy, p: Dictionary) -> void:
	var here := at(p)
	if not eco.flags.has(here):  # the flag is gone: back to the ship with it
		here = eco.capsule()["flag"]
		_stop(p, here)
	elif here != _goal(eco, p) and _go(eco, p, _goal(eco, p)):
		return
	var ware: Dictionary = eco.wares[p["ware"]]
	ware["carried"] = false
	ware["flag"] = here
	ware["since"] = eco.time
	(eco.flags[here] as Array).append(p["ware"])
	p["ware"] = -1


## Picks up what `p` came for and sets off with it.
static func _take(eco: Economy, p: Dictionary) -> void:
	var id: int = p["for"]
	p["for"] = -1
	if not eco.wares.has(id) or eco.wares[id]["flag"] != at(p):
		return
	p["ware"] = id
	if not _go(eco, p, _goal(eco, p)):
		p["ware"] = -1
		return
	(eco.flags[eco.wares[id]["flag"]] as Array).erase(id)
	eco.wares[id]["carried"] = true
	eco.wares[id]["flag"] = -1


## Whoever is free goes for the ware that is most worth it.
static func _give_work(eco: Economy) -> void:
	var free := eco.porters.filter(is_idle)
	if free.is_empty() or eco.wares.is_empty():
		return
	var taken := {}
	for p in eco.porters:
		taken[p["for"]] = true
	var waiting := eco.wares.values().filter(func(w: Dictionary) -> bool:
		return not w["carried"] and not taken.has(w["id"]) \
				and eco._distance(w["flag"], eco.buildings[w["dest"]]["flag"]) != INF)
	while not free.is_empty() and not waiting.is_empty():
		# With more hands than wares the next ware gets the best hand, otherwise the
		# next hand the best ware.
		var few := waiting.size() < free.size()
		var best := -1
		var most := -INF
		for i in free.size() if few else waiting.size():
			var worth := _worth(eco, free[i if few else 0], waiting[0 if few else i])
			if worth > most + 1e-6:
				most = worth
				best = i
		var hand: Dictionary = free.pop_at(best if few and best != -1 else 0) if not few or best != -1 else {}
		var ware: Dictionary = waiting.pop_at(0 if few else best) if few or best != -1 else {}
		if best != -1:
			hand["for"] = ware["id"]
			_go(eco, hand, ware["flag"])


static func _worth(eco: Economy, p: Dictionary, ware: Dictionary) -> float:
	var far := eco._distance(at(p), ware["flag"]) if p["pos"] >= p["route"].size() - 1 else INF
	if far == INF:
		return -INF
	return eco.time - ware.get("since", 0.0) - far * STEP + WANTED * float(ware["dest"] != eco.capsule_id) \
			+ FAVOURED * float(ware["type"] == eco.first_ware)
