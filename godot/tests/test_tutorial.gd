extends TestCase
## Level 1's guide, the phone text scale and calm turning by hand.


func test_guide_walks_the_goal_in_order() -> void:
	var lv := Level.load_level(1)
	check(lv.guide == "build", "level 1 has the guide")
	check(Level.load_level(2).guide == "", "level 2 does not")
	var guide := Tutorial.new(lv)
	var order := ["woodcutter", "quarry", "sawmill", "outpost"]
	for i in order.size():
		var st := guide.step()
		check(st["type"] == order[i], "step %d is %s (got %s)" % [i + 1, order[i], st["type"]])
		check(st["tile"] != -1, "step %d shows a tile" % (i + 1))
		check(lv.eco.site_problem(order[i], st["tile"]) == "", "the shown tile fits a %s" % order[i])
		check(lv.eco.build_with_road(order[i], st["tile"]) == "", "building on the shown tile works")
	var wait := guide.step()
	check(wait["type"] == "" and wait["tile"] == -1 and not wait["done"], "then it says to wait")
	lv.advance(300.0)
	check(lv.result == "won", "following the guide wins level 1")
	check(guide.step()["done"], "the guide is done")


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
