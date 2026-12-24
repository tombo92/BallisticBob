class_name FoeView
extends Globe
## The Rauscher's planet, seen from close by: forts to tap, the fight for
## them, and Bob's planet in the sky. It has no clock of its own; the
## PlanetView it belongs to runs the level.

var war: Conquest
var field: Battlefield
var _home: PlanetView
var _home_planet: HomePlanet


func _init(home: PlanetView) -> void:
	_home = home
	war = home.level.conquest
	planet = war.planet
	active = false
	auto_spin = false


func _ready() -> void:
	ground = PlanetGround.new(planet, FoePlanet.PAINT, FoePlanet.LAVA)
	field = Battlefield.new(self)
	var taken := []
	for f in war.forts:
		taken.append(f["tile"])
		taken.append_array(planet.neighbours[f["tile"]])
	var thorns := MultiMesh.new()
	thorns.transform_format = MultiMesh.TRANSFORM_3D
	thorns.mesh = Creatures.mesh("foe_thorn")
	var places := FoePlanet.thorns(planet, ground, taken)
	thorns.instance_count = places.size()
	for i in places.size():
		thorns.set_instance_transform(i, places[i])
	var bushes := MultiMeshInstance3D.new()
	bushes.multimesh = thorns
	bushes.material_override = Materials.shaded("solid")
	_home_planet = HomePlanet.new(_home.eco, Palette.FOE_LOOK["foe"])
	_set_up([ground, bushes, field], Stage.new(Palette.FOE_LOOK, null, _home_planet))
	var first := war.next_fort()
	look_at_tile(war.forts[maxi(first, 0)]["tile"])
	_place_camera()


## The camera arrives from the other planet, over `fort`.
func arrive(fort: int) -> void:
	_home_planet.update(_home.settlement.style)
	field.catch_up()
	active = true
	if fort != -1:
		look_at_tile(war.forts[fort]["tile"])
	fly_in(MEET)
	_zoom_goal = 2.2


## Rings the fort the panel is about, -1 none.
func mark_fort(fort: int) -> void:
	marks.widen(4.0 if fort != -1 and war.forts[fort]["keep"] else 2.7)
	marks.choose(war.forts[fort]["tile"] if fort != -1 else -1)


func home_place() -> Vector3:
	return _pivot.basis.inverse() * _home_planet.position


func _process(delta: float) -> void:
	if not active:
		return
	_clock += delta
	_move(delta)
	var turn := _pivot.basis.inverse()
	field.show_state(delta, _home.sim_part, turn * _camera.position, turn * _camera.basis)
