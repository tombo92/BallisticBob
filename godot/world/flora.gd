class_name Flora
extends Node3D
## Everything that grows and flies: mushroom woods, meadows, boulders, ice,
## butterflies and clouds. Where things stand comes from the tile number, so a
## planet always looks the same. A tile that gets used is cleared.

const SCALE := 0.1  ## Plants are modelled in tenths of the planet's radius
const CLOUDS := 9
## Terrain -> how many plants a tile gets, their kinds, smallest and largest
## size, and how far from the middle of the tile they may stand.
const GROWTH := [
	[
		[11, ["tuft", "tuft", "flower0", "meadow", "tuft", "tuft", "flower1", "tuft", "tuft", "flower2"], 0.7, 1.3, 0.92],
		[1, ["tuft", "bush", "flower1", "meadow", "bush", "flower0", "bush"], 0.8, 1.35, 0.8],
	],
	[
		[4, ["giant0", "giant1", "giant0", "giant2"], 0.65, 1.25, 0.8],
		[3, ["mushroom0", "mushroom1", "mushroom0", "mushroom2"], 0.42, 1.2, 0.72],
		[5, ["fern", "tuft", "bush", "fern", "flower0"], 0.8, 1.2, 0.88],
	],
	[[2, ["boulder0", "boulder1", "boulder1", "crystal"], 0.7, 1.35, 0.5]],
	[[2, ["ice", "frost", "ice", "frost", "frost"], 0.7, 1.4, 0.6]],
	[[1, ["lily"], 0.8, 1.5, 0.75]],
	[[1, ["glow_rock"], 2.1, 2.3, 0.1], [4, ["glow_rock", "boulder1"], 0.5, 0.9, 0.8]],
	[[3, ["boulder1", "boulder0", "boulder1"], 0.5, 1.0, 0.95]],
	[[1, ["lily"], 0.6, 1.0, 0.9]],
	[[5, ["boulder1", "boulder0", "pebble", "crystal"], 0.35, 0.7, 0.9]],
]
const ORE_ROCKS := [[2, ["ore_rock"], 1.2, 1.7, 0.45], [3, ["ore_rock", "boulder1"], 0.5, 0.8, 0.85]]
## What lies in the crater of a crash instead, for each ring of tiles round it.
const DEBRIS := [
	[],
	[[3, ["clod", "ember", "scrap", "clod", "pipe"], 0.6, 1.3, 0.8]],
	[[4, ["clod", "scrap", "pipe", "clod", "ember", "clod", "clod", "hatch"], 0.7, 1.7, 0.85]],
	[[3, ["clod", "clod", "burnt", "tuft"], 0.8, 1.7, 0.85], [1, ["burnt", "clod", "scrap", "hatch"], 0.8, 1.3, 0.7]],
]
const WINGS := [Color(1.0, 0.75, 0.35), Color(0.6, 0.8, 1.0), Color(1.0, 0.6, 0.75), Color(1.0, 0.98, 0.85)]
const STILL := ["jetty", "ice", "crystal", "clod", "scrap", "pipe", "hatch", "ember", "burnt", "lily",
		"pebble", "glow_rock", "ore_rock"]  ## no wind moves them
## Grow nowhere, so poison can not make them ill. What is left of the ship is no plant either.
const LIFELESS := ["jetty", "ice", "crystal", "clod", "scrap", "pipe", "hatch", "ember", "burnt",
		"pebble", "glow_rock", "ore_rock"]
## Have leaves cut out of a picture.
const LEAFY := ["tuft", "meadow", "fern", "bush"]
const NO_SHADOW := ["tuft", "meadow", "fern", "flower0", "flower1", "flower2", "lily", "pebble"]
const ROAD_ROOM := 0.042  ## that much is trodden at each side of a road
const HOUSE_ROOM := 0.085  ## planet radii around a house where nothing grows
const LOOK_ROUND := 6  ## pictures between two looks at which tiles are in use
const PARTS := 96  ## of the planet; those out of sight are not drawn
const TALL := 0.32  ## radians past the horizon where the cap of a giant mushroom still shows
const ASIDE := 0.1  ## that far beside the screen something may still throw its shadow into it
const SPROUT := 0.12  ## size of a mushroom that has just been planted
const RISE := 0.02  ## growth from one picture of a young mushroom to the next
const SHORE := [-0.0125, -0.003]  ## height of the ground where cane and pebbles are

## How a plant swings back that was pushed aside: swings in a second times TAU,
## for giants and for all others, and how soon it comes to rest.
const SWING := [7.5, 12.5]
const CALM := 0.24
const MOST_LEAN := [0.22, 0.45]  ## radians
const JUST_SEEN := 0.006  ## a smaller change of the lean is not drawn
const CAP_LEAN := 1.35  ## a bent stalk tilts its cap further than it leans itself

var changes := 0  ## goes up when plants come or go, see standing()
var _eco: Economy
var _ground: PlanetGround
var _fields := {}  ## kind -> PlantField
var _middles := PackedVector3Array()  ## of the parts of the planet
var _widths := PackedFloat32Array()  ## radians from there to the furthest plant of the part
var _tiles_of: Array[PackedInt32Array] = []  ## part -> the tiles its plants stand on
var _hidden := {}  ## parts that lie in thick fog altogether
var _sight_seen := -1  ## Sight.changes when that was worked out
var _seen := PackedInt32Array()  ## the parts that are shown
var _standing := {}  ## tile -> Array of [kind, index, transform] while it is free
var _before: Array = []  ## [kind, index, place before the crash, place after it]
var _wait := 0
var _felled := {}  ## tile -> what grew there before it was cleared
var _sprouting: Array = []  ## [kind, index, transform, age] plants that grow back
var _moved := 0  ## Sites.changes when the plants last made room
var _young := {}  ## tile -> what a gardener has planted there, [kind, index, transform] each
var _heights := {}  ## tile -> share of its growth that is shown
var _sown := {}  ## meadow tile -> the same plants, kept for the next time
var _wild := {}  ## sown tiles that were woods already when this was built
var _known_sown := 0
var _leaving: Array = []  ## [kind, index, transform, age] plants that shrink away
var _bent := {}  ## "kind index" -> {plant, lean, speed, push, shown} while it sways
var _sky := Node3D.new()
var _extras: Array[Node3D] = []


func _init(eco: Economy, ground: PlanetGround) -> void:
	_eco = eco
	_ground = ground
	_wild = eco.sown.duplicate()
	_known_sown = _wild.size()
	var spots := {}
	for t in eco.planet.tile_count():
		if eco.tile_use(t) == "":
			_plant(t, spots)
	for i in PARTS:
		var high := 1.0 - 2.0 * (i + 0.5) / PARTS
		_middles.append(Vector3(cos(i * 2.4) * sqrt(1.0 - high * high), high, sin(i * 2.4) * sqrt(1.0 - high * high)))
		_seen.append(i)
	_widths.resize(PARTS)
	for kind in spots:
		_fields[kind] = _field(kind, spots[kind])
	if eco.frost == null:
		_add_butterflies()
		_add_fish()
	_add_clouds()


func _process(delta: float) -> void:
	_sky.rotate_y(delta * 0.012)
	_wait -= 1
	if _wait <= 0:
		_wait = LOOK_ROUND
		for t: int in _eco.cleared:
			if _standing.has(t):
				_felled[t] = (_standing[t] as Array).duplicate()
				clear(t)
		_raise_young()
		for t: int in _felled.keys():
			if not _eco.cleared.has(t):
				for plant in _felled[t]:
					_sprouting.append([plant[0], plant[1], plant[2], 0.0])
				_standing[t] = _felled[t]
				changes += 1
				_felled.erase(t)
		for t in _standing.keys():
			if _eco.tile_use(t) != "":
				clear(t, _eco.tile_use(t) in ["road", "flag"])
		if _eco.sites.changes != _moved:
			_moved = _eco.sites.changes
			for t: int in _eco.sites.spots:
				_clear_round(t)
	for plant in _leaving.duplicate():
		plant[3] += delta * 2.5
		var xf: Transform3D = plant[2]
		xf.basis = xf.basis.scaled(Vector3.ONE * maxf(0.001, 1.0 - plant[3]))
		(_fields[plant[0]] as PlantField).move(plant[1], xf)
		if plant[3] >= 1.0:
			_leaving.erase(plant)
	for plant in _sprouting.duplicate():
		plant[3] += delta * 0.4
		var xf: Transform3D = plant[2]
		xf.basis = xf.basis.scaled(Vector3.ONE * clampf(plant[3], 0.001, 1.0))
		(_fields[plant[0]] as PlantField).move(plant[1], xf)
		_bent.erase(_name(plant))
		if plant[3] >= 1.0:
			_sprouting.erase(plant)
	_swing(delta)
	for kind: String in _fields:
		(_fields[kind] as PlantField).refresh()


## What gardeners have planted comes up bit by bit, and stays once it is grown.
func _raise_young() -> void:
	for t: int in _eco.seedlings:
		if not _young.has(t):
			_young[t] = _felled[t] if _felled.has(t) else _sow(t)
			_heights[t] = -1.0
		var share := lerpf(SPROUT, 1.0, Grove.growth(_eco, t))
		if share - _heights[t] >= RISE or share < _heights[t]:
			_heights[t] = share
			_size_young(t, share)
	if _eco.sown.size() != _known_sown:
		_known_sown = _eco.sown.size()
		for t: int in _eco.sown:
			# Grown up while nobody was looking.
			if not _sown.has(t) and not _wild.has(t):
				_young[t] = _sow(t)
				_heights[t] = 1.0
	for t: int in _young.keys():
		if _eco.seedlings.has(t):
			continue
		if _eco.planet.terrain[t] == Planet.Terrain.FOREST and not _eco.cleared.has(t):
			_size_young(t, 1.0)
			if not _standing.has(t):
				_standing[t] = []
			_standing[t] = _standing[t] + _young[t]
			changes += 1
			_felled.erase(t)
		else:
			for plant in _young[t]:
				var xf: Transform3D = plant[2]
				_leaving.append([plant[0], plant[1], Transform3D(xf.basis.scaled(Vector3.ONE * _heights[t]), xf.origin), 0.0])
		_young.erase(t)


func _size_young(tile: int, share: float) -> void:
	for plant in _young[tile]:
		var xf: Transform3D = plant[2]
		xf.basis = xf.basis.scaled(Vector3.ONE * share)
		(_fields[plant[0]] as PlantField).move(plant[1], xf)


## New mushrooms for a meadow that had none. The grass stays.
func _sow(tile: int) -> Array:
	if not _sown.has(tile):
		var rng := RandomNumberGenerator.new()
		rng.seed = tile * 7919 + _eco.planet.seed_value
		_sown[tile] = []
		for plant: Array in _places(tile, GROWTH[Planet.Terrain.FOREST].slice(0, 2), rng):
			if _fields.has(plant[0]):
				var gone := Transform3D((plant[1] as Transform3D).basis.scaled(Vector3.ONE * 0.001), plant[1].origin)
				var number := (_fields[plant[0]] as PlantField).add(gone, _part_at(gone.origin.normalized()))
				_sown[tile].append([plant[0], number, plant[1]])
	return _sown[tile]


## Draws only what a camera at `eye` with these `sides` of its picture sees,
## all in the frame of the planet.
func look_from(eye: Vector3, sides: Array[Plane]) -> void:
	var far := maxf(eye.length(), 1.001)
	var up := eye / far
	var horizon := acos(1.0 / far) + TALL
	var seen := PackedInt32Array()
	for i in PARTS:
		if _widths[i] == 0.0 or _hidden.has(i) or up.angle_to(_middles[i]) > horizon + _widths[i]:
			continue
		var beside := false
		for side in sides:
			if side.distance_to(_middles[i]) > _widths[i] + ASIDE:
				beside = true
				break
		if not beside:
			seen.append(i)
	if seen == _seen:
		return
	_seen = seen
	for kind: String in _fields:
		(_fields[kind] as PlantField).show_parts(seen)


## Parts of the planet nobody has seen need not be drawn: the fog covers them.
func hide_unknown(sight: Sight) -> void:
	if sight.changes == _sight_seen:
		return
	_sight_seen = sight.changes
	if _tiles_of.is_empty():
		for i in PARTS:
			var near := PackedInt32Array()
			for t in _eco.planet.tile_count():
				if _eco.planet.centers[t].angle_to(_middles[i]) < _widths[i] + SCALE:
					near.append(t)
			_tiles_of.append(near)
	_hidden.clear()
	for i in PARTS:
		if not Array(_tiles_of[i]).any(sight.knows):
			_hidden[i] = true


## Lets everything on `tile` shrink away. What is small stays beside a road.
func clear(tile: int, road := false) -> void:
	for plant in _standing.get(tile, []):
		if road and plant[0] in NO_SHADOW and _beside_road(tile, plant[2].origin.normalized()):
			continue
		_let_go(plant)
	_standing.erase(tile)
	changes += 1


## What stands beside the middle of its tile needs room on the tiles around it too.
func _clear_round(tile: int) -> void:
	var at := _eco.sites.spot(tile)
	var room := HOUSE_ROOM if _eco.tile_use(tile) == "building" else ROAD_ROOM
	for t in _eco.planet.neighbours[tile]:
		if not _standing.has(t):
			continue
		changes += 1
		_standing[t] = (_standing[t] as Array).filter(func(plant: Array) -> bool:
			if (plant[2] as Transform3D).origin.normalized().distance_to(at) > room:
				return true
			_let_go(plant)
			return false)


func _let_go(plant: Array) -> void:
	_bent.erase(_name(plant))
	_leaving.append([plant[0], plant[1], plant[2], 0.0])


## What stands on `tile`, as [kind, index, transform] each. Only to be read.
func standing(tile: int) -> Array:
	return _standing.get(tile, [])


## Whether plants of `kind` give way to whoever pushes them.
static func bends(kind: String) -> bool:
	return not (kind.begins_with("boulder") or kind in STILL)


## Something leans on `plant` of standing(): it gives way along `push`, whose length
## is the angle. Call this in every picture as long as it does; then the plant swings back.
func nudge(plant: Array, push: Vector3) -> void:
	var key := _name(plant)
	if not _bent.has(key):
		if push.is_zero_approx():
			return
		_bent[key] = {"plant": plant, "lean": Vector3.ZERO, "speed": Vector3.ZERO, "push": Vector3.ZERO,
			"shown": Vector3.ZERO}
	_bent[key]["push"] += push


func _swing(delta: float) -> void:
	for key: String in _bent.keys():
		var b: Dictionary = _bent[key]
		var plant: Array = b["plant"]
		var own := 0 if plant[0].begins_with("giant") else 1
		var pull: float = SWING[own]
		var push: Vector3 = (b["push"] as Vector3).limit_length(MOST_LEAN[own])
		b["push"] = Vector3.ZERO
		# In small steps, or a slow picture would throw it about.
		var left := minf(delta, 0.1)
		while left > 0.0:
			var step := minf(left, 0.017)
			left -= step
			b["speed"] += ((push - b["lean"]) * pull * pull - b["speed"] * 2.0 * CALM * pull) * step
			b["lean"] += b["speed"] * step
		var still: bool = push == Vector3.ZERO and b["lean"].length() < 0.003 and b["speed"].length() < 0.02
		# One that is held aside costs nothing: a field that changes is sent to the graphics chip anew.
		if still or (b["lean"] as Vector3).distance_to(b["shown"]) > JUST_SEEN:
			b["shown"] = b["lean"]
			(_fields[plant[0]] as PlantField).move(plant[1], plant[2] if still else leaning(plant[2], b["lean"]))
		if still:
			_bent.erase(key)


## `at` bent by `lean`, with its foot where it was.
static func leaning(at: Transform3D, lean: Vector3) -> Transform3D:
	var angle := lean.length()
	var axis := at.origin.cross(lean)
	if angle < 0.0001 or axis.is_zero_approx():
		return at
	axis = axis.normalized()
	var cap := Basis(axis, angle * CAP_LEAN) * at.basis
	return Transform3D(Basis(cap.x, at.basis.y.rotated(axis, angle), cap.z), at.origin)


static func _name(plant: Array) -> String:
	return "%s %d" % [plant[0], plant[1]]


## Whether only grass and flowers grow nearer to the middle of `tile`, or to
## `at` on it, than `room`.
func is_clear(tile: int, room: float, at := Vector3.ZERO) -> bool:
	var middle := _eco.planet.centers[tile] if at == Vector3.ZERO else at
	for t in _eco.planet.tiles_within(tile, 1):
		for plant: Array in _standing.get(t, []):
			if not plant[0] in NO_SHADOW and (plant[2] as Transform3D).origin.normalized().distance_to(middle) < room:
				return false
	return true


func _beside_road(tile: int, dir: Vector3) -> bool:
	var here := _eco.sites.spot(tile)
	if here.distance_to(dir) < ROAD_ROOM * 1.5:
		return false
	for other in _eco.planet.neighbours[tile]:
		if _eco.tile_use(other) == "":
			continue
		if Geometry3D.get_closest_point_to_segment(dir, here, _eco.sites.spot(other)).distance_to(dir) < ROAD_ROOM:
			return false
	return true


## The plants as they stood before the ship fell, or what is left of them.
func show_crash(fallen: bool) -> void:
	for plant in _before:
		(_fields[plant[0]] as PlantField).move(plant[1], plant[3 if fallen else 2])


## For slow phones: `share` of the grass and flowers, and at half of them the
## insects and clouds go too.
func thin(share: float) -> void:
	for kind: String in _fields:
		if kind in NO_SHADOW:
			(_fields[kind] as PlantField).thin(share)
	for node in _extras:
		node.visible = share > 0.5


## What grows or lies on `t`; rocks with the only ore of a planet can be told from others.
func _growth(t: int) -> Array:
	return ORE_ROCKS if _eco.planet.ore.has(t) else GROWTH[_eco.planet.terrain[t]]


func _plant(t: int, spots: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 7919 + _eco.planet.seed_value
	_standing[t] = []
	var ring := _ground.ring_of(t)
	if ring < DEBRIS.size() and (ring < 3 or _eco.planet.terrain[t] == Planet.Terrain.MEADOW):
		_grow(t, _growth(t), spots, rng, -1)
		_grow(t, DEBRIS[ring], spots, rng, 1)
	else:
		_grow(t, _growth(t), spots, rng, 0)
	if _eco.planet.terrain[t] == Planet.Terrain.LAKE or _eco.planet.terrain[t] == Planet.Terrain.FORD:
		_grow_shore(t, spots, rng)


## Cane in clumps and pebbles along the water of lake tile `t`.
func _grow_shore(t: int, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var up := _eco.planet.centers[t]
	for i in 70:
		var side := tangent(up).rotated(up, rng.randf() * TAU)
		var dir := (up + side * rng.randf_range(0.05, 0.13)).normalized()
		var h := _ground.bed_at(dir, t) - 1.0
		if h < SHORE[0] or h > SHORE[1]:
			continue
		var kind := "cane" if PlanetGround.noise(dir * 17.0) > 0.52 else "pebble"
		if kind == "pebble" and i % 3 > 0:
			continue
		var xf := stand(dir, 1.0 + h - 0.001, side.rotated(up, rng.randf() * TAU), rng.randf_range(0.7, 1.25) * SCALE)
		spots.get_or_add(kind, []).append(xf)
	_grow_rocks(t, spots, rng)
	if _eco.planet.terrain[t] == Planet.Terrain.LAKE and t % 4 == 1:
		_grow_jetty(t, spots, rng)


## Rocks that stand in the shallows, a big one with small ones round it.
func _grow_rocks(t: int, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var up := _eco.planet.centers[t]
	var groups := 0
	for i in 40:
		var side := tangent(up).rotated(up, rng.randf() * TAU)
		var dir := (up + side * rng.randf_range(0.06, 0.13)).normalized()
		var h := _ground.bed_at(dir, t) - 1.0
		if h < SHORE[0] or h > SHORE[1] or PlanetGround.noise(dir * 9.0) > 0.56:
			continue
		for k in 3:
			var near := (dir + side.rotated(up, k * 2.1) * 0.014 * mini(k, 1)).normalized()
			var size := (rng.randf_range(0.5, 0.8) if k == 0 else rng.randf_range(0.24, 0.4)) * SCALE
			var kind := "boulder%d" % (rng.randi() % 2)
			var foot := _ground.bed_at(near, t) - 0.002
			spots.get_or_add(kind, []).append(stand(near, foot, side.rotated(up, rng.randf() * TAU), size))
		groups += 1
		if groups == 3:
			return


## One landing stage where the shore of this lake tile is found.
func _grow_jetty(t: int, spots: Dictionary, rng: RandomNumberGenerator) -> void:
	var up := _eco.planet.centers[t]
	var start := rng.randf() * TAU
	for turn in 8:
		var side := tangent(up).rotated(up, start + turn * TAU / 8.0)
		# Outwards from the middle until the ground comes out of the water.
		for step in 16:
			var dir := (up + side * (0.03 + 0.008 * step)).normalized()
			if _ground.bed_at(dir, t) < Lakes.LEVEL:
				continue
			var out := (up - dir).slide(dir).normalized()
			spots.get_or_add("jetty", []).append(stand(dir, Lakes.LEVEL, out, 0.7 * SCALE))
			_clear_cane(spots, dir)
			return


## No cane grows through a landing stage.
func _clear_cane(spots: Dictionary, at: Vector3) -> void:
	var cane: Array = spots.get("cane", [])
	for i in cane.size():
		var xf: Transform3D = cane[i]
		if xf.origin.normalized().distance_to(at) < 0.06:
			cane[i] = Transform3D(xf.basis.scaled(Vector3.ONE * 0.001), xf.origin)


## `when` says when it is there: -1 only before the crash, 1 only after it, 0 always.
func _grow(t: int, rows: Array, spots: Dictionary, rng: RandomNumberGenerator, when: int) -> void:
	for plant: Array in _places(t, rows, rng, when < 0):
		var kind: String = plant[0]
		var xf: Transform3D = plant[1]
		if not spots.has(kind):
			spots[kind] = []
		var gone := Transform3D(xf.basis.scaled(Vector3.ONE * 0.001), xf.origin)
		if when != 0:
			_before.append([kind, spots[kind].size(), gone if when > 0 else xf, gone if when < 0 else xf])
		elif _ground.ring_of(t) < 99:
			var dir := xf.origin.normalized()
			var flat := Transform3D(xf.basis, dir * (_ground.bed_at(dir, t, true) - 0.001))
			_before.append([kind, spots[kind].size(), flat, xf])
		if when >= 0:
			_standing[t].append([kind, spots[kind].size(), xf])
		spots[kind].append(gone if when < 0 else xf)


## Where the plants of `rows` stand on tile `t`, as [kind, transform]. `old`: on the ground before the crash.
func _places(t: int, rows: Array, rng: RandomNumberGenerator, old := false) -> Array:
	var out := []
	var up := _eco.planet.centers[t]
	var side := tangent(up)
	for row in rows:
		var start := rng.randf() * TAU
		for i in row[0]:
			# Spread like the seeds of a sunflower, then shaken a little.
			var turn: float = start + i * 2.4 + rng.randf_range(-0.4, 0.4)
			var far: float = row[4] * SCALE * sqrt((i + 0.5) / row[0])
			var dir := (up + side.rotated(up, turn) * far).normalized()
			var kind: String = row[1][rng.randi() % row[1].size()]
			# The first one is the big one, the others its company.
			var share := rng.randf() * (1.0 if i == 0 else 0.55)
			var size: float = lerpf(row[2], row[3], share) * SCALE
			var high := _ground.bed_at(dir, t, old) - 0.001
			if kind == "lily":
				high = Lakes.LEVEL + 0.001
			out.append([kind, stand(dir, high, side.rotated(up, rng.randf() * TAU), size)])
	return out


## A frame at `dir`, `far` from the planet's middle, that looks towards `ahead`.
static func stand(dir: Vector3, far: float, ahead: Vector3, size: float) -> Transform3D:
	var right := dir.cross(ahead).normalized()
	return Transform3D(Basis(right * size, dir * size, right.cross(dir) * size), dir * far)


## The part of the planet `dir` is in. It counts as wide enough to hold a plant there.
func _part_at(dir: Vector3) -> int:
	var best := 0
	for i in PARTS:
		if dir.dot(_middles[i]) > dir.dot(_middles[best]):
			best = i
	_widths[best] = maxf(_widths[best], dir.angle_to(_middles[best]))
	return best


func _field(kind: String, places: Array) -> PlantField:
	var parts := PackedInt32Array()
	for place: Transform3D in places:
		parts.append(_part_at(place.origin.normalized()))
	var still := kind.begins_with("boulder") or kind in STILL
	var node := PlantField.new(Plants.mesh(kind), places, parts, PARTS, still, lives(kind))
	node.material_override = Materials.shaded("leafy" if kind in LEAFY else "plant")
	if kind in NO_SHADOW:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func lives(kind: String) -> bool:
	return not (kind.begins_with("boulder") or kind in LIFELESS)


func _add_butterflies() -> void:
	var places := []
	for t in _standing:
		if _eco.planet.terrain[t] == Planet.Terrain.MEADOW and t % 7 == 0:
			places.append(_eco.planet.centers[t])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Plants.mesh("butterfly")
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, stand(places[i], 1.0, tangent(places[i]), 0.0085))
		mm.set_instance_color(i, Color(WINGS[i % WINGS.size()], fposmod(i * 0.618, 1.0)))
	_extra(mm, "flutter", self)


func _add_fish() -> void:
	var places := []
	for t in _eco.planet.tile_count():
		if _eco.planet.terrain[t] == Planet.Terrain.LAKE and t % 2 == 0:
			var up := _eco.planet.centers[t]
			places.append(stand(up, Lakes.LEVEL, tangent(up).rotated(up, t * 1.3), 0.011))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Plants.mesh("fish")
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.414, 1.0), 0))
	_extra(mm, "leap", self)


func _add_clouds() -> void:
	add_child(_sky)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Plants.mesh("cloud")
	mm.instance_count = CLOUDS
	for i in CLOUDS:
		var high := 1.0 - 2.0 * (i + 0.5) / CLOUDS
		var a := i * 2.4
		var dir := Vector3(cos(a) * sqrt(1.0 - high * high), high, sin(a) * sqrt(1.0 - high * high))
		mm.set_instance_transform(i, stand(dir, 1.25, tangent(dir), 0.05 + 0.025 * (i % 3)))
	_extra(mm, "cloud", _sky)


func _extra(mm: MultiMesh, look: String, parent: Node3D) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Materials.shaded(look)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	_extras.append(node)


static func tangent(up: Vector3) -> Vector3:
	return (Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).cross(up).normalized()
