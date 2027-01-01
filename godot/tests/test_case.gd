class_name TestCase
extends RefCounted
## Tiny assertion base for the headless test runner (tests/run_tests.gd).
## Each test_* method runs on a fresh instance.

var failures: PackedStringArray = []
var tree: SceneTree


## Level 2 and 3 as single fights, without chapters: what the tests of the
## fighting itself run on.
func skirmish(perks: Array = []) -> Level:
	var lv := Level.load_level(2, perks, "res://tests/fixtures/skirmish.json")
	lv.eco.sight.lift_all()  # about fighting, not about finding
	return lv


func war_level(perks: Array = []) -> Level:
	return Level.load_level(3, perks, "res://tests/fixtures/war.json")


## For test players that are not about people: a house when the village is
## full, a feast when nobody is free.
func host(lv: Level, spare := 0) -> void:
	var people := lv.eco.people
	if people == null or people.free > spare or lv.result != "":
		return
	if people.feast_problem() == "":
		people.feast()
	elif people.count() >= people.room() and lv.count_placed("house") == lv.count_active("house") \
			and lv.eco.stored(Economy.Ware.PLANK) >= 3:
		var tile := Tutorial.new(lv).suggest("house")
		if tile != -1:
			lv.eco.build_with_road("house", tile)


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func near(a: float, b: float, tol: float, msg: String) -> void:
	check(absf(a - b) <= tol, "%s: expected %.4f ± %.4f, got %.4f" % [msg, b, tol, a])
