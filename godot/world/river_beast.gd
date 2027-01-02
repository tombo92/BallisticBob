class_name RiverBeast
extends RefCounted
## Something big lives in the rivers. Once in a while, and only where the player
## is looking, its shadow glides along under the water, its back breaks the
## surface for a moment, and it is gone. Nobody in the game ever speaks of it. For
## looks only: the simulation knows nothing about it, and the water draws it
## (water.gdshader), so it costs nothing while it is away.

const FIRST := Vector2(100.0, 200.0)  ## seconds of play before it shows for the first time, from and to
const AGAIN := Vector2(300.0, 540.0)  ## and after each time
const LOOK_EVERY := 1.0  ## seconds between two looks for a river in the picture
const JOINTS := 9  ## points along its back, as many as in the shader
const TILE := 0.176  ## the sizes here fit a river with tiles that far apart, see size_on()
const LONG := 0.46  ## from nose to tail: as long as four houses side by side
const SPEED := 0.06  ## how far it swims in a second
const LASTS := Vector2(6.0, 9.5)  ## seconds it swims at least, and about at most
const FADE := 1.8  ## seconds to come up out of the dark, and to sink again
const REACH := 5  ## tiles at most that it comes from and goes to on each side of the middle
const FACING := 0.35  ## how squarely the player must look down on the middle of its way
const INSIDE := 0.08  ## and how far inside the picture that lies
const SWAY := 0.011  ## how far its body swings to each side

var seen := 0.0  ## how clearly it shows, 0..1
var _view: PlanetView
var _size := 1.0
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _way := PackedVector3Array()  ## where it swims now, empty while it is away
var _far := PackedFloat32Array()  ## how far each point of _way is from the first
var _time := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	_wait = _rng.randf_range(FIRST.x, FIRST.y)
	_size = size_on(view.eco.planet)
	Materials.shaded("water").set_shader_parameter("beast_size", _size)
	clear()


## Takes it out of the water, which all levels share.
static func clear() -> void:
	Materials.shaded("water").set_shader_parameter("beast_seen", 0.0)


## Planets with more tiles have narrower rivers, and a smaller beast in them.
static func size_on(planet: Planet) -> float:
	var gaps := 0.0
	for t: int in planet.river:
		gaps += planet.centers[t].distance_to(planet.centers[planet.neighbours[t][0]])
	return gaps / maxi(planet.river.size(), 1) / TILE


## `delta` is 0 while the game is paused: then it waits as well.
func show_state(delta: float, eye: Vector3, sides: Array[Plane]) -> void:
	if _way.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = LOOK_EVERY
			_set_out(find_way(_view.eco, eye, sides, _rng))
		return
	_time += delta
	var lasts := (_far[-1] - LONG * _size) / (SPEED * _size)
	seen = smoothstep(0.0, FADE, _time) * (1.0 - smoothstep(lasts - FADE, lasts, _time))
	if _time >= lasts:
		_way.clear()
		seen = 0.0
		_wait = _rng.randf_range(AGAIN.x, AGAIN.y)
	else:
		_draw(_time / lasts)
	Materials.shaded("water").set_shader_parameter("beast_seen", seen)


func is_out() -> bool:
	return not _way.is_empty()


## A stretch of open river in the picture, as tiles in a row, or nothing. None
## of it lies in the thick fog, under ice or under a bridge.
static func find_way(eco: Economy, eye: Vector3, sides: Array[Plane], rng: RandomNumberGenerator) -> PackedInt32Array:
	var clear_ones := []  # at the border or inside it, where the mist is thin
	var misty := []
	for t: int in eco.planet.river:
		if _is_open(eco, t) and _is_in_view(eco.planet.centers[t], eye, sides):
			(clear_ones if _is_near_home(eco, t) else misty).append(t)
	var way := _way_through(eco, clear_ones, rng)
	return way if not way.is_empty() else _way_through(eco, misty, rng)


static func _is_near_home(eco: Economy, tile: int) -> bool:
	if eco.border == null:
		return true
	var held := eco.border.tiles()
	return held.has(tile) or Array(eco.planet.neighbours[tile]).any(func(n: int) -> bool: return held.has(n))


static func _way_through(eco: Economy, middles: Array, rng: RandomNumberGenerator) -> PackedInt32Array:
	var size := size_on(eco.planet)
	var least := (LONG + LASTS.x * SPEED) * size
	var enough := (LONG + LASTS.y * SPEED) * size
	while not middles.is_empty():
		var way := PackedInt32Array([middles.pop_at(rng.randi_range(0, middles.size() - 1))])
		var far := 0.0
		for _step in REACH * 2:  # one tile on this end, one on the other
			var next := _onward(eco, way) if far < enough else -1
			if next != -1:
				far += eco.planet.centers[next].distance_to(eco.planet.centers[way[-1]])
				way.append(next)
			way.reverse()
		if far >= least:
			if rng.randf() < 0.5:
				way.reverse()
			return way
	return PackedInt32Array()


static func _is_open(eco: Economy, tile: int) -> bool:
	return eco.planet.is_open_river(tile) and Sight.clear(eco, tile)


static func _is_in_view(at: Vector3, eye: Vector3, sides: Array[Plane]) -> bool:
	return (eye - at).normalized().dot(at) > FACING \
			and sides.all(func(side: Plane) -> bool: return side.distance_to(at) < -INSIDE)


## The tile after the last one of `way`, as straight on as the river goes, or
## -1. It never turns back beside itself.
static func _onward(eco: Economy, way: PackedInt32Array) -> int:
	var planet := eco.planet
	var at := way[-1]
	var best := -1
	var most := -INF
	for n in planet.neighbours[at]:
		if not _is_open(eco, n) or way.has(n):
			continue
		if way.size() > 1 and planet.are_neighbours(n, way[-2]):
			continue
		var straight := 0.0
		if way.size() > 1:
			straight = (planet.centers[n] - planet.centers[at]).dot(planet.centers[at] - planet.centers[way[-2]])
		if straight > most:
			most = straight
			best = n
	return best


func _set_out(tiles: PackedInt32Array) -> void:
	if tiles.is_empty():
		return
	_time = 0.0
	var curve := Curve3D.new()
	curve.bake_interval = 0.02
	var centers := _view.eco.planet.centers
	for i in tiles.size():
		var bend := (centers[tiles[mini(i + 1, tiles.size() - 1)]] - centers[tiles[maxi(i - 1, 0)]]) / 6.0
		curve.add_point(centers[tiles[i]], -bend, bend)
	_way = curve.get_baked_points()
	_far = PackedFloat32Array([0.0])
	for i in range(1, _way.size()):
		_far.append(_far[-1] + _way[i].distance_to(_way[i - 1]))


## Lays its back along the way; `share` of the swim is done.
func _draw(share: float) -> void:
	var nose := lerpf(LONG * _size, _far[-1], share)
	var joints := PackedVector4Array()
	for i in JOINTS:
		var back := float(i) / (JOINTS - 1)
		var far := nose - back * LONG * _size
		var at := _on_way(far)
		var side := (_on_way(far + 0.02) - _on_way(far - 0.02)).cross(at).normalized()
		# The swing runs from head to tail and grows on its way.
		at += side * sin(_time * 2.6 - back * 7.0) * SWAY * _size * (0.25 + back)
		at = at.normalized() * Lakes.LEVEL
		joints.append(Vector4(at.x, at.y, at.z, 0.0))
	var water := Materials.shaded("water")
	water.set_shader_parameter("beast", joints)
	# Half way its back comes out of the water for a moment.
	water.set_shader_parameter("beast_rise", smoothstep(0.3, 0.5, share) * (1.0 - smoothstep(0.55, 0.75, share)))


func _on_way(far: float) -> Vector3:
	var i := clampi(_far.bsearch(far), 1, _far.size() - 1)
	var gap := maxf(_far[i] - _far[i - 1], 0.00001)
	return _way[i - 1].lerp(_way[i], clampf((far - _far[i - 1]) / gap, 0.0, 1.0))
