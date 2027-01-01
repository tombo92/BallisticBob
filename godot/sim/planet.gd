class_name Planet
extends RefCounted
## A small round planet: tiles on a subdivided icosahedron.
##
## Every vertex of an icosahedron whose faces are split into `frequency`²
## triangles becomes one tile. That gives 10·f² + 2 tiles: twelve of them
## have five neighbours (the old icosahedron corners), all others six, so
## the surface reads as a hex grid that wraps around the whole sphere.
## Plain data, no nodes: the simulation and the tests use it headless.

enum Terrain { MEADOW, FOREST, ROCK, ICE, LAKE, VEIN, PEAK, FORD, SPRING }

const TERRAIN_NAMES := ["meadow", "forest", "rock", "ice", "lake", "vein", "peak", "ford", "spring"]

var frequency: int
var seed_value: int
var theme := ""  ## how its mountains look, see Landscape and world/mountains.gd
var river := {}  ## tile -> true: water that a bridge can span
var fertile := {}  ## tile -> true: a valley floor, where things grow faster
var ore := {}  ## tile -> true: rock with ore in it; while it is empty, every rock has some
var frozen := {}  ## tile -> true: water under ice, which one can walk on (sim/frost.gd)
## Unit vectors, one per tile.
var centers: PackedVector3Array = PackedVector3Array()
## neighbours[i] = PackedInt32Array of the tiles that share an edge with i.
var neighbours: Array[PackedInt32Array] = []
## Terrain.* per tile.
var terrain: PackedInt32Array = PackedInt32Array()
## Triangles of the subdivided icosahedron (indices into centers), used by
## the view to build the tile polygons.
var triangles: PackedInt32Array = PackedInt32Array()


func _init(freq: int = 6, planet_seed: int = 1) -> void:
	frequency = maxi(1, freq)
	seed_value = planet_seed
	_build_geometry()
	_build_terrain()


func tile_count() -> int:
	return centers.size()


func is_buildable(tile: int) -> bool:
	return terrain[tile] == Terrain.MEADOW


func is_walkable(tile: int) -> bool:
	return (terrain[tile] != Terrain.LAKE or frozen.has(tile)) and terrain[tile] != Terrain.PEAK


## River that flows, so that a bridge makes sense.
func is_open_river(tile: int) -> bool:
	return river.has(tile) and terrain[tile] == Terrain.LAKE and not frozen.has(tile)


## Whether land lies on two sides of `tile` that do not touch each other.
func has_two_banks(tile: int) -> bool:
	var land := Array(neighbours[tile]).filter(func(n: int) -> bool: return is_walkable(n) and not frozen.has(n))
	for a: int in land:
		for b: int in land:
			if a != b and not are_neighbours(a, b):
				return true
	return false


## Turns the meadow within one step of `middle` into a lake, except `keep`.
func dig_lake(middle: int, keep: PackedInt32Array = []) -> void:
	for t in tiles_within(middle, 1):
		if terrain[t] == Terrain.MEADOW and not t in keep:
			terrain[t] = Terrain.LAKE


## Tiles reachable in at most `radius` steps from `tile`, the tile itself included.
func tiles_within(tile: int, radius: int) -> PackedInt32Array:
	var seen := {tile: true}
	var ring := PackedInt32Array([tile])
	var out := PackedInt32Array([tile])
	for _step in radius:
		var next := PackedInt32Array()
		for t in ring:
			for n in neighbours[t]:
				if not seen.has(n):
					seen[n] = true
					next.append(n)
					out.append(n)
		ring = next
	return out


## Walkable tile -> steps from `start`, whatever is built there.
func steps_from(start: int) -> Dictionary:
	var dist := {start: 0}
	var queue := [start]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		for n in neighbours[t]:
			if not dist.has(n) and is_walkable(n):
				dist[n] = dist[t] + 1
				queue.append(n)
	return dist


func are_neighbours(a: int, b: int) -> bool:
	return b in neighbours[a]


## Shortest walkable tile path from a to b (both included), or empty.
func tile_path(a: int, b: int) -> PackedInt32Array:
	if a == b:
		return PackedInt32Array([a])
	var prev := {a: -1}
	var queue := [a]
	var head := 0
	while head < queue.size():
		var t: int = queue[head]
		head += 1
		for n in neighbours[t]:
			if prev.has(n) or not is_walkable(n):
				continue
			prev[n] = t
			if n == b:
				var path := PackedInt32Array([b])
				var cur := t
				while cur != -1:
					path.append(cur)
					cur = prev[cur]
				path.reverse()
				return path
			queue.append(n)
	return PackedInt32Array()


## Shortest walk from `a` to `b` over dry ground, both ends included, even if `b`
## itself is built on. Empty if there is none.
func way(a: int, b: int) -> PackedInt32Array:
	var prev := {a: -1}
	var queue := [a]
	var head := 0
	while head < queue.size() and not prev.has(b):
		var t: int = queue[head]
		head += 1
		for n in neighbours[t]:
			if not prev.has(n) and (n == b or is_walkable(n)):
				prev[n] = t
				queue.append(n)
	var path := PackedInt32Array()
	var at: int = b if prev.has(b) else -1
	while at != -1:
		path.append(at)
		at = prev[at]
	path.reverse()
	return path


func _build_geometry() -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var ico := [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	var faces := [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var index_of := {}
	var links := []
	var f := frequency
	for face in faces:
		var a: Vector3 = ico[face[0]]
		var b: Vector3 = ico[face[1]]
		var c: Vector3 = ico[face[2]]
		# grid[i][j]: point i steps from a towards b, j steps towards c.
		var grid := []
		for i in f + 1:
			var row := []
			for j in f + 1 - i:
				var p := a + (b - a) * (float(i) / f) + (c - a) * (float(j) / f)
				row.append(_vertex_index(p.normalized(), index_of, links))
			grid.append(row)
		for i in f:
			for j in f - i:
				_add_triangle(grid[i][j], grid[i + 1][j], grid[i][j + 1], links)
				if j + 1 < f - i:
					_add_triangle(grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], links)
	# Packed arrays are values, so the lists are built as plain arrays first.
	for i in centers.size():
		var list: Array = links[i]
		list.sort()
		neighbours.append(PackedInt32Array(list))


func _vertex_index(p: Vector3, index_of: Dictionary, links: Array) -> int:
	# Shared edges produce the same point from two faces: key it by rounded coordinates.
	var key := Vector3i(roundi(p.x * 1e5), roundi(p.y * 1e5), roundi(p.z * 1e5))
	if index_of.has(key):
		return index_of[key]
	var idx := centers.size()
	index_of[key] = idx
	centers.append(p)
	links.append([])
	return idx


func _add_triangle(a: int, b: int, c: int, links: Array) -> void:
	triangles.append_array([a, b, c])
	_link(a, b, links)
	_link(b, c, links)
	_link(c, a, links)


static func _link(a: int, b: int, links: Array) -> void:
	if not b in links[a]:
		links[a].append(b)
	if not a in links[b]:
		links[b].append(a)


## Deterministic terrain from the seed: a few forest, rock, ice and crater
## patches on a meadow planet. Ice sits near the poles.
func _build_terrain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	terrain.resize(centers.size())
	terrain.fill(Terrain.MEADOW)
	var patches := [[Terrain.FOREST, 7, 0.36], [Terrain.ROCK, 5, 0.3], [Terrain.LAKE, 3, 0.2]]
	for patch in patches:
		for _n in patch[1]:
			var origin := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.7), rng.randf_range(-1, 1))
			origin = origin.normalized()
			for i in centers.size():
				if centers[i].distance_to(origin) < patch[2]:
					terrain[i] = patch[0]
	for i in centers.size():
		if absf(centers[i].y) > 0.86:
			terrain[i] = Terrain.ICE
