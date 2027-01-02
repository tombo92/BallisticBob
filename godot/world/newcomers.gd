class_name Newcomers
extends RefCounted
## Who comes out of a mushroom house and where they go. When a house is done,
## three step out of the door. Free Glimmers stay beside it and are bored;
## everybody else has a stretch and is off to work. Whoever comes to a feast
## later steps out of the newest house as well, and a free Glimmer who gets a job
## is seen walking there. world/idlers.gd keeps and draws the figures; the
## simulation knows nothing about any of it.

const DOOR := Vector3(-0.1, 0.0, 0.42)  ## of a mushroom house, in model units
const WORK_DOOR := Vector3(0.0, 0.0, 0.5)
const PLACES := [0, 2, 4]  ## in the little ring beside the house
const WIDE := 0.5  ## radius of that ring, in figures
const FAR := 1.35  ## from the middle of the house to the middle of the ring, in model units
const ANGLES := [0.85, -0.85, 1.25, -1.25, 1.7, -1.7]  ## tried for it, off the way to the flag
const CLEAR := 0.05  ## planet radii without bushes, roads and flags round it
const HOUSE_CLEAR := 0.125
const APART := 0.1  ## from the middle of one ring to that of another
const GAP := 0.9  ## seconds from one to the next in the door
const STRETCH := 8.0  ## seconds before those with a job set off
const MOVE_ON := 80.0  ## seconds until the bored look for company on a meadow
const LATE := 1.8  ## seconds a job waits for a free Glimmer who is already in sight
const FORGET := 8.0  ## seconds after which nobody is expected from a feast any more
const MOST_WALKING := 6  ## on the way to work at once
const FAR_WALK := 40  ## tiles

var porches := {}  ## house id -> a hangout as in Idlers, or {} where there is no room

var _idlers: Idlers
var _village: Settlement
var _view: PlanetView
var _eco: Economy
var _homes := {}  ## ids of the houses that are done
var _staffed := {}  ## ids of the buildings somebody works in
var _calls := {}  ## building id -> seconds it has been waiting for somebody to walk there
var _awaited := {}  ## ids of the buildings whose new worker is walking there
var _finished: Array[int] = []  ## houses nobody has come out of yet
var _cap := 0
var _expected := 0  ## so many from a feast have not been seen yet
var _expected_for := 0.0
var _door_free := 0.0  ## when the next one can step out
var _count := 0


func _init(idlers: Idlers, village: Settlement, view: PlanetView) -> void:
	_idlers = idlers
	_village = village
	_view = view
	_eco = view.eco


## Sees what has changed in the village. The `first` time all of it is old.
func look(delta: float, first: bool) -> void:
	var homes := {}
	var staffed := {}
	for b in _eco.buildings:
		if b["state"] != Economy.State.ACTIVE:
			continue
		if b["type"] == "house":
			homes[b["id"]] = true
			if not first and not _homes.has(b["id"]):
				_finished.append(b["id"])
		elif _has_worker(b):
			staffed[b["id"]] = true
			if not first and not _staffed.has(b["id"]):
				_calls[b["id"]] = 0.0
	_homes = homes
	_staffed = staffed
	for id: int in _calls.keys():
		_calls[id] += delta
		if not staffed.has(id):
			_calls.erase(id)
	var people := _eco.people
	_expected_for += delta
	if not first and people.cap < _cap and not homes.is_empty():
		_expected += _cap - people.cap
		_expected_for = 0.0
	_cap = people.cap
	_expected = mini(_expected, people.free) if _expected_for < FORGET else 0


## Whether the new worker of `b` is still on the way.
func awaits(b: Dictionary) -> bool:
	return (_has_worker(b) and not _staffed.has(b["id"])) or _calls.has(b["id"]) \
			or _awaited.has(b["id"])


## `who` is at the end of the way and goes in.
func arrived(who: Dictionary) -> void:
	_awaited.erase(who["goal"])


static func _has_worker(b: Dictionary) -> bool:
	return b["skill"] >= 0.0 and People.JOBS.has(b["type"]) and b["type"] != "outpost"


## For a free Glimmer who appears: the house to step out of, or {} if this is
## nobody new.
func house_for_guest() -> Dictionary:
	if _expected <= 0 or _homes.is_empty():
		return {}
	_expected -= 1
	var houses := _houses()
	for b in houses:
		var spot := porch(b)
		if not spot.is_empty() and PLACES.any(func(place: int) -> bool: return spot["seats"][place] == ""):
			return b
	return houses[0]


## For a free Glimmer who is needed: the building that waits for one, or {}.
func next_call() -> Dictionary:
	if _calls.is_empty():
		return {}
	var id: int = _calls.keys()[0]
	return _eco.buildings[id]


## After the free Glimmers are in order: new houses open their doors, and jobs
## that nobody in sight has taken get somebody from the newest house.
func open_doors() -> void:
	for id in _finished:
		if _eco.buildings[id]["state"] == Economy.State.ACTIVE:
			_move_in(_eco.buildings[id])
	_finished.clear()
	for id: int in _calls.keys():
		if _calls[id] > LATE:
			if not _homes.is_empty():
				_commute(_houses()[0], _eco.buildings[id], true)
			_calls.erase(id)


## Free Glimmers from the meadows get this house: they go in there, and out
## come as many. If they are fewer than three, others come out who have a job.
## Guests of a feast may have been quicker: then there are fewer places.
func _move_in(house: Dictionary) -> void:
	var spot := porch(house)
	var free := [] if spot.is_empty() else _idlers.idlers.keys().filter(func(name: String) -> bool:
		var who: Dictionary = _idlers.idlers[name]
		return who["role"] == "villager" and not who["leaving"] and who["until"] == 0.0 \
				and not who["hangout"].has("porch") and _idlers.can_walk(_idlers.tile_of(who), house["flag"]))
	var places := PLACES.size()
	if not spot.is_empty():
		places = PLACES.filter(func(place: int) -> bool: return spot["seats"][place] == "").size()
	for i in places:
		if i < free.size():
			var old: Dictionary = _idlers.idlers[free[i]]
			_idlers.idlers.erase(free[i])
			_idlers.idlers[_name()] = old
			_idlers.leave(old, house["flag"], door(house))
			_idlers.step_out(free[i], "villager", house)
		elif spot.is_empty():
			_commute(house, _workplace(house, i))
		else:
			var name := _name()
			_idlers.step_out(name, "villager", house)
			_idlers.idlers[name]["until"] = _idlers.now() + STRETCH + i * 1.7


## Somebody steps out of `house` and goes straight to work in `to`, `called` if it is the new worker.
func _commute(house: Dictionary, to: Dictionary, called := false) -> void:
	var walking := _idlers.idlers.values().filter(func(who: Dictionary) -> bool: return who["goal"] != -1).size()
	if walking >= MOST_WALKING or to.is_empty() or not _idlers.can_walk(house["flag"], to["flag"]):
		return
	var name := _name()
	_idlers.step_out(name, "villager", house, false)
	send_to_work(_idlers.idlers[name], to, called)


## `who` sets off for `to`, or for the ship if there is no such place or no way.
## With `called` nobody is seen at work there before.
func send_to_work(who: Dictionary, to: Dictionary, called := false) -> void:
	if called:
		_calls.erase(to["id"])
	if to.is_empty() or not _idlers.can_walk(_idlers.tile_of(who), to["flag"]):
		_idlers.leave(who, _eco.capsule()["flag"], _eco.sites.spot(_eco.capsule()["flag"]))
		return
	_idlers.leave(who, to["flag"], (_village.look_of(to)["home"] * WORK_DOOR).normalized())
	who["goal"] = to["id"]
	if called:
		_awaited[to["id"]] = true


## Where somebody from before the house `beside` may work: the `i`-th nearest place.
func _workplace(beside: Dictionary, i: int) -> Dictionary:
	var from := _eco.sites.spot(beside["tile"])
	var places := _eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["state"] == Economy.State.ACTIVE and _has_worker(b) and b["skill"] >= 1.0)
	places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _eco.sites.spot(a["tile"]).distance_to(from) < _eco.sites.spot(b["tile"]).distance_to(from))
	return {} if places.is_empty() else places[i % places.size()]


## `who` has stretched long enough.
func end_stretch(who: Dictionary) -> void:
	who["until"] = 0.0
	var house: int = who["hangout"].get("porch", -1)
	send_to_work(who, {} if house == -1 else _workplace(_eco.buildings[house], who["seat"] / 2))


## Seconds until the next one can come through the door.
func queue() -> float:
	var now := _idlers.now()
	var wait := maxf(0.0, _door_free - now)
	_door_free = now + wait + GAP
	return wait


func door(house: Dictionary) -> Vector3:
	return (_village.look_of(house)["home"] * DOOR).normalized()


## Houses that are done, the newest first.
func _houses() -> Array:
	var out := _eco.buildings.filter(func(b: Dictionary) -> bool: return _homes.has(b["id"]))
	out.reverse()
	return out


func _name() -> String:
	_count += 1
	return "mover%d" % _count


# --- Beside the house ---------------------------------------------------------------


## The little ring beside `house` where its people are bored, {} if nothing is free there.
func porch(house: Dictionary) -> Dictionary:
	var id: int = house["id"]
	if not porches.has(id):
		porches[id] = {}
		var up := _place(house)
		if up != Vector3.ZERO:
			porches[id] = {"tile": house["flag"], "porch": id, "up": up, "seats": ["", "", "", "", "", ""],
				"places": PLACES, "wide": WIDE, "prank": {}}
			_idlers.make_room()
	return porches[id]


## When something was built: forgets the rings that are in the way now.
## Returns who has lost the place.
func clear_porches() -> Array:
	var out := []
	for id: int in porches.keys():
		var spot: Dictionary = porches[id]
		var house: Dictionary = _eco.buildings[id]
		if spot.is_empty() or house["state"] != Economy.State.ACTIVE or not _is_open(spot["up"], house):
			porches.erase(id)
			out.append_array(spot.get("seats", []).filter(func(name: String) -> bool: return name != ""))
	return out


func _place(house: Dictionary) -> Vector3:
	var home: Transform3D = _village.look_of(house)["home"]
	var second := Vector3.ZERO
	for angle: float in ANGLES:
		var up := (home * (Vector3(sin(angle), 0, cos(angle)) * FAR)).normalized()
		if not _is_open(up, house) or is_near_porch(up):
			continue
		if _view.flora.is_clear(_view.nearest_tile(up), CLEAR, up):
			return up
		if second == Vector3.ZERO:
			second = up  # rather in the bushes than nowhere
	return second


func is_near_porch(up: Vector3) -> bool:
	return porches.values().any(func(spot: Dictionary) -> bool:
		return not spot.is_empty() and (spot["up"] as Vector3).distance_to(up) < APART)


func _is_open(up: Vector3, house: Dictionary) -> bool:
	var tile := _view.nearest_tile(up)
	if not _eco.planet.is_walkable(tile) or (_eco.blight != null and _eco.blight.holds(tile)):
		return false
	return not Array(_eco.planet.tiles_within(tile, 2)).any(func(t: int) -> bool:
		var use := _eco.tile_use(t)
		return use != "" and t != house["tile"] \
				and _eco.sites.spot(t).distance_to(up) < (HOUSE_CLEAR if use == "building" else CLEAR))
