extends TestCase
## The scenes load, build their meshes and follow the simulation.

const MAIN := preload("res://scenes/main.tscn")


func test_demo_view_shows_the_settlement() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	for _i in 30:
		await tree.process_frame
	check(view.eco != null, "the view owns a simulation")
	var crowd := view.settlement.crowd
	check(view.settlement.looks.size() == view.eco.buildings.size(), "every building is shown")
	check(crowd.count("suit") >= view.eco.porters.filter(func(p: Dictionary) -> bool:
		return not Porters.is_home(view.eco, p)).size(), "every carrier on the way")
	check(crowd.count("flag") == view.eco.flags.size(), "a pole per flag")
	check(crowd.count("bob_head") == 1, "Bob stands beside his capsule")
	check(view.eco.time > 0.0, "the simulation runs while the scene is shown")
	view.queue_free()
	await tree.process_frame


func test_every_start_shows_the_film() -> void:
	var path := "user://test_first_start.json"
	DirAccess.remove_absolute(path)
	var main := await _started(path)
	check(main.film != null and main.film.waiting, "the poster of the film comes first, not the menu")
	main.film._show_poster(Opening.POSTER)
	check(main.film != null and not main.film.waiting, "then the film runs by itself")
	main.queue_free()
	await tree.process_frame
	# The page was closed in the middle of the film.
	main = await _started(path)
	check(main.film != null and main.film.waiting, "a film that was broken off comes again")
	main.film.begin()
	main.film.end()
	await tree.process_frame
	check(main.film == null and main.current_level != null and main.current_level.number == 1, "level 1 follows")
	main.queue_free()
	await tree.process_frame
	main = await _started(path)
	check(main.film != null and main.film.waiting, "the next time the game is opened it comes again")
	main.film.end()
	await tree.create_timer(Iris.CLOSE + 0.3).timeout
	check(main.film == null and main.current_level == null, "and then leads to the menu")
	main.queue_free()
	DirAccess.remove_absolute(path)
	await tree.process_frame


func test_an_old_save_sees_the_new_cut_and_then_the_menu() -> void:
	var path := "user://test_old_save.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "unlocked": 2, "best": {"1": 90.0}, "film_seen": true}))
	f.close()
	var main := await _started(path)
	check(main.film != null and main.film.waiting, "whoever saw the old film gets the new one")
	main.film.end()
	await tree.create_timer(Iris.CLOSE + 0.3).timeout
	check(main.film == null and main.current_level == null, "and lands in the menu, not in level 1")
	check(main.progress.unlocked == 2, "the save is untouched")
	main.queue_free()
	DirAccess.remove_absolute(path)
	await tree.process_frame


func _started(path: String) -> Node:
	var main: Node = MAIN.instantiate()
	main.progress = Progress.open(path)
	tree.root.add_child(main)
	await tree.process_frame
	return main


func test_the_film_knows_its_sounds() -> void:
	var known := Sfx._recipes().keys() + Sfx.TAKES.keys()
	var last := 0.0
	for cue in Opening.CUES:
		check(cue[1] in known, "the film plays a sound that exists: %s" % cue[1])
		check(cue[0] >= last and cue[0] < Opening.END, "the cues are in order: %s" % cue[1])
		last = cue[0]


func test_a_village_is_dressed_bit_by_bit() -> void:
	var crowd := Crowd.new()
	var made := []
	for kind in ["hut", "mill"]:
		crowd.add_kind(kind, null, null)
		crowd.dress_later(kind, func() -> Mesh:
			made.append(kind)
			return BoxMesh.new())
	check(made.is_empty(), "nothing is built at once")
	crowd.begin()
	crowd.put("mill", Transform3D.IDENTITY)
	check(made == ["mill"], "what is shown is built right away")
	crowd.finish()
	check(made == ["mill", "hut"], "the rest one in each picture")
	crowd.free()


func test_menu_starts_a_level_and_taps_open_the_build_menu() -> void:
	var main: Node = MAIN.instantiate()
	main.progress = Progress.open("user://test_view_progress.json")
	main.progress.researched = ["sawmill"]
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	check(main.view != null and main.current_level == null, "menu shows the demo planet")
	main.start_level(1)
	await tree.process_frame
	var lv: Level = main.current_level
	var ui: GameUI = main.ui
	check(lv != null and lv.number == 1, "level 1 runs")
	check(main.view.paused, "the intro holds the clock")
	ui.cards.close()
	check(not main.view.paused, "closing it starts the clock")
	ui.set_speed(1)
	check(main.view.speed_index == 1, "speed button works")
	var tile := _free_tile(lv, "sawmill")
	# A real tap: press and release at the tile's spot on screen.
	main.view.look_at_tile(tile)
	await tree.process_frame
	var pos: Vector2 = main.view.tile_screen_pos(tile)
	check(main.view.tile_at(pos) == tile, "picking finds the tile under the finger")
	ui.on_tile(tile)
	check(ui.panel.visible, "tapping a meadow opens the build menu")
	ui.panel.pick("sawmill")
	check(main.view.marks._ghost != null, "the ghost shows what would stand there")
	for _i in 40:
		await tree.process_frame
	pos = main.view.tile_screen_pos(tile)
	check(main.view.tile_at(pos) == tile, "picking still works while the planet has moved aside")
	ui.panel.build()
	check(lv.eco.building_at(tile).get("type", "") == "sawmill", "the build button places a sawmill")
	check(not ui.panel.visible and main.view.marks._ghost == null, "then the panel is gone")
	for _i in 20:
		await tree.process_frame
	check(lv.eco.time > 0.0, "the clock runs after the intro")
	main.start_level(2)
	await tree.process_frame
	main.ui.cards.close()
	main.current_level.advance(100.0)
	for _i in 20:
		await tree.process_frame
	check(main.view.marks._path.multimesh.instance_count > 0, "the attack path is shown")
	check(main.view.settlement._rauscher.size() == main.current_level.combat.enemies.size(), "every Rauscher is shown")
	main.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_view_progress.json"))


func _free_tile(lv: Level, type: String) -> int:
	for t in lv.eco.planet.tiles_within(lv.eco.capsule()["tile"], 4):
		if lv.eco.site_problem(type, t) == "":
			return t
	return -1


## Every panel and card at phone size: nothing may stick out of the screen.
func test_cards_and_panel_fit_a_phone() -> void:
	for code: String in Lang.ALL:
		Lang.use(code)
		await _cards_and_panel_fit_a_phone()
	Lang.use("en")


func _cards_and_panel_fit_a_phone() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(741, 417)  # 667x375 points with the phone text scale
	tree.root.add_child(host)
	for n in DirAccess.get_files_at("res://levels").size():  # also those still locked
		var lv := Level.load_level(n + 1)
		var view := PlanetView.new()
		view.show_level(lv)
		host.add_child(view)
		var ui := GameUI.new(lv, view)
		host.add_child(ui)
		await _check_fits(ui.cards, "intro %d" % (n + 1))
		ui.cards.show_pause()
		await _check_fits(ui.cards, "pause %d" % (n + 1))
		for page: Dictionary in Notes.pages(n + 1):
			ui.cards.show_notes(page["id"], "Raise the ship: Planks 4/6, Stone 3/6")
			await _check_fits(ui.cards, "logbook %d %s" % [n + 1, page["id"]])
		for i in lv.chapters.size():
			lv.chapter = i
			ui.cards.show_chapter()
			await _check_fits(ui.cards, "chapter %d of level %d" % [i + 1, n + 1])
		lv.chapter = 0
		ui.cards.show_stuck()
		await _check_fits(ui.cards, "stuck %d" % (n + 1))
		for show in [ui.cards.show_council, ui.cards.show_meeting]:
			if show == ui.cards.show_meeting and lv.meeting.is_empty():
				continue
			show.call()
			await _check_fits(ui.cards, "decision %d" % (n + 1))
			for b: Button in ui.cards.find_children("*", "Button", true, false):
				var text := b.get_child(0) as Control
				check(text.get_combined_minimum_size().y + 18.0 <= b.size.y, "%s: its text fits" % b.name)
		if not Ideas.offers(n + 1).is_empty():
			lv.choose(Ideas.offers(n + 1)[0])
		for result in ["won", "lost"]:
			lv.result = result
			ui.cards.show_result()
			await _check_fits(ui.cards, "%s %d" % [result, n + 1])
		lv.result = ""
		ui.cards.close()
		host.size.y = 555  # 500 points: anything lower is a phone and has PhonePanel
		for type in lv.allowed:
			ui.on_tile(_free_tile(lv, "sawmill"))
			ui.panel.pick(type)
			await _check_fits(ui.panel, "build menu %d %s" % [n + 1, type])
			if BuildFilter.needed(lv.allowed):
				ui.panel._on_filter(BuildFilter.group_of(type))
				await _check_fits(ui.panel, "filtered menu %d %s" % [n + 1, type])
				ui.panel._on_filter(BuildFilter.ALL)
		host.size.y = 417
		ui.on_tile(lv.eco.capsule()["tile"])
		lv.eco.damage(lv.eco.capsule_id, 5.0)
		await _check_fits(ui.panel, "building %d" % (n + 1))
		# A workshop with its upgrade and rest buttons, and a watch post with its drill.
		for type in ["sawmill", "outpost"]:
			var id := DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])
			if id == -1:
				continue
			Level._finish_now(lv.eco, id)
			ui.on_tile(lv.eco.buildings[id]["tile"])
			await _check_fits(ui.panel, "%s %d" % [type, n + 1])
		for node in [ui, view]:
			node.queue_free()
		await tree.process_frame
	host.queue_free()
	await tree.process_frame


## The stock, wave card and guide share a phone with the buttons and a panel.
func test_the_stock_leaves_room_on_a_phone() -> void:
	for code: String in Lang.ALL:
		Lang.use(code)
		await _the_stock_leaves_room_on_a_phone()
	Lang.use("en")


func _the_stock_leaves_room_on_a_phone() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(741, 417)
	tree.root.add_child(host)
	for n in DirAccess.get_files_at("res://levels").size():  # also those still locked
		var lv := Level.load_level(n + 1)
		for w in [Economy.Ware.PLANK, Economy.Ware.STONE, Economy.Ware.METAL]:
			lv.eco.capsule()["stock"][w] = 60
		if lv.power != null and "reactor" in lv.allowed:
			lv.eco.build_with_road("reactor", Tutorial.new(lv).suggest("reactor"))
			lv.eco.advance(60.0)
		var view := PlanetView.new()
		view.show_level(lv)
		host.add_child(view)
		var ui := GameUI.new(lv, view)
		host.add_child(ui)
		ui.cards.close()
		for _i in 20:
			await tree.process_frame
		var stock: Rect2 = ui._stock_card.get_global_rect()
		var buttons: Rect2 = ui._system.get_global_rect()
		check(not stock.intersects(buttons), "level %d: stock %s, buttons %s" % [n + 1, stock, buttons])
		for node in [ui, view]:
			node.queue_free()
		await tree.process_frame
	host.queue_free()
	await tree.process_frame


func _check_fits(parent: Control, what: String) -> void:
	for _i in 4:
		await tree.process_frame
	var screen := parent.get_viewport_rect()
	for c in parent.find_children("*", "PanelContainer", true, false):
		if c.is_visible_in_tree():
			# Without the arrival animation's scale.
			var box := Rect2(c.global_position, c.size)
			check(box.size.y <= screen.size.y and box.size.x <= screen.size.x,
				"%s is %s, the screen %s" % [what, box.size, screen.size])


## Every icon at every level of detail. A polygon that crosses itself is
## silently not drawn, so the engine's error is what this looks for.
func test_every_icon_draws() -> void:
	for name in IconArt.NAMES:
		for side in [96.0, 40.0, 18.0]:
			var icon := Icon.new(name, side)
			icon.size = Vector2(side, side)
			tree.root.add_child(icon)
			await tree.process_frame
			icon.queue_free()
	for type in Economy.TYPES:
		check(type in IconArt.NAMES, "%s has an icon" % type)
	for n in DirAccess.get_files_at("res://levels").size():  # also those still locked
		for part in Level.load_level(n + 1).briefing:
			check(part["icon"] in IconArt.NAMES, "briefing icon %s exists" % part["icon"])


func test_only_a_press_on_the_planet_is_a_tap() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	await tree.process_frame
	var taps := []
	view.tile_tapped.connect(func(t: int) -> void: taps.append(t))
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = view.tile_screen_pos(view.eco.capsule()["tile"])
	view._unhandled_input(event)
	check(taps.is_empty(), "the release of a button that closed itself is no tap")
	event.pressed = true
	view._unhandled_input(event)
	event.pressed = false
	view._unhandled_input(event)
	check(taps == [view.eco.capsule()["tile"]], "press and release is one (%s)" % [taps])
	view.queue_free()
	await tree.process_frame


## Houses stand on the middle of a tile, so the ground has to be level there,
## and feet must neither sink in nor float.
func test_the_ground_is_level_where_houses_stand() -> void:
	var p := Planet.new(7, 3)
	var ground := PlanetGround.new(p)
	for t in range(0, p.tile_count(), 5):
		var up := p.centers[t]
		var side := Flora.tangent(up)
		var middle := ground.height_at(up, t)
		check(absf(middle - 1.0 - PlanetGround.HEIGHT[p.terrain[t]]) < 0.02, "tile %d has its terrain's height" % t)
		if p.terrain[t] != Planet.Terrain.MEADOW:
			continue
		for i in 6:
			var near := (up + side.rotated(up, i) * 0.05).normalized()
			check(absf(ground.height_at(near, t) - middle) < 0.012, "tile %d is level" % t)
	ground.free()


func test_walkers_stay_on_their_road_between_two_steps() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	await tree.process_frame
	for road in view.eco.roads:
		var path: PackedInt32Array = road["path"]
		check(view.roads.at(path, 0.0).is_equal_approx(view.eco.planet.centers[path[0]]), "starts at its flag")
		check(view.roads.at(path, path.size() - 1.0).is_equal_approx(view.eco.planet.centers[path[-1]]), "ends at its flag")
		for i in (path.size() - 1) * 4:
			var hop := view.roads.at(path, i / 4.0).distance_to(view.roads.at(path, (i + 1) / 4.0))
			check(hop < 0.09, "no jumps along the way (%.3f)" % hop)
	view.queue_free()
	await tree.process_frame


## A house that burned down and one that was taken off leave no trace that
## would stand inside whatever is built there next.
func test_a_fallen_building_makes_room() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	await tree.process_frame
	var victim: Dictionary = view.eco.buildings[1]
	view.eco.damage(victim["id"], 1000.0)
	await tree.process_frame
	await tree.process_frame
	check(view.settlement.crowd.count("rubble") == 1, "it leaves rubble")
	view.eco.place_building("wall", victim["tile"], victim["flag"])
	await tree.process_frame
	await tree.process_frame
	check(view.settlement.crowd.count("rubble") == 0, "which goes when something new is built")
	view.queue_free()
	await tree.process_frame


## Slow frames must step the quality down, and never below the last step. Where
## that does not help, the picture stays beautiful.
func test_a_slow_device_gets_a_simpler_picture() -> void:
	var before := Stage.quality
	Stage.quality = 0
	Stage.hopeless = false
	var view := PlanetView.new()
	tree.root.add_child(view)
	var stage := view._stage
	for _i in 2000:
		stage._process([0.1, 0.07, 0.05, 0.03][Stage.quality])
	check(Stage.quality == Stage.SHARPNESS.size() - 1, "a device that gains by it ends at the simplest picture")
	stage.camera_moved(view._camera, 2.0)
	check(is_equal_approx(stage._sun.directional_shadow_max_distance, Stage.NO_SHADOW), "without shadows")
	Stage.quality = 0
	stage._tried = false
	stage._first = 0.0
	for _i in 2000:
		stage._process(1.0 / 30.0)
	check(Stage.quality == 0 and Stage.hopeless, "a phone that saves power keeps the full picture")
	Stage.hopeless = false
	Stage.quality = 0
	for _i in 2000:
		stage._process(1.0 / 60.0)
	check(Stage.quality == 0, "60 frames a second keep everything")
	Stage.quality = before
	tree.root.scaling_3d_scale = 1.0
	view.queue_free()
	await tree.process_frame


## A phone has more pixels than anybody can see; a small window keeps all.
func test_a_dense_screen_is_drawn_a_little_coarser() -> void:
	check(Stage._cap(Vector2i(1280, 720)) == 1.0, "a small window keeps every pixel")
	var phone := Vector2i(2556, 1179)
	var share := Stage._cap(phone)
	check(absf(phone.x * phone.y * share * share - Stage.ENOUGH) < 1000.0, "a phone draws %.2f of each side" % share)
	check(Stage._cap(Vector2i(7680, 4320)) == Stage.LEAST, "a huge one is not blurred")


## Only the plants in sight are drawn, and all of them are there again when the
## planet turns.
func test_plants_behind_the_planet_are_not_drawn() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	await tree.process_frame
	var field: PlantField = view.flora._fields["tuft"]
	var none: Array[Plane] = []
	for eye: Vector3 in [Vector3(0, 0, 2.2), Vector3(0, -2.2, 0), Vector3(1.5, 1.5, 0.5)]:
		view.flora.look_from(eye, none)
		field.refresh()
		var mm := field.multimesh
		check(mm.visible_instance_count < mm.instance_count, "the far side is left out")
		var missing := 0
		for i in mm.instance_count:
			var on_top := field.place_of(i).origin.normalized().dot(eye.normalized()) > 1.0 / eye.length()
			missing += int(on_top and field._part_of[i] not in field._shown)
		check(missing == 0, "%d in sight are missing" % missing)
	view.queue_free()
	await tree.process_frame


## Held upright, a phone stops the game; it goes on where it was.
func test_the_game_stands_still_upright() -> void:
	var view := PlanetView.new()
	tree.root.add_child(view)
	var guard := Sideways.new()
	tree.root.add_child(guard)
	guard.hold(true)
	var clock := view._clock
	for _i in 3:
		await tree.process_frame
	check(view._clock == clock, "nothing moves while it waits")
	guard.hold(false)
	await tree.process_frame
	await tree.process_frame
	check(view._clock > clock, "it goes on after the turn")
	guard.queue_free()
	view.queue_free()
	await tree.process_frame


## Over to the other planet, a tower tapped, a landing shown, back home.
func test_the_trip_to_the_other_planet() -> void:
	var main: Node = MAIN.instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_trip_progress.json"
	tree.root.add_child(main)
	Snapshot.forget(3)
	main.start_level(3)
	main.ui._told_chapter = 99  # no chapter cards in the way
	await tree.process_frame
	var lv: Level = main.current_level
	var war := lv.conquest
	var ui: GameUI = main.ui
	war.limit = 99  # as in the last chapter
	var foe := ui.foe_view
	ui.cards.close()
	var there: Vector2 = main.view._camera.unproject_position(main.view._stage.neighbour.position)
	check(main.view.hits_neighbour(there), "the other planet can be tapped in the sky")
	for type in ["cannon", "shipyard"]:
		Level._finish_now(lv.eco, DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"]))
	main.view.sky_tapped.emit(there)
	check(main.view.is_leaving(), "a tap on it sets out")
	await _until(func() -> bool: return foe.active)
	check(foe.visible and not main.view.visible, "only one planet is shown")
	var before := lv.eco.time
	await _until(func() -> bool: return lv.eco.time > before)
	check(lv.eco.time > before, "the village works on meanwhile")
	var tile: int = war.forts[0]["tile"]
	check(foe.tile_at(foe.tile_screen_pos(tile)) == tile, "taps find tiles over there")
	foe.tile_tapped.emit(tile)
	check(war.target == 0 and ui.fort_panel.visible, "tapping a tower aims at it and opens its panel")
	war.forts[0]["shield"] = 0.0
	for b in war._yards():
		b["ships"] = 2
	ui.fort_panel._land()
	check(war.ships.size() == 2, "the button sends the ships")
	for _i in 8:
		lv.advance(2.0)
		for _k in 3:
			await tree.process_frame
	check(war.forts[0]["own"], "the tower falls")
	check(ui.fort_panel.visible and not ui.fort_panel._go.visible, "nobody lands at an own tower")
	ui.fly_home()
	await _until(func() -> bool: return main.view.active)
	check(main.view.visible and not foe.visible, "and back home")
	Snapshot.forget(3)
	main.current_level = null
	main.queue_free()
	await tree.process_frame


func _until(done: Callable) -> void:
	for _i in 4000:
		if done.call():
			return
		await tree.process_frame
	check(false, "waited too long")


func test_the_fort_panel_fits_a_phone() -> void:
	for code: String in Lang.ALL:
		Lang.use(code)
		await _the_fort_panel_fits_a_phone()
	Lang.use("en")


func _the_fort_panel_fits_a_phone() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(741, 417)
	tree.root.add_child(host)
	var lv := Level.load_level(3)
	var view := PlanetView.new()
	view.show_level(lv)
	host.add_child(view)
	var ui := GameUI.new(lv, view)
	host.add_child(ui)
	await tree.process_frame
	ui.cards.close()
	ui._switch()
	for f in lv.conquest.forts:
		ui.fort_panel.open(f["id"])
		await _check_fits(ui.fort_panel, "fort %d" % f["id"])
	host.queue_free()
	await tree.process_frame


func test_the_council_changes_the_village() -> void:
	var main: Node = MAIN.instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_council.json"
	tree.root.add_child(main)
	Snapshot.forget(2)
	main.start_level(2)
	main.ui._told_chapter = 99  # no chapter cards in the way
	await tree.process_frame
	main.ui.cards.close()
	var lv: Level = main.current_level
	lv.meeting = {"id": "deserter", "built": "woodcutter"}
	for id in ["friend", "lens"]:
		if id == "lens":
			check(not main.ui.cards.is_open(), "no council while the level runs")
			lv.result = "won"
		await _until(func() -> bool: return main.ui.cards.is_open())
		var button := main.ui.cards.find_child(id, true, false) as Button
		check(button != null, "%s is offered" % id)
		if button != null:
			button.pressed.emit()
	check(lv.chosen == "lens" and lv.answer == "friend", "both answers count")
	await tree.process_frame
	check(main.progress.ideas.get("2") == "lens", "the idea is saved with the win")
	check(main.view.settlement.style == "star", "the village follows the way of the stars")
	for _i in 5:
		await tree.process_frame
	check(main.view.settlement.crowd.count("friend") == 1, "the new neighbour is there")
	Snapshot.forget(2)
	main.current_level = null
	main.queue_free()
	await tree.process_frame
