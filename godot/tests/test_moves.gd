extends TestCase
## How fights look: world/moves.gd, world/cast.gd, world/fallen.gd, and the
## strength shown over whoever is hurt.

const STEP := 1.0 / 30.0


func _view(lv: Level) -> PlanetView:
	lv.combat.waves.clear()
	var view := PlanetView.new()
	view.show_level(lv)
	view.paused = true
	tree.root.add_child(view)
	return view


func _draw(view: PlanetView, times := 1) -> void:
	for _i in times:
		view.settlement.show_state(STEP, 1.0, Vector3(0, 0, 3), Basis.IDENTITY)
		view.warfront.show_state(STEP, 1.0, Vector3(0, 0, 3), Basis.IDENTITY)


## A level where a squad stands at the walls of the first camp.
func _storm(swords: int, guards: int) -> Level:
	var lv := skirmish()
	lv.combat.waves.clear()
	var camp: Dictionary = lv.army.camps[0]
	camp["guards"] = []
	for _i in guards:
		camp["guards"].append({"kind": "shield", "hp": Army.HP})
	lv.army.pool["sword"] = swords
	lv.army.send(0, {"sword": swords})
	for _i in 900:
		if lv.army.squads[0]["fighting"]:
			break
		lv.advance(Economy.TICK)
	for u: Dictionary in lv.army.squads[0]["units"] + camp["guards"]:
		u["hp"] = Army.HP
	return lv


func test_moves_flow_without_a_jump() -> void:
	for move: String in Moves.KEYS:
		var keys: Array = Moves.KEYS[move]
		for key: Array in keys:
			check(key[1].size() == Moves.P.size(), "%s: a pose has all its numbers" % move)
		check(keys[0][1] == keys[-1][1], "%s ends as it began" % move)
		var last := Moves.pose(move, 0.0)
		for i in range(1, 201):
			var now := Moves.pose(move, i / 200.0)
			for p in now.size():
				check(absf(now[p] - last[p]) < 0.25, "%s jumps at %.2f" % [move, i / 200.0])
			last = now


func test_two_who_fight_take_turns() -> void:
	var blows := {true: 0, false: 0}
	var seen := {}
	for i in roundi(Moves.BEAT * 20.0 / STEP):
		var now := Moves.turn(i * STEP, 5)
		if Moves.lands(now, STEP):
			blows[now["ours"]] += 1
			if now["ours"]:
				seen[Moves.pick(Moves.WARRIOR, now["n"], 5)] = true
	check(blows[true] == 10 and blows[false] == 10, "each strikes once in two beats (%s)" % blows)
	check(seen.size() == Moves.WARRIOR.size(), "in every way he knows (%s)" % [seen.keys()])
	for beat in 2:
		var now := Moves.turn(beat * Moves.BEAT + 0.4, 5)
		var k: float = now["k"]
		var ours := Moves.fight(now, 5, true, ["chop"])
		var theirs := Moves.fight(now, 5, false, ["slam"], "stagger")
		check(ours == Moves.pose("chop" if now["ours"] else "block", k), "beat %d: ours" % beat)
		check(theirs == Moves.pose("stagger" if now["ours"] else "slam", k), "beat %d: theirs" % beat)


func test_who_moves_up_glides_and_only_the_dead_fall() -> void:
	var actors := Cast.new()
	var men := [{"hp": 3.0}, {"hp": 3.0}, {"hp": 3.0}]  # alike, and yet three different ones
	var spots := [Vector3.UP, Vector3(0.1, 1, 0).normalized(), Vector3(0.2, 1, 0).normalized()]
	var show := func() -> void:
		actors.begin()
		for i in men.size():
			var mind := actors.of("a", men[i])
			Cast.glide(mind, spots[i], STEP)
			mind["frame"] = Transform3D.IDENTITY
	show.call()
	check(actors.fallen().is_empty(), "all are there")
	men[0]["hp"] = 0.0
	men.remove_at(0)
	show.call()
	check(actors.fallen().size() == 1, "one has fallen")
	var second := actors.of("a", men[0])
	check((second["up"] as Vector3).distance_to(spots[1]) < 0.03 and Cast.runs(second), "the next is still on his way")
	for _i in 90:
		show.call()
	check((second["up"] as Vector3).distance_to(spots[0]) < 0.005 and not Cast.runs(second), "and gets there")
	men.clear()
	show.call()
	check(actors.fallen().is_empty(), "who goes home unhurt has not fallen")


func test_strength_shows_only_over_the_hurt() -> void:
	var lv := _storm(3, 3)
	var view := _view(lv)
	lv.army.camps[0]["hit_at"] = -INF  # without the bar of the whole camp
	_draw(view, 40)
	var crowd := view.warfront._crowd
	check(crowd.count("bar") == 0, "nobody is hurt (%d)" % crowd.count("bar"))
	lv.army.squads[0]["units"][1]["hp"] = 1.0
	lv.army.camps[0]["guards"][2]["hp"] = 2.0
	_draw(view)
	check(crowd.count("bar") == 4, "a bar and its back for each of the two (%d)" % crowd.count("bar"))
	view.queue_free()


func test_strength_counts_what_makes_them_strong() -> void:
	var e := {"hp": 3.0, "heavy": false}
	near(Fizzers.strength(e), 1.0, 1e-6, "a plain one")
	e = {"hp": 6.0, "heavy": true, "might": 2.0}
	near(Fizzers.strength(e), 0.5, 1e-6, "a strong one in armour, half gone")
	near(Warfront.strength({"hp": Garrison.HP, "rank": 2, "kind": "guard"}), 0.5, 1e-6, "a veteran, half gone")
	near(Warfront.strength({"hp": Army.HP, "kind": "sword"}), 1.0, 1e-6, "a swordfighter")


func test_the_fallen_lie_for_a_while_and_are_gone() -> void:
	var lv := _storm(3, 3)
	var view := _view(lv)
	_draw(view, 5)
	var fallen := view.warfront._fallen
	check(fallen.count() == 0, "all stand")
	for list: Array in [lv.army.squads[0]["units"], lv.army.camps[0]["guards"]]:
		list[0]["hp"] = 0.0
		list.remove_at(0)
	_draw(view)
	check(fallen.count() == 2, "one on each side falls (%d)" % fallen.count())
	check(view.warfront._crowd.count("garde1") == 3, "he still shows beside the two who stand")
	_draw(view, 100)
	check(fallen.count() == 0, "nothing is left")
	lv.army.recall(lv.army.squads[0]["id"])
	lv.army.squads.clear()
	_draw(view)
	check(fallen.count() == 0, "who came home has not fallen")
	view.queue_free()


func test_who_falls_at_the_walls_is_told_and_shown() -> void:
	var lv := skirmish()
	var garrison := Garrison.new(lv.eco, 0)
	lv.eco.garrison = garrison
	var post := DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	var b: Dictionary = lv.eco.buildings[post]
	b["men"] = [{"hp": Garrison.HP, "rank": 0}, {"hp": Garrison.HP, "rank": 0}]
	var view := _view(lv)
	lv.combat._land(1, 0)
	var foe := lv.combat.enemies[0]
	foe.merge({"tile": lv.eco.planet.neighbours[b["tile"]][0], "phase": Combat.Phase.ATTACKING, "target": post}, true)
	garrison.defend(b, foe, 20.0 / garrison.shelter(b))
	garrison._line.clear()
	_draw(view, 3)
	check(foe["rival"] < 1.0 and foe["rival"] > 0.5, "one sees how he stands (%.2f)" % foe["rival"])
	check(garrison.slain == 0 and view.warfront._fallen.count() == 0, "he holds out")
	b["men"][-1]["hp"] = 0.1
	garrison.defend(b, foe, 20.0 / garrison.shelter(b))
	check(garrison.slain == 1 and garrison.casualties[-1]["foe"] == foe["id"], "he falls")
	_draw(view)
	check(view.warfront._fallen.count() == 1, "and it is shown")
	_draw(view)
	check(view.warfront._fallen.count() == 1, "once")
	# Nobody is left at the ship: no warrior is drawn who is not there.
	foe["target"] = lv.eco.capsule_id
	garrison.home = [{"hp": 0.1, "rank": 0}]
	garrison._line.clear()
	check(garrison.defend(lv.eco.capsule(), foe, 10.0), "the last one")
	check(not garrison.defend(lv.eco.capsule(), foe, 10.0) and not foe.has("duel"), "has no one after him")
	view.warfront.catch_up()
	_draw(view)
	check(view.warfront._crowd.count("garde_trim") == 0, "and is not drawn any more")
	view.queue_free()


func test_what_happened_before_is_not_shown_again() -> void:
	var lv := skirmish()
	lv.skirmish._mourn(Vector3.UP, "guard", {})
	var view := _view(lv)
	_draw(view)
	check(view.warfront._fallen.count() == 0, "a kept run brings none along")
	lv.skirmish._mourn(Vector3.UP, "guard", {})
	view.warfront.catch_up()
	_draw(view)
	check(view.warfront._fallen.count() == 0, "nor does the way back from the other planet")
	view.queue_free()


func test_both_read_the_same_fight() -> void:
	var lv := _storm(1, 1)
	var view := _view(lv)
	_draw(view, 40)
	var hits := 0
	for _i in 60:
		_draw(view)
		var now := Moves.turn(view.settlement.clock(), Warfront._fight_of(lv.army.camps[0], 0))
		var foe: Dictionary = view.warfront._cast.of("camp0", lv.army.camps[0]["guards"][0])
		var man: Dictionary = view.warfront._cast.of("squad%d" % lv.army.squads[0]["id"], lv.army.squads[0]["units"][0])
		var ways := [Moves.fight(now, lv.army.camps[0]["id"] * 7, true, Moves.WARRIOR),
				Moves.fight(now, lv.army.camps[0]["id"] * 7, false, Moves.TAR, "stagger")]
		var suit: Transform3D = (man["frame"] as Transform3D) * Moves.body(ways[0])
		var bodies: Array = view.warfront._crowd._kinds["suit"]["list"]
		hits += int(bodies.any(func(at: Transform3D) -> bool: return at.is_equal_approx(suit)))
		var arm: Transform3D = view.warfront._crowd._kinds["tar_arm"]["list"][0]
		var lump: Transform3D = (foe["frame"] as Transform3D) * Moves.body(ways[1])
		check(arm.origin.distance_to(lump * Vector3(-0.15, 0.24, 0.03)) < 0.004, "the guard answers")
	check(hits == 60, "in every picture (%d)" % hits)
	view.queue_free()


func test_who_moves_into_a_tower_has_not_fallen() -> void:
	var lv := Level.load_level(5)
	lv.eco.sight.lift_all()
	var view := _view(lv)
	lv.combat._land(1, 0)
	lv.combat.enemies[0]["phase"] = Combat.Phase.WALKING
	lv.eco.ink._raid()
	for e in lv.combat.enemies:
		e["phase"] = Combat.Phase.WALKING
	var bands := lv.combat.enemies.size() - 1
	check(bands > 0, "a Fizzer and some Inkcaps")
	_draw(view, 2)
	var all := lv.combat.enemies.duplicate()
	lv.combat.enemies.clear()
	_draw(view, 12)
	check(view.settlement.fizzers.fallen.count() == 0 and view.warfront._fallen.count() == 0, "alive, only gone")
	lv.combat.enemies.assign(all)
	_draw(view, 2)
	for e in all:
		lv.combat._wound(e, 99.0)
	_draw(view, 12)
	check(view.settlement.fizzers.fallen.count() == 1, "the Fizzer bursts")
	check(view.warfront._fallen.count() == bands, "the Inkcaps melt")
	view.queue_free()


func test_the_fallen_of_the_other_planet() -> void:
	var lv := war_level()
	var view := _view(lv)
	var war := lv.conquest
	var there := FoeView.new(view)
	tree.root.add_child(there)
	war.forts[0]["shield"] = 0.0
	war._send(there.planet.neighbours[war.forts[0]["tile"]][0], 0, 0.0)
	war._send(there.planet.neighbours[war.forts[0]["tile"]][0], 0, 0.0)
	for t in war.troops:
		t["fighting"] = true
	var draw := func() -> void: there.field.show_state(STEP, 1.0, Vector3(0, 0, 3), Basis.IDENTITY)
	draw.call()
	var guards: int = war.forts[0]["guards"].size()
	war._hurt_guard(war.forts[0], 99.0)
	draw.call()
	check(war.forts[0]["guards"].size() == guards - 1 and there.field._fallen.count() == 1, "a guard")
	war.troops[0]["hp"] = 0.0
	war.troops.remove_at(0)
	draw.call()
	check(there.field._fallen.count() == 2, "a soldier")
	war._capture(war.forts[0])
	war.forts[0]["guards"].clear()
	draw.call()
	check(there.field._fallen._all.filter(func(one: Dictionary) -> bool: return one["kind"] == "folk").size() == 1,
			"who moves in lives")
	there.queue_free()
	view.queue_free()


func test_whoever_falls_on_the_way_is_shown_once() -> void:
	var lv := skirmish()
	var view := _view(lv)
	_draw(view)
	for kind: String in ["guard", "archer", "carrier", "builder"]:
		lv.skirmish._mourn(Vector3.UP, kind, {})
	lv.skirmish._mourn(Vector3.UP)  # one of a squad, who is known there
	_draw(view, 2)
	check(view.warfront._fallen.count() == 4, "warriors and workers (%d)" % view.warfront._fallen.count())
	view.queue_free()


func test_a_patrol_fights_what_it_meets() -> void:
	var lv := Level.load_level(2)
	lv.eco.sight.lift_all()
	var view := _view(lv)
	lv.combat._land(1, 0)
	var foe := lv.combat.enemies[0]
	foe["phase"] = Combat.Phase.WALKING
	var path := PackedInt32Array([foe["tile"], lv.eco.planet.neighbours[foe["tile"]][0]])
	lv.eco.patrols.out.append({"id": 0, "man": {"hp": 2.0, "rank": 0}, "path": path, "pos": 0.4, "before": 0.4,
		"legs": 0, "home": false, "foe": -1, "knew": []})
	_draw(view, 2)
	view.scouting.show_state(STEP, 1.0, Vector3(0, 0, 3), Basis.IDENTITY)
	var before := view.warfront._crowd.count("garde_trim")
	check(view.scouting._crowd.count("garde_trim") == 1, "it walks")
	lv.eco.patrols.out[0]["foe"] = foe["id"]
	foe["held"] = true
	view.scouting.show_state(STEP, 1.0, Vector3(0, 0, 3), Basis.IDENTITY)
	_draw(view)
	check(view.scouting._crowd.count("garde_trim") == 0 and view.warfront._crowd.count("garde_trim") == before + 1,
			"it fights")
	check(view.settlement.crowd.count("tar_arm") == 2, "and the other one strikes back")
	check(view.warfront.rival_of(foe["id"], Vector3.UP) != Vector3.ZERO, "and looks at it")
	view.queue_free()


func test_the_nearest_tile_is_found_from_anywhere() -> void:
	var globe := Globe.new()
	globe.planet = Planet.new(7, 3)
	for i in 300:
		var dir := Vector3(sin(i * 1.7), cos(i * 2.9), sin(i * 0.37 + 1.0)).normalized()
		var best := 0
		for t in globe.planet.tile_count():
			if globe.planet.centers[t].dot(dir) > globe.planet.centers[best].dot(dir):
				best = t
		check(globe.nearest_tile(dir) == best, "tile %d" % best)
	globe.free()


func test_a_beaten_fizzer_melts_but_not_unseen_in_the_fog() -> void:
	for known: bool in [true, false]:
		var lv := Level.load_level(2)
		var view := _view(lv)
		lv.combat._land(1, 0)
		var foe := lv.combat.enemies[0]
		foe["phase"] = Combat.Phase.WALKING
		if known:
			lv.eco.sight.lift_all()
		_draw(view, 2)
		lv.combat._wound(foe, 99.0)
		_draw(view, 12)
		check(view.settlement.fizzers.fallen.count() == int(known), "seen: %s" % known)
		check(view.settlement.fizzers.count() == 0, "it stands no more")
		view.queue_free()
