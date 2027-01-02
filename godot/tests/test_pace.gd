extends TestCase
## Fewer pictures when nobody looks closely, see scenes/pace.gd.


func _main() -> Node:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.progress = Progress.new()
	main.progress.path = "user://test_pace.json"
	main.starts_with_film = false
	tree.root.add_child(main)
	main.start_level(2)
	return main


func _pace(main: Node) -> Pace:
	return main.get_children().filter(func(n: Node) -> bool: return n is Pace)[0]


## Lets the time pass for it alone, with the camera at rest.
func _wait(main: Node, seconds: float) -> void:
	main.view.zoom_to(main.view.zoom_goal)
	main.view.settle_shift()
	for _i in roundi(seconds * 60.0):
		_pace(main)._process(1.0 / 60.0)


func test_it_calms_down_after_the_last_touch() -> void:
	var main := _main()
	var pace := _pace(main)
	main.ui.cards.close()
	pace.wake()
	_wait(main, Pace.AWAKE - 0.5)
	check(not Pace.calm, "right after a touch everything is drawn")
	_wait(main, 1.0)
	check(Pace.calm, "then fewer pictures do")
	check(not pace.still and not main.view.resting, "but the village goes on")
	pace._input(InputEventScreenTouch.new())
	_wait(main, 0.1)
	check(not Pace.calm, "a touch wakes it")
	_wait(main, Pace.AWAKE)
	main.view.focus_tile(3)
	pace._process(0.01)
	check(not Pace.calm, "so does a camera that moves by itself")
	main.free()
	check(not Pace.calm, "and nothing stays behind")


func test_the_planet_rests_behind_the_pause() -> void:
	var main := _main()
	var pace := _pace(main)
	main.ui.cards.close()
	main.ui._pause()
	pace.wake()
	_wait(main, 1.0)
	check(not main.view.resting, "the card arrives first")
	_wait(main, Pace.AWAKE)
	check(pace.still, "then the planet stands still")
	var clock: float = main.view._clock
	main.view._process(0.1)
	check(main.view._clock == clock, "and costs nothing")
	var drawn := 0
	for _i in 100:
		pace._process(0.05)
		drawn += int(pace.draws)
	check(drawn >= 4 and drawn <= 6, "%d pictures in 5 s keep the screen fresh" % drawn)
	main.ui.cards.close()
	_wait(main, 0.1)
	check(pace.draws and not pace.still, "it goes on with the game, touched or not")
	main.view._process(0.1)
	check(main.view._clock > clock, "and the planet with it")
	main.free()


## A chapter begins while the player only looks on.
func test_a_card_that_comes_by_itself_is_seen_arriving() -> void:
	var main := _main()
	var pace := _pace(main)
	main.ui.cards.close()
	_wait(main, Pace.AWAKE + 1.0)
	for show: Callable in [main.ui.cards.show_chapter, main.ui.cards.show_pause]:
		main.view.paused = true
		show.call()
		_wait(main, 0.5)
		check(not Pace.calm and pace.draws, "the card is drawn while it arrives")
		_wait(main, Pace.AWAKE)
		check(pace.still, "and then rests")
	main.free()


func test_film_and_iris_run_in_full() -> void:
	var main := _main()
	var pace := _pace(main)
	main.ui.cards.close()
	main.iris.visible = true
	_wait(main, Pace.AWAKE + 1.0)
	check(not Pace.calm, "the iris")
	main.iris.visible = false
	main.play_opening()
	tree.root.disable_3d = true  # as the video has it
	for _i in 300:
		pace._process(1.0 / 60.0)
	check(not Pace.calm and tree.root.disable_3d, "the film, which decides itself about the world")
	tree.root.disable_3d = false
	tree.paused = true
	for _i in 300:
		pace._process(1.0 / 60.0)
	check(pace.still, "but nothing on a phone held upright")
	tree.paused = false
	main.free()


func test_the_other_planet_rests_too() -> void:
	var main := _main()
	main.start_level(3)
	main.ui.cards.close()
	main.ui._switch()
	var foe: FoeView = main.ui.foe_view
	_wait(main, Pace.AWAKE)
	check(not Pace.calm, "the flight there runs in full")
	foe.zoom_to(foe.zoom_goal)
	foe.settle_shift()
	main.ui._pause()
	_wait(main, Pace.AWAKE + 1.0)
	var clock := foe._clock
	foe._process(0.1)
	check(foe.resting and foe._clock == clock, "it stands still behind the pause")
	main.free()


func test_a_puzzle_switches_the_planet_off() -> void:
	var main := _main()
	main.ui.cards.close()
	main.open_puzzle("trees")
	_wait(main, 0.1)
	check(tree.root.disable_3d and main.view.resting, "nobody sees the planet behind a puzzle")
	main.workshop.close()
	_wait(main, 0.1)
	check(not tree.root.disable_3d and not main.view.resting, "afterwards it is there again")
	main.open_map()
	_wait(main, 0.1)
	check(tree.root.disable_3d, "nor behind the map")
	main.free()
	check(not tree.root.disable_3d, "and the next game can be seen")


## The page's loop: the screen strikes 60 times a second, never quite on time, and
## the engine skips what comes before its own clock (platform/web/web_main.cpp).
func test_calm_pictures_come_evenly() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for screen: float in [59.94, 60.0, 120.0]:
		var clock := 0.0
		var last := 0.0
		var limit := Pace.AHEAD
		var uneven := 0
		var drawn := 0
		for i in range(1, int(screen * 60.0)):
			var strike := i / screen
			var now := strike + random.randf_range(0.0, 0.001)
			if now < clock:
				continue
			if now - clock > 1.0 or i == 1:
				clock = now
			clock += 1.0 / limit  # set in the picture before
			limit = Pace.pictures(true, now - last)
			if drawn > 3 and absf(now - last - 1.0 / 30.0) > 0.004:
				uneven += 1
			last = now
			drawn += 1
		check(absi(drawn - 1800) < 40, "%.2f: %d pictures in a minute" % [screen, drawn])
		check(uneven <= 20, "%.2f: %d of them stutter" % [screen, uneven])


func test_calm_pictures_say_nothing_about_the_device() -> void:
	var before := Stage.quality
	Stage.quality = 0
	Stage.hopeless = false
	var view := PlanetView.new()
	tree.root.add_child(view)
	Pace.calm = true
	for _i in 2000:
		view._stage._process(1.0 / 30.0)
	check(Stage.quality == 0 and not Stage.hopeless, "the picture stays as it is")
	Pace.calm = false
	Stage.quality = before
	view.free()
