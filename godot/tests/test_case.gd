class_name TestCase
extends RefCounted
## Tiny assertion base for the headless test runner (tests/run_tests.gd).
## Each test_* method runs on a fresh instance.

var failures: PackedStringArray = []
var tree: SceneTree


## Level 2 and 3 as single fights, without chapters: what the tests of the
## fighting itself run on.
func skirmish(perks: Array = []) -> Level:
	return Level.load_level(2, perks, "res://tests/fixtures/skirmish.json")


func war_level(perks: Array = []) -> Level:
	return Level.load_level(3, perks, "res://tests/fixtures/war.json")


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func near(a: float, b: float, tol: float, msg: String) -> void:
	check(absf(a - b) <= tol, "%s: expected %.4f ± %.4f, got %.4f" % [msg, b, tol, a])
