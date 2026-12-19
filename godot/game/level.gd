class_name Level
extends RefCounted
## One playable level, read from res://levels/level_<n>.json: the planet,
## start stock and buildings, which buildings the player may place, the goal
## and the wave timetable. Owns the Economy and Combat that run it.

const COUNT := 2
const WARE_KEYS := {"log": Economy.Ware.LOG, "plank": Economy.Ware.PLANK, "stone": Economy.Ware.STONE}

var number := 0
var title := ""
var intro := ""
var allowed: Array = []
var goal: Dictionary = {}
var tutorial := false  ## show the step-by-step guide (game/tutorial.gd)
var eco: Economy
var combat: Combat
var result := ""  ## "", "won" or "lost"


static func path_for(n: int) -> String:
	return "res://levels/level_%d.json" % n


static func load_level(n: int) -> Level:
	var json: JSON = load(path_for(n))
	if json == null or not (json.data is Dictionary):
		push_error("Level %d: cannot read %s" % [n, path_for(n)])
		return null
	return from_data(json.data)


static func from_data(data: Dictionary) -> Level:
	var lv := Level.new()
	lv.number = int(data["id"])
	lv.title = data["title"]
	lv.intro = data.get("intro", "")
	lv.allowed = data["allowed"]
	lv.goal = data["goal"]
	lv.tutorial = bool(data.get("tutorial", false))
	var pl: Dictionary = data["planet"]
	lv.eco = Economy.new(Planet.new(int(pl["frequency"]), int(pl["seed"])))
	var home := DemoLevel.capsule_site(lv.eco.planet)
	lv.eco.place_building("capsule", home, lv.eco.flag_for("capsule", home), true)
	var stock: Dictionary = data.get("stock", {})
	for key in stock:
		lv.eco.capsule()["stock"][WARE_KEYS[key]] = int(stock[key])
	for type in data.get("start", []):
		var id := DemoLevel.place_near(lv.eco, type, home)
		if id != -1:
			_finish_now(lv.eco, id)
	lv.combat = Combat.new(lv.eco, data.get("waves", []))
	return lv


static func _finish_now(eco: Economy, id: int) -> void:
	var b: Dictionary = eco.buildings[id]
	b["state"] = Economy.State.ACTIVE
	b["progress"] = 1.0
	b["builder_here"] = true
	for w in Economy.Ware.values():
		b["wanted"][w] = 0
	eco._finish(b)
	for w in eco.builders.duplicate():
		if w["building"] == id:
			eco.builders.erase(w)


func tick() -> void:
	if result != "":
		return
	eco.tick()
	combat.tick()
	_check_result()


func advance(seconds: float) -> void:
	for _i in roundi(seconds / Economy.TICK):
		tick()


func _check_result() -> void:
	if eco.lost:
		result = "lost"
	elif goal["type"] == "build" and _built_enough():
		result = "won"
	elif goal["type"] == "survive" and combat.waves_done():
		result = "won"


func _built_enough() -> bool:
	var need: Dictionary = goal["buildings"]
	for type in need:
		if count_active(type) < int(need[type]):
			return false
	return true


func count_active(type: String) -> int:
	var n := 0
	for b in eco.buildings:
		if b["type"] == type and b["state"] == Economy.State.ACTIVE:
			n += 1
	return n


## One line for the HUD on what is left to do.
func goal_text() -> String:
	if goal["type"] == "build":
		var need: Dictionary = goal["buildings"]
		var total := 0
		var done := 0
		for type in need:
			total += int(need[type])
			done += mini(count_active(type), int(need[type]))
		return "Ziel: %d Gebäude bauen (%d/%d fertig)" % [total, done, total]
	var total := combat.waves.size()
	return "Ziel: %d Wellen überstehen (%d/%d)" % [total, mini(combat.next_wave, total), total]
