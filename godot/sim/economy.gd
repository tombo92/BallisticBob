class_name Economy
extends RefCounted
## Settlement simulation on one planet: flags, roads, carriers, builders,
## construction sites, a first production chain (milestone M0) and buildings
## that can be damaged and fall (milestone M1, see sim/combat.gd).
##
## Works like Die Siedler: every road between two flags has one carrier,
## who takes one ware at a time from one end to the other. A ware knows
## the building it is meant for and hops from flag to flag along the
## shortest road route. A new building is a construction site until a
## builder has walked there and the carriers have brought its materials.
##
## Deterministic: fixed tick, no clock, no randomness, ordered iteration.
## Plain data, no nodes, so tests run it headless.

enum Ware { LOG, PLANK, STONE, WATER, FOOD, ORE, METAL, URANIUM, FUEL, DRIED }
enum State { CONSTRUCTION, ACTIVE, DESTROYED }

const WARE_NAMES := ["log", "plank", "stone", "water", "food", "ore", "metal", "uranium", "fuel", "dried"]
const TICK := 0.1
const PACE := 0.55  ## seconds of village time in a second on the clock, at 1x
const FLAG_AWAY := 0.14  ## planet radii from a house to the flag before its door
const LEG := 2  ## tiles from flag to flag on a long road
const CARRIER_SPEED := 1.8  ## tiles per second
const BUILDER_SPEED := 1.5  ## tiles per second
const FLAG_CAPACITY := 8
const MAKER_LEAVES := 3  ## room at its flag that a workshop leaves for wares passing by
## What the store holds before the makers rest: roads full of wares that
## nobody needs would block the ones a building waits for.
const FULL := {
	Ware.LOG: 6, Ware.PLANK: 40, Ware.STONE: 40, Ware.WATER: 14, Ware.FOOD: 14, Ware.ORE: 4, Ware.METAL: 20,
	Ware.URANIUM: 4, Ware.FUEL: 6, Ware.DRIED: 6,
}
const CAPSULE_LEAVES := 2  ## room at its flag for wares that come in
const INPUT_BUFFER := 2
const PLANK_CHAIN := ["woodcutter", "dryer", "sawmill"]  ## without them nothing else can be built

## Building types. `cost` is ware -> count, `needs_terrain` a Planet.Terrain
## within `reach` tiles, `input`/`output` a Ware or -1, `cycle` seconds,
## `hp` hit points against attackers.
const TYPES := {
	# Built on a river from either bank; once done it is ground to walk on.
	"bridge": {
		"cost": {Ware.PLANK: 4, Ware.STONE: 2}, "build_time": 8.0, "input": -1, "output": -1, "cycle": 0.0, "hp": 8.0,
	},
	"capsule": {"cost": {}, "build_time": 0.0, "input": -1, "output": -1, "cycle": 0.0, "hp": 30.0},
	"woodcutter": {
		"cost": {Ware.PLANK: 2}, "build_time": 6.0, "input": -1, "output": Ware.LOG, "cycle": 6.0,
		"needs_terrain": Planet.Terrain.FOREST, "reach": 2, "hp": 8.0,
	},
	# Racks in the sun: fresh mushrooms turn into stalks a saw can cut.
	"dryer": {
		"cost": {Ware.PLANK: 2}, "build_time": 7.0, "input": Ware.LOG, "output": Ware.DRIED, "cycle": 5.0, "hp": 8.0,
	},
	"sawmill": {
		"cost": {Ware.PLANK: 2, Ware.STONE: 2}, "build_time": 8.0,
		"input": Ware.DRIED, "output": Ware.PLANK, "cycle": 5.0, "hp": 10.0,
	},
	"quarry": {
		"cost": {Ware.PLANK: 2}, "build_time": 6.0, "input": -1, "output": Ware.STONE, "cycle": 7.0,
		"needs_terrain": Planet.Terrain.ROCK, "reach": 2, "hp": 8.0,
	},
	"well": {
		"cost": {Ware.PLANK: 2}, "build_time": 6.0, "input": -1, "output": Ware.WATER, "cycle": 5.0,
		"needs_terrain": Planet.Terrain.LAKE, "reach": 2, "hp": 8.0,
	},
	# Plants mushrooms in the bed the player lays out, see sim/grove.gd.
	"grower": {
		"cost": {Ware.PLANK: 2}, "build_time": 6.0, "input": -1, "output": -1, "cycle": 14.0, "hp": 8.0,
	},
	"house": {
		"cost": {Ware.PLANK: 3}, "build_time": 7.0, "input": -1, "output": -1, "cycle": 0.0, "hp": 8.0,
	},
	"hunter": {
		"cost": {Ware.PLANK: 2}, "build_time": 6.0, "input": -1, "output": Ware.FOOD, "cycle": 10.0,
		"needs_terrain": Planet.Terrain.FOREST, "reach": 3, "hp": 8.0,
	},
	"farm": {
		"cost": {Ware.PLANK: 2, Ware.STONE: 1}, "build_time": 7.0,
		"input": Ware.WATER, "output": Ware.FOOD, "cycle": 8.0, "hp": 8.0,
	},
	"mine": {
		"cost": {Ware.PLANK: 3}, "build_time": 7.0, "input": -1, "output": Ware.ORE, "cycle": 7.0,
		"needs_terrain": Planet.Terrain.ROCK, "reach": 2, "hp": 8.0,
	},
	"smelter": {
		"cost": {Ware.PLANK: 2, Ware.STONE: 3}, "build_time": 9.0,
		"input": Ware.ORE, "output": Ware.METAL, "cycle": 7.0, "hp": 10.0,
	},
	"pit": {
		"cost": {Ware.PLANK: 3, Ware.METAL: 1}, "build_time": 8.0, "input": -1, "output": Ware.URANIUM, "cycle": 9.0,
		"needs_terrain": Planet.Terrain.VEIN, "reach": 2, "hp": 8.0,
	},
	"enricher": {
		"cost": {Ware.PLANK: 2, Ware.METAL: 2}, "build_time": 9.0,
		"input": Ware.URANIUM, "output": Ware.FUEL, "cycle": 10.0, "hp": 10.0,
	},
	# Burns its fuel rods in sim/power.gd.
	"reactor": {
		"cost": {Ware.STONE: 3, Ware.METAL: 3}, "build_time": 12.0, "input": Ware.FUEL, "output": -1, "cycle": 0.0,
		"hp": 16.0,
	},
	"outpost": {
		"cost": {Ware.PLANK: 3, Ware.STONE: 3}, "build_time": 10.0, "input": -1, "output": -1, "cycle": 0.0,
		"hp": 14.0,
	},
	"barracks": {
		"cost": {Ware.PLANK: 3, Ware.STONE: 2}, "build_time": 9.0, "input": -1, "output": -1, "cycle": 0.0,
		"hp": 14.0,
	},
	# These two warm the ground around them, see sim/frost.gd.
	"stove": {
		# No stone: without a quarry warm ground is the only way to one.
		"cost": {Ware.PLANK: 3}, "build_time": 7.0, "input": Ware.DRIED, "output": -1, "cycle": 0.0, "hp": 10.0,
	},
	"heatwell": {
		"cost": {Ware.PLANK: 4, Ware.STONE: 6}, "build_time": 14.0, "input": -1, "output": -1, "cycle": 0.0,
		"needs_terrain": Planet.Terrain.SPRING, "reach": 0, "hp": 14.0,
	},
	# Opens the ages of the village, see sim/practice.gd.
	"lab": {
		"cost": {Ware.PLANK: 3, Ware.STONE: 2}, "build_time": 9.0, "input": -1, "output": -1, "cycle": 0.0, "hp": 8.0,
	},
	"wall": {"cost": {Ware.STONE: 2}, "build_time": 4.0, "input": -1, "output": -1, "cycle": 0.0, "hp": 24.0},
	# These two use up wares for sim/conquest.gd.
	"cannon": {
		"cost": {Ware.PLANK: 3, Ware.STONE: 3, Ware.METAL: 1}, "build_time": 10.0, "input": Ware.STONE, "output": -1,
		"cycle": 0.0, "hp": 14.0,
	},
	"shipyard": {
		"cost": {Ware.PLANK: 4, Ware.STONE: 2, Ware.METAL: 1}, "build_time": 12.0, "input": Ware.PLANK, "output": -1,
		"cycle": 0.0, "hp": 14.0,
	},
}

var carrier_speed := CARRIER_SPEED
var build_speed := 1.0  ## how fast builders walk and work
var grow_speed := 1.0  ## how much faster houses grow to their next stage
var work_speed := 1.0  ## how fast producers work
var current := 1.0  ## how much faster producers work with power from a reactor (sim/power.gd)
var powered := false  ## a reactor burns, wherever its power goes
var screen := 1.0  ## share of a hit that gets through the reactor's force field
var vigor := 1.0  ## speed of everybody, lower while water or food is missing (sim/needs.gd)
var reserve := {}  ## ware -> what the store should hold before workshops get any
var people: People  ## who works where; null in tests that need no workers
var unknown := {}  ## building type -> true: its machine is a riddle so far, see puzzles/workpieces.gd
var next_age := 0  ## the age that practice leads to (sim/practice.gd), 0: none
var known := {}  ## building type -> how often one was finished; Bob shows the first
var softness := 1.0  ## share of a hit that a building feels
var market_every := 0.0  ## seconds between gifts of one plank and one stone, 0: never
var market_at := 0.0
var planet: Planet
var cleared := {}  ## tile -> time when forest or rock that was worked away, see sim/land.gd
var seedlings := {}  ## tile -> seconds they have grown, see Grove
var planted := 0  ## tiles of wood that gardeners have brought up
var sown := {}  ## tile -> true: meadow that a gardener has turned into wood
var porters: Array[Dictionary] = []  ## carriers on their way to another road, see Porters
var first_ware := -1  ## the ware carriers take before all others, -1: none
var bridged := {}  ## tile -> true: water a bridge has been built over
var hunted := {}  ## tile -> time when its animal was hunted
var time := 0.0
var report := Report.new()  ## what was made, used and done lately
var flags := {}  ## tile -> Array of ware ids waiting there
var border: Territory  ## null: the whole planet may be built on
var garrison: Garrison  ## warriors in the watch posts, null where posts are held by one glimmer
var blight: Blight  ## ground the Fizzers have poisoned, null if there are none
var ink: Inkfolk  ## the Inkcaps who share this planet, null where there are none
var frost: Frost  ## the cold of a frozen moon, null where it is warm
var thaws := 0  ## counts up whenever ground froze or thawed
var sites: Sites  ## where exactly everything stands, and what neighbours do to each other
var roads: Array[Dictionary] = []  ## {id, path, a, b, carrier, gone}
var buildings: Array[Dictionary] = []
var wares := {}  ## id -> {id, type, flag, dest, carried}
var builders: Array[Dictionary] = []  ## {building, route, pos}
var capsule_id := -1
var lost := false  ## the capsule fell
var fallen := 0  ## buildings the attackers destroyed

var _next_ware := 0
var _occupied := {}  ## tile -> "building" | "road" for tiles that are not flags
var _routes_dirty := true
var _dist := {}  ## flag -> {flag -> distance}
var _hop := {}  ## flag -> {flag -> road id of the first hop}


func _init(p: Planet) -> void:
	planet = p
	sites = Sites.new(self)


# --- Building the settlement -------------------------------------------------


func can_place_flag(tile: int) -> bool:
	if flags.has(tile) or _occupied.has(tile) or not Land.is_open(self, tile) \
			or planet.terrain[tile] == Planet.Terrain.FORD:
		return false
	for n in planet.neighbours[tile]:
		if flags.has(n):
			return false  # flags keep one tile apart, like in Die Siedler
	return true


func place_flag(tile: int) -> bool:
	if not can_place_flag(tile):
		return false
	flags[tile] = []
	if not sites.spots.has(tile):
		sites.ease_aside(tile)
	_routes_dirty = true
	return true


## Why `type` cannot go on `tile` with its flag on `flag_tile`, or "" if it can.
func placement_problem(type: String, tile: int, flag_tile: int) -> String:
	var problem := ""
	if not TYPES.has(type):
		problem = "unknown building"
	elif flags.has(tile) or _occupied.has(tile):
		problem = "tile taken"
	elif _land_problem(type, tile) != "":
		problem = _land_problem(type, tile)
	elif not planet.are_neighbours(tile, flag_tile):
		problem = "flag must be next to the building"
	elif not flags.has(flag_tile) and not can_place_flag(flag_tile):
		problem = "no room for its flag"
	else:
		problem = _terrain_problem(TYPES[type], tile)
	return problem


func _terrain_problem(spec: Dictionary, tile: int) -> String:
	if not spec.has("needs_terrain"):
		return ""
	for t in planet.tiles_within(tile, spec["reach"]):
		if planet.terrain[t] == spec["needs_terrain"] and not cleared.has(t) and not planet.frozen.has(t):
			return ""
	return "needs %s nearby" % Planet.TERRAIN_NAMES[spec["needs_terrain"]]


## Places a building (a construction site unless `finished`). Returns its id or -1.
func place_building(type: String, tile: int, flag_tile: int, finished := false) -> int:
	if placement_problem(type, tile, flag_tile) != "":
		return -1
	# What the ground gives is settled when the house goes up: clearing it later
	# does not take it back.
	var fed := sites.ground(type, tile)
	if not flags.has(flag_tile):
		place_flag(flag_tile)
	sites.touch()
	var spec: Dictionary = TYPES[type]
	var b := {
		"id": buildings.size(), "type": type, "tile": tile, "flag": flag_tile,
		"state": State.ACTIVE if finished else State.CONSTRUCTION,
		"progress": 1.0 if finished else 0.0,
		"wanted": {}, "delivered": {}, "stock": {}, "timer": 0.0, "builder_here": finished,
		"produced": 0, "hp": spec["hp"], "hit_at": -INF,
		"fitting": "",  # what a watch post is fitted with, see sim/forge.gd
		"door": Vector3.ZERO,  # where its door looks, ZERO: at its flag
		"skill": -1.0,  # of whoever works here, 0..1 while learning, -1: nobody
		"ground": fed,  # what the ground here makes of the work, see Sites
	}
	for w in Ware.values():
		b["stock"][w] = 0
		b["delivered"][w] = 0
		b["wanted"][w] = 0
	if not finished:
		for w in spec["cost"]:
			b["wanted"][w] = spec["cost"][w]
	buildings.append(b)
	_occupied[tile] = "building"
	if type == "capsule" and capsule_id == -1:
		capsule_id = b["id"]
	elif not finished:
		_send_builder(b)
	return b["id"]


## Builds a road along `path` (adjacent tiles, flags at both ends, free in between).
## Returns the road id or -1.
func build_road(path: PackedInt32Array) -> int:
	if path.size() < 2 or not flags.has(path[0]) or not flags.has(path[-1]) or path[0] == path[-1]:
		return -1
	for i in path.size():
		var t := path[i]
		if i > 0 and not planet.are_neighbours(path[i - 1], t):
			return -1
		if i > 0 and i < path.size() - 1:
			if flags.has(t) or _occupied.has(t) or not Land.is_open(self, t) or t in path.slice(0, i):
				return -1
	for r in roads:
		if r["gone"]:
			continue
		if (r["a"] == path[0] and r["b"] == path[-1]) or (r["a"] == path[-1] and r["b"] == path[0]):
			return -1
	var road := {
		"id": roads.size(), "path": path, "a": path[0], "b": path[-1], "gone": false, "wear": 0,
		"carrier": {"pos": (path.size() - 1) / 2.0, "ware": -1, "target": -1.0, "from": -1},
	}
	roads.append(road)
	for i in range(1, path.size() - 1):
		_occupied[path[i]] = "road"
	_routes_dirty = true
	# Builders waiting for a way to their site may be able to set off now.
	for b in buildings:
		if b["state"] == State.CONSTRUCTION and not b["builder_here"] and not _has_builder(b["id"]):
			_send_builder(b)
	return road["id"]


## A road along the shortest free tile path. A long one gets flags on the way:
## more carriers share it, and other roads can join there. Returns the id of
## its last part or -1.
func connect_flags(a: int, b: int) -> int:
	var path := _free_path(a, b)
	if path.size() < 2:
		return -1
	for t in path.slice(1, -1):
		sites.ease_aside(t)
	return Roadworks.lay_path(self, path)


func capsule() -> Dictionary:
	return buildings[capsule_id] if capsule_id >= 0 else {}


## The building standing on `tile` (construction sites included), or {}.
func building_at(tile: int) -> Dictionary:
	for b in buildings:
		if b["tile"] == tile and b["state"] != State.DESTROYED:
			return b
	return {}


## What lies on a tile: "building", "road", "flag" or "".
func tile_use(tile: int) -> String:
	if flags.has(tile):
		return "flag"
	return _occupied.get(tile, "")


## For the player: places `type` on `tile`, picks its flag and links a new
## flag to the nearest flag of the network by road. `at` is where on the tile
## it stands and `door` where its door looks (unit vectors, ZERO: as it comes).
## Returns "" or the problem.
func build_with_road(type: String, tile: int, at := Vector3.ZERO, door := Vector3.ZERO) -> String:
	var problem := site_problem(type, tile)
	if problem != "":
		return problem
	at = sites.fit(tile, at if at != Vector3.ZERO else planet.centers[tile])
	var flag := flag_for(type, tile, at, door)
	var had_flag := flags.has(flag)
	var id := place_building(type, tile, flag)
	if id == -1:
		return "tile taken"
	buildings[id]["door"] = door
	sites.put(tile, at)
	if not had_flag:
		sites.ease_aside(flag, (at + door * FLAG_AWAY).normalized() if door != Vector3.ZERO else Vector3.ZERO)
	if not _on_network(flag) and not link_to_network(flag):
		return "no road"  # stands, but the player has to draw a road
	return ""


## Why `type` cannot go on `tile` whatever flag it gets, or "" if some flag works.
func site_problem(type: String, tile: int) -> String:
	if not TYPES.has(type):
		return "unknown building"
	if flags.has(tile) or _occupied.has(tile):
		return "tile taken"
	var ground := _land_problem(type, tile)
	if ground != "":
		return ground
	var terrain := _terrain_problem(TYPES[type], tile)
	if terrain != "":
		return terrain
	if sites.fit(tile, planet.centers[tile]) == Vector3.ZERO:
		return "too close"
	return "" if flag_for(type, tile) != -1 else _no_flag(type, tile)


## Why no neighbour of `tile` can be the flag of `type`.
func _no_flag(type: String, tile: int) -> String:
	var roomy := Array(planet.neighbours[tile]).any(func(f: int) -> bool: return placement_problem(type, tile, f) == "")
	return "no way there" if roomy else "no room for its flag"


## Whether the ground of `tile` can carry a `type` at all: a house wants open
## land, a bridge a river with a bank on two sides, a heat well the spring itself.
func _takes(type: String, tile: int) -> bool:
	if type == "heatwell":
		return planet.terrain[tile] == Planet.Terrain.SPRING and not flags.has(tile)
	if type != "bridge":
		return Land.is_open(self, tile) and planet.terrain[tile] != Planet.Terrain.FORD
	return planet.is_open_river(tile) and planet.has_two_banks(tile)


## Water, rock and the like, or land that is not yours; "" if a house may stand.
func _land_problem(type: String, tile: int) -> String:
	if not _takes(type, tile):
		return "not buildable" if type != "heatwell" else "needs spring nearby"
	if blight != null and blight.holds(tile):
		return "infected ground"
	if border != null and not border.holds(tile):
		return border.problem(tile)
	if frost == null or frost.takes(type, tile):
		return ""
	return "cold tower" if frost.cursed(tile) else "frozen ground"


## The neighbour of `tile` that works as the flag of `type`: an existing flag
## on the network first, otherwise the first free spot. -1 if none. With a
## `door` (seen from `at`) the one it looks at.
func flag_for(type: String, tile: int, at := Vector3.ZERO, door := Vector3.ZERO) -> int:
	if door != Vector3.ZERO:
		return _flag_before(type, tile, at, door)
	var options := Array(planet.neighbours[tile])
	options.sort()
	for f in options:
		if flags.has(f) and placement_problem(type, tile, f) == "" and _can_reach(f, tile):
			return f
	for f in options:
		if placement_problem(type, tile, f) == "" and _can_reach(f, tile):
			return f
	return -1


func _flag_before(type: String, tile: int, at: Vector3, door: Vector3) -> int:
	var best := -1
	var most := -INF
	for f in planet.neighbours[tile]:
		if placement_problem(type, tile, f) != "" or not _can_reach(f, tile):
			continue
		var fits := (sites.spot(f) - at).normalized().dot(door) + (0.15 if flags.has(f) else 0.0)
		if fits > most:
			most = fits
			best = f
	return best


## Builds a road from `flag` to the other flag that is the fewest steps away.
func link_to_network(flag: int) -> bool:
	var to := Roadworks.nearest_flag(self, flag)
	return to != -1 and connect_flags(flag, to) != -1


## Whether a carrier can walk from the ship to the flag on `tile`.
func _on_network(tile: int) -> bool:
	return capsule_id < 0 or (flags.has(tile) and _distance(capsule()["flag"], tile) != INF)


## Whether a flag on `flag` for a house on `tile` is, or can be, linked to the ship.
func _can_reach(flag: int, tile: int) -> bool:
	return _on_network(flag) or Roadworks.nearest_flag(self, flag, tile) != -1


## For the player: a road from `flag` to `tile`. A free tile gets a new flag.
## Returns "" or the problem.
func road_to(flag: int, tile: int) -> String:
	if not flags.has(flag):
		return "no flag"
	if flag == tile:
		return "same flag"
	var new_flag := not flags.has(tile)
	if new_flag and not place_flag(tile):
		return "no room for a flag"
	if connect_flags(flag, tile) == -1:
		if new_flag:
			Roadworks.drop_flag(self, tile)
		return "no free way"
	return ""


## Hits a building. At 0 hit points it falls: its tile is free again, wares on
## their way go to the capsule instead. Returns true if it fell.
func damage(building_id: int, amount: float) -> bool:
	var b: Dictionary = buildings[building_id]
	if b["state"] == State.DESTROYED:
		return false
	# What is still being built has no walls yet: the first blow brings it down.
	var blow: float = b["hp"] if b["state"] == State.CONSTRUCTION else amount * softness * screen
	b["hp"] = maxf(0.0, b["hp"] - blow)
	b["hit_at"] = time
	if b["hp"] > 0.0:
		return false
	fallen += 1
	remove(b)
	return true


## Takes a building off the planet: its tile is free again, nobody builds
## there any more and wares on their way to it go to the capsule.
func remove(b: Dictionary) -> void:
	var building_id: int = b["id"]
	if people != null:
		people.release(b)
	b["state"] = State.DESTROYED
	_occupied.erase(b["tile"])
	sites.clear(b["tile"])
	sites.touch()
	for w in Ware.values():
		b["wanted"][w] = 0
	for w in builders.duplicate():
		if w["building"] == building_id:
			builders.erase(w)
	if building_id == capsule_id:
		lost = true
		return
	for id in wares:
		if wares[id]["dest"] == building_id:
			wares[id]["dest"] = capsule_id


# --- Simulation ------------------------------------------------------------------


func advance(seconds: float) -> void:
	for _i in roundi(seconds / TICK):
		tick()


func tick() -> void:
	report.pass_time(TICK)
	if lost:
		return
	time += TICK
	if _routes_dirty:
		_rebuild_routes()
	_update_builders()
	Land.grow_back(self)
	Grove.tick(self)
	if people != null:
		people.tick()
	_update_buildings()
	_dispatch_from_capsule()
	_update_flags()
	_update_carriers()


## Whoever builds goes where something can be done, the favoured house first.
func _assign_builders() -> void:
	var waiting := buildings.filter(func(b: Dictionary) -> bool:
		return Upgrades.is_ordered(b) or (b["state"] == State.CONSTRUCTION and not b["builder_here"]))
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(not a.get("first", false)), a["id"]] < [int(not b.get("first", false)), b["id"]])
	for b in waiting:
		if b["state"] == State.ACTIVE:
			_call_builder(b)
		elif Crew.manned(self) and not _has_builder(b["id"]):
			_send_builder(b)


func _update_buildings() -> void:
	_assign_builders()
	if market_every > 0.0 and time >= market_at:
		market_at += market_every
		for w in [Ware.PLANK, Ware.STONE]:
			capsule()["stock"][w] += 1
	for b in buildings:
		if b["state"] == State.DESTROYED:
			continue
		var spec: Dictionary = TYPES[b["type"]]
		if b["state"] == State.CONSTRUCTION:
			if b["builder_here"] and _materials_complete(b):
				if unknown.has(b["type"]) and b["progress"] >= Craft.HOLD:
					continue  # until the player has put it together
				b["progress"] = minf(Craft.HOLD if unknown.has(b["type"]) else 1.0, b["progress"]
						+ TICK * build_speed * vigor * Craft.practice(self, b["type"]) / spec["build_time"])
				if b["progress"] >= 1.0:
					b["state"] = State.ACTIVE
					known[b["type"]] = known.get(b["type"], 0) + 1
					b.erase("first")
					_finish(b)
					if b["type"] == "bridge":
						_open_bridge(b)
			continue
		Upgrades.advance(b, TICK * vigor * grow_speed)
		if spec["output"] == -1 or b.get("paused", false) or Upgrades.is_growing(b) or not Craft.is_manned(self, b):
			continue
		if spec["input"] != -1 and b["stock"][spec["input"]] == 0 and b["timer"] == 0.0:
			report.worked(b["id"], TICK, false)
			continue  # nothing to work on
		if (flags[b["flag"]] as Array).size() >= FLAG_CAPACITY - MAKER_LEAVES:
			report.worked(b["id"], TICK, false)
			continue  # flag full: production waits
		if b["timer"] == 0.0 and Craft.is_idle(self, b):
			report.worked(b["id"], TICK, false)
			continue
		if b["timer"] == 0.0 and _used_up(b):
			report.worked(b["id"], TICK, false)
			continue
		if b["timer"] == 0.0 and spec["input"] != -1:
			b["stock"][spec["input"]] -= 1
			b["wanted"][spec["input"]] += 1
			report.used(spec["input"])
		if b["timer"] == 0.0:
			b["walk"] = Land.walk(self, b)
		report.worked(b["id"], TICK, true)
		b["timer"] += TICK * work_speed * current * vigor * sites.share(b) * Upgrades.work(b) / b.get("walk", 1.0)
		if b["timer"] >= spec["cycle"] - 1e-6:
			b["timer"] = 0.0
			b["produced"] += 1
			Land.work(self, b)
			# An animal feeds more than one, and takes as long as two loads would.
			for _i in Land.MEALS if b["type"] == "hunter" else 1:
				report.made(spec["output"])
				_emit_ware(spec["output"], b)


## Whether there is nothing left for `b` to fetch: no animal for the hunter,
## no mushroom for the cutter, no rock for the stonemason. The hunter remembers which one it goes after.
func _used_up(b: Dictionary) -> bool:
	if b["type"] == "hunter":
		b["prey"] = Land.game_near(self, b)
		return b["prey"] == -1
	return b["type"] in ["quarry", "woodcutter"] and Land.next_to_clear(self, b) == -1


## Once the wares of an ordered stage are there, a builder walks over.
func _call_builder(b: Dictionary) -> void:
	if not Orders.ready(self, b) or _has_builder(b["id"]):
		return
	if b.get("builder_called", false) and b["builder_here"]:
		b.erase("builder_called")
		Orders.begin(b)
		return
	b["builder_called"] = true
	b["builder_here"] = false
	_send_builder(b)


## The bridge is done: it stops being a building and becomes a way over.
func _open_bridge(b: Dictionary) -> void:
	bridged[b["tile"]] = true
	planet.terrain[b["tile"]] = Planet.Terrain.FORD
	remove(b)
	sites.changes += 1
	_routes_dirty = true


func _finish(b: Dictionary) -> void:
	sites.touch()
	var spec: Dictionary = TYPES[b["type"]]
	if spec["input"] != -1:
		b["wanted"][spec["input"]] = INPUT_BUFFER


func _materials_complete(b: Dictionary) -> bool:
	var cost: Dictionary = TYPES[b["type"]]["cost"]
	for w in cost:
		if b["delivered"][w] < cost[w]:
			return false
	return true


## A new ware appears on the producer's flag, addressed to whoever needs it most.
func _emit_ware(type: int, from: Dictionary) -> void:
	var dest := -1 if _is_short(type) else _consumer_for(type, from["flag"])
	if dest == -1:
		dest = capsule_id
	else:
		buildings[dest]["wanted"][type] -= 1
	_spawn_ware(type, from["flag"], dest)


## Whether the store needs a ware of `type` more than any workshop does.
func _is_short(type: int) -> bool:
	return reserve.has(type) and _in_store(type) < reserve[type]


## Wares of `type` in the store and on their way there.
func _in_store(type: int) -> int:
	var there := stored(type)
	for id in wares:
		there += int(wares[id]["type"] == type and wares[id]["dest"] == capsule_id)
	return there


func _spawn_ware(type: int, flag: int, dest: int) -> void:
	var id := _next_ware
	_next_ware += 1
	wares[id] = {"id": id, "type": type, "flag": flag, "dest": dest, "carried": false}
	(flags[flag] as Array).append(id)


## Nearest building (by road) still asking for `type`. Construction sites come
## first, and among them those that will produce something: a watch post must
## not take the planks that the sawmill needs to make more.
func _consumer_for(type: int, from_flag: int) -> int:
	var best := -1
	var best_key := INF
	for b in buildings:
		if b["id"] == capsule_id or b["wanted"][type] <= 0 or b["state"] == State.DESTROYED:
			continue
		var d := _distance(from_flag, b["flag"])
		if d == INF:
			continue
		var key: float = d - (10000.0 if b.get("first", false) else 0.0)
		if b["state"] == State.ACTIVE:
			key += 2000.0
			if b["type"] == "stove":  # the fire must not go out, but a second stalk can wait for the saw
				key += -500.0 if b["stock"][type] == 0 else 500.0
		elif TYPES[b["type"]]["output"] == -1:
			key += 1000.0
		elif b["type"] in PLANK_CHAIN and not _stands(b["type"]):
			key -= 500.0
		if key < best_key:
			best_key = key
			best = b["id"]
	return best


## Whether a finished `type` stands on this planet.
func _stands(type: String) -> bool:
	return buildings.any(func(b: Dictionary) -> bool: return b["type"] == type and b["state"] == State.ACTIVE)


func _dispatch_from_capsule() -> void:
	if capsule_id < 0 or lost:
		return
	var cap := capsule()
	var out: Array = flags[cap["flag"]]
	var wares_in_turn := Ware.values()
	if first_ware != -1:
		wares_in_turn.erase(first_ware)
		wares_in_turn.push_front(first_ware)
	for w: int in wares_in_turn:
		while cap["stock"][w] > reserve.get(w, 0) and out.size() < FLAG_CAPACITY - CAPSULE_LEAVES:
			var dest := _consumer_for(w, cap["flag"])
			if dest == -1:
				break
			cap["stock"][w] -= 1
			buildings[dest]["wanted"][w] -= 1
			_spawn_ware(w, cap["flag"], dest)


## Wares that reached the flag of their building go inside.
func _update_flags() -> void:
	for tile in flags:
		var list: Array = flags[tile]
		for id in list.duplicate():
			var ware: Dictionary = wares[id]
			var dest: Dictionary = buildings[ware["dest"]]
			if dest["flag"] == tile:
				list.erase(id)
				wares.erase(id)
				_deliver(dest, ware["type"])


func _deliver(b: Dictionary, type: int) -> void:
	if b["state"] == State.CONSTRUCTION:
		b["delivered"][type] += 1
	elif Orders.missing(b, type) > 0:
		b["order"]["got"][type] = b["order"]["got"].get(type, 0) + 1
	else:
		b["stock"][type] += 1


func _update_carriers() -> void:
	Porters.tick(self)
	var everyone := not Crew.manned(self)
	for road in roads:
		if road["gone"]:
			continue
		var c: Dictionary = road["carrier"]
		var last: float = road["path"].size() - 1
		var pace: float = carrier_speed * vigor * Roadworks.PACE[Roadworks.level_of(road)]
		if c["target"] < 0.0 and (everyone or c.get("manned", false)):
			_pick_job(road)
		if c["target"] < 0.0:
			# Idle carriers drift back to the middle of their road.
			c["pos"] = move_toward(c["pos"], last / 2.0, pace * TICK)
			continue
		c["pos"] = move_toward(c["pos"], c["target"], pace * TICK)
		if not is_equal_approx(c["pos"], c["target"]):
			continue
		var at_flag: int = road["a"] if is_zero_approx(c["target"]) else road["b"]
		if c["ware"] == -1:
			# Arrived to pick up: take the first ware that wants this road.
			_pick_up(road, at_flag)
		else:
			var drop: Array = flags[at_flag]
			var ware: Dictionary = wares[c["ware"]]
			var home: bool = buildings[ware["dest"]]["flag"] == at_flag
			# At a full flag the carrier can still swap: put this one down and take
			# one that goes the other way. Without that two full flags with a road
			# between them would wait for each other forever.
			var full := drop.size() >= FLAG_CAPACITY and not home
			c["stuck"] = full and _waiting_for(road, at_flag) == 0
			if c["stuck"]:
				continue
			ware["carried"] = false
			ware["flag"] = at_flag
			drop.append(c["ware"])
			c["ware"] = -1
			road["wear"] += 1
			# Whatever waits here for the way back comes along. That is quicker,
			# and nothing is left lying while the other end is busier.
			_pick_up(road, at_flag)


## The carrier takes the first ware at `at_flag` that wants this road, if any.
func _pick_up(road: Dictionary, at_flag: int) -> void:
	var c: Dictionary = road["carrier"]
	c["target"] = -1.0
	var best := -1
	var best_rank := -1
	for id in flags[at_flag]:
		if _next_road(wares[id], at_flag) != road["id"]:
			continue
		# The favoured ware first, then whatever somebody waits for: the store can wait.
		var rank := int(wares[id]["type"] == first_ware) * 2 + int(wares[id]["dest"] != capsule_id)
		if rank > best_rank:
			best = id
			best_rank = rank
	if best == -1:
		return
	(flags[at_flag] as Array).erase(best)
	wares[best]["carried"] = true
	wares[best]["flag"] = -1
	c["ware"] = best
	c["target"] = float(road["path"].size() - 1) if at_flag == road["a"] else 0.0


func _pick_job(road: Dictionary) -> void:
	var c: Dictionary = road["carrier"]
	var last: float = road["path"].size() - 1
	# Serve the end with the most waiting wares for this road; ties go to end a.
	var count_a := _waiting_for(road, road["a"])
	var count_b := _waiting_for(road, road["b"])
	if count_a == 0 and count_b == 0:
		return
	c["target"] = 0.0 if count_a >= count_b else last


func _waiting_for(road: Dictionary, flag: int) -> int:
	var n := 0
	for id in flags[flag]:
		if _next_road(wares[id], flag) == road["id"]:
			n += 1
	return n


func _next_road(ware: Dictionary, at_flag: int) -> int:
	var target: int = buildings[ware["dest"]]["flag"]
	if not _hop.has(at_flag) or not _hop[at_flag].has(target):
		return -1
	return _hop[at_flag][target]


# --- Builders ---------------------------------------------------------------------


func _has_builder(building_id: int) -> bool:
	for w in builders:
		if w["building"] == building_id:
			return true
	return false


func _send_builder(b: Dictionary) -> void:
	if capsule_id < 0:
		return
	# With only so many builders, none waits at a site for its wares.
	if Crew.manned(self) and (Crew.busy(self, "builder") >= Crew.limit(self, "builder")
			or (b["state"] == State.CONSTRUCTION and not _materials_complete(b))):
		return
	if _routes_dirty:
		_rebuild_routes()
	var route := _walk_route(capsule()["flag"], b["flag"])
	if route.is_empty():
		return  # no road yet: build_road() tries again
	route.append(b["tile"])
	builders.append({"building": b["id"], "route": route, "pos": 0.0})


func _update_builders() -> void:
	for w in builders.duplicate():
		var last: float = (w["route"] as PackedInt32Array).size() - 1
		w["pos"] = minf(last, w["pos"] + BUILDER_SPEED * build_speed * vigor * TICK)
		if w["pos"] >= last:
			buildings[w["building"]]["builder_here"] = true
			builders.erase(w)


## Tile path along roads from flag a to flag b.
func _walk_route(a: int, b: int) -> PackedInt32Array:
	var route := PackedInt32Array([a])
	var at := a
	var guard := 0
	while at != b:
		if not _hop.has(at) or not _hop[at].has(b) or guard > roads.size():
			return PackedInt32Array()
		var road: Dictionary = roads[_hop[at][b]]
		var path: PackedInt32Array = road["path"]
		if road["a"] != at:
			path = path.duplicate()
			path.reverse()
		route.append_array(path.slice(1))
		at = path[-1]
		guard += 1
	return route


# --- Routing -----------------------------------------------------------------------


func _rebuild_routes() -> void:
	_routes_dirty = false
	_dist.clear()
	_hop.clear()
	var adj := {}
	for f in flags:
		adj[f] = []
	for r in roads:
		if r["gone"]:
			continue
		var length: float = r["path"].size() - 1
		adj[r["a"]].append([r["b"], r["id"], length])
		adj[r["b"]].append([r["a"], r["id"], length])
	var keys := flags.keys()
	keys.sort()
	for src in keys:
		# Dijkstra; the flag graph is small, so a linear scan for the minimum is fine.
		var dist := {src: 0.0}
		var first := {}
		var done := {}
		while true:
			var cur := -1
			var cur_d := INF
			for f in dist:
				if not done.has(f) and (dist[f] < cur_d or (dist[f] == cur_d and f < cur)):
					cur = f
					cur_d = dist[f]
			if cur == -1:
				break
			done[cur] = true
			for edge in adj[cur]:
				var nd: float = cur_d + edge[2]
				if not dist.has(edge[0]) or nd < dist[edge[0]]:
					dist[edge[0]] = nd
					first[edge[0]] = edge[1] if cur == src else first[cur]
		_dist[src] = dist
		_hop[src] = first


func _distance(a: int, b: int) -> float:
	if _routes_dirty:
		_rebuild_routes()
	if not _dist.has(a) or not _dist[a].has(b):
		return INF
	return _dist[a][b]


## Shortest tile path between two flags over tiles that are still free.
func _free_path(a: int, b: int) -> PackedInt32Array:
	var prev := {a: -1}
	var queue := [a]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		if t == b:
			break
		for n in planet.neighbours[t]:
			if prev.has(n):
				continue
			if n != b and not Roadworks.is_free(self, n):
				continue
			prev[n] = t
			queue.append(n)
	if not prev.has(b):
		return PackedInt32Array()
	var path := PackedInt32Array()
	var cur := b
	while cur != -1:
		path.append(cur)
		cur = prev[cur]
	path.reverse()
	return path


# --- Read-outs ----------------------------------------------------------------------


## Total of a ware in the capsule's store.
func stored(type: int) -> int:
	return capsule()["stock"][type] if capsule_id >= 0 else 0


## A short fingerprint of the whole state, for determinism checks.
func state_hash() -> int:
	var parts := [snappedf(time, 0.001)]
	for b in buildings:
		parts.append([
			b["state"], snappedf(b["progress"], 0.001), b["stock"].values(), b["produced"], snappedf(b["hp"], 0.01),
		])
	for r in roads:
		parts.append([snappedf(r["carrier"]["pos"], 0.001), r["carrier"]["ware"]])
	var flag_keys := flags.keys()
	flag_keys.sort()
	for f in flag_keys:
		parts.append([f, flags[f]])
	return str(parts).hash()
