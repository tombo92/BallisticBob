extends TestCase
## Levels load from JSON, the player's build and road commands, goals, saves.


func test_every_level_loads() -> void:
	for n in Level.COUNT:
		var lv := Level.load_level(n + 1)
		check(lv != null, "level %d loads" % (n + 1))
		if lv == null:
			continue
		check(lv.eco.capsule_id == 0, "level %d has a capsule" % lv.number)
		check(not lv.allowed.is_empty(), "level %d allows buildings" % lv.number)
		for type in lv.allowed:
			check(Economy.TYPES.has(type) and Names.BUILDINGS.has(type), "%s is known and named" % type)


func test_level_two_starts_with_an_economy() -> void:
	var lv := skirmish()
	check(lv.count_active("sawmill") == 1, "sawmill ready")
	check(lv.count_active("woodcutter") == 1, "woodcutter ready")
	check(lv.combat.waves.size() == 4, "four waves")


func test_player_builds_level_one_and_wins() -> void:
	var lv := Level.load_level(1)
	var home: int = lv.eco.capsule()["tile"]
	for type in ["well", "hunter", "woodcutter", "dryer", "sawmill", "house", "quarry", "outpost"]:
		var placed := false
		for t in lv.eco.planet.tiles_within(home, 6):
			if lv.eco.site_problem(type, t) == "" and lv.eco.build_with_road(type, t) == "":
				placed = true
				break
		check(placed, "player can place a %s" % type)
	for _i in 200:
		host(lv)
		lv.advance(1.0)
	check(lv.result == "", "the houses alone are not the goal")
	for _i in 320:
		host(lv)
		lv.ship.start()
		lv.advance(1.0)
	check(lv.result == "won", "level 1 is won once the ship is whole (result '%s', %s)" % [lv.result, lv.goal_text()])


func test_site_problem_explains_terrain() -> void:
	var lv := Level.load_level(1)
	var far_meadow := -1
	var home: int = lv.eco.capsule()["tile"]
	lv.eco.border = null  # the ground is asked about, not the border
	for t in lv.eco.planet.tile_count():
		if lv.eco.planet.is_buildable(t) and lv.eco._terrain_problem(Economy.TYPES["quarry"], t) != "":
			far_meadow = t
			break
	check(far_meadow != -1, "some meadow is far from rock")
	check(lv.eco.site_problem("quarry", far_meadow) == "needs rock nearby", "quarry needs rock")
	check(lv.eco.site_problem("woodcutter", home) == "tile taken", "capsule tile is taken")


func test_player_draws_a_road_to_a_new_flag() -> void:
	var lv := Level.load_level(1)
	var start: int = lv.eco.capsule()["flag"]
	var target := -1
	for t in lv.eco.planet.tiles_within(start, 3):
		if lv.eco.planet.tile_path(start, t).size() == 4 and lv.eco.can_place_flag(t):
			target = t
			break
	var roads := lv.eco.roads.size()
	check(lv.eco.road_to(start, target) == "", "road built")
	check(lv.eco.roads.size() == roads + 1 and lv.eco.flags.has(target), "new road ends at a new flag")
	check(lv.eco.road_to(start, start) == "same flag", "a road needs two ends")
	check(lv.eco.road_to(start, lv.eco.capsule()["tile"]) != "", "no road through the capsule")
	check(not lv.eco.flags.has(lv.eco.capsule()["tile"]), "a failed road leaves no flag behind")


func test_progress_saves_and_loads() -> void:
	var path := "user://test_progress.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var p := Progress.open(path)
	check(p.unlocked == 1, "fresh save starts at level 1")
	p.record_win(1, 123.45, 2)
	var q := Progress.open(path)
	check(q.unlocked == 2, "winning level 1 unlocks level 2")
	near(float(q.best["1"]), 123.5, 0.01, "best time kept")
	q.record_win(1, 200.0, 1)
	check(int(Progress.open(path).stars["1"]) == 2, "the most stars are kept")
	near(float(Progress.open(path).best["1"]), 123.5, 0.01, "a slower win keeps the best time")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_names_cover_every_building() -> void:
	for ware in Economy.Ware.values():
		check(ware < Names.WARES.size() and Names.WARES[ware] != "", "ware %d has a name" % ware)
	for type in Economy.TYPES:
		check(Names.BUILDINGS.has(type), "%s has a name" % type)
	check(Names.cost_text("sawmill") == "2 planks, 2 stones", "cost text: %s" % Names.cost_text("sawmill"))
	check(Names.cost_text("capsule") == "free", "free capsule")


func test_a_new_level_opens_for_an_old_save() -> void:
	var path := "user://test_old_progress.json"
	var p := Progress.new()
	p.path = path
	p.unlocked = Level.COUNT - 1  # as it was when the game had one level less
	p.best = {str(Level.COUNT - 1): 200.0}
	p.save()
	check(Progress.open(path).unlocked == Level.COUNT, "the last win opens the new level")
	DirAccess.remove_absolute(path)
