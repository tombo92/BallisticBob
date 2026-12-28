class_name PlanetView
extends Globe
## The planet with Bob's settlement, and the clock of the level. What stands
## on it is drawn by world/ (PlanetGround, Flora, Roads, Settlement), light and
## sky by Stage; Globe turns it.
##
## The simulation (sim/economy.gd, sim/combat.gd) runs on its own fixed tick,
## also while the player looks at the other planet; this node only reads its
## state each frame.

const SPEEDS := [1.0, 3.0, 8.0]

var eco: Economy
var level: Level  ## set with show_level(); without it the view runs the M0 demo
var menu_way := ""  ## the look of the village in the menu, see world/style.gd
var crashed := false  ## the village stands in the crater of Bob's ship
var speed_index := 0
var paused := false
var roads: Roads
var settlement: Settlement
var flora: Flora
var sim_part := 0.0  ## how far the next step of the simulation is, 0..1
var _sim_time := 0.0
var _roads_drawn := 0


## Call before adding the view to the tree.
func show_level(lv: Level) -> void:
	level = lv
	eco = lv.eco


func _ready() -> void:
	if eco == null:
		eco = DemoLevel.build()
	planet = eco.planet
	crashed = level == null or level.crashed
	ground = PlanetGround.new(planet, PlanetGround.PAINT, PlanetGround.POOL, eco.capsule()["tile"] if crashed else -1)
	roads = Roads.new(ground)
	settlement = Settlement.new(self)
	flora = Flora.new(eco, ground)
	var look: Dictionary = Palette.LOOKS[level.number % Palette.LOOKS.size() if level != null else 0]
	settlement.dusk = look["lamps"]
	var war := level.conquest if level != null else null
	var foe: FoePlanet = FoePlanet.new(look["foe"], war) if look["foe"] != Vector3.ZERO else null
	_set_up([ground, roads, flora, settlement], Stage.new(look, flora, foe))
	while _roads_drawn < eco.roads.size():
		roads.add(eco.roads[_roads_drawn]["path"], false)
		_roads_drawn += 1
	if not WarmUp.done:
		add_child(WarmUp.new())
	var home := eco.capsule()
	look_at_tile(home["tile"])
	# Turned so that Bob's door, which looks at his flag, shows to the player.
	var door := _pivot.basis * (planet.centers[home["flag"]] - planet.centers[home["tile"]])
	_pivot.basis = Basis(_to_camera(), Vector2(door.x, door.y).angle_to(Vector2(-0.4, -1.0))) * _pivot.basis
	_place_camera()


func _process(delta: float) -> void:
	_clock += delta
	if not paused:
		_sim_time += minf(delta, 0.25) * SPEEDS[speed_index]
		while _sim_time >= Economy.TICK:
			_sim_time -= Economy.TICK
			settlement.remember()
			if level != null:
				level.tick()
			else:
				eco.tick()
	sim_part = clampf(_sim_time / Economy.TICK, 0.0, 1.0)
	if not active:
		return  # the settlement works on while the player is on the other planet
	_move(delta)
	while _roads_drawn < eco.roads.size():
		roads.add(eco.roads[_roads_drawn]["path"], true)
		_roads_drawn += 1
	var turn := _pivot.basis.inverse()
	var eye := _camera if film_camera == null else film_camera
	flora.look_from(turn * eye.position, _sides_of(eye))
	settlement.show_state(delta, sim_part, turn * eye.position, turn * eye.basis)


## The four sides of the camera's picture, seen from the planet. They point out.
func _sides_of(camera: Camera3D) -> Array[Plane]:
	var out: Array[Plane] = []
	var to_planet := _pivot.global_transform.affine_inverse()
	for side in camera.get_frustum().slice(2, 6):
		out.append(to_planet * side)
	return out


## The planet before the ship fell on it (0) and after (1), for the film.
func show_crater(share: float) -> void:
	Materials.shaded("ground").set_shader_parameter("dug", share)
	flora.show_crash(share > 0.5)


## A Rauscher ship sets out from their planet.
func launch() -> void:
	if _stage.neighbour != null:
		(_stage.neighbour as FoePlanet).launch()


## The other planet's place, seen from this one, or ZERO.
func foe_place() -> Vector3:
	return _pivot.basis.inverse() * _stage.neighbour.position if _stage.neighbour != null else Vector3.ZERO


# --- Marks ------------------------------------------------------------------------


## Shows the selection ring on `tile` (-1 hides it).
func mark_tile(tile: int) -> void:
	marks.choose(tile)


## Shows the tutorial beacon on `tile` (-1 hides it).
func mark_hint(tile: int) -> void:
	marks.hint(tile)


## Shows the red warning ring around a landing site (-1 hides it).
func mark_warning(tile: int) -> void:
	marks.warn(tile)


## Shows the ring that marks where a new road starts (-1 hides it).
func mark_road_start(tile: int) -> void:
	marks.start_road(tile)
