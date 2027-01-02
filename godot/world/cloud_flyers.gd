class_name CloudFlyers
extends RefCounted
## Something with great wings lives in the clouds over unknown land. Once in a
## while, and only where the player is looking, its shadow passes through them,
## sometimes with one or two young behind it. Like RiverBeast it is for looks
## only and nobody speaks of it; the clouds draw it (fog.gdshader).

const FIRST := Vector2(60.0, 140.0)  ## seconds of play before the first one, from and to
const AGAIN := Vector2(240.0, 420.0)  ## and after each time
const LOOK_EVERY := 1.0  ## seconds between two looks for clouds in the picture
const MOST := 3  ## flyers at once, as many as in the shader
const SIZE := 0.17  ## span of one wing of the old one
const YOUNG := 0.5  ## size of a young one beside it
const HIGH := 1.2  ## how far from the planet's middle they fly, as in the shader
const SPEED := 0.1  ## radians in a second
const LASTS := Vector2(5.0, 9.0)  ## seconds a flight takes, as far as the clouds reach
const FADE := 1.3  ## seconds to come out of the clouds, and to go
const STEP := 0.05  ## radians between two looks whether the clouds go on
const FACING := 0.55  ## how squarely the player must look down on the middle of the flight
const RIM := 0.3  ## and on all the rest of it, or it ends at the edge of the planet
const TRIES := 12  ## ways looked at before it waits for a better picture
const BEAT := 2.4  ## how fast the wings go

var seen := 0.0  ## how clearly they show, 0..1
var _view: PlanetView
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _way := {}  ## {from, axis, lasts}: the flight, empty while there is none
var _count := 1
var _time := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	_wait = _rng.randf_range(FIRST.x, FIRST.y)


## `delta` is 0 while the game is paused: then they wait as well.
func show_state(delta: float, eye: Vector3, sides: Array[Plane]) -> void:
	if _way.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = LOOK_EVERY
			_way = find_way(_view, eye, sides, _rng)
			_time = 0.0
			_count = _rng.randi_range(1, MOST)
		return
	_time += delta
	var lasts: float = _way["lasts"]
	seen = smoothstep(0.0, FADE, _time) * (1.0 - smoothstep(lasts - FADE, lasts, _time))
	if _time >= lasts:
		_way = {}
		seen = 0.0
		_wait = _rng.randf_range(AGAIN.x, AGAIN.y)
	_draw()


func is_out() -> bool:
	return not _way.is_empty()


## A flight through closed clouds whose middle is in the picture, or {}.
static func find_way(view: PlanetView, eye: Vector3, sides: Array[Plane], rng: RandomNumberGenerator) -> Dictionary:
	var planet := view.planet
	var middles := []
	for t in planet.tile_count():
		var at := planet.centers[t]
		var inside := func(side: Plane) -> bool: return side.distance_to(at * HIGH) < -RiverBeast.INSIDE
		if _faces(at, eye) > FACING and sides.all(inside) and _is_closed(view, t):
			middles.append(t)
	if middles.is_empty():
		return {}
	for _try in TRIES:
		var middle := planet.centers[middles[rng.randi_range(0, middles.size() - 1)]]
		var axis := Flora.tangent(middle).rotated(middle, rng.randf() * TAU)
		var ahead := _reach(view, eye, middle, axis)
		var behind := _reach(view, eye, middle, -axis)
		if ahead + behind >= LASTS.x * SPEED:
			return {"from": middle.rotated(axis, -behind), "axis": axis, "lasts": (ahead + behind) / SPEED}
	return {}


## How far the clouds stay closed from `from` round `axis`, half a flight at most.
static func _reach(view: PlanetView, eye: Vector3, from: Vector3, axis: Vector3) -> float:
	var far := 0.0
	while far + STEP <= LASTS.y * SPEED * 0.5:
		var next := from.rotated(axis, far + STEP)
		if _faces(next, eye) < RIM or not _is_closed(view, view.nearest_tile(next)):
			break
		far += STEP
	return far


static func _faces(at: Vector3, eye: Vector3) -> float:
	return (eye - at).normalized().dot(at)


## Whether nobody knows `tile` nor those around it, so that the clouds over it are thick.
static func _is_closed(view: PlanetView, tile: int) -> bool:
	return not view.knows(tile) and not Array(view.planet.neighbours[tile]).any(view.knows)


func _draw() -> void:
	var spots := PackedVector4Array()
	var ways := PackedVector4Array()
	for i in MOST:
		if _way.is_empty() or i >= _count:
			spots.append(Vector4.ZERO)
			ways.append(Vector4.ZERO)
			continue
		var axis: Vector3 = _way["axis"]
		# The young keep behind on both sides and drift a little.
		var back := 0.0 if i == 0 else 0.17 + 0.05 * i + 0.012 * sin(_time * 0.9 + i)
		var beside := 0.0 if i == 0 else (0.15 if i == 1 else -0.14) + 0.012 * sin(_time * 1.3 + i * 2.0)
		var from: Vector3 = _way["from"]
		var at := (from.rotated(axis, _time * SPEED - back) + axis * beside).normalized()
		var ahead := axis.cross(at).normalized()
		var size := SIZE if i == 0 else SIZE * YOUNG
		var beat := sin(_time * BEAT * (1.0 if i == 0 else 1.5) + i)
		spots.append(Vector4(at.x * HIGH, at.y * HIGH, at.z * HIGH, size))
		ways.append(Vector4(ahead.x, ahead.y, ahead.z, beat))
	_view.marks.fog.show_flyers(spots, ways, seen)
