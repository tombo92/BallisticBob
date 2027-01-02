class_name Taint
extends RefCounted
## What the poison of the Fizzers does to all that grows and to the water: a
## picture of the planet (TilePicture) that is white on the ground of sim/blight.gd.
## Mushrooms, plants and water look up in it how sick they are (taint.gdshaderinc),
## fall ill bit by bit and recover once the glimmers have cleaned their tile.

const LOOKS := ["water", "plant", "leafy", "leap", "flutter"]
const TURNING := ["plant", "leafy", "leap", "flutter"]  ## these only know where they are in the world
const PACE := 0.7  ## share of the illness that comes or goes in a second

var _blight: Blight
var _picture: TilePicture


## Makes all looks healthy. They are shared between levels.
static func clear() -> void:
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("tainted", 0.0)


func _init(eco: Economy) -> void:
	_blight = eco.blight
	_picture = TilePicture.new(eco.planet, PACE, _blight.holds)
	for look: String in LOOKS:
		Materials.shaded(look).set_shader_parameter("taint", _picture.texture)
		Materials.shaded(look).set_shader_parameter("tainted", 1.0)


## How sick `tile` looks, 0..1.
func amount(tile: int) -> float:
	return _picture.amount(tile)


## `turn` leads from the world to the planet.
func show_state(delta: float, turn: Basis) -> void:
	for look: String in TURNING:
		Materials.shaded(look).set_shader_parameter("to_planet", turn)
	_picture.follow(delta, _blight.tiles().hash(), _blight.holds)
