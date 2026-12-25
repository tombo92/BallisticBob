class_name FoePlanet
extends SkyPlanet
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
	[Color(0.56, 0.48, 0.64), Color(0.68, 0.58, 0.72)],
]
const LAVA := Color(1.0, 0.33, 0.22)

var _ships: Array[Dictionary] = []  ## {node, age, side}


## With a war (level 3 on) it is the planet the player can fly to, forts
## included; without one it is only there to be afraid of.
func _init(place: Vector3, war: Conquest = null) -> void:
	super(place)
	var planet := war.planet if war != null else Planet.new(FREQUENCY, SEED)
	var ground := PlanetGround.new(planet, PAINT, LAVA)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(ground)
	var towers := []
	var taken := []
	if war != null:
		for f in war.forts:
			var up := planet.centers[f["tile"]]
			taken.append(f["tile"])
			towers.append(Flora.stand(up, ground.height_at(up, f["tile"]), Flora.tangent(up), 0.26 if f["keep"] else 0.17))
		_ball.basis = Basis(Quaternion(planet.centers[war.forts[0]["tile"]], Vector3(-0.1, -0.2, 1.0).normalized()))
	else:
		for t in planet.tile_count():
			if planet.terrain[t] == Planet.Terrain.MEADOW and t % 9 == 0:
				var up := planet.centers[t]
				var ahead := Flora.tangent(up).rotated(up, t * 1.7)
				towers.append(Flora.stand(up, ground.height_at(up, t), ahead, 0.11 + 0.025 * (t % 3)))
	_field(Creatures.mesh("foe_tower"), towers)
	_field(Creatures.mesh("foe_thorn"), thorns(planet, ground, taken))
	_field(Creatures.mesh("foe_rock"), thorns(planet, ground, taken, 2))
	_ball.add_child(Stage.air(Color(1.0, 0.32, 0.4), 1.12))


## Where thorn bushes grow (0) and rocks lie (2), for this planet and for FoeView.
static func thorns(planet: Planet, ground: PlanetGround, taken: Array, kind := 0) -> Array:
	var out := []
	for t in planet.tile_count():
		var home := Planet.Terrain.FOREST if kind == 0 else Planet.Terrain.ROCK
		if t in taken or (planet.terrain[t] != home and t % 5 != kind):
			continue
		var up := planet.centers[t]
		out.append(Flora.stand(up, ground.height_at(up, t), Flora.tangent(up).rotated(up, t * 1.7), 0.075 + 0.025 * (t % 3)))
	return out


## Sends `count` ships towards the settlement's horizon.
func launch() -> void:
	var node := Materials.solid(Creatures.mesh("foe_ship"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	_ships.append({"node": node, "age": -0.3 * _ships.size(), "side": randf_range(-0.5, 0.5)})


func follow(camera: Camera3D, delta: float) -> void:
	super(camera, delta)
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
