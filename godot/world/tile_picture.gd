class_name TilePicture
extends RefCounted
## One amount for each tile as a small picture of the whole planet. Ground, water
## and plants look up in it how much of something there is where they are, so a
## change spreads over all of them at once and nothing has to be built anew.

const WIDE := 128
const HIGH := 64
const EVERY := 0.1  ## seconds between two pictures while something changes

static var _tile_of := {}  ## frequency -> tile under each point of the picture

var texture: ImageTexture
var _planet: Planet
var _pace: float
var _amount := PackedFloat32Array()  ## tile -> 0..1
var _bytes := PackedByteArray()
var _seen := 0
var _wait := 0.0
var _moving := true


## `goal` tells for a tile whether it is covered; `pace` is the share of a
## cover that comes or goes in a second.
func _init(planet: Planet, pace: float, goal: Callable) -> void:
	_planet = planet
	_pace = pace
	_amount.resize(planet.tile_count())
	for t in planet.tile_count():
		_amount[t] = float(goal.call(t))
	if not _tile_of.has(planet.frequency):
		_tile_of[planet.frequency] = _look_up(planet)
	_bytes.resize(WIDE * HIGH)
	texture = ImageTexture.create_from_image(_paint())


func amount(tile: int) -> float:
	return _amount[tile]


## What the picture shows in direction `dir`, 0..1.
func shown(dir: Vector3) -> float:
	var x := int((atan2(dir.z, dir.x) / TAU + 0.5) * WIDE) % WIDE
	var y := mini(int(acos(clampf(dir.y, -1.0, 1.0)) / PI * HIGH), HIGH - 1)
	return _bytes[y * WIDE + x] / 255.0


## Brings all tiles nearer to their `goal`. `state` changes whenever a goal does.
func follow(delta: float, state: int, goal: Callable) -> void:
	if state != _seen:
		_seen = state
		_moving = true
	_wait -= delta
	if not _moving or _wait > 0.0:
		return
	_wait = EVERY
	_moving = false
	for t in _amount.size():
		var wanted := float(goal.call(t))
		if _amount[t] != wanted:
			_amount[t] = move_toward(_amount[t], wanted, _pace * EVERY)
			_moving = true
	if _moving:
		texture.update(_paint())


func _paint() -> Image:
	var tiles: PackedInt32Array = _tile_of[_planet.frequency]
	for i in tiles.size():
		_bytes[i] = int(_amount[tiles[i]] * 255.0)
	return Image.create_from_data(WIDE, HIGH, false, Image.FORMAT_R8, _bytes)


## The tile under each point. The next point is never far from the last one.
static func _look_up(planet: Planet) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at := 0
	for y in HIGH:
		var down := PI * (y + 0.5) / HIGH
		for x in WIDE:
			var round := TAU * ((x + 0.5) / WIDE - 0.5)
			var dir := Vector3(cos(round) * sin(down), cos(down), sin(round) * sin(down))
			var near := -1
			while near != at:
				near = at
				for n in planet.neighbours[near]:
					if planet.centers[n].dot(dir) > planet.centers[at].dot(dir):
						at = n
			out.append(at)
	return out
