extends TestCase
## What poisoned ground does to the looks of plants and water, see world/taint.gd.


func test_plants_and_water_fall_ill_and_recover() -> void:
	var view := _view(2)
	var blight := view.eco.blight
	var tile := _healthy(view.eco)
	check(view.taint.amount(tile) == 0.0, "nothing is ill where the ground is clean")
	check(view.taint.amount(blight.tiles().keys()[0]) == 1.0, "what was poisoned before is ill from the start")
	blight.foul(tile)
	_pass(view, 0.5)
	var half: float = view.taint.amount(tile)
	check(half > 0.0 and half < 1.0, "it falls ill bit by bit")
	_pass(view, 4.0)
	check(view.taint.amount(tile) == 1.0, "then it is quite ill")
	check(_shown(view, tile) > 0.9, "and the looks are told so")
	blight.tiles().erase(tile)
	_pass(view, 4.0)
	check(view.taint.amount(tile) == 0.0, "it recovers once the ground is clean")
	check(_shown(view, tile) < 0.1, "and the looks are told that too")
	view.free()


func test_no_illness_is_left_over_for_a_level_without_poison() -> void:
	_view(2).free()
	check(_strength() == 1.0, "the looks are ill where there is poison")
	var demo := PlanetView.new()
	tree.root.add_child(demo)
	check(demo.eco.blight == null and demo.taint == null, "the demo has no poison")
	check(_strength() == 0.0, "and its looks are healthy")
	demo.free()


func test_only_what_lives_falls_ill() -> void:
	for kind in ["giant0", "mushroom1", "tuft", "fern", "bush", "cane", "lily", "flower2", "frost"]:
		check(Flora.lives(kind), kind + " lives")
	for kind in ["boulder0", "ore_rock", "glow_rock", "jetty", "pebble", "scrap"]:
		check(not Flora.lives(kind), kind + " does not live")
	var view := _view(2)
	check(_alive(view, "giant0") == 1.0, "the shader is told that mushrooms live")
	check(_alive(view, "boulder0") == 0.0, "and that stones do not")
	view.free()


## Custom alpha of the first plant of `kind`.
func _alive(view: PlanetView, kind: String) -> float:
	for part in (view.flora._fields[kind] as PlantField)._parts:
		if not part.is_empty():
			return part[PlantField.FLOATS - 1]
	return -1.0


func test_tar_knows_where_water_is() -> void:
	var view := _view(2)
	check(_wettest(view, view.planet.terrain.find(Planet.Terrain.LAKE)) > 0.9, "on a lake")
	check(_wettest(view, _healthy(view.eco)) == 0.0, "and on dry land")
	view.free()


func test_tar_sinks_from_a_lake_that_thaws() -> void:
	var view := _view(4)
	var lake: int = view.planet.frozen.keys()[0]
	var veil := Veil.new(view, null, 0.012)
	veil.cover({lake: true})
	var before := veil.mesh
	veil.cover({lake: true})
	check(veil.mesh == before, "nothing is built anew while nothing changes")
	view.planet.frozen.erase(lake)
	veil.cover({lake: true})
	check(veil.mesh != before, "it is laid again without the ice")
	veil.free()
	view.free()


func _wettest(view: PlanetView, tile: int) -> float:
	var veil := Veil.new(view, null, 0.012)
	veil.cover({tile: true})
	var wet := 0.0
	for color: Color in veil.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		wet = maxf(wet, color.r)
	veil.free()
	return wet


func _view(number: int) -> PlanetView:
	var view := PlanetView.new()
	view.show_level(Level.load_level(number))
	tree.root.add_child(view)
	view.set_process(false)
	return view


func _pass(view: PlanetView, seconds: float) -> void:
	for i in int(seconds * 20.0):
		view.taint.show_state(0.05, Basis.IDENTITY)


## A tile far from Bob with clean, dry ground all around.
func _healthy(eco: Economy) -> int:
	var home := eco.planet.centers[eco.capsule()["tile"]]
	for t in eco.planet.tile_count():
		if eco.planet.centers[t].distance_to(home) > 0.6 \
				and Array(eco.planet.tiles_within(t, 2)).all(_is_clean_land.bind(eco)):
			return t
	return -1


func _is_clean_land(tile: int, eco: Economy) -> bool:
	return not eco.blight.holds(tile) and not eco.planet.terrain[tile] in [Planet.Terrain.LAKE, Planet.Terrain.FORD]


## What is painted for the shaders at the middle of `tile`.
func _shown(view: PlanetView, tile: int) -> float:
	return view.taint._picture.shown(view.planet.centers[tile])


func _strength() -> float:
	return Materials.shaded("water").get_shader_parameter("tainted")
