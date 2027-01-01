class_name Snow
extends RefCounted
## The snow on a frozen moon as a small picture of the whole planet: white where
## it is cold. Ground, water and plants look up in it how white they are, so warmth
## spreads over all of them at once and nothing has to be built anew.

const WIDE := 128
const HIGH := 64
const LOOKS := ["ground", "water", "plant", "leafy"]
const MELT := 0.55  ## share of the snow on a tile that goes or comes in a second
const EVERY := 0.1  ## seconds between two pictures while it thaws

static var _tile_of := {}  ## frequency -> tile under each point of the picture

var _eco: Economy
var _amount := PackedFloat32Array()  ## tile -> 0..1
var _bytes := PackedByteArray()
var _picture: ImageTexture
var _seen := -1
var _wait := 0.0
var _moving := true


## Takes the snow off all looks. They are shared between levels.
static func clear() -> void:
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("snowy", 0.0)


func _init(eco: Economy) -> void:
	_eco = eco
	var planet := eco.planet
	_amount.resize(planet.tile_count())
	for t in planet.tile_count():
		_amount[t] = float(not eco.frost.warm(t))
	if not _tile_of.has(planet.frequency):
		_tile_of[planet.frequency] = _look_up(planet)
	_bytes.resize(WIDE * HIGH)
	_picture = ImageTexture.create_from_image(_paint())
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("snow", _picture)
		Materials.shaded(look).set_shader_parameter("snowy", 1.0)


func amount(tile: int) -> float:
	return _amount[tile]


func show_state(delta: float, turn: Basis) -> void:
	for look in ["plant", "leafy"]:
		Materials.shaded(look).set_shader_parameter("to_planet", turn)
	if _eco.thaws != _seen:
		_seen = _eco.thaws
		_moving = true
	_wait -= delta
	if not _moving or _wait > 0.0:
		return
	_wait = EVERY
	_moving = false
	for t in _amount.size():
		var goal := float(not _eco.frost.warm(t))
		if _amount[t] != goal:
			_amount[t] = move_toward(_amount[t], goal, MELT * EVERY)
			_moving = true
	if _moving:
		_picture.update(_paint())


func _paint() -> Image:
	var tiles: PackedInt32Array = _tile_of[_eco.planet.frequency]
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
