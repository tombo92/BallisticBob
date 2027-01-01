class_name Roadworks
extends RefCounted
## Roads the player draws with a finger: a new one from a flag, or another way
## for one that is there. Whoever draws does not have to hit tiles. The road
## takes the free tiles nearest to the line and bends along it.

## Feet make the road: after this many wares a stretch becomes the next kind.
## Trail through the grass, dirt road, cobbles, paved road.
const WEAR := [0, 4, 14, 32]
const PACE := [1.0, 1.1, 1.25, 1.4]  ## how fast carriers are on each
const OFF_LINE := 3.0  ## what a tile far from the line costs, one on it costs STEP
const STEP := 0.15
const WIDE := 0.16  ## beyond this distance a tile counts as far from the line


static func level_of(road: Dictionary) -> int:
	var level := 0
	while level < WEAR.size() - 1 and road["wear"] >= WEAR[level + 1]:
		level += 1
	return level


## The least used stretch of the way through `tile`, or -1 without a road there.
static func way_level(eco: Economy, tile: int) -> int:
	var way := way_of(eco, tile)
	if way.is_empty():
		return -1
	var level := WEAR.size() - 1
	for id in way["roads"]:
		level = mini(level, level_of(eco.roads[id]))
	return level


## The whole way that the road on `tile` belongs to, past flags where nothing
## else happens: {a, b, roads, flags}, or {} if there is none.
static func way_of(eco: Economy, tile: int) -> Dictionary:
	var first := {}
	for r in eco.roads:
		if not r["gone"] and tile in (r["path"] as PackedInt32Array).slice(1, -1):
			first = r
	return _whole(eco, first) if not first.is_empty() else {}


static func _whole(eco: Economy, first: Dictionary) -> Dictionary:
	var way := {"a": first["a"], "b": first["b"], "roads": [first["id"]], "flags": []}
	for end: String in ["a", "b"]:
		while way["a"] != way["b"]:
			var next := _goes_on(eco, way[end], way["roads"])
			if next.is_empty():
				break
			way["flags"].append(way[end])
			way["roads"].append(next["id"])
			way[end] = next["b"] if next["a"] == way[end] else next["a"]
	return way


## The one other road at `flag`, if it is only a stop on the way.
static func _goes_on(eco: Economy, flag: int, known: Array) -> Dictionary:
	if eco.buildings.any(func(b: Dictionary) -> bool:
			return b["flag"] == flag and b["state"] != Economy.State.DESTROYED):
		return {}
	var others := eco.roads.filter(func(r: Dictionary) -> bool:
		return not r["gone"] and flag in [r["a"], r["b"]] and not r["id"] in known)
	return others[0] if others.size() == 1 else {}


## Takes the road on `tile` away, unless somebody needs it. Returns "" or the problem.
static func remove(eco: Economy, tile: int) -> String:
	var way := way_of(eco, tile)
	if way.is_empty():
		return "no road there"
	if _is_needed(eco, way):
		return "road is needed"
	for id in way["roads"]:
		for t in eco.roads[id]["path"].slice(1, -1):
			eco.unwanted[t] = true
	_take_up(eco, way)
	return ""


## A road from `flag` along `line` to where it ends. Returns "" or the problem.
static func draw(eco: Economy, flag: int, line: PackedVector3Array) -> String:
	if line.size() < 2:
		return "same flag"
	var goal := eco.sites.nearest_tile(line[-1])
	if not eco.flags.has(goal):
		for t in eco.planet.neighbours[goal]:
			if eco.flags.has(t) and t != flag and eco.sites.spot(t).distance_to(line[-1]) < Sites.CELL:
				goal = t
				break
	if goal == flag:
		return "same flag"
	var is_new := not eco.flags.has(goal)
	if is_new and not eco.place_flag(goal):
		return "no room for a flag"
	if is_new:
		eco.sites.ease_aside(goal, line[-1])
	if lay(eco, flag, goal, line) != -1:
		return ""
	if is_new:
		drop_flag(eco, goal)
	return "no free way"


## Builds the road from flag to flag along `line`. Returns the id of its last
## part or -1.
static func lay(eco: Economy, a: int, b: int, line: PackedVector3Array) -> int:
	var full := line.duplicate()
	var start := eco.sites.spot(a)
	var end := eco.sites.spot(b)
	if start.distance_to(line[-1]) + end.distance_to(line[0]) < start.distance_to(line[0]) + end.distance_to(line[-1]):
		full.reverse()
	full.insert(0, start)
	full.append(end)
	var path := _path_along(eco, a, b, full)
	if path.size() < 2:
		return -1
	for t in path.slice(1, -1):
		eco.sites.ease_aside(t, _nearest_on(full, eco.planet.centers[t]))
	return lay_path(eco, path)


static func _nearest_on(line: PackedVector3Array, at: Vector3) -> Vector3:
	var best := line[0]
	for i in line.size() - 1:
		var p := Geometry3D.get_closest_point_to_segment(at, line[i], line[i + 1])
		if p.distance_to(at) < best.distance_to(at):
			best = p
	return best.normalized()


## The free tiles from flag to flag that follow `line` best.
static func _path_along(eco: Economy, a: int, b: int, line: PackedVector3Array) -> PackedInt32Array:
	var cost := {a: 0.0}
	var prev := {a: -1}
	var open := {a: true}
	while not open.is_empty():
		var t := -1
		for o in open:
			if t == -1 or cost[o] < cost[t]:
				t = o
		if t == b:
			break
		open.erase(t)
		for n in eco.planet.neighbours[t]:
			if n != b and not is_free(eco, n):
				continue
			var off := _nearest_on(line, eco.planet.centers[n]).distance_to(eco.planet.centers[n])
			var c: float = cost[t] + STEP + OFF_LINE * smoothstep(0.04, WIDE, off)
			if not cost.has(n) or c < cost[n] - 1e-9:
				cost[n] = c
				prev[n] = t
				open[n] = true
	var path := PackedInt32Array()
	var at: int = b if prev.has(b) else -1
	while at != -1:
		path.append(at)
		at = prev[at]
	path.reverse()
	return path


## Whether somebody cannot reach Bob's ship without `way`.
static func _is_needed(eco: Economy, way: Dictionary) -> bool:
	var seen := {eco.capsule()["flag"]: true}
	var queue := [eco.capsule()["flag"]]
	while not queue.is_empty():
		var f: int = queue.pop_back()
		for r in eco.roads:
			if r["gone"] or r["id"] in way["roads"] or not f in [r["a"], r["b"]]:
				continue
			var to: int = r["b"] if r["a"] == f else r["a"]
			if not seen.has(to):
				seen[to] = true
				queue.append(to)
	return eco.buildings.any(func(b: Dictionary) -> bool:
		return b["state"] != Economy.State.DESTROYED and not seen.has(b["flag"]))


## The road goes; what lies at its flags waits at the end that is nearer to Bob's ship.
static func _take_up(eco: Economy, way: Dictionary) -> void:
	var home: int = eco.capsule()["flag"]
	var end: int = way["a"] if eco._distance(way["a"], home) <= eco._distance(way["b"], home) else way["b"]
	var left := []
	for id in way["roads"]:
		var road: Dictionary = eco.roads[id]
		_drop_road(eco, road)
	for f in way["flags"]:
		left.append_array(eco.flags[f])
		drop_flag(eco, f)
	for id in left:
		eco.wares[id]["carried"] = false
		eco.wares[id]["flag"] = end
		(eco.flags[end] as Array).append(id)


## The way that `road` belongs to goes, and flags that lead nowhere then. Their
## wares come back to the ship.
static func give_up(eco: Economy, road: Dictionary) -> void:
	var way := _whole(eco, road)
	_take_up(eco, way)
	var home: int = eco.capsule()["flag"]
	for end: int in [way["a"], way["b"]]:
		if end == home or not eco.flags.has(end) or _has_road(eco, end) \
				or eco.buildings.any(func(b: Dictionary) -> bool:
					return b["flag"] == end and b["state"] != Economy.State.DESTROYED):
			continue
		for id in eco.flags[end]:
			eco.wares[id]["flag"] = home
			(eco.flags[home] as Array).append(id)
		drop_flag(eco, end)


static func _has_road(eco: Economy, flag: int) -> bool:
	return eco.roads.any(func(r: Dictionary) -> bool: return not r["gone"] and flag in [r["a"], r["b"]])


# --- Laying and taking up ---------------------------------------------------------------


## Builds the road along `path`, with flags on the way. Returns the id of its
## last part or -1.
static func lay_path(eco: Economy, path: PackedInt32Array) -> int:
	var from := 0
	for i in range(Economy.LEG, path.size() - Economy.LEG):
		if i - from >= Economy.LEG and eco.place_flag(path[i]):
			eco.build_road(path.slice(from, i + 1))
			from = i
	return eco.build_road(path.slice(from))


## A flag goes onto the road on `tile`, which is two roads from then on.
static func split(eco: Economy, tile: int) -> bool:
	if eco.tile_use(tile) != "road" or eco.planet.terrain[tile] == Planet.Terrain.FORD:
		return false
	var road := {}
	for r in eco.roads:
		if not r["gone"] and tile in r["path"]:
			road = r
	var path: PackedInt32Array = road["path"]
	var at := path.find(tile)
	for part: PackedInt32Array in [path.slice(0, at + 1), path.slice(at)]:
		eco.roads.append({"id": eco.roads.size(), "path": part, "a": part[0], "b": part[-1], "gone": false,
			"wear": road["wear"], "split": true})
	road["gone"] = true
	eco._occupied.erase(tile)
	eco.flags[tile] = []
	eco._routes_dirty = true
	return true


## Nothing stands on `tile` and a road could lead over it.
static func is_free(eco: Economy, tile: int) -> bool:
	return Land.is_open(eco, tile) and eco.tile_use(tile) == "" and not Pathways.is_foul(eco, tile)


## Whether a road leads from one of the neighbours `a` and `b` straight to the other.
static func are_joined(eco: Economy, a: int, b: int) -> bool:
	return eco.roads.any(func(r: Dictionary) -> bool:
		var path: PackedInt32Array = r["path"]
		for i in path.size() - 1:
			if not r["gone"] and (path[i] == a and path[i + 1] == b or path[i] == b and path[i + 1] == a):
				return true
		return false)


## A road that goes keeps its place in the list, because everybody knows roads
## by their number.
static func _drop_road(eco: Economy, road: Dictionary) -> void:
	road["gone"] = true
	for t in road["path"].slice(1, -1):
		eco._occupied.erase(t)
		eco.sites.clear(t)
	eco._routes_dirty = true


## Unless a road still needs it.
static func drop_flag(eco: Economy, tile: int) -> void:
	if _has_road(eco, tile):
		return
	eco.flags.erase(tile)
	eco.sites.clear(tile)
	eco._routes_dirty = true
