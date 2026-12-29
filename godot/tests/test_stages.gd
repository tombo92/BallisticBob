extends TestCase
## Stage 2 and 3 of the building puzzles: a new rule each, every task solvable.


func _run(puzzle: Puzzle, seconds: float) -> void:
	for i in ceili(seconds * 20.0):
		puzzle._process(0.05)


func _bank() -> Dictionary:
	return (load(Puzzles.BANK) as JSON).data


func test_stages_add_a_rule_and_stay_solvable() -> void:
	for id: String in Puzzles.STAGES:
		for stage in [2, 3]:
			for i in _bank()[id + str(stage)].size():
				var p: Puzzle = Puzzles.make(id, i, stage)
				for k in 20:
					if p.hint():
						if id == "trees":
							p.strike(p._tip[0], p._tip[1])
						elif id == "garden":
							p.breed(p._tip["i"], p._tip["j"])
							p.pick(p._kids.find(p._tip["kid"]))
					_run(p, 4.0 if id == "trees" else 0.1)
				_run(p, 4.0)
				check(p.is_won(), "%s stage %d task %d" % [id, stage, i])
				p.free()


func test_an_age_asks_for_its_puzzle() -> void:
	var well := {"type": "well"}
	check(Puzzles.stage_lock(well, []) == "gears:2", "the craft age first")
	check(Puzzles.stage_lock(well, ["gears:2"]) == "", "solved for the whole village")
	check(Puzzles.stage_lock({"type": "mine"}, ["gears:2"]) == "", "whatever the house")
	well["stage"] = 2
	check(Puzzles.stage_lock(well, ["gears:2"]) == "seesaw:3", "then the metal age")
	well["stage"] = 3
	check(Puzzles.stage_lock(well, []) == "pipes:3", "then the power age")