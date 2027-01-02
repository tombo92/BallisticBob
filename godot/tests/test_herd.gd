extends TestCase
## What the animals of the woods do all day, and how mushrooms give way to them.

const STEP := 1.0 / 30.0
const NEAR := Vector3(0, 0, 2)


func test_they_walk_round_the_stalks_and_eat_and_drink() -> void:
	var view := _view(1)
	var herd := view.settlement.herd
	var seen := {}
	var inside := 0
	var tiles := _animals(view)
	for i in 30 * 60:
		for t: int in tiles:
			var before: Vector3 = herd.mind(t, i * STEP, NEAR)["at"]
			var m := herd.mind(t, (i + 1) * STEP, NEAR)
			seen[m["does"]] = true
			var at: Vector3 = m["at"]
			if at.distance_to(before) > 0.02:
				check(false, "no animal jumps (%f)" % at.distance_to(before))
			if at.distance_to(view.planet.centers[t]) > Herd.FAR_WATER + 0.05:
				check(false, "nor strays from its wood")
			for plant: Array in m["near"]:
				inside += int(Herd._foot(plant).distance_to(at) < Herd._keep(m["kind"], plant) * 0.4)
			if m["does"] == Herd.Does.DRINK:
				_check_at_water(view, m)
	check(seen.size() == Herd.Does.size(), "they walk, graze, nibble and drink (%s)" % [seen.keys()])
	check(inside < 10, "nobody stands in a stalk (%d)" % inside)
	view.free()


## Ahead of its feet, no further than its neck is long, the ground is under water.
func _check_at_water(view: PlanetView, m: Dictionary) -> void:
	var at: Vector3 = m["at"]
	var ahead: Vector3 = (m["look"] - at).slide(at).normalized()
	for i in 12:
		var dir := (at + ahead * 0.007 * i).normalized()
		if view.ground.bed_at(dir, view.nearest_tile(dir)) < Lakes.LEVEL + Herd.WET:
			return
	check(false, "who drinks has water before it")


func test_nobody_drinks_ice_or_poison() -> void:
	var eco := Level.load_level(2).eco
	var lake := eco.planet.terrain.find(Planet.Terrain.LAKE)
	check(Herd.is_water(eco, lake), "a lake is water")
	eco.planet.frozen[lake] = true
	check(not Herd.is_water(eco, lake), "not under ice")
	eco.planet.frozen.erase(lake)
	eco.blight.foul(lake)
	check(not Herd.is_water(eco, lake), "nor full of poison")


func test_one_that_is_stalked_stays() -> void:
	var view := _view(1)
	var tile: int = _animals(view)[0]
	for i in 30 * 30:
		view.settlement.herd.mind(tile, i * STEP, NEAR, true)
	var m := view.settlement.herd.mind(tile, 900 * STEP, NEAR, true)
	var at: Vector3 = m["at"]
	for i in 30 * 30:
		m = view.settlement.herd.mind(tile, (900 + i) * STEP, NEAR, true)
	check(at == m["at"], "it sets out for nowhere new")
	view.free()


func test_an_animal_in_the_way_bends_a_mushroom() -> void:
	var view := _view(1)
	var tile: int = _animals(view)[0]
	var plant := _mushroom(view, tile)
	var m := view.settlement.herd.mind(tile, 0.0, NEAR)
	var foot := Herd._foot(plant)
	var side := Flora.tangent(foot)
	m.merge({"at": (foot + side * 0.012).normalized(), "near": [plant], "plant": [], "pace": 0.0}, true)
	view.settlement.herd._push_aside(m)
	view.flora._swing(0.05)
	var key := Flora._name(plant)
	check(view.flora._bent.has(key), "it is pushed")
	check((view.flora._bent[key]["lean"] as Vector3).dot(side) < 0.0, "away from the animal")
	view.free()


func test_a_pushed_mushroom_swings_back_and_stands_as_before() -> void:
	var view := _view(1)
	var flora := view.flora
	var plant := _mushroom(view, _animals(view)[0])
	var key := Flora._name(plant)
	var field: PlantField = flora._fields[plant[0]]
	var upright: Transform3D = plant[2]
	var side := Flora.tangent(Herd._foot(plant))
	for _i in 30:
		flora.nudge(plant, side * 0.3)
		flora._swing(1.0 / 60.0)
	var bent := field.place_of(plant[1])
	check(bent.origin.is_equal_approx(upright.origin), "its foot stays")
	check((bent.basis.y - upright.basis.y).dot(side) > 0.0, "its cap goes along")
	var least := 1.0
	for _i in 60 * 6:
		if flora._bent.has(key):
			flora._swing(1.0 / 60.0)
			if flora._bent.has(key):
				least = minf(least, (flora._bent[key]["lean"] as Vector3).dot(side))
	check(least < -0.05, "let go it swings past the middle (%f)" % least)
	check(not flora._bent.has(key), "and comes to rest")
	check(field.place_of(plant[1]).is_equal_approx(upright), "just where it stood")
	view.free()


func test_a_slow_picture_throws_nothing_about() -> void:
	var view := _view(1)
	var plant := _mushroom(view, _animals(view)[0])
	for _i in 40:
		view.flora.nudge(plant, Flora.tangent(Herd._foot(plant)) * 9.0)
		view.flora._swing(0.5)
		var lean: Vector3 = view.flora._bent[Flora._name(plant)]["lean"]
		check(lean.length() < 1.0, "it never lies flat (%f)" % lean.length())
	view.free()


func test_what_is_felled_no_longer_sways() -> void:
	var view := _view(1)
	var tile: int = _animals(view)[0]
	var plant := _mushroom(view, tile)
	view.flora.nudge(plant, Flora.tangent(Herd._foot(plant)) * 0.3)
	var before := view.flora.changes
	view.flora.clear(tile)
	check(not view.flora._bent.has(Flora._name(plant)), "it is left to shrink")
	check(view.flora.changes > before, "and the animals learn that it is gone")
	view.free()


func _view(number: int) -> PlanetView:
	var lv := Level.load_level(number)
	if lv.eco.sight != null:
		lv.eco.sight.lift_all()
	var view := PlanetView.new()
	view.show_level(lv)
	tree.root.add_child(view)
	return view


func _animals(view: PlanetView) -> Array:
	return range(view.planet.tile_count()).filter(func(t: int) -> bool: return Land.has_game(view.eco, t))


func _mushroom(view: PlanetView, tile: int) -> Array:
	return view.flora.standing(tile).filter(func(p: Array) -> bool: return p[0].begins_with("mushroom"))[0]
