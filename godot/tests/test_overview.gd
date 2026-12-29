extends TestCase
## The page that sums up the village.


## The overview shows every kind of house and fits a phone on all three tabs.
func test_the_overview_fits_a_phone() -> void:
	var host := SubViewport.new()
	host.size = Vector2i(741, 417)
	tree.root.add_child(host)
	var lv := skirmish()
	lv.advance(100.0)
	var cards := Cards.new(lv)
	host.add_child(cards)
	cards.show_overview()
	var over: Overview = cards.find_children("*", "Overview", true, false)[0]
	check(over.houses().has("sawmill"), "the sawmill is listed")
	for one: Array in Overview.TABS:
		over.show_tab(one[0])
		await _check_fits(cards, "overview " + one[0])
	var made := range(Names.WARES.size()).any(func(w: int) -> bool: return lv.eco.report.rate(w) > 0.0)
	check(made, "wares were made lately")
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
