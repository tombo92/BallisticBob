class_name Snow
extends RefCounted
## The snow on a frozen moon: a picture of the planet (TilePicture) that is white
## where it is cold. Ground, water and plants look up in it how white they are.

const LOOKS := ["ground", "water", "plant", "leafy"]
const MELT := 0.55  ## share of the snow on a tile that goes or comes in a second

var _eco: Economy
var _picture: TilePicture


## Takes the snow off all looks. They are shared between levels.
static func clear() -> void:
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("snowy", 0.0)


func _init(eco: Economy) -> void:
	_eco = eco
	_picture = TilePicture.new(eco.planet, MELT, _is_cold)
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("snow", _picture.texture)
		Materials.shaded(look).set_shader_parameter("snowy", 1.0)


func amount(tile: int) -> float:
	return _picture.amount(tile)


func show_state(delta: float, turn: Basis) -> void:
	for look in ["plant", "leafy"]:
		Materials.shaded(look).set_shader_parameter("to_planet", turn)
	_picture.follow(delta, _eco.thaws, _is_cold)


func _is_cold(tile: int) -> bool:
	return not _eco.frost.warm(tile)
