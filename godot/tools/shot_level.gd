extends SceneTree
## Renders a level after a scripted opening and saves a PNG, for reviews.
##   xvfb-run godot --path godot --resolution 1280x720 -s tools/shot_level.gd \
##     -- out.png <level> <seconds> [what] [frames]
## what: build (default), building, landing, play, close, site, won, pause, intro, menu,
## council, meeting, craft, guard, star (the village after following a way),
## place (a house in the player's hand), free (a village off the grid),
## redraw and redrawn (a road under the player's finger and after it),
## and in level 3: flight, foe, fort, descent, fight, taken


func _init() -> void:
	process_frame.connect(_shoot, CONNECT_ONE_SHOT)


func _shoot() -> void:
	Stage.fixed = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "shot.png"
	var number := int(args[1]) if args.size() > 1 else 2
	var seconds := float(args[2]) if args.size() > 2 else 60.0
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.progress = Progress.new()  # an empty save of its own, not the player's
	main.progress.path = "user://shot_progress.json"
	main.starts_with_film = false
	root.add_child(main)
	await process_frame
	var what: String = args[3] if args.size() > 3 else "build"
	if what != "menu":
		main.start_level(number)
		await process_frame
		if what != "intro":
			_play(main, number, seconds, what)
	for _i in int(args[4]) if args.size() > 4 else 100:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()


func _play(main: Node, number: int, seconds: float, what: String) -> void:
	var lv: Level = main.current_level
	var home: int = lv.eco.capsule()["tile"]
	var openings := [["well", "woodcutter", "sawmill"], ["outpost", "wall"], ["cannon", "shipyard", "outpost"]]
	for type in openings[number - 1] if what != "start" else []:
		DemoLevel.place_near(lv.eco, type, home)
	lv.advance(seconds)
	main.ui.cards.close()
	var view: PlanetView = main.view
	match what:
		"council":
			main.ui.cards.show_council()
		"meeting":
			main.ui.cards.show_meeting()
		"craft", "guard", "star":
			lv.choose(Ideas.offers(number).filter(func(id: String) -> bool: return Ideas.ALL[id]["way"] == what)[0])
			view.settlement.restyle(what)
			lv.combat.friend = true
			lv.meeting = {}
			view.zoom_to(1.75)
			view.look_at_tile(home)
		"landing":
			view.look_at_tile(lv.combat.landing_tile)
		"building":
			main.ui.on_tile(lv.eco.buildings[-1]["tile"])
		"flight":
			main.ui.fly_over()
		"foe", "fort", "descent", "fight", "taken":
			_war(main, lv, what)
		"close":
			lv.council = {}
			lv.meeting = {}
			view.zoom_to(1.65)
			view.look_at_tile(home)
		"start":
			view.zoom_to(1.8)
		"site":
			for t in lv.eco.planet.tiles_within(home, 3):
				if lv.eco.build_with_road("outpost", t) == "":
					lv.advance(14.0)
					view.zoom_to(1.8)
					view.look_at_tile(t)
					break
		"place", "free", "redraw", "redrawn":
			_place_freely(main, lv, what)
		"won":
			lv.result = "won"
		"pause":
			main.ui._pause()
		"build":
			for t in lv.eco.planet.tiles_within(home, 3):
				if lv.eco.planet.is_buildable(t) and lv.eco.tile_use(t) == "":
					main.ui.on_tile(t)
					break


## Houses beside the middle of their tiles, turned as somebody liked it.
func _place_freely(main: Node, lv: Level, what: String) -> void:
	var eco := lv.eco
	for w in eco.capsule()["stock"]:
		eco.capsule()["stock"][w] = 60
	var home := eco.sites.spot(eco.capsule()["tile"])
	var types := ["quarry", "farm", "sawmill", "farm", "woodcutter", "well"]
	for i in types.size():
		var wish := (home + Flora.tangent(home).rotated(home, 0.6 + i * 1.1) * (0.3 + 0.03 * (i % 3))).normalized()
		var site := eco.sites.settle(types[i], wish)
		if not site.is_empty():
			eco.build_with_road(types[i], site["tile"], site["at"], (home - site["at"]).normalized().rotated(site["at"], 0.5))
			Level._finish_now(eco, eco.buildings[-1]["id"])
	lv.council = {}
	lv.meeting = {}
	lv.advance(20.0)
	for i in eco.roads.size():
		eco.roads[i]["wear"] = Roadworks.WEAR[i % 4]
	main.view.zoom_to(2.3)
	main.view.look_at_tile(eco.capsule()["tile"])
	if what == "place":
		var site := eco.sites.settle("farm", eco.sites.spot(eco.buildings[1]["tile"]))
		main.ui.on_tile(site["tile"], site["at"])
		main.ui.panel.pick("farm")
		main.view.hand.turn()
	elif what.begins_with("redr"):
		var road: PackedInt32Array = eco.roads[2]["path"]
		main.ui._start_redraw(road[1])
		var at := eco.sites.spot(road[1])
		main.view.hand.press(at)
		for i in 9:
			main.view.hand.drag((at - Flora.tangent(at).rotated(at, 0.7) * 0.03 * i).normalized())
		if what == "redrawn":
			main.view.hand.release()


## Over on the other planet, at a certain moment of the first attack.
func _war(main: Node, lv: Level, what: String) -> void:
	var war := lv.conquest
	main.ui._switch()
	war.aim(0)
	if what == "fort":
		main.ui.fort_panel.open(0)
		lv.advance(5.0)
	elif what == "foe":
		lv.advance(1.6)
	else:
		war.forts[0]["shield"] = 0.0
		for b in lv.eco.buildings:
			if b["type"] == "shipyard":
				b["ships"] = 2
		war.land(0)
		lv.advance({"descent": 3.2, "fight": 8.6, "taken": 20.0}[what])
