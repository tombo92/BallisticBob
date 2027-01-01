class_name Landscape
extends RefCounted
## Rivers, mountains and valleys a level file lays over its planet. A place is
## given as [right, ahead] seen from the ship, in radians-like steps over the
## sphere; a third number (1 if left out) is how far up it stays, and below 0 the
## place lies on the far side. Nothing comes closer to the ship than `clear` tiles, and every tile
## that could be walked to before can still be walked to.
##
## {"rivers": [[place, place, ...]], "ranges": [[place, ...]], "theme": name, "clear": tiles,
##  "woods": [[right, ahead, tiles], ...]}

const CLEAR := 5  ## tiles around the ship that stay as they are, unless the level says otherwise
const PASS_EVERY := 4  ## one tile in this many along a range is a way through
const FOOT_ROCK := 2  ## one meadow tile in this many at a mountain's foot is stone
const THICK := 4  ## one meadow tile in this many stays a clearing in the woods
const VALLEY := 2  ## meadow this close to a river is fertile


static func apply(planet: Planet, home: int, data: Dictionary) -> void:
	planet.theme = data.get("theme", "")
	var near := {}
	for t in planet.tiles_within(home, int(data.get("clear", CLEAR))):
		near[t] = true
	var reachable := _walk_from(planet, home)
	for line: Array in data.get("rivers", []):
		for t in _line(planet, home, line):
			if not near.has(t) and planet.terrain[t] != Planet.Terrain.VEIN:
				planet.terrain[t] = Planet.Terrain.LAKE
				planet.river[t] = true
	for line: Array in data.get("ranges", []):
		var way := _line(planet, home, line)
		for i in way.size():
			var t := way[i]
			if i % PASS_EVERY != PASS_EVERY - 1 and not near.has(t) and _can_rise(planet, t):
				planet.terrain[t] = Planet.Terrain.PEAK
	_keep_open(planet, home, reachable)
	for wood: Array in data.get("woods", []):
		var middle := place(planet, home, wood)
		for t in [middle] + Array(planet.tiles_within(middle, int(wood[2]))):
			if planet.terrain[t] == Planet.Terrain.MEADOW and not near.has(t) and t % THICK != 0:
				planet.terrain[t] = Planet.Terrain.FOREST
	_stone_at_foot(planet, near)
	for t: int in planet.river:
		for n in planet.tiles_within(t, VALLEY):
			if planet.terrain[n] == Planet.Terrain.MEADOW:
				planet.fertile[n] = true


static func place(planet: Planet, home: int, at: Array) -> int:
	var up := planet.centers[home]
	var right := up.cross(Vector3.UP).normalized()
	var ahead := up.cross(right).normalized()
	var high: float = at[2] if at.size() > 2 else 1.0
	var want := (up * high + right * float(at[0]) + ahead * float(at[1])).normalized()
	var best := 0
	for t in planet.tile_count():
		if planet.centers[t].dot(want) > planet.centers[best].dot(want):
			best = t
	return best


static func _line(planet: Planet, home: int, stops: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in stops.size() - 1:
		var from := place(planet, home, stops[i])
		var to := place(planet, home, stops[i + 1])
		# Straight over whatever lies there, also over water.
		var at := from
		if out.is_empty():
			out.append(at)
		while at != to:
			var next := at
			for n in planet.neighbours[at]:
				if planet.centers[n].dot(planet.centers[to]) > planet.centers[next].dot(planet.centers[to]):
					next = n
			if next == at:
				break
			at = next
			out.append(at)
	return out


static func _can_rise(planet: Planet, t: int) -> bool:
	return planet.terrain[t] != Planet.Terrain.LAKE and planet.terrain[t] != Planet.Terrain.VEIN


## Tiles one can walk to from `from`, as a set.
static func _walk_from(planet: Planet, from: int) -> Dictionary:
	var seen := {from: true}
	var queue := [from]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		for n in planet.neighbours[t]:
			if not seen.has(n) and planet.is_walkable(n):
				seen[n] = true
				queue.append(n)
	return seen


## Cuts passes where mountains would shut land off.
static func _keep_open(planet: Planet, home: int, before: Dictionary) -> void:
	while true:
		var now := _walk_from(planet, home)
		var cut := -1
		for t: int in before:
			if now.has(t) or not planet.is_walkable(t):
				continue
			for n in planet.neighbours[t]:
				if planet.terrain[n] == Planet.Terrain.PEAK:
					cut = n
					break
			if cut != -1:
				break
		if cut == -1:
			return  # what is left out lies behind water only, and there bridges lead
		planet.terrain[cut] = Planet.Terrain.MEADOW


static func _stone_at_foot(planet: Planet, near: Dictionary) -> void:
	for t in planet.tile_count():
		if planet.terrain[t] != Planet.Terrain.PEAK:
			continue
		for n in planet.neighbours[t]:
			if planet.terrain[n] == Planet.Terrain.MEADOW and not near.has(n) and n % FOOT_ROCK == 0:
				planet.terrain[n] = Planet.Terrain.ROCK
