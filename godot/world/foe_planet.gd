class_name FoePlanet
extends Node3D
## The Rauscher's home in the sky over the settlement: dark ground, glowing
## pools, towers with red eyes. It keeps its place in the player's view while
## the own planet turns, and their ships set out from here.

const FREQUENCY := 5
const SEED := 5
const FLIGHT := 1.7  ## seconds a ship needs to the horizon
const PAINT := [
	[Color(0.42, 0.34, 0.56), Color(0.56, 0.46, 0.68)],
	[Color(0.3, 0.26, 0.44), Color(0.42, 0.35, 0.54)],
	[Color(0.56, 0.48, 0.64), Color(0.68, 0.58, 0.72)],
	[Color(0.45, 0.38, 0.6), Color(0.55, 0.48, 0.7)],
	[Color(0.24, 0.15, 0.24), Color(0.3, 0.18, 0.26)],
]
const LAVA := Color(1.0, 0.33, 0.22)

var _ball := Node3D.new()
var _ships: Array[Dictionary] = []  ## {node, age, side}
var _place: Vector3


## `place` is where it hangs, seen from the camera.
func _init(place: Vector3) -> void:
	_place = place
	add_child(_ball)
	var planet := Planet.new(FREQUENCY, SEED)
	var ground := PlanetGround.new(planet, PAINT, LAVA)
	_ball.add_child(ground)
	var towers := []
	var thorns := []
	for t in planet.tile_count():
		var up := planet.centers[t]
		var ahead := Flora.tangent(up).rotated(up, t * 1.7)
		if planet.terrain[t] == Planet.Terrain.FOREST:
			thorns.append(Flora.stand(up, ground.height_at(up, t), ahead, 0.13 + 0.03 * (t % 3)))
		elif planet.terrain[t] == Planet.Terrain.MEADOW and t % 6 == 0:
			towers.append(Flora.stand(up, ground.height_at(up, t), ahead, 0.11 + 0.025 * (t % 3)))
	for field in [["foe_tower", towers], ["foe_thorn", thorns]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Creatures.mesh(field[0])
		mm.instance_count = field[1].size()
		for i in field[1].size():
			mm.set_instance_transform(i, field[1][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = Materials.shaded("solid")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ball.add_child(node)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(Stage.air(Color(1.0, 0.32, 0.4), 1.12))


## Sends `count` ships towards the settlement's horizon.
func launch() -> void:
	var node := Materials.solid(Creatures.mesh("foe_ship"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	_ships.append({"node": node, "age": -0.3 * _ships.size(), "side": randf_range(-0.5, 0.5)})


func follow(camera: Camera3D, delta: float) -> void:
	_ball.rotate_y(delta * 0.03)
	position = camera.transform * _place
	position.x += camera.h_offset * 0.8
	for ship in _ships.duplicate():
		ship["age"] += delta
		var k: float = ship["age"] / FLIGHT
		var node: MeshInstance3D = ship["node"]
		if k >= 1.0:
			node.queue_free()
			_ships.erase(ship)
			continue
		node.visible = k > 0.0
		# From its surface in an arc to behind the own planet's rim.
		var goal := Vector3(ship["side"], 0.2, -0.6) - position
		var arc := func(t: float) -> Vector3:
			return Vector3(-0.3, -0.5, 0.8).lerp(goal, t * t) + camera.basis * Vector3(ship["side"], 0.9, 0) * sin(t * PI) * 0.6
		var here: Vector3 = arc.call(clampf(k, 0.0, 1.0))
		var ahead: Vector3 = arc.call(clampf(k, 0.0, 1.0) + 0.02) - here
		node.transform = Transform3D(Basis.looking_at(-ahead, camera.basis.y) * Basis.from_scale(Vector3.ONE * 0.2), here)
