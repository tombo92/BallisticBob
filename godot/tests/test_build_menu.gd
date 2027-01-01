extends TestCase
## The filters of the build menu beside the planet; those of a phone are in test_phone.gd.


func _free_tile(lv: Level, type: String) -> int:
	for t in lv.eco.planet.tiles_within(lv.eco.capsule()["tile"], 4):
		if lv.eco.site_problem(type, t) == "":
			return t
	return -1


func test_every_house_has_one_filter() -> void:
	var seen := {}
	for g: Dictionary in Names.BUILD_GROUPS:
		for type: String in g["types"]:
			check(not seen.has(type), "%s is in one group only" % type)
			seen[type] = true
	for type: String in Economy.TYPES:
		check(type == "capsule" or seen.has(type), "%s has a group in Names.BUILD_GROUPS" % type)


func test_filters_of_the_build_menu() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(1280, 720)
	tree.root.add_child(host)
	for n in [1, 3]:
		var lv := Level.load_level(n)
		var view := PlanetView.new()
		view.show_level(lv)
		host.add_child(view)
		var ui := GameUI.new(lv, view)
		host.add_child(ui)
		ui._told_chapter = 99
		await tree.process_frame
		ui.cards.close()
		ui.on_tile(_free_tile(lv, "sawmill"))
		var panel := ui.panel
		check(panel._tiles.size() == lv.allowed.size(), "level %d opens with all houses" % n)
		check((panel._filter != null) == (n == 3), "few houses need no filter (level %d)" % n)
		if n == 3:
			panel._on_filter("food")
			check(panel._tiles.keys() == ["well", "hunter", "farm"], "only food: %s" % [panel._tiles.keys()])
			check(panel.type in panel._tiles, "%s is one of them" % panel.type)
			check(panel.part("outpost") is Button, "the guide can point at the filter of the watch post")
			panel.close()
			ui.on_tile(_free_tile(lv, "sawmill"))
			check(panel._tiles.size() == 3, "the filter is kept")
			panel._bring_up("bridge")
			check(panel._group == "village", "a house asked for brings its filter")
		host.remove_child(ui)
		ui.queue_free()
		host.remove_child(view)
		view.queue_free()
		await tree.process_frame
	host.queue_free()
