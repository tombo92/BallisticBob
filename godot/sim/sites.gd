class_name Sites
extends RefCounted
## Where exactly things stand, and who lives next to whom. The simulation
## counts in tiles; the player does not have to. A house, a flag or a piece of
## road has a tile of its own, but may stand anywhere around the middle of it,
## as long as it keeps its distance from everything else.
##
## The place decides what a workshop brings. The ground first: a cutter in the
## thick of the mushrooms fells more than one at their edge, a garden wants room.
## Then the neighbours: a garden next to a pump grows more, one in the dust of a
## sawmill less.

const CELL := 0.1  ## how far from the middle of its tile something may stand (planet radii)
const HOUSE_ROOM := 0.135  ## between two houses
const SHIP_ROOM := 0.165  ## and to Bob's ship
const GLIDE := 0.2  ## how far from the finger a house looks for room
const ROAD_ROOM := 0.088  ## between a house and a flag or a road
const SHORE_ROOM := 0.137  ## to the middle of water, forest, rock or ice: its walls stay off them
const TOUCH := 0.075  ## so near a tap means the house
const ROAD_TOUCH := 0.045
const NEAR := 0.36  ## how far neighbours feel each other
const LEAST := 0.5
const MOST := 2.0

## building type -> the ground it takes its goods from, within REACH tiles
const FED_BY := {
	"woodcutter": Planet.Terrain.FOREST, "quarry": Planet.Terrain.ROCK, "mine": Planet.Terrain.ROCK,
	"well": Planet.Terrain.LAKE, "pit": Planet.Terrain.VEIN, "hunter": Planet.Terrain.FOREST,
}
const REACH := 2
const VALLEY := 1.3  ## a garden on a valley floor bears more
## Share of work by how many tiles of that ground are in reach: 0, 1, 2 ...
const YIELD := [0.5, 0.6, 0.75, 0.9, 1.1, 1.3, 1.5]
## A garden instead wants free meadow around it: by free tiles 0 to 6.
const ROOM_YIELD := [0.6, 0.6, 0.6, 0.7, 0.9, 1.1, 1.3]

## building type -> {neighbour type -> what it adds to the work}. Each kind
## counts once.
const LIKES := {
	"well": {"farm": 0.3, "quarry": -0.2, "mine": -0.2},
	"farm": {"well": 0.4, "outpost": 0.2, "sawmill": -0.3, "quarry": -0.3, "mine": -0.3, "smelter": -0.3},
	"woodcutter": {"sawmill": 0.4},
	"hunter": {"woodcutter": -0.2},
	"dryer": {"woodcutter": 0.2, "sawmill": 0.2},
	"sawmill": {"woodcutter": 0.4},
	"quarry": {"outpost": 0.2},
	"mine": {"smelter": 0.4},
	"smelter": {"mine": 0.4, "farm": -0.2},
	"pit": {"enricher": 0.4, "well": -0.2},
	"enricher": {"pit": 0.4, "smelter": -0.2},
}

var spots := {}  ## tile -> unit vector, only for what does not stand in the middle
var changes := 0  ## counts up when something moves in or out, for whoever draws it
var _eco: Economy
var _shares := {}  ## building id -> how well it works there


func _init(eco: Economy) -> void:
	_eco = eco


## Where the thing on `tile` stands, or the middle of a free tile.
func spot(tile: int) -> Vector3:
	return spots.get(tile, _eco.planet.centers[tile])


func put(tile: int, at: Vector3) -> void:
	if at == Vector3.ZERO or at.is_equal_approx(_eco.planet.centers[tile]):
		spots.erase(tile)
	else:
		spots[tile] = at
	changes += 1


func clear(tile: int) -> void:
	if spots.erase(tile):
		changes += 1


## Something was built, finished or lost: the neighbours are counted anew.
func touch() -> void:
	_shares.clear()


## Whether a house, a flag or a road stands nearer to `at` than `room`.
func crowds(at: Vector3, room: float) -> bool:
	for t in _eco.planet.tiles_within(nearest_tile(at), 1):
		if _eco.tile_use(t) != "" and spot(t).distance_to(at) < room:
			return true
	return false


## Whether something that stands beside the middle of its tile reaches `at`.
func reaches(at: Vector3, room: float) -> bool:
	for tile in spots:
		if (spots[tile] as Vector3).distance_to(at) < room:
			return true
	return false


# --- Finding a place ----------------------------------------------------------------


## The place for a `type` nearest to `wish`: {tile, at}, or {} if there is none
## around it.
func settle(type: String, wish: Vector3) -> Dictionary:
	var middle := nearest_tile(wish)
	var best := {}
	var far := GLIDE
	var tiles := _eco.planet.tiles_within(middle, 2)
	for i in tiles.size():
		if i > _eco.planet.neighbours[middle].size() and not best.is_empty():
			break  # the ring around it is only for when nothing nearer is free
		var tile := tiles[i]
		if _eco.site_problem(type, tile) != "":
			continue
		var at := fit(tile, wish)
		if at != Vector3.ZERO and at.distance_to(wish) < far - 1e-5:
			far = at.distance_to(wish)
			best = {"tile": tile, "at": at}
			if tile == middle and far < CELL * 0.5:
				break  # good enough, and the house belongs to the tile that was meant
	return best


## The place on `tile` nearest to `wish` where a house has room, or ZERO.
func fit(tile: int, wish: Vector3) -> Vector3:
	var middle := _eco.planet.centers[tile]
	if _eco.planet.is_open_river(tile) or _eco.planet.terrain[tile] == Planet.Terrain.SPRING:
		return middle  # only a bridge or a heat well goes there, and it takes the whole tile
	var others := _obstacles(tile)
	for start: Vector3 in [_in_cell(wish, middle), middle]:
		var at := start
		for _round in 10:
			var free := true
			for other in others:
				var gap := at.distance_to(other[0])
				if gap < other[1]:
					free = false
					var away := at - (other[0] as Vector3) if gap > 1e-4 else middle.cross(Vector3.UP) + Vector3(1e-3, 0, 0)
					at = _in_cell(at + away.normalized() * (other[1] - gap + 0.002), middle)
			if free:
				return at
	return Vector3.ZERO


## Moves a new flag or piece of road on `tile` aside for the houses around it.
func ease_aside(tile: int, wish := Vector3.ZERO) -> void:
	var middle := _eco.planet.centers[tile]
	var at := _in_cell(wish, middle) if wish != Vector3.ZERO else middle
	for _round in 4:
		for b in _houses_near(tile):
			var gap: float = at.distance_to(spot(b["tile"]))
			if gap < ROAD_ROOM and gap > 1e-4:
				at = _in_cell(at + (at - spot(b["tile"])).normalized() * (ROAD_ROOM - gap), middle)
	put(tile, at)


## What keeps a house on `tile` at a distance: [where, how far].
func _obstacles(tile: int) -> Array:
	var out := []
	for t in _eco.planet.tiles_within(tile, 2):
		if t == tile:
			continue
		var use := _eco.tile_use(t)
		if use != "":
			var is_ship: bool = _eco.capsule_id >= 0 and _eco.capsule()["tile"] == t
			out.append([spot(t), SHIP_ROOM if is_ship else HOUSE_ROOM if use == "building" else ROAD_ROOM])
		if not Land.is_open(_eco, t):
			out.append([_eco.planet.centers[t], SHORE_ROOM])
	return out


func _houses_near(tile: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in _eco.planet.tiles_within(tile, 2):
		if _eco.tile_use(t) == "building":
			out.append(_eco.building_at(t))
	return out


static func _in_cell(at: Vector3, middle: Vector3) -> Vector3:
	return (middle + (at - middle).limit_length(CELL)).normalized()


func nearest_tile(at: Vector3) -> int:
	var best := 0
	var most := -2.0
	for t in _eco.planet.tile_count():
		var dot := _eco.planet.centers[t].dot(at)
		if dot > most:
			most = dot
			best = t
	return best


## The tile of what stands at `at` (a house, a flag or a road), or -1.
func thing_at(at: Vector3) -> int:
	var road := -1
	for t in _eco.planet.tiles_within(nearest_tile(at), 1):
		var use := _eco.tile_use(t)
		if use == "":
			continue
		if use != "road" and spot(t).distance_to(at) < (TOUCH if use == "building" else ROAD_TOUCH):
			return t
		if use == "road":
			for n in _eco.planet.neighbours[t]:
				var on_road := Geometry3D.get_closest_point_to_segment(at, spot(t), spot(n))
				if on_road.distance_to(at) < ROAD_TOUCH and Roadworks.are_joined(_eco, t, n):
					road = t
	return road


# --- The ground -----------------------------------------------------------------------


## How many tiles feed a `type` on `tile`: of its ground, or free meadow for a
## garden; -1 for a type the ground does not matter to.
func feeding(type: String, tile: int) -> int:
	var found := 0
	if type == "farm":
		for t in _eco.planet.neighbours[tile]:
			found += int(Land.is_open(_eco, t) and _eco.tile_use(t) in ["", "flag", "road"])
		return mini(found, ROOM_YIELD.size() - 1)
	if not FED_BY.has(type):
		return -1
	for t in _eco.planet.tiles_within(tile, REACH):
		found += int(_eco.planet.terrain[t] == FED_BY[type] and not _eco.cleared.has(t) and not _eco.planet.frozen.has(t))
	return mini(found, YIELD.size() - 1)


## What the ground on `tile` makes of the work of a `type`, 1 if it does not care.
func ground(type: String, tile: int) -> float:
	var found := feeding(type, tile)
	if found < 0:
		return 1.0
	var rich := VALLEY if type == "farm" and _eco.planet.fertile.has(tile) else 1.0
	return ROOM_YIELD[found] * rich if type == "farm" else YIELD[found]


## What a `type` built on `tile` at `at` would work at.
func forecast(type: String, tile: int, at: Vector3) -> float:
	return clampf(ground(type, tile) * _sum(neighbours_of(type, at)), LEAST, MOST)


# --- Neighbours ---------------------------------------------------------------------


## How well `b` works where it stands, 1 without any neighbour that matters.
func share(b: Dictionary) -> float:
	if not _shares.has(b["id"]):
		var around := _sum(neighbours_of(b["type"], spot(b["tile"]), b["id"], true))
		_shares[b["id"]] = clampf(b["ground"] * around, LEAST, MOST)
	return _shares[b["id"]]


## Who around `at` matters to a `type`: [{id, type, at, gain}], each kind once.
func neighbours_of(type: String, at: Vector3, own := -1, finished := false) -> Array[Dictionary]:
	var likes: Dictionary = LIKES.get(type, {})
	var nearest := {}
	for b in _eco.buildings:
		if b["id"] == own or not likes.has(b["type"]) or b["state"] == Economy.State.DESTROYED:
			continue
		if finished and b["state"] != Economy.State.ACTIVE:
			continue
		var gap := spot(b["tile"]).distance_to(at)
		if gap < NEAR and (not nearest.has(b["type"]) or gap < nearest[b["type"]]["gap"]):
			nearest[b["type"]] = {
				"id": b["id"], "type": b["type"], "at": spot(b["tile"]), "gain": likes[b["type"]], "gap": gap,
			}
	var out: Array[Dictionary] = []
	out.assign(nearest.values())
	return out


## What a `type` at `at` would do to those who stand there already, in the same form.
func effect_on(type: String, at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in _eco.buildings:
		var gain: float = LIKES.get(b["type"], {}).get(type, 0.0)
		if gain == 0.0 or b["state"] == Economy.State.DESTROYED or spot(b["tile"]).distance_to(at) >= NEAR:
			continue
		if neighbours_of(b["type"], spot(b["tile"]), b["id"]).any(func(n: Dictionary) -> bool: return n["type"] == type):
			continue  # it has one of those already
		out.append({"id": b["id"], "type": b["type"], "at": spot(b["tile"]), "gain": gain})
	return out


## Good and bad of a place in one number, for the guide: 0 is neutral.
func worth(type: String, at: Vector3) -> float:
	var out := ground(type, nearest_tile(at)) - 1.0
	for n in neighbours_of(type, at) + effect_on(type, at):
		out += n["gain"]
	return out


static func _sum(list: Array[Dictionary]) -> float:
	var out := 1.0
	for n in list:
		out += n["gain"]
	return out
