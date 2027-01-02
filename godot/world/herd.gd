class_name Herd
extends RefCounted
## Where the animals of the mushroom woods are and what they are up to: they
## walk round the stalks, push caps aside, nibble at mushrooms, graze and go to
## drink where water is near. For looks only. The simulation knows one animal
## per tile (sim/land.gd) and nothing of its ways; world/wildlife.gd draws them.

enum Does { WALK, GRAZE, NIBBLE, DRINK }

## By Land.Game, in planet radii: how far it gets in a second, how wide it is
## and up to which height it touches what it passes.
const SPEED := [0.032, 0.02, 0.026]
const GIRTH := [0.017, 0.02, 0.016]
const TALL := [0.026, 0.085, 0.115]
## The height of its mouth at rest, in units of its model. For a drifter, which
## eats with its arms, this is how high it floats.
const REST := [0.13, 0.48, 0.75]
const LASTS := {Does.GRAZE: Vector2(4.0, 7.0), Does.NIBBLE: Vector2(5.0, 9.0), Does.DRINK: Vector2(4.5, 7.0)}
const THIRST := 0.45  ## share of its stops that are at the water, if there is any
const HUNGER := 0.6  ## and of the others, those at a mushroom
## Plant -> [radius of the stalk, of the cap, height of its rim, of the top], in
## units of its model. Nothing walks through a stalk; what is not listed is trodden on.
const SHAPES := {
	"mushroom0": [0.055, 0.215, 0.29, 0.48], "mushroom1": [0.055, 0.215, 0.29, 0.48],
	"mushroom2": [0.055, 0.215, 0.29, 0.48], "giant0": [0.068, 0.36, 0.64, 0.92],
	"giant1": [0.084, 0.44, 0.48, 0.69], "giant2": [0.054, 0.29, 0.79, 1.12], "bush": [0.06, 0.2, 0.05, 0.28],
	"fern": [0.0, 0.18, 0.05, 0.2], "cane": [0.05, 0.1, 0.1, 0.4], "boulder0": [0.35, 0.35, 0.0, 0.4],
	"boulder1": [0.3, 0.3, 0.0, 0.6], "ore_rock": [0.3, 0.3, 0.0, 0.4], "crystal": [0.2, 0.2, 0.0, 0.3],
	"jetty": [0.3, 0.3, 0.0, 0.1],
}
const FOOD := ["mushroom0", "mushroom1", "mushroom2", "giant0", "giant1", "giant2"]
const AROUND := 0.075  ## what stands nearer than this is looked at in every picture
const STRIDE := 0.02  ## after that much of a walk it is searched anew
const ROOM := 0.4  ## of the gap between two tiles: how far from the middle of its own one it grazes
const FAR_WATER := 0.27  ## it walks no further to drink
const WET := -0.002  ## where the ground is that far under the water an animal can drink
const LOST := 25.0  ## seconds after which it gives up a way
const PATIENCE := 0.7  ## seconds it tries to get past a stalk before it stays and eats there
const GRASS := [0.03, 0.27, 0.04]  ## height of the mouth that grazes, by Land.Game
const NEAR_EYE := 2.6  ## from further away nobody sees a mushroom sway

var _view: PlanetView
var _minds := {}  ## tile -> what its animal is up to, see _born()
var _rng := RandomNumberGenerator.new()


func _init(view: PlanetView) -> void:
	_view = view
	_rng.seed = view.eco.planet.seed_value


## What the animal of `tile` is up to at `clock`: {at, face, pace, mouth, does,
## ...}. One that is `stalked` sets out for nowhere new.
func mind(tile: int, clock: float, eye: Vector3, stalked := false) -> Dictionary:
	if not _minds.has(tile):
		_minds[tile] = _born(tile, clock)
	var m: Dictionary = _minds[tile]
	var delta := clampf(clock - m["clock"], 0.0, 0.1)
	if delta > 0.0:
		m["clock"] = clock
		_live(m, delta, stalked)
		if _view.settlement.landed and eye.length() < NEAR_EYE and _is_in_picture(m["at"], eye):
			_push_aside(m)
	return m


func _is_in_picture(at: Vector3, eye: Vector3) -> bool:
	return at.dot(eye) > 0.9 and _view.sides().all(func(side: Plane) -> bool: return side.distance_to(at) < AROUND)


## Forgets the animals that are gone. Whoever moves in later starts afresh.
func forget_gone() -> void:
	for tile: int in _minds.keys():
		if not Land.has_game(_view.eco, tile):
			_minds.erase(tile)


func _born(tile: int, clock: float) -> Dictionary:
	var up := _view.planet.centers[tile]
	var kind := Land.kind_of(tile)
	var m := {
		"tile": tile, "kind": kind, "clock": clock, "at": up, "face": Flora.tangent(up).rotated(up, tile), "pace": 0.0,
		"mouth": REST[kind], "low": REST[kind], "does": Does.GRAZE, "next": Does.GRAZE, "left": 0.0,
		"goal": up, "look": Vector3.ZERO, "plant": [], "held_up": 0.0, "near": [], "near_at": Vector3.ZERO, "near_of": -1,
	}
	m["at"] = _free_spot(m)
	m["goal"] = m["at"]
	m["left"] = _rng.randf_range(0.0, 4.0)
	return m


func _live(m: Dictionary, delta: float, stalked: bool) -> void:
	_look_near(m)
	m["left"] -= delta
	if m["does"] == Does.WALK:
		_walk(m, delta)
	else:
		m["pace"] = move_toward(m["pace"], 0.0, delta * 3.0)
		if m["look"] != Vector3.ZERO:
			_turn(m, m["look"] - m["at"], delta * 3.0)
		if m["left"] <= 0.0:
			if stalked:
				m["left"] = 1.0
			else:
				_choose(m)
	var low: float = m["low"] if m["does"] != Does.WALK else REST[m["kind"]]
	m["mouth"] = lerpf(m["mouth"], low, 1.0 - exp(-delta * 3.5))


# --- Where to next -----------------------------------------------------------------


func _choose(m: Dictionary) -> void:
	m["plant"] = []
	m["look"] = Vector3.ZERO
	m["next"] = Does.GRAZE
	m["low"] = GRASS[m["kind"]]
	if m["does"] != Does.DRINK and _rng.randf() < THIRST and _seek_water(m):
		m["next"] = Does.DRINK
	elif _rng.randf() < HUNGER and _seek_mushroom(m):
		m["next"] = Does.NIBBLE
	else:
		m["goal"] = _free_spot(m)
	m["does"] = Does.WALK
	m["left"] = LOST
	m["held_up"] = 0.0


## A place on its own tile where no stalk is in the way, and under the open sky if there is one.
func _free_spot(m: Dictionary) -> Vector3:
	var up := _view.planet.centers[m["tile"]]
	var best: Vector3 = m["at"]
	for _try in 8:
		var spot := _beside(up, _rng.randf() * TAU, _gap(m["tile"]) * ROOM * sqrt(_rng.randf()))
		if _is_free(m, spot, true):
			return spot
		if _is_free(m, spot):
			best = spot
	return best


## A mushroom of its own tile it can stand at, with its mouth at the cap.
func _seek_mushroom(m: Dictionary) -> bool:
	var kind: int = m["kind"]
	var plants := _view.flora.standing(m["tile"]).filter(func(p: Array) -> bool:
		return p[0] in FOOD and not (kind == Land.Game.STILTER and p[0].begins_with("mushroom")))
	if plants.is_empty():
		return false
	var plant: Array = plants[_rng.randi() % plants.size()]
	var shape: Array = SHAPES[plant[0]]
	var big := (plant[2] as Transform3D).basis.y.length()
	var unit: float = Wildlife.SIZE[kind] * Settlement.U
	var far := 0.0
	match kind:
		Land.Game.DRIFTER:
			# Floats over the cap and lets its arms hang on it.
			far = shape[1] * big * 0.5 + 0.004
			m["low"] = shape[3] * big / unit + 0.17
		Land.Game.STILTER:
			m["low"] = (shape[2] + 0.06) * big / unit
			far = shape[1] * big * 0.95 + Wildlife.reach(m["low"]) * unit
		_:
			# It gets at the caps of small ones and gnaws at the foot of the giants.
			var small: bool = shape[2] * big < TALL[kind]
			m["low"] = clampf(shape[2] * big / unit, 0.05, 0.2) if small else 0.06
			far = (shape[1] * 0.85 if small else shape[0] * 1.3) * big + 0.155 * unit
	var foot := (plant[2] as Transform3D).origin.normalized()
	m["plant"] = plant
	for _try in 8:
		var spot := _beside(foot, _rng.randf() * TAU, far)
		if _is_free(m, spot):
			m["goal"] = spot
			m["look"] = foot
			return true
	m["plant"] = []
	return false


## The nearest shore in reach, over ground where nothing is built.
func _seek_water(m: Dictionary) -> bool:
	var eco := _view.eco
	var from: Vector3 = _view.planet.centers[m["tile"]]
	var best := FAR_WATER
	for w in eco.planet.tiles_within(m["tile"], 2):
		if not is_water(eco, w):
			continue
		var to := eco.planet.centers[w]
		var wide := from.angle_to(to)
		var step := 0.008
		while step < minf(wide, best):
			var dir := from.slerp(to, step / wide)
			var t := _view.nearest_tile(dir)
			if eco.tile_use(t) != "" or eco.planet.terrain[t] == Planet.Terrain.PEAK or not _view.knows(t):
				break
			if _view.ground.bed_at(dir, t) < Lakes.LEVEL + WET:
				var kind: int = m["kind"]
				var back: float = [0.13, -0.03, Wildlife.reach(0.03) - 0.02][kind] * Wildlife.SIZE[kind] * Settlement.U
				var spot := from.slerp(to, maxf(0.0, step - back) / wide)
				# The first water on the way may be another tile than the one it looked for.
				if is_water(eco, t) and _is_free(m, spot):
					best = step
					m["goal"] = spot
					m["look"] = to
				break
			step += 0.006
	if best == FAR_WATER:
		return false
	m["low"] = [0.02, 0.2, 0.03][m["kind"]]
	return true


## Whether `tile` is water to drink: not frozen, not poisoned and not under a bridge.
static func is_water(eco: Economy, tile: int) -> bool:
	return eco.planet.terrain[tile] in [Planet.Terrain.LAKE, Planet.Terrain.FORD] \
			and not eco.planet.frozen.has(tile) and eco.tile_use(tile) == "" \
			and not (eco.blight != null and eco.blight.holds(tile))


func _is_free(m: Dictionary, spot: Vector3, open := false) -> bool:
	var tile := _view.nearest_tile(spot)
	if _view.eco.tile_use(tile) != "" or not _view.knows(tile):
		return false
	for t in _view.planet.tiles_within(tile, 1):
		for plant: Array in _view.flora.standing(t):
			if SHAPES.has(plant[0]) and not is_same(plant, m["plant"]) \
					and _foot(plant).distance_to(spot) < _keep(m["kind"], plant, 1 if open else 0):
				return false
	return true


# --- On the way --------------------------------------------------------------------


func _walk(m: Dictionary, delta: float) -> void:
	var at: Vector3 = m["at"]
	var way: Vector3 = (m["goal"] - at).slide(at)
	var far := way.length()
	if far < 0.003 or m["left"] <= 0.0 or m["held_up"] > PATIENCE:
		if far >= 0.003:
			_graze_here(m)
		m["does"] = m["next"]
		var lasts: Vector2 = LASTS[m["does"]]
		m["left"] = _rng.randf_range(lasts.x, lasts.y)
		return
	way /= far
	var want := way
	for plant: Array in m["near"]:
		if is_same(plant, m["plant"]):
			continue
		var gap := (_foot(plant) - at).slide(at)
		var ahead := gap.dot(way)
		var keep := _keep(m["kind"], plant)
		if ahead <= 0.0 or ahead > minf(far, keep + 0.02):
			continue
		var beside := gap - way * ahead
		if beside.length() < keep:
			# Past it on the side where it stands less in the way.
			var out := -beside.normalized() if beside.length() > 0.0005 else way.cross(at)
			want += out * (1.0 - beside.length() / keep) * 2.5
	_turn(m, want, delta * 5.0)
	var straight := maxf(0.0, (m["face"] as Vector3).dot(want.normalized()))
	m["pace"] = move_toward(m["pace"], straight * clampf(far / 0.015, 0.3, 1.0), delta * 2.5)
	var step: float = minf(SPEED[m["kind"]] * m["pace"] * delta, far)
	var before := at
	at = (at + m["face"] * step).normalized()
	for plant: Array in m["near"]:
		var gap := (at - _foot(plant)).slide(at)
		var keep := _keep(m["kind"], plant) * (0.5 if is_same(plant, m["plant"]) else 0.9)
		if gap.length() < keep and gap.length() > 0.0001:
			at = (at + gap.normalized() * (keep - gap.length())).normalized()
	m["at"] = at
	# Where stalks stand too close it does not tread on the spot for long.
	var got_on := (at - before).dot(way) / maxf(step, 0.000001)
	m["held_up"] = m["held_up"] + delta if got_on < 0.25 and straight > 0.5 else maxf(0.0, m["held_up"] - delta)


## It does not get where it wanted to, or that is gone: then it eats where it is.
func _graze_here(m: Dictionary) -> void:
	m["next"] = Does.GRAZE
	m["look"] = Vector3.ZERO
	m["plant"] = []
	m["low"] = GRASS[m["kind"]]


func _turn(m: Dictionary, to: Vector3, share: float) -> void:
	var up: Vector3 = m["at"]
	var want := to.slide(up)
	var face := (m["face"] as Vector3).slide(up).normalized()
	if want.length() > 0.00001:
		var angle := face.signed_angle_to(want, up)
		face = face.rotated(up, angle * minf(1.0, share))
	m["face"] = face


## The plants near it, searched anew when it has walked on or some are gone.
func _look_near(m: Dictionary) -> void:
	var at: Vector3 = m["at"]
	if m["near_of"] == _view.flora.changes and at.distance_to(m["near_at"]) < STRIDE:
		return
	if m["near_of"] != _view.flora.changes and not m["plant"].is_empty() \
			and not _view.flora.standing(m["tile"]).any(func(p: Array) -> bool: return is_same(p, m["plant"])):
		_graze_here(m)
		m["left"] = m["left"] if m["does"] == Does.WALK else 0.0
	m["near_of"] = _view.flora.changes
	m["near_at"] = at
	m["near"] = []
	for t in _view.planet.tiles_within(_view.nearest_tile(at), 1):
		for plant: Array in _view.flora.standing(t):
			if SHAPES.has(plant[0]) and _foot(plant).distance_to(at) < AROUND:
				m["near"].append(plant)


## Caps and stalks it touches lean away from it and a little the way it goes.
func _push_aside(m: Dictionary) -> void:
	var at: Vector3 = m["at"]
	var tall: float = TALL[m["kind"]]
	for plant: Array in m["near"]:
		if not Flora.bends(plant[0]):
			continue
		var gap := (_foot(plant) - at).slide(at)
		var far := gap.length()
		var shape: Array = SHAPES[plant[0]]
		var big := (plant[2] as Transform3D).basis.y.length()
		var wide: float = shape[1] * 0.8 if shape[2] * big < tall else shape[0]
		var deep: float = GIRTH[m["kind"]] + wide * big - far
		if is_same(plant, m["plant"]) and m["does"] == Does.NIBBLE:
			# Eaten with care, but each bite tugs at it.
			var tug := maxf(0.0, sin(m["clock"] * Wildlife.BITE)) * 0.1
			_view.flora.nudge(plant, -gap.normalized() * tug)
		elif deep > 0.0 and far > 0.0001:
			var lean: Vector3 = (gap / far + m["face"] * 0.5 * m["pace"]).normalized()
			_view.flora.nudge(plant, lean * deep / minf(shape[3] * big, tall))


## How near to the foot of `plant` it gets: `part` 0 for the stalk, 1 for the cap.
static func _keep(kind: int, plant: Array, part := 0) -> float:
	return SHAPES[plant[0]][part] * (plant[2] as Transform3D).basis.y.length() + GIRTH[kind] * 0.5


func _gap(tile: int) -> float:
	var centers := _view.planet.centers
	return centers[tile].distance_to(centers[_view.planet.neighbours[tile][0]])


static func _foot(plant: Array) -> Vector3:
	return (plant[2] as Transform3D).origin.normalized()


static func _beside(up: Vector3, turn: float, far: float) -> Vector3:
	return (up + Flora.tangent(up).rotated(up, turn) * far).normalized()
