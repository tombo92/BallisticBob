extends TestCase
## Level 1's guide, the phone text scale and calm turning by hand.


func test_first_guide_teaches_one_thing_at_a_time() -> void:
	var lv := Level.load_level(1)
	var guide := FirstGuide.new(lv)
	check(guide.step()["id"] == "hello" and guide.step()["hold"], "Bob says hello while the clock waits")
	guide.read("hello")
	check(guide.step()["id"] == "natives", "then he meets the glimmers")
	guide.read("natives")
	check(guide.step()["hand"] == "turn", "then the planet is turned")
	guide.turned = 1.0
	check(guide.step()["id"] == "zoom", "turning it is enough to go on")
	guide.read("zoom")
	check(guide.step()["point"] == "stock", "then the stock is shown")
	guide.read("stock")
	var seen := []
	for type in ["well", "hunter", "woodcutter", "dryer", "sawmill", "house", "quarry", "outpost"]:
		var st := guide.step()
		while st.get("next", false) or st["id"] == "feast":
			if st["id"] == "feast":
				lv.eco.people.feast()
			else:
				seen.append(st["id"])
				guide.read(st["id"])
			st = guide.step()
		check(st["type"] == type, "now a %s (got %s)" % [type, st["type"]])
		check(lv.eco.site_problem(type, st["tile"]) == "", "the shown tile fits a %s" % type)
		guide.choosing = type
		check(guide.step()["point"] == "build", "in the menu it points at the button")
		guide.choosing = ""
		check(lv.eco.build_with_road(type, st["tile"]) == "", "building on the shown tile works")
	check(seen == ["watch", "speed", "supper", "people", "chain", "around"], "it explains how things work: %s" % [seen])
	var texts := {}
	guide.read(guide.step()["id"])  # what the watch post does to the border
	for _i in 500:  # the hunt takes its time
		var st := guide.step()
		texts[st["id"]] = true
		host(lv)
		guide.at_ship = st["id"].begins_with("ship")
		if st.get("point", "") == "ship":
			check(lv.ship.start() == "", "the lit button works")
		lv.advance(1.0)
	for i in 3:
		check(texts.has("ship%d" % i) and texts.has("start%d" % i), "it leads through step %d: %s" % [i, texts.keys()])
	check(lv.result == "won" and lv.combat.killed == 2, "the raid is beaten")
	check(lv.star_count() == 3, "whoever follows the guide gets all three stars (%s)" % Names.clock(lv.eco.time))
	check(guide.step()["done"], "the guide is done")


func test_building_ahead_of_the_guide_is_fine() -> void:
	var lv := Level.load_level(1)
	var guide := FirstGuide.new(lv)
	lv.eco.build_with_road("well", guide.suggest("well"))
	check(guide.step()["id"] == "watch", "the first words are skipped")


func test_level_two_guide_covers_the_way() -> void:
	var lv := skirmish()
	lv.army = null  # the guide shows the defence, see test_army.gd for the camps
	var guide := WaveGuide.new(lv)
	for i in 2:
		var st := guide.step()
		check(st["type"] == "outpost" and not st["done"], "it asks for watch post %d" % (i + 1))
		var hits := 0
		var way := lv.combat.attack_path()
		for t in lv.combat.reach_of("outpost", st["tile"]):
			hits += int(t in way)
		check(hits >= 2, "the shown tile covers %d tiles of the way" % hits)
		check(lv.eco.build_with_road("outpost", st["tile"]) == "", "and can be built on")
	for type in ["mine", "smelter"]:
		var st := guide.step()
		check(st["id"] == type, "then it leads to metal: %s (%s)" % [type, st["id"]])
		check(lv.eco.build_with_road(type, st["tile"]) == "", "%s can be built there" % type)
	var seen := {}
	for _i in 500:
		var st := guide.step()
		seen[st["id"]] = true
		if st["id"] == "call":
			guide.read("call")
		# The player fits them once the guide has said so.
		for b in lv.eco.buildings:
			if seen.has("fit") and b["type"] == "outpost":
				Forge.fit(lv.eco, b, "twin")
		if lv.result == "":
			lv.advance(1.0)
	check(seen.has("fit") and seen.has("call"), "it shows the fitting and the early wave: %s" % [seen.keys()])
	check(lv.result == "won" and guide.step()["done"], "two fitted posts there win level 2 (%s)" % lv.result)


func test_text_scale_for_phones() -> void:
	near(UiKit.scale_for(720.0), 1.0, 0.001, "desktop keeps the design size")
	near(UiKit.scale_for(1080.0), 1.0, 0.001, "never smaller than the design")
	check(UiKit.scale_for(390.0) > 1.5, "a landscape phone gets bigger text (%.2f)" % UiKit.scale_for(390.0))
	near(UiKit.scale_for(200.0), 1.9, 0.001, "capped")


func test_turning_is_calm_and_follows_the_finger() -> void:
	var view := PlanetView.new()
	view.auto_spin = false
	tree.root.add_child(view)
	await tree.process_frame
	var center := tree.root.get_visible_rect().size / 2.0
	var before := view._pivot.basis.get_rotation_quaternion()
	var grabbed := view._sphere_hit(center)
	view._turn(center, center + Vector2(40, 0))
	var after := view._pivot.basis.get_rotation_quaternion()
	check(before.angle_to(after) > 0.01, "a drag turns the planet")
	var follows := view._sphere_hit(center + Vector2(40, 0))
	var moved := Basis(after * before.inverse()) * grabbed
	near(moved.distance_to(follows), 0.0, 0.01, "the grabbed point stays under the finger")
	before = after
	view._turn(center, center + Vector2(5000, 3000))
	after = view._pivot.basis.get_rotation_quaternion()
	check(before.angle_to(after) <= PlanetView.MAX_TURN + 1e-4, "a jump never turns more than MAX_TURN")
	view.focus_tile(view.eco.capsule()["tile"])
	for _i in 60:
		await tree.process_frame
	var facing := view._pivot.basis * view.eco.planet.centers[view.eco.capsule()["tile"]]
	check(facing.z > 0.9, "focus turns the capsule to the camera (z %.2f)" % facing.z)
	view.queue_free()
	await tree.process_frame
