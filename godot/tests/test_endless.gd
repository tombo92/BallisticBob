extends TestCase
## The open world: peace first, then waves that only get worse, and the last
## one counts.

const SAVE := "user://test_endless.json"


func _open() -> Level:
	return Level.load_level(Level.OPEN)


func test_fifteen_minutes_of_peace_then_a_wave_every_three() -> void:
	var lv := _open()
	check(lv.endless != null and lv.title == "Open World", "the open world opens")
	near(lv.combat.waves[0]["at"] / Economy.PACE, 900.0, 0.1, "the first wave, in seconds on the clock")
	lv.advance(900.0 * Economy.PACE - 1.0)
	check(lv.combat.enemies.is_empty() and lv.endless.reached() == 0, "nobody comes before")
	check(lv.eco.fallen == 0 and lv.result == "", "and nothing falls")
	lv.advance(2.0)
	check(lv.endless.reached() == 1 and lv.combat.enemies.size() == Endless.FIRST, "then the first wave")
	lv.combat.enemies.clear()
	near(lv.combat.time_to_next_wave() / Economy.PACE, 180.0, 3.0, "the next one is three minutes away")


func test_every_wave_is_worse_than_the_one_before() -> void:
	var before := 0.0
	for n in range(1, 60):
		var w := Endless.wave(n)
		var power: float = (w["count"] + w["heavy"]) * w["might"]
		check(power > before, "wave %d" % n)
		check(w["heavy"] <= w["count"] and w["count"] <= Endless.MOST, "wave %d is not too big" % n)
		before = power


func test_the_first_waves_change_sides_but_spare_the_open_ones() -> void:
	var lv := _open()
	check(lv.combat.scouting and lv.combat.careless == Endless.CARELESS, "they learn to look after a few waves")
	var places := []
	for _i in Endless.CARELESS:
		lv.endless.tick()
		lv.combat.tick()
		places.append(lv.combat.landing_tile)
		lv.combat.next_wave += 1
	for i in range(1, places.size()):
		check(places[i] != places[i - 1], "wave %d comes from another side" % (i + 1))


func test_a_big_wave_lands_as_a_whole() -> void:
	var lv := _open()
	lv.combat.waves = [Endless.wave(40).merged({"at": 0.0})]
	lv.combat.tick()
	check(lv.combat.enemies.size() == Endless.MOST, "%d of %d" % [lv.combat.enemies.size(), Endless.MOST])
	check(lv.combat.enemies[-1]["hp"] > Combat.ENEMY_HP, "and is tougher")


func test_it_ends_with_the_ship_and_never_with_a_win() -> void:
	var lv := _open()
	for _i in 60:
		if lv.result != "":
			break
		lv.advance(60.0)
	check(lv.result == "lost", "whoever builds nothing loses (%s)" % lv.result)
	check(lv.endless.reached() >= 3, "but not at once: wave %d" % lv.endless.reached())


func test_calling_waves_early_keeps_the_rhythm() -> void:
	var lv := _open()
	check(lv.combat.call_next_wave() > 0, "whoever is ready need not wait")
	lv.tick()
	lv.tick()
	check(lv.endless.reached() == 1, "it lands at once")
	near(lv.combat.time_to_next_wave() / Economy.PACE, 180.0, 1.0, "and the next one three minutes later")


func test_a_kept_run_goes_on() -> void:
	var lv := _open()
	lv.endless.record = 7
	lv.advance(900.0 * Economy.PACE + 120.0)
	var other := _open()
	check(Snapshot.restore(other, Snapshot.take(lv)), "it is taken up")
	for l: Level in [lv, other]:
		l.advance(60.0)
	check(other.combat.state_hash() == lv.combat.state_hash(), "the same fight")
	check(other.combat.waves == lv.combat.waves and other.endless.record == 7, "the same waves and best")


func test_the_best_wave_is_kept_apart_from_the_levels() -> void:
	var p := Progress.new()
	p.path = SAVE
	p.record_wave(5)
	p.record_wave(3)
	var q := Progress.open(SAVE)
	check(q.best_wave == 5 and q.sent_wave == 0, "the best one stays, and waits to be sent")
	check(q.unlocked == 1 and q.best.is_empty(), "no level is won by it")
	q.ideas = {str(Level.COUNT): "x"}
	check("x" in q.perks(Level.OPEN), "what every level brought helps in the open world")
	DirAccess.remove_absolute(SAVE)


func test_the_arcade_is_read_with_care() -> void:
	check(ArcadeBoard.rows("") == null and ArcadeBoard.rows("{\"a\": 1}") == null, "no list")
	var rows: Array = ArcadeBoard.rows("[{\"username\": \"Ada\", \"best_score\": 12}, {\"username\": \"x\"}, 3]")
	check(rows == [{"name": "Ada", "wave": 12}], "only what is complete: %s" % [rows])
	check(ArcadeBoard.meaning(201) == "saved" and ArcadeBoard.meaning(401) == "guest"
			and ArcadeBoard.meaning(0) == "failed", "the answers are told apart")


func test_menu_run_and_result() -> void:
	Snapshot.forget(Level.OPEN)
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.progress = Progress.new()
	main.progress.path = SAVE
	main.starts_with_film = false
	tree.root.add_child(main)
	await tree.process_frame
	var enter: Button = main.ui.find_child("Enter", true, false)
	check(enter.disabled, "first comes level 1")
	main.progress.unlocked = 2
	main.show_menu()
	check(not (main.ui.find_child("Enter", true, false) as Button).disabled, "then it is open")
	(main.ui.find_child("Board", true, false) as Button).pressed.emit()
	check(main.ui.find_child("ScoreBoard", true, false) != null, "the leaderboard opens from the menu")
	main.start_level(Level.OPEN)
	await tree.process_frame
	var lv: Level = main.current_level
	main.ui.cards.close()
	lv.combat.next_wave = 4
	lv.combat.waves.resize(4)
	lv.combat.waves.fill({"at": 0.0, "count": 1, "heavy": 0})
	lv.eco.damage(lv.eco.capsule_id, 999.0)
	lv.tick()
	for _i in 4:
		await tree.process_frame
	check(lv.result == "lost" and main.ui.cards.is_open(), "the ship falls, the card comes")
	check(main.progress.best_wave == 4, "the last wave counts (%d)" % main.progress.best_wave)
	check(Snapshot.saved_wave() == -1, "and the run is over")
	var board: ScoreBoard = main.ui.find_child("ScoreBoard", true, false)
	board.show_rows([{"name": "Ada", "wave": 12}, {"name": "Bob", "wave": 4}], "saved")
	check(board._list.get_child_count() == 2, "with those who came furthest")
	main.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(SAVE)
