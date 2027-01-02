class_name PlanetView
extends Globe
## The planet with Bob's settlement, and the clock of the level. What stands
## on it is drawn by world/ (PlanetGround, Flora, Roads, Settlement), light and
## sky by Stage; Globe turns it.
##
## The simulation (sim/economy.gd, sim/combat.gd) runs on its own fixed tick,
## also while the player looks at the other planet; this node only reads its
## state each frame.

const SPEEDS := [1.0, 3.0]

var eco: Economy
var campfire: Campfire  ## null behind the menu
var ruins: Ruins  ## null in levels without ruins
var winter: Winter  ## snow and ice, null where it is warm
var taint: Taint  ## sick plants and water, null where nothing gets poisoned
var scouting: Scouting  ## patrols, null where nothing is hidden
var warfront: Warfront  ## Fizzer camps, squads and cleaners, null where there are none
var beast: RiverBeast  ## what now and then swims in the rivers, null where there are none
var flyers: CloudFlyers  ## what now and then flies in the clouds, null where there are none
var level: Level  ## set with show_level(); without it the view runs the M0 demo
var menu_way := ""  ## the look of the village in the menu, see world/style.gd
var crashed := false  ## the village stands in the crater of Bob's ship
var speed_index := 0
var paused := false
var roads: Roads
var settlement: Settlement
var flora: Flora
var timers: Timers
var sim_part := 0.0  ## how far the next step of the simulation is, 0..1
var _sim_time := 0.0
var _away := false  ## the player was on the other planet
var _sides: Array[Plane] = []
var _road_nodes: Array[MeshInstance3D] = []  ## one per road of the simulation, null once it is gone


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
	roads = Roads.new(ground, eco.sites)
	settlement = Settlement.new(self)
	flora = Flora.new(eco, ground)
	timers = Timers.new(self)
	var look: Dictionary = Palette.LOOKS[level.number % Palette.LOOKS.size() if level != null else 0]
	settlement.dusk = look["lamps"]
	var war := level.conquest if level != null else null
	var foe: FoePlanet = FoePlanet.new(look["foe"], war) if look["foe"] != Vector3.ZERO else null
	_set_up([ground, roads, flora, settlement, timers], Stage.new(look, flora, foe))
	if level != null and level.eco.people != null:
		campfire = Campfire.new(self)
		add_to_planet(campfire)
	if level != null and level.finds != null:
		ruins = Ruins.new(self)
		add_to_planet(ruins)
	if level != null and (level.army != null or level.eco.blight != null):
		warfront = Warfront.new(self)
		add_to_planet(warfront)
	marks.tint_fog(look["mist"])
	if eco.sight != null:
		scouting = Scouting.new(self)
		add_to_planet(scouting)
	if level != null and eco.frost != null:
		winter = Winter.new(self)
		add_to_planet(winter)
	else:
		Snow.clear()
	if eco.blight != null:
		taint = Taint.new(eco)
	else:
		Taint.clear()
	RiverBeast.clear()
	if not planet.river.is_empty():
		beast = RiverBeast.new(self)
	if eco.sight != null:
		flyers = CloudFlyers.new(self)
	hand = Hand.new(self)
	add_to_planet(hand)
	_draw_roads(false)
	if not WarmUp.done:
		add_child(WarmUp.new())
	var home := eco.capsule()
	look_at_tile(home["tile"])
	# Turned so that Bob's door, which looks at his flag, shows to the player.
	var door := _pivot.basis * (eco.sites.spot(home["flag"]) - eco.sites.spot(home["tile"]))
	_pivot.basis = Basis(_to_camera(), Vector2(door.x, door.y).angle_to(Vector2(-0.4, -1.0))) * _pivot.basis
	_place_camera()


func _process(delta: float) -> void:
	if resting:
		return
	_clock += delta
	if not paused:
		_sim_time += minf(delta, 0.25) * Economy.PACE * SPEEDS[speed_index]
		while _sim_time >= Economy.TICK:
			_sim_time -= Economy.TICK
			settlement.remember()
			if level != null:
				level.tick()
			else:
				eco.tick()
	sim_part = clampf(_sim_time / Economy.TICK, 0.0, 1.0)
	if not active:
		_away = true
		return  # the settlement works on while the player is on the other planet
	if _away:
		_away = false
		if settlement.fizzers != null:
			settlement.fizzers.catch_up()
		if warfront != null:
			warfront.catch_up()
	_move(delta)
	_draw_roads(true)
	var turn := _pivot.basis.inverse()
	var eye := _camera if film_camera == null else film_camera
	_sides = _sides_of(eye)
	flora.look_from(turn * eye.position, _sides)
	if scouting != null:
		flora.hide_unknown(eco.sight)
		scouting.show_state(delta, sim_part, turn * eye.position, turn * eye.basis)
	settlement.show_state(delta, sim_part, turn * eye.position, turn * eye.basis)
	timers.show_state(eco)
	timers.visible = film_camera == null
	if campfire != null:
		campfire.show_state(delta, turn * eye.position)
	if ruins != null:
		ruins.show_state(delta, turn * eye.position)
	if winter != null:
		winter.show_state(delta, turn * eye.position, turn)
	if taint != null:
		taint.show_state(delta, turn)
	if beast != null and film_camera == null:
		beast.show_state(0.0 if paused else delta, turn * eye.position, _sides)
	if flyers != null and film_camera == null:
		flyers.show_state(0.0 if paused else delta, turn * eye.position, _sides)
	if warfront != null:
		warfront.show_state(delta, sim_part, turn * eye.position, turn * eye.basis)


## New roads roll out, those that were taken up vanish.
func _draw_roads(roll_out: bool) -> void:
	for i in eco.roads.size():
		var road := eco.roads[i]
		var level := Roadworks.level_of(road)
		if i == _road_nodes.size():
			# Two halves of a road that was there already just lie where it lay.
			var rolls: bool = roll_out and not road.get("split", false)
			_road_nodes.append(null if road["gone"] else roads.add(road["path"], rolls, 0.0, -1.0, level))
		elif road["gone"] and _road_nodes[i] != null:
			_road_nodes[i].queue_free()
			_road_nodes[i] = null
		elif _road_nodes[i] != null:
			roads.dress(_road_nodes[i], level)


func _spot_of(tile: int) -> Vector3:
	return eco.sites.spot(tile)


## Whether anybody has seen `tile` yet: what stands or walks in the thick fog is not drawn.
func knows(tile: int) -> bool:
	return eco.sight == null or eco.sight.knows(tile)


## Whether Bob's ship stands between the player and `tile`.
func is_behind_ship(tile: int) -> bool:
	var gap := _pivot.basis * (planet.centers[tile] - eco.sites.spot(eco.capsule()["tile"]))
	return absf(gap.x) < 0.17 and gap.y > 0.0 and gap.y < 0.36


## The sides of the picture drawn last, see _sides_of().
func sides() -> Array[Plane]:
	return _sides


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
