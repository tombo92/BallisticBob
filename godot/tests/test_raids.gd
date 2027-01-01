extends TestCase
## Landing places that change, parties out of the camps, Glimmers and Fizzers who
## meet on the way, and the camp behind the river.


## Level 2 with an open end and no waves of its own.
func _quiet() -> Level:
	var lv := Level.load_level(2)
	lv.combat.waves.clear()
	lv.chapters = [{"goal": {"buildings": {"house": 99}}}]
	return lv


func _post(lv: Level, men: int) -> Dictionary:
	var eco := lv.eco
	var id := DemoLevel.place_near(eco, "outpost", eco.planet.tiles_within(eco.capsule()["tile"], 5)[-1])
	Level._finish_now(eco, id)
	eco.garrison.home.clear()
	eco.buildings[id]["men"] = []
	for _i in men:
		eco.buildings[id]["men"].append({"hp": Garrison.HP, "rank": 0})
	return eco.buildings[id]


func _raid(lv: Level) -> void:
	lv.raids.grow(3, 1)
	lv.raids.next_at = lv.eco.time
	lv.tick()
	for _i in 90:
		lv.advance(1.0)
		if lv.combat.enemies.is_empty():
			return


func _foe(lv: Level, tile: int, heavy := false) -> Dictionary:
	lv.combat.enemies.append({"id": 900 + lv.combat.enemies.size(), "tile": tile, "next": -1, "step": 0.0,
		"hp": Combat.ENEMY_HP, "heavy": heavy, "phase": Combat.Phase.WALKING, "timer": 0.0, "target": -1})
	return lv.combat.enemies[-1]


func test_waves_land_in_changing_places() -> void:
	var lv := _quiet()
	lv.combat.scouting = true
	var places := []
	for i in 6:
		lv.combat.waves.append({"at": lv.eco.time + 5.0, "count": 2, "heavy": 0})
		lv.advance(1.0)
		var tile := lv.combat.landing_tile
		check(not lv.eco.border.holds(tile), "beyond the border")
		check(not lv.combat.attack_path().is_empty(), "with a way to the village")
		lv.advance(5.0)
		check(lv.combat.landing_tile == tile, "the place stays while they land")
		lv.combat.enemies.clear()
		places.append(tile)
	for i in range(1, places.size()):
		check(not places[i] in places.slice(maxi(0, i - 2), i), "wave %d comes from another side (%s)" % [i, places])


func test_scouts_avoid_the_guarded_side() -> void:
	var lv := _quiet()
	var first := Scouts.choose(lv.combat, [])
	lv.eco.border = null  # as if the village reached that far
	var id := DemoLevel.place_near(lv.eco, "outpost", lv.combat.attack_path(first)[4])
	check(id != -1, "a post stands on their way")
	Level._finish_now(lv.eco, id)
	lv.eco.buildings[id]["men"] = []
	for _i in 3:
		lv.eco.buildings[id]["men"].append({"hp": Garrison.HP, "rank": 0})
	check(Scouts._risk(lv.combat, first) > 3.0, "that side is guarded now")
	var next := Scouts.choose(lv.combat, [])
	check(next != first and Scouts._risk(lv.combat, next) < 3.0, "so they come from another one")
	lv.combat.careless = lv.combat.next_wave + 1
	check(Scouts._risk(lv.combat, Scouts.choose(lv.combat, [])) > 3.0, "unless they have not learned to look yet")


func test_everybody_lands_on_the_side_that_leads_to_the_village() -> void:
	var lv := _quiet()
	var dry := lv.eco.planet.steps_from(lv.eco.capsule()["tile"])
	for t: int in dry:
		if not Array(lv.eco.planet.neighbours[t]).any(func(n: int) -> bool: return lv.eco.planet.river.has(n)):
			continue
		lv.combat.landing_tile = t
		lv.combat.enemies.clear()
		lv.combat._land(9, 0)
		check(lv.combat.enemies.all(func(e: Dictionary) -> bool: return dry.has(e["tile"])), "nobody is cut off at %d" % t)


func test_raiders_take_a_weak_post_and_it_can_be_won_back() -> void:
	var lv := _quiet()
	var post := _post(lv, 1)
	var tile: int = post["tile"]
	_raid(lv)
	check(lv.raids.taken == 1, "one warrior alone cannot hold it")
	var camp: Dictionary = lv.army.camps[-1]
	check(camp.get("stolen", false) and camp["tile"] == tile, "the Fizzers hold the tower")
	check(lv.army.camp_at(tile) == camp["id"], "and it can be tapped like a camp")
	check(lv.eco.blight.holds(tile), "the ground is poisoned")
	check(lv.army.camps_left() == 3 and lv.army.goal_camps == 3, "it counts for no goal")
	check(lv.army.next_camp()["id"] == 0, "nor is it the next one to take")
	check(Snapshot.restore(Level.load_level(2), Snapshot.take(lv)), "a kept run takes it along")
	var weaker := lv.combat.weaker
	lv.army.pool["sword"] = 9
	check(lv.army.send(camp["id"], {"sword": 9}) == "", "a squad sets out")
	lv.raids.next_at = INF
	lv.advance(90.0)
	check(camp["razed"] and camp.has("post"), "the post is yours again")
	check(lv.army.camps_left() == 3 and lv.combat.weaker == weaker, "and nothing else has changed")


func test_a_full_post_holds_out_against_a_raid() -> void:
	var lv := _quiet()
	var post := _post(lv, 3)
	_raid(lv)
	check(lv.raids.gone == 1 and lv.raids.taken == 0, "the raid failed")
	check(post["state"] == Economy.State.ACTIVE and lv.combat.enemies.is_empty(), "the post stands")


func test_raiders_belong_to_no_wave() -> void:
	var lv := _quiet()
	_post(lv, 3)
	lv.raids.grow(3, 0)
	lv.raids.next_at = lv.eco.time
	lv.tick()
	check(lv.combat.enemies.size() == 3, "a party is out")
	check(lv.combat.waves_done() and lv.combat.waves_beaten() == lv.combat.next_wave, "no chapter waits for them")
	check(Raids.alarm_tile(lv.combat) == lv.combat.enemies[0]["from"], "the alarm shows their camp")


func test_warriors_fight_whom_they_meet() -> void:
	var lv := _quiet()
	var post := _post(lv, 1)
	var garrison := lv.eco.garrison
	garrison.enlist(0)
	garrison._go(garrison.home.pop_back(), lv.eco.capsule()["tile"], post["id"], lv.eco.capsule_id)
	var foe := _foe(lv, garrison.walkers[0]["path"][1])
	lv.combat.scouting = false
	for _i in 100:
		lv.skirmish.tick()
		garrison.tick()
		if lv.combat.enemies.is_empty():
			break
	check(foe["hp"] <= 0.0, "one Fizzer is no match for him")
	check(garrison.walkers.size() == 1 and garrison.walkers[0]["man"]["hp"] < Garrison.HP, "but it hurt")
	var strong := _foe(lv, lv.eco.planet.neighbours[0][0], true)
	strong["hp"] = 99.0
	garrison.walkers[0]["path"] = PackedInt32Array([strong["tile"], 0])
	garrison.walkers[0]["pos"] = 0.0
	for _i in 100:
		lv.skirmish.tick()
	check(garrison.walkers.is_empty() and lv.skirmish.slain == 1, "a stronger one beats him")


## The first carrier, standing at the far end of the first road.
func _carrier(lv: Level) -> Dictionary:
	var p: Dictionary = lv.eco.porters[0]
	p["route"] = PackedInt32Array(lv.eco.roads[0]["path"])
	if p["route"][0] == lv.eco.capsule()["flag"]:
		p["route"].reverse()
	p["roads"] = []
	p["pos"] = 0.0
	return p


func test_a_carrier_who_stays_too_close_falls_and_is_replaced() -> void:
	var lv := _quiet()
	lv.advance(20.0)
	var people := lv.eco.people
	people.free = 1
	var carriers: int = people.crew["carrier"]
	var p := _carrier(lv)
	var foe := _foe(lv, p["route"][0])
	for _i in 4:
		lv.skirmish.tick()
	check(lv.skirmish.slain == 0, "whoever hurries past gets away")
	for _i in 10:
		lv.skirmish.tick()
	check(lv.skirmish.slain == 1 and p not in lv.eco.porters, "whoever stays falls")
	check(people.free == 0 and people.crew["carrier"] == carriers, "a free Glimmer steps in")
	check(foe["full"] > lv.eco.time, "and the Fizzer has had enough for a while")
	Porters.tick(lv.eco)
	check(lv.eco.porters.size() == carriers, "and sets off from the ship")
	foe.erase("full")
	people.crew["carrier"] = Skirmish.FEWEST["carrier"]
	_carrier(lv)
	for _i in 30:
		lv.skirmish.tick()
	check(lv.skirmish.slain == 1, "the last ones always get away")


func test_a_load_is_not_lost_with_its_carrier() -> void:
	var lv := _quiet()
	lv.advance(1.0)
	var p := _carrier(lv)
	var flag: int = p["route"][0]
	lv.eco._spawn_ware(Economy.Ware.PLANK, flag, lv.eco.capsule_id)
	var id: int = lv.eco.flags[flag].pop_back()
	lv.eco.wares[id].merge({"carried": true, "flag": -1}, true)
	p["ware"] = id
	lv.skirmish._drop_load(p)
	check(id in lv.eco.flags[flag] and not lv.eco.wares[id]["carried"], "it lies at the flag")
	check(lv.eco.wares[id]["flag"] == flag and p["ware"] == -1, "and can be fetched from there")


func test_the_last_camp_needs_a_bridge() -> void:
	var lv := _quiet()
	var army := lv.army
	var eco := lv.eco
	eco.sight.lift_all()
	check(army.send_problem(0) == "" and army.send_problem(1) == "", "two can be walked to")
	check(army.send_problem(2) == "needs bridge", "the third lies behind the river")
	army.pool["sword"] = 5
	check(army.send(2, {"sword": 5}) == "needs bridge" and army.squads.is_empty(), "nobody is sent into the water")
	for i in 2:
		army.camps[i]["razed"] = true
	check(army.next_camp()["id"] == 2, "it comes last")
	var tile := army.fords.to(army.camps[2]["tile"])
	check(eco.planet.is_open_river(tile), "a bridge can go on %d" % tile)
	lv.chapters = [{"goal": {"camps": 3}}]
	eco.border.home_radius = 3
	eco.border._counted = false
	var next := Objective.of(lv, null)
	check(next["type"] == "outpost" and next["tile"] == tile, "first the border has to reach the river (%s)" % [next])
	eco.border = null
	next = Objective.of(lv, null)
	check(next["type"] == "bridge" and next["tile"] == tile, "then the bridge (%s)" % [next])
	check(lv.raids._target(army.camps[2]["tile"]) == -1, "no raid comes from there so far")
	eco.capsule()["stock"][Economy.Ware.PLANK] = 30
	eco.capsule()["stock"][Economy.Ware.STONE] = 30
	check(eco.build_with_road("bridge", tile) == "", "it can be built")
	lv.raids.size = 0
	for _i in 120:
		lv.advance(1.0)
		if eco.bridged.has(tile):
			break
	check(army.send_problem(2) == "", "now the way is open")
	check(army.send(2, {"sword": 5}) == "", "and a squad can go")


func test_the_player_hears_of_it() -> void:
	var lv := _quiet()
	var news := RaidNews.new(lv)
	var told := []
	var hear := func(_text: String, icon: String, _seconds: float) -> void: told.append(icon)
	_post(lv, 1)
	_raid(lv)
	news.tell(hear)
	check("tower" in told and told.count("wave") == 1, "a raid and a lost tower (%s)" % [told])
	told.clear()
	news.tell(hear)
	check(told.is_empty(), "once is enough")
	lv.skirmish._mourn(Vector3.UP)
	news.tell(hear)
	check(told == ["glimmer"], "and of whoever fell")
	told.clear()
	lv.eco.fallen += 1
	news.tell(hear)
	check(told == ["wave"], "and of a building that fell")
