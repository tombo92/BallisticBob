extends TestCase
## The mushroom gardener, his bed, and woods that hardly come back without him.

var _lv: Level


## A finished gardener in the village of level 2, close to the woods.
func _gardener() -> Dictionary:
	_lv = Level.load_level(2)
	_lv.combat.waves.clear()
	return _add_gardener()


func _add_gardener() -> Dictionary:
	var eco := _lv.eco
	var tile := Tutorial.new(_lv).suggest("grower")
	check(eco.build_with_road("grower", tile) == "", "a gardener moves in")
	var b := eco.building_at(tile)
	Level._finish_now(eco, b["id"])
	b["skill"] = 1.0
	return b


## Takes the mushrooms off all woods in the bed of `b`. Returns how many tiles that are.
func _fell(b: Dictionary) -> int:
	var felled := 0
	for t in Grove.tiles(_lv.eco, b):
		if _lv.eco.planet.terrain[t] == Planet.Terrain.FOREST:
			_lv.eco.cleared[t] = _lv.eco.time
			felled += 1
	return felled


## Puts the bed of `b` on meadow. Returns its middle.
func _meadow_bed(b: Dictionary) -> int:
	for t in _lv.eco.planet.tiles_within(b["tile"], Grove.RANGE):
		if _lv.eco.planet.terrain[t] == Planet.Terrain.MEADOW and Grove.can_plant(_lv.eco, t):
			check(Grove.move_bed(_lv.eco, b, t) == t, "the bed lies where the player wants it")
			return t
	check(false, "there is meadow to plant")
	return -1


func test_woods_hardly_come_back_alone() -> void:
	_lv = Level.load_level(2)
	var eco := _lv.eco
	var tile := range(eco.planet.tile_count()).filter(func(t: int) -> bool:
		return eco.planet.terrain[t] == Planet.Terrain.FOREST and not Land.is_crowded(eco, t))[0] as int
	eco.cleared[tile] = eco.time - Land.REGROW * 0.9
	Land.grow_back(eco)
	check(eco.cleared.has(tile), "after most of the time it is still bare")
	eco.cleared[tile] = eco.time - Land.REGROW - 1.0
	Land.grow_back(eco)
	check(not eco.cleared.has(tile), "but one day it stands again")
	check(Land.REGROW > 10.0 * Grove.RIPE, "a gardener is far quicker")


func test_he_plants_what_was_felled() -> void:
	var b := _gardener()
	check(_fell(b) >= 3, "by himself he lays the bed where woods are")
	var has := Grove.count(_lv.eco, b)
	check(has["wood"] == 0 and has["free"] > 0, "all of it is bare")
	_lv.advance(Economy.TYPES["grower"]["cycle"] * 2.0)
	check(not _lv.eco.seedlings.is_empty(), "the first one is planted")
	var tile: int = _lv.eco.seedlings.keys()[0]
	var size := Grove.growth(_lv.eco, tile)
	_lv.advance(5.0)
	check(Grove.growth(_lv.eco, tile) > size, "and it grows")
	_lv.advance(Grove.RIPE)
	check(not _lv.eco.cleared.has(tile) and not _lv.eco.seedlings.has(tile), "until it is wood")
	check(_lv.eco.planted > 0, "and it is counted")


func test_meadow_only_where_the_player_wants_it() -> void:
	var b := _gardener()
	_lv.advance(Grove.RIPE * 2.0)
	check(_lv.eco.sown.is_empty(), "by himself he keeps building ground free")
	var tile := _meadow_bed(b)
	check(Grove.count(_lv.eco, b)["free"] > 0, "a bed of the player takes meadow too")
	_lv.advance(Grove.RIPE * 4.0)
	check(_lv.eco.sown.has(tile) or not _lv.eco.sown.is_empty(), "new wood stands there")
	var new: int = _lv.eco.sown.keys()[0]
	check(_lv.eco.planet.terrain[new] == Planet.Terrain.FOREST, "the planet knows it")
	check(not Land.is_open(_lv.eco, new), "nobody builds in it")


func test_a_bed_stays_in_reach() -> void:
	var b := _gardener()
	var far := 0
	for t in _lv.eco.planet.tile_count():
		if _lv.eco.planet.centers[t].dot(_lv.eco.planet.centers[b["tile"]]) < -0.9:
			far = t
	var there := Grove.move_bed(_lv.eco, b, far)
	check(there != far and there in _lv.eco.planet.tiles_within(b["tile"], Grove.RANGE), "he only walks so far")
	var large := Grove.tiles(_lv.eco, b).size()
	Grove.resize_bed(_lv.eco, b)
	check(Grove.tiles(_lv.eco, b).size() < large, "the bed gets smaller")
	Grove.resize_bed(_lv.eco, b)
	check(Grove.tiles(_lv.eco, b).size() == large, "and larger again")


func test_a_house_on_a_seedling_ends_it() -> void:
	var b := _gardener()
	var tile := _meadow_bed(b)
	_lv.eco.seedlings[tile] = 1.0
	check(_lv.eco.site_problem("house", tile) != "tile taken", "a seedling keeps nobody from building")
	_lv.eco._occupied[tile] = "building"
	_lv.advance(1.0)
	check(not _lv.eco.seedlings.has(tile), "then it is gone")


func test_a_cutter_without_woods_stops_and_gets_help() -> void:
	_lv = Level.load_level(2)
	_lv.combat.waves.clear()
	var eco := _lv.eco
	var cutter: Dictionary = eco.buildings.filter(func(o: Dictionary) -> bool: return o["type"] == "woodcutter")[0]
	for t in eco.planet.tiles_within(cutter["tile"], Land.REACH + Land.FURTHER):
		if eco.planet.terrain[t] == Planet.Terrain.FOREST:
			eco.cleared[t] = eco.time
	_lv.advance(20.0)
	var made: int = cutter["produced"]
	_lv.advance(30.0)
	check(cutter["produced"] == made, "nothing left to fell")
	check("gardener" in HouseTalk.used_up(eco, cutter), "the panel says what helps")
	_add_gardener()
	_lv.advance(Grove.RIPE * 3.0)
	check(cutter["produced"] > made, "with a gardener it goes on")


func test_a_kept_run_keeps_bed_and_woods() -> void:
	var b := _gardener()
	_meadow_bed(b)
	Grove.resize_bed(_lv.eco, b)
	_lv.advance(Grove.RIPE * 3.0)
	_lv.eco.seedlings[b["bed"]] = 7.0
	var other := Level.load_level(2)
	check(Snapshot.restore(other, Snapshot.take(_lv)), "the run is taken up")
	check(other.eco.sown == _lv.eco.sown and other.eco.seedlings == _lv.eco.seedlings, "with all that was planted")
	for t: int in other.eco.sown:
		check(other.eco.planet.terrain[t] == Planet.Terrain.FOREST, "sown woods stand")
	var same := other.eco.building_at(b["tile"])
	check(same["bed"] == b["bed"] and same["bed_size"] == b["bed_size"], "and the bed lies where it was")


func test_two_taps_lay_the_bed() -> void:
	var b := _gardener()
	var view := PlanetView.new()
	view.show_level(_lv)
	tree.root.add_child(view)
	var ui := GameUI.new(_lv, view)
	tree.root.add_child(ui)
	await tree.process_frame
	ui.cards.close()
	ui.on_tile(b["tile"])
	var box := ui.panel.find_child("Bed", true, false) as BedBox
	check(box != null, "the gardener shows his bed")
	check(BedBox.waiting_in(ui.panel) == null, "a tap elsewhere is an ordinary one")
	box.get_node("Place").pressed.emit()
	check(BedBox.waiting_in(ui.panel) == box, "now he waits for a place")
	var goal: int = _lv.eco.planet.tiles_within(b["tile"], 3)[-1]
	ui.on_tile(goal)
	check(b["bed"] == goal and ui.panel.tile == b["tile"], "the next tap lays it and the panel stays")
	check(BedBox.waiting_in(ui.panel) == null, "only that one")
	# What he plants is drawn: bare ground first, woods in the end.
	var flora := view.flora
	_lv.eco.seedlings[goal] = Grove.RIPE * 0.5
	flora._wait = 0
	flora._process(0.1)
	check(flora._young.has(goal) and not flora._young[goal].is_empty(), "young mushrooms come up")
	_lv.eco.seedlings.erase(goal)
	_lv.eco.cleared.erase(goal)
	_lv.eco.planet.terrain[goal] = Planet.Terrain.FOREST
	flora._wait = 0
	flora._process(0.1)
	check(not flora._young.has(goal) and not flora._standing[goal].is_empty(), "and stay as woods")
	var late := Array(_lv.eco.planet.tiles_within(b["tile"], 3)).filter(func(t: int) -> bool:
		return Grove.can_plant(_lv.eco, t) and not _lv.eco.cleared.has(t))
	_lv.eco.planet.terrain[late[0]] = Planet.Terrain.FOREST
	_lv.eco.sown[late[0]] = true
	flora._wait = 0
	flora._process(0.1)
	check(flora._sown.has(late[0]), "woods that grew up between two pictures are drawn too")
	ui.queue_free()
	view.queue_free()
	await tree.process_frame
