extends TestCase
## What is new gets a short introduction, once, when it matters (game/novelties.gd).

const SAVE := "user://test_novelties.json"


func _main(number: int, small: bool) -> Node:
	var main := preload("res://scenes/main.gd").new()
	main.progress = Progress.new()
	main.progress.path = SAVE
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	UiKit.small = small
	main.start_level(number)
	await tree.process_frame
	return main


func _leave(main: Node) -> void:
	main.current_level = null  # no run is kept
	main.queue_free()
	UiKit.small = false
	DirAccess.remove_absolute(SAVE)
	Snapshot.forget(2)
	await tree.process_frame


func test_every_building_is_introduced_where_it_is_new() -> void:
	var known := {}
	for n in range(1, Level.COUNT + 1):
		var lv := Level.load_level(n)
		var told := {}
		for novelty in Novelties.ALL:
			if novelty["level"] == n:
				for type: String in [novelty["id"]] + novelty.get("also", []):
					told[type] = true
		for type: String in lv.allowed:
			var guided: bool = n == 1 and FirstGuide.PLACES.has(type) and lv.goal["buildings"].has(type)
			check(known.has(type) or guided or told.has(type), "level %d introduces: %s" % [n, type])
			known[type] = true


func test_introductions_are_short_and_have_their_place() -> void:
	var ids := {}
	var at_once := {}
	for n in Novelties.ALL:
		check(not ids.has(n["id"]), "%s is there once" % n["id"])
		ids[n["id"]] = true
		check(n["icon"] in IconArt.NAMES, "%s has a picture" % n["id"])
		check(n["text"].length() <= 100, "%s is short (%d)" % [n["id"], n["text"].length()])
		if n.has("chapter"):
			check(n["chapter"] < Level.load_level(n["level"]).chapters.size(), "%s has its chapter" % n["id"])
			var key := [n["level"], n["chapter"]]
			at_once[key] = at_once.get(key, 0) + 1
			check(at_once[key] <= Novelties.AT_ONCE, "no card is too full: %s" % [key])


func test_each_comes_when_it_matters_and_only_once() -> void:
	var ids := func(lv: Level, seen: Array) -> Array:
		return Novelties.due(lv, seen).map(func(n: Dictionary) -> String: return n["id"])
	var one := Level.load_level(1)
	check(ids.call(one, []).is_empty(), "the guide begins alone")
	var terrain := Array(one.eco.planet.terrain)
	one.eco.cleared[terrain.find(Planet.Terrain.ROCK)] = 0.0
	check(ids.call(one, []).is_empty(), "broken rock is no felled wood")
	one.eco.cleared[terrain.find(Planet.Terrain.FOREST)] = 0.0
	check(ids.call(one, []) == ["grower"], "the gardener once woods are felled")
	check(ids.call(one, ["grower"]).is_empty(), "nothing twice")
	var two := Level.load_level(2)
	check(ids.call(two, []) == ["farm", "bridge", "wall"], "level 2 begins: %s" % [ids.call(two, [])])
	DemoLevel.place_near(two.eco, "wall", two.eco.capsule()["tile"])
	check(ids.call(two, []) == ["farm", "bridge"], "what was built is no news")
	two.combat.waves.clear()
	two._open_chapter(1)
	check(ids.call(two, []) == ["mine", "raiders", "ruins"], "then metal, raiders and ruins")
	var known := ["mine", "raiders", "ruins"]
	check(ids.call(two, known).is_empty(), "no armour in sight")
	two.combat.next_wave = 1
	two.eco.time = two.combat.waves[1]["at"] - 10.0
	check(ids.call(two, known) == ["armour"], "armour shortly before it lands")
	two.eco.blight.foul(two.eco.capsule()["tile"])
	two.eco.blight._spots[two.eco.capsule()["tile"]] = Blight.RIPEN
	check(ids.call(two, known + ["armour"]) == ["nest"], "a nest once it has grown")
	one.research = []
	for b in one.eco.buildings:
		b["produced"] = 0
	var cutter := DemoLevel.place_near(one.eco, "woodcutter", one.eco.capsule()["tile"])
	one.eco.buildings[cutter]["produced"] = Practice.NEED[2]
	check(ids.call(one, ["grower"]) == ["lab"], "the hut after enough practice")
	Level._finish_now(one.eco, DemoLevel.place_near(one.eco, "outpost", one.eco.capsule()["tile"]))
	check(ids.call(one, ["grower", "lab"]) == ["fog"], "the fog with the first watch post")


func test_cards_tell_it_and_the_save_keeps_it() -> void:
	Snapshot.forget(2)
	var main: Node = await _main(2, false)
	var ui: GameUI = main.ui
	check(main.progress.seen.is_empty(), "nothing yet behind the first card")
	ui.cards.close()
	await tree.process_frame
	await tree.process_frame
	check(ui.cards.find_child("farm", true, false) != null, "the card of the chapter shows the garden")
	check(Progress.open(SAVE).seen == ["farm", "bridge", "wall"], "kept: %s" % [Progress.open(SAVE).seen])
	ui.cards.close()
	await tree.process_frame
	check(not ui.cards.is_open(), "and that is all")
	var lv: Level = main.current_level
	lv.chapter = 1
	ui._told_chapter = 1
	await tree.process_frame
	await tree.process_frame
	check(ui.cards.find_child("mine", true, false) != null, "in the middle of a chapter on a card of its own")
	check(ui.view.paused, "the clock waits")
	ui.cards.close()
	await tree.process_frame
	check(not ui.cards.is_open() and not ui.view.paused, "and goes on")
	lv.chapter = 0
	await tree.process_frame
	ui._next_step.pressed.emit()
	await tree.process_frame
	check(ui.panel.visible and ui.panel._tiles.has("hunter") and ui.panel._tiles.has("farm"),
			"the next step opens the menu with lodge and garden")
	await _leave(main)


## A phone has no room for both on one card.
func test_a_phone_tells_it_on_the_next_card() -> void:
	Snapshot.forget(2)
	var main: Node = await _main(2, true)
	var ui: GameUI = main.ui
	ui.cards.close()
	await tree.process_frame
	await tree.process_frame
	check(ui.cards.is_open() and main.progress.seen.is_empty(), "the chapter first")
	ui.cards.close()
	await tree.process_frame
	check(ui.cards.find_child("farm", true, false) != null, "then what is new in it")
	ui.cards.close()
	await tree.process_frame
	check(not ui.cards.is_open(), "and that is all")
	await _leave(main)


## The longest texts on a tablet or computer, 1280 by 720 pixels of design.
func test_every_chapter_card_fits_a_big_screen() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(1280, 720)
	tree.root.add_child(host)
	for code: String in Lang.ALL:
		Lang.use(code)
		for n in range(2, Level.COUNT + 1):
			var cards := Cards.new(Level.load_level(n))
			cards.progress = Progress.new()
			cards.progress.path = SAVE
			host.add_child(cards)
			for i in cards.level.chapters.size():
				cards.level.chapter = i
				cards.show_chapter()
				for _i in 3:
					await tree.process_frame
				var high: float = cards.get_child(1).size.y
				check(high < 700.0, "level %d, chapter %d, %s: %d high" % [n, i + 1, code, high])
			cards.queue_free()
	Lang.use("en")
	host.queue_free()
	DirAccess.remove_absolute(SAVE)
	await tree.process_frame


func test_a_run_taken_up_again_tells_it_after_the_pause() -> void:
	var lv := Level.load_level(2)
	lv.advance(2.0)
	Snapshot.keep(lv)
	var main: Node = await _main(2, false)
	var ui: GameUI = main.ui
	check(ui.cards.is_open() and main.progress.seen.is_empty(), "the pause comes first")
	ui.cards.close()
	await tree.process_frame
	check(ui.cards.find_child("farm", true, false) != null, "then what is new")
	await _leave(main)


func test_level_two_leaves_the_food_to_the_player() -> void:
	for type: String in ["farm", "hunter"]:
		var lv := Level.load_level(2)
		lv.army = null
		lv.combat.waves.clear()
		check(lv.order_problem("farm") == "", "no lodge has to come first")
		var guide := WaveGuide.new(lv)
		check(Objective.of(lv, guide)["text"] == "Build: Hunting Lodge or Garden", Objective.of(lv, guide)["text"])
		check("Hunting Lodge or Garden 0/1" in Chapters.summary(lv), Chapters.summary(lv))
		DemoLevel.place_near(lv.eco, type, lv.eco.capsule()["tile"])
		check(Objective.of(lv, guide)["kind"] == "wait", "then it is waited for")
		check(lv.chapter == 0, "a site is not enough")
		lv.advance(90.0)
		check(lv.chapter == 1, "either will do: %s" % type)
