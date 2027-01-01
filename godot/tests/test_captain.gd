extends TestCase
## The cold towers of the moon and the captain who leads against them.


func _moon() -> Level:
	var lv := Level.load_level(4)
	lv.combat.waves.clear()
	return lv


## Sends `pool` against camp `id` and returns the squad.
func _send(lv: Level, id: int, pool: Dictionary) -> Dictionary:
	lv.army.pool.merge(pool, true)
	check(lv.army.send(id, lv.army.pool.duplicate()) == "", "they set out")
	return lv.army.squads[-1]


func _until_fight(lv: Level, squad: Dictionary) -> void:
	for _i in 600:
		if squad["fighting"]:
			return
		lv.advance(0.5)


func test_no_fire_helps_beside_a_cold_tower() -> void:
	var lv := _moon()
	var tile: int = lv.army.camps[0]["tile"]
	check(lv.eco.frost.cursed(tile), "it freezes its ground")
	for t in lv.eco.planet.tiles_within(tile, 3):
		lv.eco.frost._warm[t] = true
	check(lv.eco.frost.takes("stove", lv.eco.capsule()["tile"]), "a stove is fine at home")
	lv.eco.frost._warm = {}
	check(not lv.eco.frost.takes("stove", lv.eco.planet.neighbours[tile][0]), "but not beside the tower")


func test_a_taken_tower_gives_warmth() -> void:
	var lv := _moon()
	var tile: int = lv.army.camps[0]["tile"]
	_send(lv, 0, {"raider": 6, "ram": 3, "catapult": 3})
	lv.advance(90.0)
	check(lv.army.camps[0]["razed"], "the tower is taken")
	check(lv.eco.building_at(tile).get("type", "") == "outpost", "and a watch post now")
	check(lv.eco.frost.warm(tile) and not lv.eco.frost.cursed(tile), "it warms its ground")
	lv.eco.garrison._fall(lv.eco.building_at(tile))
	lv.advance(0.2)
	check(not lv.eco.frost.warm(tile), "until it is lost")


func test_the_machine_waits_behind_the_towers() -> void:
	var lv := _moon()
	lv.army.pool["raider"] = 5
	check(lv.army.send(3, {"raider": 5}) == "towers first", "out of reach at first")
	for i in 3:
		lv.army.camps[i]["razed"] = true
	check(lv.army.next_camp()["id"] == 3, "then it is next")
	check(lv.army.send(3, {"raider": 5}) == "", "and can be stormed")


func test_waves_come_out_of_the_towers_by_turns() -> void:
	var lv := _moon()
	for i in 4:
		lv.combat.waves.append({"at": 10.0 + i * 5.0, "count": 1, "heavy": 0, "towers": true})
	lv.army.camps[1]["razed"] = true
	var from := {}
	for i in 4:
		lv.army._choose_gate()
		from[lv.combat.landing_tile] = true
		lv.combat.next_wave += 1
	check(from.size() == 3, "three stand, three gates")
	check(not from.has(lv.army.camps[1]["tile"]), "none out of a fallen one")
	lv.army._choose_gate()


func test_storm_is_quick_and_has_its_price() -> void:
	var left := {}
	for order: String in ["", "storm", "hold"]:
		var lv := _moon()
		var squad := _send(lv, 0, {"raider": 6, "ram": 3, "catapult": 3})
		check(lv.army.captain.squad == squad["id"], "the captain goes along")
		_until_fight(lv, squad)
		var guards: float = Army.full_strength(lv.army.camps[0])
		if order != "":
			check(lv.army.captain.command(order), "%s can be ordered" % order)
		lv.advance(6.0)
		var now := 0.0
		for g: Dictionary in lv.army.camps[0]["guards"]:
			now += g["hp"]
		left[order] = guards - now
	check(left["storm"] > left[""] * 1.4, "storming hits harder (%s)" % [left])
	check(left["hold"] < left[""] * 0.7, "holding hits less")


func test_after_a_storm_they_catch_their_breath() -> void:
	var lv := _moon()
	var squad := _send(lv, 1, {"raider": 4})
	var captain := lv.army.captain
	check(captain.command("storm"), "storm")
	lv.advance(Captain.STORM + 0.2)
	check(captain.order == "", "it ends by itself")
	check(not captain.command("storm") and captain.breath() > 0.0, "no second one right away")
	check(captain.command("hold"), "but they can hold")
	squad["pos"] = 2.0
	lv.advance(0.1)
	var pos: float = squad["pos"]
	squad["units"][0]["hp"] = 1.0
	lv.advance(4.0)
	check(squad["pos"] == pos, "they stand")
	check(squad["units"][0]["hp"] > 1.3, "and recover")
	captain.command("hold")
	lv.advance(1.0)
	check(squad["pos"] > pos, "the same order again sends them on")


func test_the_captain_comes_back_from_a_lost_fight() -> void:
	var lv := _moon()
	var squad := _send(lv, 0, {"raider": 1})
	_until_fight(lv, squad)
	lv.advance(30.0)
	check(lv.army.squads.is_empty() and lv.army.captain.squad == -1, "the squad is beaten")
	check(not lv.army.captain.is_home(), "it takes him a while")
	lv.advance(Captain.LIMP)
	check(lv.army.captain.is_home(), "then he is back")


func test_a_kept_run_keeps_the_captain() -> void:
	var lv := _moon()
	_send(lv, 0, {"raider": 3})
	lv.advance(3.0)
	lv.army.captain.command("hold")
	var other := Level.load_level(4)
	check(Snapshot.restore(other, Snapshot.take(lv)), "taken up again")
	for one: Level in [lv, other]:
		one.advance(10.0)
	check(other.army.state_hash() == lv.army.state_hash(), "the same squad and order")
	check(other.eco.frost.state_hash() == lv.eco.frost.state_hash(), "the same cold")
