class_name Idlers
extends RefCounted
## Glimmers without work: the free ones, and builders, cleaners and carriers
## nobody needs right now. They walk to a free meadow near the ship, sit
## about in a ring and are bored, until somebody has an idea (world/pranks.gd).
## As soon as there is work, they are off. Those who are new come out of a
## mushroom house (world/newcomers.gd). Only to be looked at: the simulation
## does not know where they are.

const MOST := 18  ## in sight at most; there are phones out there
const MOST_CARRIERS := 6
const WALKERS := 10  ## out for a walk, where nobody is counted
const PLACES := [0, 2, 4, 1, 3, 5]  ## the order in which a ring fills up
const WIDE := 0.7  ## radius of a ring, in figures
const ROOM := 0.085  ## planet radii round its middle that have to be clear of bushes and stones
const SHIP_ROOM := 0.22  ## and how far they keep from the ship, houses and roads
const HOUSE_ROOM := 0.14
const ROAD_ROOM := 0.075
const APART := 0.25  ## from one ring to the next
const RINGS := 4  ## tiles from the ship
const LOOK_ROUND := 0.4  ## seconds between two looks at what has changed
const BESIDE := 0.15  ## so far beside the screen nobody is drawn any more
const PACE := 0.055  ## planet radii per second
const HURRY := 2.0  ## so much faster when work calls
const SURE := 1.0  ## seconds a change has to last before anybody gets up
const SOONEST := 12.0  ## seconds between two ideas in one ring
const SOFT := 9.0  ## how quickly they follow where they should be

var hangouts: Array[Dictionary] = []  ## {tile, up, seats, rest, prank, round}
var idlers := {}  ## name -> {job, own, hangout, seat, path, along, leaving, size, at, face ...}
var newcomers: Newcomers

var _village: Settlement
var _view: PlanetView
var _eco: Economy
var _clock := 0.0
var _counts := {}  ## role -> [how many are idle, how many it looks like now, seconds since]
var _layout := []
var _started := false
var _wait := 0.0  ## seconds until the next look
var _sides: Array[Plane] = []  ## of the picture, they point out


func _init(village: Settlement, view: PlanetView) -> void:
	_village = village
	_view = view
	_eco = view.eco
	newcomers = Newcomers.new(self, village, view)
	for name in ["puffball", "board", "broom"]:
		village.crowd.add_kind(name, Pranks.mesh(name), Materials.shaded("solid"), true, false)


## Of `free` villagers so many go for a walk; the others sit about.
static func walkers(eco: Economy) -> int:
	@warning_ignore("integer_division")
	return WALKERS if eco.people == null else mini(4, eco.people.free / 4)


## Role -> how many of them have nothing to do right now.
static func idle(eco: Economy) -> Dictionary:
	var out := {"builder": 0, "cleaner": 0, "villager": eco.people.free - walkers(eco), "carrier": 0}
	if Crew.manned(eco):
		for role in ["builder", "cleaner"]:
			out[role] = maxi(0, Crew.limit(eco, role) - Crew.busy(eco, role))
		var carrying := eco.porters.filter(func(p: Dictionary) -> bool: return not Porters.is_home(eco, p)).size()
		out["carrier"] = clampi(Crew.limit(eco, "carrier") - carrying, 0, MOST_CARRIERS)
	return out


## `at_once`: whoever is idle now has been sitting there for a while.
func show_all(delta: float, at_once: bool, eye: Vector3) -> void:
	if _view.paused:
		delta = 0.0
	_clock += delta
	_wait -= delta
	if _wait <= 0.0 or not _started:
		_find_places()
		_call(LOOK_ROUND - minf(0.0, _wait), at_once and not _started)
		_wait = LOOK_ROUND
		_started = true
	var alarm := _view.level != null and not _view.level.combat.enemies.is_empty()
	_sides = _view.sides()
	for spot in hangouts:
		_have_ideas(spot, delta, alarm)
	for name: String in idlers.keys():
		_move(name, delta, alarm, eye)


# --- Who ----------------------------------------------------------------------------


func _call(delta: float, at_once: bool) -> void:
	newcomers.look(delta, not _started)
	var now := idle(_eco)
	@warning_ignore("integer_division")
	var most := MOST if Stage.quality < 2 else MOST / 2  # a slow phone shows half of them
	var wanted := {}
	for role: String in now:
		var known: Array = _counts.get_or_add(role, [now[role] if at_once else 0, now[role], 0.0])
		known[2] = known[2] + delta if known[1] == now[role] else 0.0
		known[1] = now[role]
		if known[2] >= SURE:
			known[0] = now[role]
		for i in known[0]:
			if wanted.size() < most:
				wanted[role + str(i)] = role
	for name: String in idlers:
		var who: Dictionary = idlers[name]
		if who["leaving"]:
			continue
		if who["until"] > 0.0:
			if _clock > who["until"] or who["hangout"].is_empty():
				newcomers.end_stretch(who)
		elif not wanted.has(name):
			var to := newcomers.next_call() if who["role"] == "villager" else {}
			newcomers.send_to_work(who, to, not to.is_empty())
		elif who["hangout"].is_empty():
			newcomers.send_to_work(who, {})
		elif who["hangout"].has("porch") and who["path"].is_empty() and _clock - who["since"] > Newcomers.MOVE_ON:
			if not _move_on(name, who):
				who["since"] = _clock
	for name: String in wanted:
		if not idlers.has(name):
			var house := newcomers.house_for_guest() if wanted[name] == "villager" and not at_once else {}
			if house.is_empty():
				_invite(name, wanted[name], at_once)
			else:
				step_out(name, wanted[name], house)
	newcomers.open_doors()


func _somebody(name: String, role: String, at_once := false) -> Dictionary:
	var number := int(name)
	return {
		"job": "gardener" if role == "cleaner" else ("villager%d" % (number % 3) if role == "villager" else role),
		"role": role, "own": number + 20.0 * ["builder", "cleaner", "villager", "carrier"].find(role) + 0.3,
		"hangout": {}, "seat": -1, "path": PackedVector3Array(), "along": 0.0, "leaving": false,
		"size": 1.0 if at_once else 0.0, "at": Vector3.ZERO, "face": 0.0, "new": true,
		"stood": Vector3.INF, "looked": 0.0, "frame": Transform3D.IDENTITY,  # where it was drawn last
		"wait": 0.0, "since": 0.0, "until": 0.0, "goal": -1,  # see Newcomers
		"here": Vector3.INF,  # the last place on the way
	}


## Somebody comes out of `house`, to be bored beside it if there is room, or
## else on a meadow. Without `to_stay` the caller says where to go.
func step_out(name: String, role: String, house: Dictionary, to_stay := true) -> void:
	var who := _somebody(name, role)
	who["wait"] = newcomers.queue()
	who["door"] = newcomers.door(house)
	who["tile"] = house["flag"]
	if to_stay:
		var spot := newcomers.porch(house)
		if not spot.is_empty():
			_seat(name, who, [spot])
		if who["hangout"].is_empty():
			_seat(name, who, hangouts)
		if who["hangout"].is_empty():
			return  # no room
		if who["hangout"].has("porch"):
			who["path"] = PackedVector3Array([who["door"], spot["up"]])
		else:
			who["path"] = _path(house["flag"], who["hangout"]["tile"], who["hangout"]["up"])
			who["path"].insert(0, who["door"])
	idlers[name] = who


func _invite(name: String, role: String, at_once: bool) -> void:
	var who := _somebody(name, role, at_once)
	_seat(name, who, hangouts)
	if who["hangout"].is_empty():
		return  # no room
	idlers[name] = who
	if not at_once:
		who["path"] = _path(_eco.capsule()["flag"], who["hangout"]["tile"], who["hangout"]["up"])


func _seat(name: String, who: Dictionary, spots: Array) -> void:
	who["stood"] = Vector3.INF
	who["since"] = _clock
	for spot: Dictionary in spots:
		for place: int in spot.get("places", PLACES):
			if spot["seats"][place] == "":
				spot["seats"][place] = name
				who["hangout"] = spot
				who["seat"] = place
				return


## `who` gets up and is gone after reaching `goal`, near `tile`.
func leave(who: Dictionary, tile: int, goal: Vector3) -> void:
	who["leaving"] = true
	_set_off(who, tile, goal)
	if not who["hangout"].is_empty():
		who["hangout"]["seats"][who["seat"]] = ""


## The tile from which `who` sets off.
func tile_of(who: Dictionary) -> int:
	return who["hangout"].get("tile", who.get("tile", _eco.capsule()["flag"]))


func can_walk(from: int, to: int) -> bool:
	return _reach(to, Newcomers.FAR_WALK).has(from)


func now() -> float:
	return _clock


## From where `who` is now, in the seat, on the way or still in the house.
func _set_off(who: Dictionary, tile: int, goal: Vector3) -> void:
	var from := tile_of(who)
	var start: Vector3 = who["here"]
	if not who["hangout"].is_empty() and who["path"].is_empty():
		start = _place(who["hangout"], who["at"], 0.0).origin.normalized()
	elif start != Vector3.INF:
		var near := _view.nearest_tile(start)
		if can_walk(near, tile):
			from = near
	elif who.has("door"):
		start = who["door"]
	var path := _path(from, tile, goal)
	if start != Vector3.INF:
		path.insert(0, start)
	who["path"] = path
	who["along"] = 0.0


## From one ring to a meadow. False if none has room: then nothing changes.
func _move_on(name: String, who: Dictionary) -> bool:
	var moved := who.duplicate()
	moved["hangout"] = {}
	_seat(name, moved, hangouts)
	if moved["hangout"].is_empty():
		return false
	_set_off(who, moved["hangout"]["tile"], moved["hangout"]["up"])
	who["hangout"]["seats"][who["seat"]] = ""
	for key in ["hangout", "seat", "stood", "since"]:
		who[key] = moved[key]
	return true


# --- Where --------------------------------------------------------------------------


## Looks for meadows again when something was built, and gives up those that are
## needed. Whoever sat there moves on.
func _find_places() -> void:
	var foul := _eco.blight.tiles().size() if _eco.blight != null else 0
	var layout := [_eco.buildings.size(), _eco.flags.size(), _eco.roads.size(), _eco.sites.changes, foul,
		_eco.planet.frozen.size(), _eco.buildings.filter(func(b: Dictionary) -> bool:
			return b["state"] == Economy.State.DESTROYED).size()]
	if layout == _layout:
		return
	_layout = layout
	var reached := _reach(_eco.capsule()["flag"])
	var homeless := newcomers.clear_porches()
	for spot in hangouts.duplicate():
		if not _is_free(spot["tile"], reached):
			homeless.append_array(spot["seats"].filter(func(name: String) -> bool: return name != ""))
			hangouts.erase(spot)
	var tiles := Array(_eco.planet.tiles_within(_eco.capsule()["tile"], RINGS)).filter(func(t: int) -> bool:
		return _eco.planet.is_buildable(t) and _is_free(t, reached))
	# Rather a little further away than in the bushes.
	var open := tiles.filter(func(t: int) -> bool: return _view.flora.is_clear(t, ROOM))
	@warning_ignore("integer_division")
	var enough := MOST / PLACES.size()
	for t: int in open + tiles:
		if hangouts.size() >= enough:
			break
		if not hangouts.any(func(spot: Dictionary) -> bool:
			return (spot["up"] as Vector3).distance_to(_eco.planet.centers[t]) < APART):
			hangouts.append({"tile": t, "up": _eco.planet.centers[t], "seats": ["", "", "", "", "", ""],
				"rest": SOONEST * (0.4 + 0.6 * (t % 5) / 5.0), "prank": {}, "round": 0})
	for name: String in homeless:
		if not _move_on(name, idlers[name]):
			idlers[name]["hangout"] = {}


## Somebody has a ring beside a house now: who sat too near finds another meadow.
func make_room() -> void:
	_layout = []


func _is_free(tile: int, reached: Dictionary) -> bool:
	if not reached.has(tile) or _eco.tile_use(tile) != "" or tile == Campfire.tile_by(_eco) \
			or (_eco.blight != null and _eco.blight.holds(tile)):
		return false
	var middle := _eco.planet.centers[tile]
	if middle.distance_to(_eco.sites.spot(_eco.capsule()["tile"])) < SHIP_ROOM or newcomers.is_near_porch(middle):
		return false
	return not Array(_eco.planet.tiles_within(tile, 2)).any(func(t: int) -> bool:
		var use := _eco.tile_use(t)
		return use != "" and _eco.sites.spot(t).distance_to(middle) < (HOUSE_ROOM if use == "building" else ROAD_ROOM))


## Tile -> the one before it, for all that can be walked to from `from`
## without going through a house.
func _reach(from: int, steps := RINGS * 3) -> Dictionary:
	var before := {from: -1}
	var ring := [from]
	for _step in steps:
		var next := []
		for t: int in ring:
			for n in _eco.planet.neighbours[t]:
				if not before.has(n) and _eco.planet.is_walkable(n) and _eco.tile_use(n) != "building":
					before[n] = t
					next.append(n)
		ring = next
	return before


## The way from tile to tile, and at last to `goal`.
func _path(from: int, to: int, goal: Vector3) -> PackedVector3Array:
	var before := _reach(to, Newcomers.FAR_WALK)
	var out := PackedVector3Array()
	var at: int = from if before.has(from) else -1
	while at != -1 and at != to:
		out.append(_eco.sites.spot(at))
		at = before[at]
	if out.is_empty():
		out.append(_eco.sites.spot(from))
	out.append(goal)
	return out


# --- What ---------------------------------------------------------------------------


func _have_ideas(spot: Dictionary, delta: float, alarm: bool) -> void:
	var prank: Dictionary = spot["prank"]
	if not prank.is_empty():
		var before: float = prank["s"]
		prank["s"] += delta
		var gone: bool = prank["cast"].any(func(name: String) -> bool: return not spot["seats"].has(name))
		if gone or alarm or prank["s"] >= Pranks.LASTS[prank["kind"]]:
			spot["prank"] = {}
			spot["rest"] = SOONEST + 2.0 * ((spot["tile"] + spot["round"] * 3) % 9)
			return
		for event: Array in Pranks.events(prank["kind"], prank["angles"], WIDE):
			if before < event[0] and prank["s"] >= event[0]:
				_happens(event[1], _place(spot, event[2], 0.0).origin)
		for prop: Array in Pranks.props(prank["kind"], prank["s"], prank["angles"], WIDE):
			_village.crowd.put(prop[0], _place(spot, prop[1], 0.0) * Transform3D(prop[2], Vector3.ZERO))
		return
	spot["rest"] -= delta
	if spot["rest"] > 0.0 or alarm:
		return
	var here: Array = spot["seats"].filter(func(name: String) -> bool:
		return name != "" and idlers.has(name) and idlers[name]["path"].is_empty())
	spot["round"] += 1
	spot["rest"] = SOONEST / 2.0
	start(spot, choose(spot, here), here)


## What those who are `here` could do together, or "" if they are too few.
func choose(spot: Dictionary, here: Array) -> String:
	var kinds := Pranks.LASTS.keys().filter(func(kind: String) -> bool:
		if here.size() < Pranks.LEAST[kind] or kind == spot.get("last", ""):
			return false
		return not Pranks.STAR.has(kind) or here.any(func(name: String) -> bool:
			return idlers[name]["role"] == Pranks.STAR[kind]))
	return "" if kinds.is_empty() else kinds[absi(hash(Vector2i(spot["tile"], spot["round"]))) % kinds.size()]


func start(spot: Dictionary, kind: String, here: Array) -> void:
	if kind == "":
		return
	var cast := here.duplicate()
	for name: String in here:
		if idlers[name]["role"] == Pranks.STAR.get(kind, ""):
			cast.erase(name)
			cast.push_front(name)
			break
	spot["last"] = kind
	spot["prank"] = {"kind": kind, "s": 0.0, "cast": cast, "angles": cast.map(func(name: String) -> float:
		return _angle(idlers[name]["seat"]))}


static func _angle(place: int) -> float:
	return TAU * place / PLACES.size()


func _happens(what: String, at: Vector3) -> void:
	var up := at.normalized()
	match what:
		"crash":
			_village.hear("stomp")
			_village.effects.dust(at, Settlement.DUST, 7, 0.012, 0.06)
		"dust":
			_village.effects.dust(at, Settlement.DUST, 5, 0.01, 0.05)
		"sneeze":
			_village.effects.add("puff", at, up * 0.02, Settlement.DUST, 0.02, 0.06, 0.6)
		"spores":
			_village.hear("stomp")
			_village.effects.dust(at, Color(0.95, 0.88, 0.7, 0.8), 9, 0.016, 0.045)
			_village.effects.burst("spark", at, Settlement.SPORES, 12, 0.012, 0.07, 1.4)


# --- Drawing ------------------------------------------------------------------------


func _move(name: String, delta: float, alarm: bool, eye: Vector3) -> void:
	var who: Dictionary = idlers[name]
	var path: PackedVector3Array = who["path"]
	if path.is_empty():
		_sit(name, who, delta, alarm, eye)
		return
	if who["wait"] > 0.0:
		who["wait"] -= delta
		if who["wait"] <= 0.0 and not _is_hidden(path[0], eye):
			_village.effects.dust(path[0] * _high(path[0]), Settlement.DUST, 3, 0.008, 0.03)
		return
	who["along"] += delta * PACE * (HURRY if who["leaving"] or alarm else 1.0)
	var left: float = who["along"]
	var at := path[-1]
	var ahead := path[-1] - path[-2]
	var there := true
	for k in path.size() - 1:
		var long := path[k].distance_to(path[k + 1])
		if left < long:
			at = path[k].lerp(path[k + 1], left / long)
			ahead = path[k + 1] - path[k]
			there = false
			break
		left -= long
	if there:
		who["path"] = PackedVector3Array()
		if who["leaving"]:
			newcomers.arrived(who)
			idlers.erase(name)
			return
		who["new"] = false
		who["here"] = at.normalized()
		who.erase("door")
		who["at"] = Vector3.ZERO  # from the middle to the seat
		_sit(name, who, delta, alarm, eye)
		return
	who["size"] = minf(1.0, who["size"] + delta * 2.0)
	var up := at.normalized()
	who["here"] = up
	if _is_hidden(up, eye):
		return
	# Each keeps a little to its own side, so a group is no single file.
	up = (up + ahead.cross(up).normalized() * 0.012 * sin(who["own"] * 2.0)).normalized()
	var step: float = _clock * 7.0 + who["own"]
	var size: float = Settlement.FOLK * who["size"]
	var frame := Flora.stand(up, _high(up) + 0.002, _village.face("i" + name, up, ahead), size)
	var pose := Transform3D(Basis(Vector3.BACK, sin(step) * 0.05) * Basis(Vector3.RIGHT, 0.08), Vector3.ZERO)
	_village.folk.put(frame * pose, who["job"], who["own"], -0.5 * sin(step), 0.5 * sin(step), step)


func _sit(name: String, who: Dictionary, delta: float, alarm: bool, eye: Vector3) -> void:
	var spot: Dictionary = who["hangout"]
	var a := _angle(who["seat"])
	var want := Pranks.seat(a, spot.get("wide", WIDE))
	var prank: Dictionary = spot["prank"]
	var part: int = prank["cast"].find(name) if not prank.is_empty() else -1
	if part >= 0:
		want = Pranks.act(prank["kind"], prank["s"], part, prank["angles"], WIDE, _clock)
	else:
		var beat: float = _clock + who["own"] * 3.7
		var turn := floori(beat / Pranks.TURN)
		var kind: String = Pranks.BORED[absi(hash(Vector2i(roundi(who["own"] * 10.0), turn))) % Pranks.BORED.size()]
		var mood := Pranks.duck(_clock + who["own"]) if alarm else Pranks.bored(kind, beat - turn * Pranks.TURN, beat)
		mood["at"] += want["at"]
		mood["face"] += want["face"]
		want = mood
	if who["new"]:  # has been here all the time
		who["new"] = false
		who["at"] = want["at"]
		who["face"] = want["face"]
	var soft := 1.0 - exp(-SOFT * delta)
	who["at"] = (who["at"] as Vector3).lerp(want["at"], soft)
	who["face"] = lerp_angle(who["face"], want["face"], soft)
	if _is_hidden(spot["up"], eye):
		return
	if (who["at"] as Vector3).distance_squared_to(who["stood"]) > 1e-6 or absf(who["face"] - who["looked"]) > 1e-3:
		who["stood"] = who["at"]
		who["looked"] = who["face"]
		who["frame"] = _place(spot, who["at"], who["face"])
	var pose: Transform3D = who["frame"] * (want["tilt"] as Transform3D)
	_village.folk.put(pose, who["job"], who["own"], want["left"], want["right"], want["step"])
	if prank.get("kind", "") == "curling" and part == 0:
		_village.crowd.put("broom", pose * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.05, 0.2, 0.16)))


## Something at `at` in the ring `spot`, turned by `face`.
func _place(spot: Dictionary, at: Vector3, face: float) -> Transform3D:
	var up: Vector3 = spot["up"]
	var east := Flora.tangent(up)
	var ahead := east.rotated(up, face)
	var flat := Vector3(at.x, 0, at.z)
	var side := up.cross(east)
	var dir := (up + (side * flat.x + east * flat.z) * Settlement.FOLK).normalized()
	return Flora.stand(dir, _high(dir) + 0.002 + at.y * Settlement.FOLK, ahead, Settlement.FOLK)


func _high(dir: Vector3) -> float:
	return _view.ground.height_at(dir, _view.nearest_tile(dir))


## Beyond the horizon as seen from `eye`, or beside the screen.
func _is_hidden(up: Vector3, eye: Vector3) -> bool:
	return up.dot(eye) < 0.85 or _sides.any(func(side: Plane) -> bool: return side.distance_to(up) > BESIDE)
