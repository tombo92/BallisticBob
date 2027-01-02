extends TestCase
## The interface of a phone: an iPhone 15 Pro held sideways in Safari, whose
## notch, home bar and address bar leave 812×356 pixels of design.

const SCREEN := Vector2i(812, 356)

var _host: SubViewport
var _view: PlanetView
var _ui: PhoneUI


func _open(number: int) -> Level:
	UiKit.small = true
	_host = SubViewport.new()
	_host.size = SCREEN
	tree.root.add_child(_host)
	var lv := Level.load_level(number)
	lv.locked = []
	_view = PlanetView.new()
	_view.show_level(lv)
	_host.add_child(_view)
	_ui = PhoneUI.new(lv, _view)
	_host.add_child(_ui)
	_ui._told_chapter = 99
	await tree.process_frame
	_ui.cards.close()
	return lv


func _shut() -> void:
	_host.queue_free()
	UiKit.small = false
	await tree.process_frame


func _free_tile(lv: Level) -> int:
	for t in lv.eco.planet.tiles_within(lv.eco.capsule()["tile"], 4):
		if lv.eco.site_problem("sawmill", t) == "":
			return t
	return -1


## Nothing that can be seen sticks out of the screen, not even in part.
func _check_inside(what: String) -> void:
	for _i in 4:
		await tree.process_frame
		for tween in tree.get_processed_tweens():
			tween.custom_step(5.0)  # nothing arrives or swells any more
	_ui._update_layout()
	var screen := Rect2(Vector2.ZERO, SCREEN)
	for kind in ["PanelContainer", "Button"]:
		for c: Control in _ui.find_children("*", kind, true, false):
			var scrolled := false
			var up := c.get_parent()
			while up != _ui:
				scrolled = scrolled or up is ScrollContainer
				up = up.get_parent()
			if c.is_visible_in_tree() and not scrolled:
				var box := c.get_global_rect()
				check(screen.encloses(box), "%s (not %s): %s %s is inside" % [what, Lang.other(), c.name, box])
				if c is PanelContainer:
					check(c.scale.x > 0.84, "%s (not %s): %s is inside at %.2f" % [what, Lang.other(), c.name, c.scale.x])


func test_only_phones_get_the_small_interface() -> void:
	for phone: Vector2 in [Vector2(852, 340), Vector2(393, 852), Vector2(932, 430), Vector2(667, 375)]:
		check(UiKit.is_small(phone), "%s is a phone" % phone)
	for tablet: Vector2 in [Vector2(1133, 660), Vector2(1180, 745), Vector2(1366, 950), Vector2(744, 1133),
			Vector2(1280, 720)]:
		check(not UiKit.is_small(tablet), "%s keeps the big interface" % tablet)


func test_nothing_sticks_out() -> void:
	for code: String in Lang.ALL:
		Lang.use(code)
		for n in DirAccess.get_files_at("res://levels").size():  # also those still locked
			await _nothing_sticks_out(n + 1)
	Lang.use("en")


func _nothing_sticks_out(n: int) -> void:
	var lv := await _open(n)
	for w: int in lv.eco.capsule()["stock"]:
		lv.eco.capsule()["stock"][w] = 40
	await _check_inside("level %d" % n)
	var stock := _ui._stock_card.get_global_rect()
	var system := _ui._system.get_global_rect()
	check(not stock.intersects(system), "level %d: stock %s, buttons %s" % [n, stock, system])
	_ui._toggle_crew()
	await _check_inside("crew %d" % n)
	if _ui._muster != null:
		_ui._toggle_muster()
		check(not _ui._crew.visible, "one list at a time")
		await _check_inside("warriors %d" % n)
	if _ui._map != null:
		_ui._toggle_map()
		await _check_inside("map %d" % n)
		_ui._go_to(lv.eco.sight.rim_towards(lv.eco.planet.tile_count() - 1))
		await _check_inside("fog %d" % n)
		_ui.unit_panel.close()
		lv.eco.sight.lift_all()
	_ui._open_build()
	await _check_inside("sheet %d" % n)
	if BuildFilter.needed(lv.allowed):
		for g: Dictionary in Names.BUILD_GROUPS:
			_ui.panel._on_filter(g["id"])
			await _check_inside("filter %d %s" % [n, g["id"]])
		_ui.panel._on_filter(BuildFilter.ALL)
	for type: String in lv.allowed:
		_ui.panel.pick(type)
		await _check_inside("bar %d %s" % [n, type])
	_ui.on_tile(lv.eco.capsule()["tile"])
	await _check_inside("ship %d" % n)
	for type: String in ["sawmill", "outpost", "barracks", "reactor", "grower"]:
		var id := DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"]) if type in lv.allowed else -1
		if id == -1:
			continue
		Level._finish_now(lv.eco, id)
		for harm in [0.0, 1.0]:
			lv.eco.damage(id, harm)
			_ui.on_tile(lv.eco.buildings[id]["tile"])
			for tab: String in _ui.panel._pages:
				_ui.panel._show_tab(tab)
				await _check_inside("%s %s %d, harm %d" % [type, tab, n, harm])
	if _ui.camp_panel != null and not lv.army.camps.is_empty():
		# Guards close by are one more row.
		var near := DemoLevel.place_near(lv.eco, "outpost", lv.army.camps[0]["tile"])
		Level._finish_now(lv.eco, near)
		lv.eco.buildings[near]["men"] = [{"hp": 6.0, "rank": 0}, {"hp": 6.0, "rank": 0}]
		check(lv.army.guards_near(0) == 1, "a guard is close")
		_ui.on_tile(lv.army.camps[0]["tile"])
		await _check_inside("camp %d" % n)
		if lv.eco.ink != null:
			_ui.camp_panel._turn_to("fight")
			await _check_inside("fight %d" % n)
		_ui.camp_panel.close()
	_ui.panel.close()
	if _ui.captain_bar != null:
		lv.army.pool["sword"] = 3
		lv.army.send(0, {"sword": 3})
		await _check_inside("captain %d" % n)
		check(_ui.captain_bar.visible, "the captain's orders are at hand")
		for other: Control in [_ui._build, _ui._stock_card, _ui._system]:
			check(not _ui.captain_bar.get_global_rect().intersects(other.get_global_rect()), "clear of %s" % other.name)
	if _ui.fort_panel != null:
		_ui._switch()
		_ui.fort_panel.open(0)
		await _check_inside("fort %d" % n)
		_ui.fort_panel.close()
	await _check_cards(lv, n)
	await _shut()


func _check_cards(lv: Level, n: int) -> void:
	var cards := _ui.cards
	_view.paused = true
	cards.show_intro()
	await _check_inside("intro %d" % n)
	cards.show_pause()
	await _check_inside("pause %d" % n)
	cards.show_overview()
	await _check_inside("overview %d" % n)
	for page: Dictionary in Notes.pages(n):
		cards.show_notes(page["id"], "Raise the ship: Planks 4/6, Stone 3/6")
		await _check_inside("logbook %d %s" % [n, page["id"]])
	for i in lv.chapters.size():
		lv.chapter = i
		cards.show_chapter()
		await _check_inside("chapter %d of %d" % [i, n])
		cards.progress = Progress.new()
		cards.progress.path = "user://test_phone.json"
		if not cards.novelties().is_empty():
			cards.show_novelties()
			await _check_inside("novelties %d of %d" % [i, n])
	DirAccess.remove_absolute("user://test_phone.json")
	if not lv.council.is_empty():
		cards.show_council()
		await _check_inside("council %d" % n)
	if not lv.meeting.is_empty():
		cards.show_meeting()
		await _check_inside("meeting %d" % n)
	if not Ideas.offers(n).is_empty():
		lv.choose(Ideas.offers(n)[0])
	for result in ["won", "lost"]:
		lv.result = result
		cards.show_result()
		await _check_inside("%s %d" % [result, n])


## In the menu no button lies on another and no words stick out of theirs, at
## the worst a save can bring: on Tom's phone and on the narrowest screen.
func test_nothing_overlaps_in_the_menu() -> void:
	for code: String in Lang.ALL:
		for screen: Vector2i in [SCREEN, Vector2i(711, 400)]:
			for state in ["new", "stars", "saved"]:
				await _check_menu(code, screen, state)
	Lang.use("en")


func _check_menu(code: String, screen: Vector2i, state: String) -> void:
	_host = SubViewport.new()
	_host.size = screen
	tree.root.add_child(_host)
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_phone_menu.json"
	main.progress.language = code
	main.starts_with_film = false
	if state != "new":
		main.progress.unlocked = Level.COUNT
		for n in Level.COUNT:
			main.progress.best[str(n + 1)] = 5999.0
			main.progress.stars[str(n + 1)] = 3
			main.progress.ideas[str(n + 1)] = Ideas.offers(1)[0]
	if state == "saved":
		for n: int in range(1, Level.COUNT + 1) + [Level.OPEN]:
			var run := Level.load_level(n)
			run.combat.next_wave = 88
			Snapshot.keep(run)
	_host.add_child(main)
	UiKit.small = true
	main.show_menu()
	for _i in 4:
		await tree.process_frame
		for tween in tree.get_processed_tweens():
			tween.custom_step(5.0)
	var what := "%s %s %s" % [code, screen, state]
	var buttons: Array = main.ui.find_children("*", "Button", true, false)
	check(buttons.size() == Level.COUNT + 1 + 2 + 4, "%s: all buttons are there" % what)
	for i in buttons.size():
		var b: Button = buttons[i]
		var box := b.get_global_rect()
		check(Rect2(Vector2.ZERO, screen).encloses(box), "%s: %s %s is inside" % [what, b.name, box])
		var row := b.get_node_or_null("Row") as Control
		if row != null:
			var words := row.get_global_rect()
			check(box.encloses(words), "%s: the words of %s %s fit %s" % [what, b.name, words, box])
		for other: Button in buttons.slice(i + 1):
			check(not box.intersects(other.get_global_rect()), "%s: %s is clear of %s" % [what, b.name, other.name])
	if state == "saved":
		check(Snapshot.saved_wave() == 88, "a run is kept")
	for n: int in range(1, Level.COUNT + 1) + [Level.OPEN]:
		Snapshot.forget(n)
	await _shut()


## Next step, then "Build": nothing else has to be tapped.
func test_the_next_step_is_built_with_two_taps() -> void:
	var lv := await _open(4)
	await tree.process_frame
	var type: String = _ui._next["type"]
	var before := lv.count_placed(type)
	_ui._next_step.pressed.emit()
	await tree.process_frame
	check(_ui.panel.type == type and not _view.hand.site.is_empty(), "%s is in the hand" % type)
	(_ui.panel.part("build") as Button).pressed.emit()
	check(lv.count_placed(type) == before + 1, "%s is placed" % type)
	check(not _ui.panel.visible, "the bar is gone")
	await _shut()


func test_a_step_with_a_choice_opens_the_sheet() -> void:
	await _open(2)
	await tree.process_frame
	_ui._next_step.pressed.emit()
	await tree.process_frame
	var tiles: Dictionary = (_ui.panel as PhonePanel)._tiles
	check(_ui.panel.visible and tiles.has("hunter") and tiles.has("farm"), "lodge and garden are both offered")
	await _shut()


func test_the_filters_of_the_sheet_stay_under_the_finger() -> void:
	var lv := await _open(3)
	var panel := _ui.panel as PhonePanel
	var places := {}
	for group: String in ["", "military", "food"]:
		_ui._open_build()
		panel._on_filter(group)
		for _i in 3:
			await tree.process_frame
		check(panel._tiles.keys() == BuildFilter.houses(lv.allowed, group), "%s shows %s" % [group, panel._tiles.keys()])
		for b: Button in panel._filter.get_children():
			check((b.get_node("Row") as Control).get_combined_minimum_size().x + 12.0 <= b.size.x, "%s has room" % b.name)
		places[panel._filter.key_for("farm").get_global_rect()] = true
	check(places.size() == 1, "the filters do not move: %s" % [places.keys()])
	(panel.part("outpost") as Button).pressed.emit()
	check(panel.type == "" and panel._tiles.has("outpost"), "a house out of sight is found by its filter")
	(panel.part("outpost") as Button).pressed.emit()
	check(panel.type == "outpost", "then it is picked")
	panel.close()
	_ui._open_build()
	check(panel._group == "military", "the filter is kept")
	await _shut()


func test_a_tap_on_a_hot_spring_offers_the_heat_well() -> void:
	var lv := await _open(4)
	var spring := -1
	for t in lv.eco.planet.tile_count():
		if spring == -1 and lv.eco.planet.terrain[t] == Planet.Terrain.SPRING:
			spring = t
	lv.eco.border = null
	DemoLevel.place_near(lv.eco, "stove", spring)
	for b in lv.eco.buildings:
		if b["state"] == Economy.State.CONSTRUCTION:
			Level._finish_now(lv.eco, b["id"])
			b["timer"] = 60.0
	lv.eco.frost.tick()
	_ui.on_tile(spring)
	await tree.process_frame
	check(_ui.panel.type == "heatwell", "the spring offers %s" % _ui.panel.type)
	check(not _view.hand.site.is_empty(), "the heat well is in the hand")
	await _shut()


func test_a_tap_on_the_ground_or_beside_the_planet() -> void:
	var lv := await _open(2)
	_ui.on_tile(_free_tile(lv))
	var panel := _ui.panel as PhonePanel
	check(panel.is_building() and panel.type == "", "the sheet asks what to build")
	check(panel.taken() == 0.0, "the planet stays in the middle")
	(panel._tiles["sawmill"] as Button).pressed.emit()
	check(panel.type == "sawmill" and not _view.hand.site.is_empty(), "the sawmill is in the hand")
	_view.sky_tapped.emit(Vector2.ZERO)
	check(not panel.visible and _view.hand.type == "", "a tap beside the planet puts it away")
	_ui.on_tile(lv.eco.buildings[1]["tile"])
	check(panel.visible and not panel.is_building() and panel.taken() > 0.0, "a house still has its panel")
	await _shut()


func test_the_speed_comes_back_after_a_wave() -> void:
	var lv := await _open(2)
	_view.paused = true
	_ui.set_speed(1)
	await tree.process_frame
	lv.advance(lv.combat.time_to_next_wave() + 0.3)
	await tree.process_frame
	check(_view.speed_index == 0 and not lv.combat.enemies.is_empty(), "a landing is seen at normal speed")
	lv.combat.enemies.clear()
	await tree.process_frame
	check(_view.speed_index == 1, "then it goes on as fast as before")
	await _shut()
