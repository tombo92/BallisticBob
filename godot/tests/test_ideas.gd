extends TestCase
## The council's ideas: each one works, is kept for later levels, and every
## mix of them can win. Each one
## has a price too, but no choice may be the wrong one.


func test_every_level_offers_one_idea_per_way() -> void:
	for n in Level.COUNT:
		var ways := Ideas.offers(n + 1).map(func(id: String) -> String: return Ideas.ALL[id]["way"])
		check(ways == Ideas.WAYS.keys(), "level %d offers %s" % [n + 1, ways])
		check(not Level.load_level(n + 1).council.is_empty(), "level %d has a council" % (n + 1))


func test_ideas_do_what_they_say() -> void:
	var plain := _run_economy("")
	check(_time_to_build("carry") < _time_to_build("") * 0.8, "faster carriers and builders finish a house sooner")
	check(_run_economy("solar") > plain, "faster workshops make more planks")
	check(_run_economy("market") > plain, "the market adds planks")
	var lv := skirmish(["stout", "lens", "larder"])
	check(lv.needs.every > Needs.EVERY, "full larders last longer")
	var saw := lv.eco.buildings[1]
	var before: float = saw["hp"]
	lv.eco.damage(saw["id"], 3.0)
	near(before - saw["hp"], 2.0, 0.001, "thick walls take a third less")
	var home: int = lv.eco.capsule()["tile"]
	check(lv.combat.reach_of("capsule", home).size() == lv.combat.reach_of("outpost", home).size(), "the lens reaches far")
	var war := war_level(["crew", "helmet", "comet"]).conquest
	check(war.crew == 4 and war.troop_hp == 6.0 and war.shell_power == 2.0, "ships, helmets and shells are better")


func test_every_choice_has_a_price() -> void:
	for id in Ideas.ALL:
		check(Ideas.ALL[id].get("but", "") != "", "%s tells what it costs" % id)
	for id in Meetings.ALL:
		for answer in Meetings.answers(id):
			check(Meetings.ALL[id]["answers"][answer].get("but", "") != "", "%s tells what it costs" % answer)
	var eco := skirmish(["carry"]).eco
	check(eco.work_speed < 1.0, "fewer hands in the workshops")
	eco = skirmish(["stout"]).eco
	check(eco.build_speed < 1.0, "thick walls take longer to build")
	eco = skirmish(["market"]).eco
	check(eco.carrier_speed < Economy.CARRIER_SPEED, "the market keeps the carriers busy")
	check(skirmish(["larder"]).eco.carrier_speed < Economy.CARRIER_SPEED, "the way to the larder is longer")
	check(skirmish(["lens"]).eco.work_speed < 1.0, "the lens takes power from the workshops")
	check(skirmish(["solar"]).needs.every < Needs.EVERY, "hard work makes hungry")
	var war := war_level(["crew", "helmet", "comet"]).conquest
	check(war.ship_time > Conquest.SHIP_TIME, "full ships fly longer")
	check(war.walk_speed < Conquest.WALK_SPEED, "helmets are heavy")
	check(war.shell_wait > Conquest.SHELL_COOLDOWN, "big shells load longer")


func test_answers_have_a_price() -> void:
	var lv := skirmish()
	var sizes := range(3).map(func(i: int) -> int: return lv.combat.wave_size(i))
	Meetings.apply("friend", lv)
	check(range(3).map(func(i: int) -> int: return lv.combat.wave_size(i) - sizes[i]) == [1, 1, 1], "all waves grow")
	Meetings.apply("thanks", lv)
	check(range(3).map(func(i: int) -> int: return lv.combat.wave_size(i) - sizes[i]) == [3, 1, 1], "the next one more")
	lv.combat.next_wave = 3
	Meetings.apply("thanks", lv)  # nobody left to come
	lv = war_level()
	var guards: int = lv.conquest.forts[0]["guards"].size()
	Meetings.apply("cargo", lv)
	check(lv.conquest.forts[0]["guards"].size() == guards + 2, "the noise warns the next fort")
	var moon := Level.load_level(4)
	Meetings.apply("hearth", moon)
	moon.advance(1.0)
	var far: Array = Array(moon.eco.planet.tiles_within(moon.eco.capsule()["tile"], 3))
	check(moon.combat.crystal and moon.eco.frost.home == 2, "the Crystallite stays and takes its heat")
	check(far.any(func(t: int) -> bool: return not moon.eco.frost.warm(t)), "so less ground is warm")
	var metal := moon.eco.stored(Economy.Ware.METAL)
	var coming := moon.combat.wave_size(0)
	Meetings.apply("trade", moon)
	check(moon.eco.stored(Economy.Ware.METAL) == metal + 10, "or it brings metal")
	check(moon.combat.wave_size(0) == coming + 3, "and somebody follows its tracks")
	lv.eco.capsule()["stock"][Economy.Ware.STONE] = 4
	Meetings.apply("map", lv)
	check(lv.eco.capsule()["stock"][Economy.Ware.STONE] == 0, "the trader takes only what is there")


func _run_economy(id: String) -> int:
	var lv := skirmish([id])
	# The old fight starts without drying racks, so the sawmill needs them first.
	DemoLevel.place_near(lv.eco, "dryer", lv.eco.capsule()["tile"])
	lv.eco.advance(100.0)
	return lv.eco.stored(Economy.Ware.PLANK)


func _time_to_build(id: String) -> float:
	var lv := skirmish([id])
	DemoLevel.place_near(lv.eco, "outpost", lv.eco.capsule()["tile"])
	while lv.eco.time < 120.0 and lv.count_active("outpost") == 0:
		lv.eco.tick()
	return lv.eco.time


func test_a_choice_is_kept_for_later_levels() -> void:
	var lv := Level.load_level(1)
	check(lv.decision() == "", "no council before the sawmill")
	var guide := FirstGuide.new(lv)
	for type in ["woodcutter", "sawmill"]:
		lv.eco.build_with_road(type, guide.suggest(type))
	lv.advance(60.0)
	check(lv.decision() == "", "the council does not interrupt the level")
	lv.result = "won"
	check(lv.decision() == "council", "winning calls it")
	lv.choose("comet")
	check(lv.chosen == "", "an idea of another level cannot be chosen")
	lv.choose("carry")
	lv.choose("larder")
	check(lv.ideas == ["carry"] and lv.way() == "craft" and lv.decision() == "", "one idea per level")
	var p := Progress.new()
	p.path = "user://test_ideas.json"
	p.record_win(1, 100.0, 3, lv.chosen)
	p.record_win(2, 100.0, 3, "lens")
	p = Progress.open(p.path)
	check(p.perks(1).is_empty(), "level 1 is played without help from later levels")
	check(p.perks(3) == ["carry", "lens"], "level 3 has both (%s)" % [p.perks(3)])
	p.record_win(1, 100.0, 3, "larder")
	check(Progress.open(p.path).perks(2) == ["larder"], "playing again changes the choice")
	DirAccess.remove_absolute(p.path)


func test_meetings() -> void:
	var lv := skirmish()
	lv.combat.next_wave = 2
	lv.choose("stout")
	check(lv.decision() == "meeting", "somebody comes after the second wave")
	lv.choose("friend")
	check(lv.combat.friend and lv.decision() == "", "the Rauscher stays")
	lv.combat._land(1, 0)
	lv.advance(200.0)
	check(lv.combat.killed == 1, "and helps against its old comrades")
	var p := Progress.new()
	p.path = "user://test_meetings.json"
	p.record_win(2, 100.0, 1, "stout", "friend")
	p.record_win(3, 100.0, 1, "crew", "map")
	check(Progress.open(p.path).chosen_before(4) == ["stout", "friend", "crew"], "a friend stays, a map is used up")
	DirAccess.remove_absolute(p.path)
	lv = war_level(["friend"])
	check(lv.combat.friend, "it is there in the next level too")
	var before: int = lv.conquest.forts[0]["guards"].size()
	lv.choose("map")
	check(lv.conquest.forts[0]["guards"].size() == before - 1, "the map helps against every fort")


func test_the_main_way() -> void:
	check(Ideas.main_way([]) == "", "nothing chosen, no way")
	check(Ideas.main_way(["carry", "stout"]) == "guard", "a draw goes to the latest")
	check(Ideas.main_way(["carry", "market", "comet"]) == "craft", "else the most votes win")


func test_every_mix_wins_level_three() -> void:
	for first in Ideas.offers(1):
		for second in Ideas.offers(2):
			var lv := war_level([first, second])
			var third: String = Ideas.offers(3)[(Ideas.offers(1).find(first) + Ideas.offers(2).find(second)) % 3]
			_play(lv, third)
			check(lv.result == "won", "%s, %s and %s win" % [first, second, third])
			print("        %s + %s + %s: %s, %d lost" % [first, second, third, Names.clock(lv.eco.time), lv.eco.fallen])


## A player who builds one thing after another and lands when it looks good.
func _play(lv: Level, idea: String) -> void:
	var war := lv.conquest
	var plan := ["cannon", "shipyard", "outpost", "woodcutter", "quarry", "outpost", "pit", "enricher", "reactor",
		"cannon", "outpost"]
	var guide := WaveGuide.new(lv)
	for second in 700:
		if not plan.is_empty() and second % 5 == 0 and Economy.TYPES[plan[0]]["cost"].keys().all(
				func(w: int) -> bool: return lv.eco.stored(w) >= Economy.TYPES[plan[0]]["cost"][w]):
			var post: bool = plan[0] == "outpost"  # where the red points are
			lv.eco.build_with_road(plan[0], guide.best_post() if post else guide.suggest(plan[0]))
			plan.pop_front()
		# What falls is built again: a site is gone at the first blow.
		if plan.is_empty():
			for type: String in ["cannon", "reactor", "enricher", "pit", "shipyard", "woodcutter"]:
				if lv.count_placed(type) == 0:
					plan.append(type)
					break
			if plan.is_empty() and lv.count_placed("outpost") < 3:
				plan.append("outpost")
		# Posts are made of stone: whoever waits for it opens a second quarry.
		if lv.eco.fallen > 0 and lv.eco.stored(Economy.Ware.STONE) < 3 and lv.count_placed("quarry") < 2 \
				and not "quarry" in plan:
			plan.push_front("quarry")
		for b in lv.eco.buildings:
			if b["type"] == "reactor":
				b["use"] = "cannons"
			if lv.eco.stored(Economy.Ware.METAL) > 4:
				Forge.fit(lv.eco, b, "plate")
		if lv.decision() == "meeting":
			lv.choose("map" if idea == "comet" else "cargo")
		var next := war.next_fort()
		if next != -1:
			war.aim(next)
			var enough: bool = war.force_for(next) > war.forts[next]["guards"].size()
			if war.landing_problem(next) == "" and enough and war.on_the_way(next) == 0:
				war.land(next)
		host(lv, 3)
		lv.advance(1.0)
		if lv.result != "":
			lv.choose(idea)
			return


func test_ideas_of_level_three_help_without_a_war() -> void:
	var lv := Level.load_level(2)
	for id in Ideas.offers(3):
		Ideas.apply(id, lv)
	check(lv.eco.people.guests > People.GUESTS and lv.eco.people.rest > People.REST, "bigger feasts, less often")
	check(lv.eco.garrison.toughness > 1.0 and lv.army.walk_speed < Army.WALK_SPEED, "tougher and slower")
	check(lv.combat.punch > 1.0 and lv.combat.haste < 1.0, "harder and slower shots")


func test_ideas_of_the_moon() -> void:
	var lv := Level.load_level(2, Ideas.offers(4) + ["folk"])
	var plain := Level.load_level(2)
	check(lv.eco.grow_speed > 1.0 and lv.eco.build_speed < plain.eco.build_speed, "houses grow faster and start slower")
	check(lv.army.toughness > 1.0 and lv.eco.garrison.toughness > 1.0 and lv.army.drill_speed < 1.0, "the oath")
	check(lv.combat.drag < 1.0 and lv.eco.work_speed < plain.eco.work_speed, "the lights in the sky")
	check(lv.eco.people.free == plain.eco.people.free + 2, "two came along from the moon")
