extends TestCase
## The cold of the frozen moon, and the warmth against it.


func _moon() -> Level:
	var lv := Level.load_level(4)
	lv.combat.waves.clear()
	return lv


## A finished stove right beside the warm ground, with `fuel` stalks in it.
func _stove(lv: Level, fuel: int, near := -1) -> Dictionary:
	var guide := FrostGuide.new(lv)
	var tile := guide.suggest("stove") if near == -1 else guide._closest("stove", [near])
	check(lv.eco.build_with_road("stove", tile) == "", "a stove goes up at the edge")
	var b := lv.eco.building_at(tile)
	Level._finish_now(lv.eco, b["id"])
	b["stock"][Economy.Ware.DRIED] = fuel
	return b


func _cold_meadow(lv: Level) -> int:
	for t in lv.eco.border.tiles():
		if not lv.eco.frost.takes("stove", t) and lv.eco.planet.is_buildable(t) and lv.eco.tile_use(t) == "":
			return t
	return -1


func test_houses_want_warm_ground() -> void:
	var lv := _moon()
	var cold := _cold_meadow(lv)
	check(lv.eco.site_problem("house", cold) == "frozen ground", "no house in the cold")
	check(lv.eco.site_problem("stove", cold) == "frozen ground", "no stove out there either")
	var stove := _stove(lv, 2)
	check(not lv.eco.frost.warm(stove["tile"]), "it stands in the cold, beside the warm ground")
	lv.advance(1.0)
	for t in lv.eco.planet.tiles_within(stove["tile"], Frost.REACH["stove"]):
		check(lv.eco.frost.warm(t), "now it is warm around it")


func test_a_stove_without_fuel_lets_the_frost_back() -> void:
	var lv := _moon()
	lv.eco.first_ware = -1
	lv.eco.capsule()["stock"][Economy.Ware.DRIED] = 0
	var stove := _stove(lv, 1)
	var frost := lv.eco.frost
	for b in lv.eco.buildings:  # nobody brings more
		if b["type"] in ["woodcutter", "dryer"]:
			b["paused"] = true
	lv.advance(Frost.BURN)
	check(frost.warm(stove["tile"]), "one stalk burns for a while")
	lv.advance(Frost.CHILL * 0.7)
	check(frost.warm(stove["tile"]), "the ground holds the warmth")
	check(Frost.freezes_in(stove) > 0.0, "and the panel can warn")
	lv.advance(Frost.CHILL * 0.5)
	check(not frost.warm(stove["tile"]), "then it freezes")
	check(stove["state"] == Economy.State.ACTIVE, "the stove still stands")


func test_a_cold_house_rests() -> void:
	var lv := _moon()
	var b: Dictionary = lv.eco.buildings.filter(func(o: Dictionary) -> bool: return o["type"] == "woodcutter")[0]
	check(Craft.is_manned(lv.eco, b), "the cutter works")
	lv.eco.frost._warm.erase(b["tile"])
	check(not Craft.is_manned(lv.eco, b), "not in the cold")
	check(HouseTalk.warmth(lv.eco, b) != "", "the panel says why")


func test_rivers_carry_walkers_until_they_thaw() -> void:
	var lv := _moon()
	var p := lv.eco.planet
	var river: int = p.river.keys()[0]
	check(p.is_walkable(river) and not p.is_open_river(river), "ice carries")
	var before := lv.eco.thaws
	lv.eco.border = null
	for t in p.tiles_within(river, 2):
		lv.eco.frost._warm[t] = true
	lv.eco.frost.freeze()
	check(not p.is_walkable(river) and p.is_open_river(river), "water does not")
	_stove(lv, 2)
	lv.advance(0.5)
	check(lv.eco.thaws > before, "whoever counts ways hears of it")


func test_the_fizzers_always_find_a_way() -> void:
	var lv := _moon()
	var p := lv.eco.planet
	p.frozen = {}
	var walk := Landscape._walk_from(p, lv.eco.capsule()["tile"])
	check(walk.has(lv.combat.landing_tile), "even with every river thawed")
	for s in lv.eco.frost.sleepers:
		check(walk.has(s["tile"]), "and nobody is shut in")


func test_warmth_frees_who_sits_in_the_ice() -> void:
	var lv := _moon()
	var group: Dictionary = lv.eco.frost.sleepers[0]
	check(lv.eco.frost.sleepers.size() == 3, "three groups")
	check(lv.eco.site_problem("house", group["tile"]) != "", "nobody builds on them")
	var people := lv.eco.people.count()
	for _i in 4:
		if not group["freed"]:
			_stove(lv, 2, group["tile"])
			lv.advance(1.0)
	check(group["freed"], "the ice is gone")
	check(lv.eco.people.count() >= people + group["count"], "they join the village")
	check(lv.eco.frost.freed() >= 1, "and count for the chapter")


func test_a_kept_run_keeps_its_warmth() -> void:
	var lv := _moon()
	_stove(lv, 2)
	lv.advance(20.0)
	var other := Level.load_level(4)
	check(Snapshot.restore(other, Snapshot.take(lv)), "it is taken up")
	check(other.eco.planet.frozen == lv.eco.planet.frozen, "the same ice")
	for _i in 3:
		lv.advance(40.0)
		other.advance(40.0)
		check(other.eco.frost.state_hash() == lv.eco.frost.state_hash(), "the same fires")
		check(other.eco.state_hash() == lv.eco.state_hash(), "the same village")


func test_a_player_wins_the_level() -> void:
	var player := ChapterPlayer.new(Level.load_level(4))
	player.play(2400)
	print("        level 4, chapters at %s" % ", ".join(player.log))
	check(player.level.result == "won", "%s" % Chapters.summary(player.level) if player.level.result == "" else "won")
	check(player.level.eco.time / Economy.PACE >= 1800.0, "after half an hour at least")
