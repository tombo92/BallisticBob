class_name Level
extends RefCounted
## One playable level, read from res://levels/level_<n>.json: the planet,
## start stock and buildings, which buildings the player may place, the goal
## and the wave timetable. Owns the Economy and Combat that run it.

const COUNT := 5
const OPEN := 0  ## the number of the open world (sim/endless.gd), which is no level of the story
const RAID_WARNING := 9.0  ## seconds from the last building to the Rauscher of a build level
const WARE_KEYS := {"log": Economy.Ware.LOG, "plank": Economy.Ware.PLANK, "stone": Economy.Ware.STONE,
		"water": Economy.Ware.WATER, "food": Economy.Ware.FOOD, "metal": Economy.Ware.METAL,
		"dried": Economy.Ware.DRIED}

var number := 0
var title := ""
var intro := ""
var allowed: Array = []
var start: Array = []  ## types that stand here from the first moment
var locked: Array = []  ## types that wait for their puzzle, see puzzles/puzzles.gd
var goal: Dictionary = {}
var after: Dictionary = {}  ## type -> types that have to be placed before it
var eco: Economy
var combat: Combat
var endless: Endless  ## the waves of the open world, null in a level
var power: Power
var needs: Needs
var ship: Shipwright  ## Bob's ship as a goal, null where it already stands
var natives := false  ## the glimmers here have never seen a machine, see world/folk.gd
var finds: Finds  ## ruins to be recovered, null where there are none
var army: Army  ## warriors and Fizzer camps on this planet, null where there are none
var raids: Raids  ## parties the camps send out, null where they stay at home
var skirmish: Skirmish  ## Glimmers and Fizzers who meet on the way
var conquest: Conquest  ## the war on the other planet, null where there is none
var guide := ""  ## which guide leads through the level: "", "first", "waves" or "conquest"
var reward := {}  ## {id, text}: what winning gives in every level from then on
var result := ""  ## "", "won" or "lost"
var par := 0.0  ## seconds for the time star; time is a bonus, never a way to lose
## What has been researched, for the machines at the building sites, the stages of buildings and the war engines;
## null: nothing asks for it.
var research: Variant = null:
	set(known):
		research = known
		eco.unknown = Workpieces.unknown(self, known) if known != null else {}
		eco.next_age = Practice.offered(self, known) if known != null else 0
		if army != null:
			army.kinds = Army.BASIC + engines.filter(func(id: String) -> bool: return known != null and id in known)
var engines: Array = []  ## war engines that fit this level, once they are researched
var frugal := 0  ## most buildings for the second star, 0: that star is about losses
var losses := 0  ## most buildings that may fall for the second star
var ideas: Array = []  ## ids of game/ideas.gd that work in this level, oldest first
var chosen := ""  ## the one of them that was chosen in this level
var council := {}  ## not empty: the council meets after the level is won
var meeting := {}  ## {id} of game/meetings.gd and when, like `council`
var crashed := false  ## Bob's ship lies in its own crater here
var answer := ""  ## what was answered there
var briefing: Array = []  ## picture cards of the intro: {icon, text}
## Long levels are told in chapters: {title, text, goal, waves, gift}. A
## chapter's goal may ask for "buildings", for one of "either", goods in the "store" (handed over
## when it ends), Fizzer "camps" razed and "forts" taken; its waves all have to
## be beaten.
var chapters: Array = []
var chapter := 0


static func path_for(n: int) -> String:
	return "res://game/open_world.json" if n == OPEN else "res://levels/level_%d.json" % n


## `perks` are the ids of rewards the player has won and of research of
## general use, see Progress.perks().
## `file` reads another one than level `n`'s own, for tests.
static func load_level(n: int, perks: Array = [], file := "") -> Level:
	var path := path_for(n) if file == "" else file
	var json: JSON = load(path)
	if json == null or not (json.data is Dictionary):
		push_error("Level: cannot read %s" % path)
		return null
	var lv := from_data(json.data)
	if "reach" in perks:
		lv.combat.more_reach = 1
	if "ink" in perks:
		lv.combat.punch *= 1.2
	if "folk" in perks:
		lv.eco.people.free += 2  # from the moon, beyond what the woods hold
	if "drone" in perks:
		lv.eco.build_speed *= Puzzles.BUILD_BONUS
	for id in perks:
		if Ideas.ALL.has(id):
			lv._follow(id)
		elif id in Meetings.LASTING:
			Meetings.apply(id, lv)
	return lv


static func from_data(data: Dictionary) -> Level:
	var lv := Level.new()
	lv.number = int(data["id"])
	lv.title = data["title"]
	lv.intro = data.get("intro", "")
	lv.allowed = data["allowed"]
	lv.start = data.get("start", [])
	lv.goal = data.get("goal", {})
	lv.guide = data.get("guide", "")
	lv.reward = data.get("reward", {})
	lv.council = data.get("council", {})
	lv.meeting = data.get("meeting", {})
	lv.after = data.get("after", {})
	lv.crashed = data.get("crashed", false)
	lv.natives = data.get("natives", false)
	lv.par = float(data["par"])
	lv.frugal = int(data.get("frugal", 0))
	lv.losses = int(data.get("losses", 0))
	lv.briefing = data.get("briefing", [])
	var pl: Dictionary = data["planet"]
	lv.eco = Economy.new(Planet.new(int(pl["frequency"]), int(pl["seed"])))
	var home := DemoLevel.capsule_site(lv.eco.planet)
	lv.eco.place_building("capsule", home, lv.eco.flag_for("capsule", home), true)
	if data.has("lake"):
		DemoLevel.add_lake(lv.eco.planet, home, int(data["lake"]))
	if data.has("vein") and not data["vein"] is Array:
		DemoLevel.add_vein(lv.eco.planet, home, int(data["vein"]))
	if data.has("landscape"):
		Landscape.apply(lv.eco.planet, home, data["landscape"])
	if data.get("vein") is Array:  # a place of its own, far from home
		lv.eco.planet.terrain[Landscape.place(lv.eco.planet, home, data["vein"])] = Planet.Terrain.VEIN
	for at: Array in data.get("rocks", []):
		DemoLevel.add_rocks(lv.eco.planet, Landscape.place(lv.eco.planet, home, at))
	if data.has("frost"):
		for at: Array in data["frost"].get("springs", []):
			DemoLevel.add_spring(lv.eco.planet, Landscape.place(lv.eco.planet, home, at))
		lv.eco.frost = Frost.new(lv.eco, data["frost"].get("sleepers", []))
	var stock: Dictionary = data.get("stock", {})
	for key in stock:
		lv.eco.capsule()["stock"][WARE_KEYS[key]] = int(stock[key])
	for type in data.get("start", []):
		var id := DemoLevel.place_near(lv.eco, type, home)
		if id != -1:
			_finish_now(lv.eco, id)
			if type == "stove":  # it has been burning for a while, and the next house wants its warmth
				lv.eco.buildings[id]["stock"][Economy.Ware.DRIED] = Economy.INPUT_BUFFER
				lv.eco.buildings[id]["wanted"][Economy.Ware.DRIED] = 0
				lv.eco.frost.tick()
	# What stood here before has been walked to for a while.
	for road in lv.eco.roads:
		road["wear"] = Roadworks.WEAR[1]
	lv.needs = Needs.new(lv.eco)
	if data.has("border"):
		lv.eco.border = Territory.new(lv.eco, int(data["border"]))
	lv.eco.people = People.new(lv.eco, int(data["people"]), int(data.get("cap", 20)))
	if data.has("crew"):
		lv.eco.people.staff(data["crew"])
	if data.has("warriors"):
		lv.eco.garrison = Garrison.new(lv.eco, int(data["warriors"]))
	if data.has("ship"):
		var steps := []
		for step: Dictionary in data["ship"]:
			var need := {}
			for key in step:
				need[WARE_KEYS[key]] = int(step[key])
			steps.append(need)
		lv.ship = Shipwright.new(lv.eco, steps)
		lv.ship.allowed = false
	# What the village can do already nobody has to be shown.
	if not lv.natives:
		for type in Economy.TYPES:
			lv.eco.known[type] = 1
	lv.combat = Combat.new(lv.eco, data.get("waves", []))
	if data.has("endless"):
		lv.endless = Endless.new(lv.combat, data["endless"])
	if data.has("foe"):
		lv.conquest = Conquest.new(lv.eco, lv.combat, data["foe"])
	if data.has("camps"):
		lv.army = Army.new(lv.eco, lv.combat, data["camps"])
		for i in data["camps"].size():
			if data["camps"][i].get("ore", false):
				DemoLevel.add_ore(lv.eco.planet, lv.army.camps[i]["tile"], home)
		lv.eco.army = lv.army
		lv.engines = data.get("engines", [])
		if data.get("captain", false):
			lv.army.captain = Captain.new(lv.eco)
		if lv.army.camps.any(func(c: Dictionary) -> bool: return c.has("ink")):
			lv.eco.ink = Inkfolk.new(lv.eco, lv.army, lv.combat)
		if data.has("raids"):
			lv.raids = Raids.new(lv.army, lv.combat, float(data["raids"]))
		if lv.eco.frost != null:
			lv.eco.frost.army = lv.army
			lv.eco.frost.tick()
	if data.has("finds"):
		lv.finds = Finds.new(lv.eco, data["finds"])
	lv.skirmish = Skirmish.new(lv.combat, lv.army)
	lv.power = Power.new(lv.eco, lv.conquest)
	lv.chapters = data.get("chapters", [])
	if not lv.chapters.is_empty():
		lv.goal = {"type": "chapters"}
		lv._open_chapter(0)
	if lv.army != null or not lv.combat.waves.is_empty():
		lv.eco.blight = Blight.new(lv.eco, lv.combat, lv.army)
	if lv.eco.border != null:
		lv.eco.sight = Sight.new(lv.eco)
		lv.eco.patrols = Patrols.new(lv.eco)
		lv.eco.sight.tick()
	return lv


static func _finish_now(eco: Economy, id: int) -> void:
	var b: Dictionary = eco.buildings[id]
	b["state"] = Economy.State.ACTIVE
	b["progress"] = 1.0
	b["builder_here"] = true
	b["skill"] = 1.0
	for w in Economy.Ware.values():
		b["wanted"][w] = 0
	eco._finish(b)
	for w in eco.builders.duplicate():
		if w["building"] == id:
			eco.builders.erase(w)


## Starts chapter `i`: what it brings, and its waves counted from now.
func _open_chapter(i: int) -> void:
	chapter = i
	var now: Dictionary = chapters[i]
	for w: Dictionary in now.get("waves", []):
		combat.waves.append({"at": eco.time + float(w["at"]), "count": int(w["count"]) + combat.grudge,
			"heavy": int(w.get("heavy", 0)), "towers": bool(w.get("towers", false))})
	# Calling waves early would skip most of a long level, but the last chapter
	# is the player's: whoever is strong enough need not wait for the clock.
	combat.calls = i == chapters.size() - 1
	combat.scouting = now.get("scouts", combat.scouting)
	if raids != null and now.has("raid"):
		raids.grow(int(now["raid"]["count"]), int(now["raid"].get("heavy", 0)))
	var gift: Dictionary = now.get("gift", {})
	for key: String in gift:
		if key == "warriors":
			for _i in int(gift[key]):
				eco.garrison.enlist(0)
			continue
		eco.capsule()["stock"][WARE_KEYS[key]] += int(gift[key])
	if conquest != null:
		# Towers fall only as far as the story has come.
		var limit := 0
		for c in i + 1:
			limit = maxi(limit, int(chapters[c]["goal"].get("forts", 0)))
		conquest.limit = limit


func _end_chapter() -> void:
	var store: Dictionary = chapters[chapter]["goal"].get("store", {})
	for key: String in store:
		eco.capsule()["stock"][WARE_KEYS[key]] -= int(store[key])
	if chapter + 1 < chapters.size():
		_open_chapter(chapter + 1)
	else:
		result = "won"


## What waits for a decision: "council" (choose one of Ideas.offers), "meeting"
## (answer one of Meetings.answers) or "".
func decision() -> String:
	if result != "":
		# The council meets once the level is won and never interrupts it.
		return "council" if result == "won" and chosen == "" and not council.is_empty() else ""
	return "meeting" if answer == "" and _is_time(meeting) else ""


func _is_time(when: Dictionary) -> bool:
	if when.is_empty():
		return false
	if when.has("built"):
		return count_active(when["built"]) > 0
	if when.has("waves"):
		return combat.waves_beaten() >= int(when["waves"])
	return conquest.captured() >= int(when["forts"])


## The player follows an idea of this level, or answers its meeting.
func choose(id: String) -> void:
	if chosen == "" and id in Ideas.offers(number):
		chosen = id
		_follow(id)
	elif answer == "" and id in Meetings.answers(meeting.get("id", "")):
		answer = id
		Meetings.apply(id, self)


func _follow(id: String) -> void:
	ideas.append(id)
	Ideas.apply(id, self)


## The way the village follows, for its looks.
func way() -> String:
	return Ideas.main_way(ideas)


func tick() -> void:
	if result != "":
		return
	eco.tick()
	if eco.frost != null:
		eco.frost.tick()
	power.tick()
	needs.tick()
	if ship != null:
		ship.allowed = ship.done > 0 or _built_enough()
		ship.tick()
	if endless != null:
		endless.tick()
	combat.tick()
	skirmish.tick()
	if raids != null:
		raids.tick()
	if finds != null:
		finds.tick()
	if army != null:
		army.tick()
	if eco.ink != null:
		eco.ink.tick()
	if eco.garrison != null:
		eco.garrison.tick()
	if eco.blight != null:
		eco.blight.tick()
	if eco.sight != null:
		eco.patrols.tick()
		eco.sight.tick()
	eco.pathways.tick()
	if conquest != null:
		conquest.tick()
	_check_result()


func advance(seconds: float) -> void:
	for _i in roundi(seconds / Economy.TICK):
		tick()


func _check_result() -> void:
	if eco.lost:
		result = "lost"
	elif goal["type"] == "chapters":
		if Chapters.tasks(self).is_empty():
			_end_chapter()
	elif (goal["type"] == "build" and _built_enough()) or (goal["type"] == "ship" and ship.is_whole()):
		if raid() == 0 or (not combat.waves.is_empty() and combat.waves_done()):
			result = "won"
		elif combat.waves.is_empty():
			combat.waves.append({"at": eco.time + RAID_WARNING, "count": raid(), "heavy": 0})
	elif goal["type"] == "conquer" and conquest.won():
		result = "won"
	elif goal["type"] == "survive" and combat.waves_done() and (army == null or army.camps_left() == 0):
		result = "won"


## How many Rauscher come once a build goal stands, as a first test.
func raid() -> int:
	return int(goal.get("raid", 0))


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


## The three stars as {text, earned}: finished, one for playing well, one for
## being quick. Meant for the result card, but true at any time.
func stars() -> Array[Dictionary]:
	var won := result == "won"
	var lost_text := Lang.t("No building lost") if losses == 0 else Lang.t("At most %d lost") % losses
	var tidy := {"text": lost_text, "earned": won and eco.fallen <= losses}
	if frugal > 0:
		tidy = {"text": Lang.t("At most %d buildings built") % frugal, "earned": won and eco.buildings.size() - 1 <= frugal}
	return [
		{"text": Lang.t("Goal reached"), "earned": won},
		tidy,
		{"text": Lang.t("Done in under %s") % Names.clock(par), "earned": won and eco.time <= par},
	]


func star_count() -> int:
	return stars().filter(func(s: Dictionary) -> bool: return s["earned"]).size()


## True when the build goal cannot be reached any more because material is
## gone for good. Counts generously (everything on the way and every refund),
## so it never says so while there is still a way out.
func is_stuck() -> bool:
	if result != "" or not goal["type"] in ["build", "ship"]:
		return false
	var have := {}
	for w in Economy.Ware.values():
		have[w] = eco.stored(w)
	for id in eco.wares:
		have[eco.wares[id]["type"]] += 1
	var standing := {}
	for b in eco.buildings:
		if b["state"] == Economy.State.DESTROYED or b["id"] == eco.capsule_id:
			continue
		if b["state"] == Economy.State.ACTIVE:
			standing[b["type"]] = true
		# What lies on a site is built in, and so counts in full.
		var back: Dictionary = b["delivered"] if b["state"] == Economy.State.CONSTRUCTION else Upkeep.refund(b)
		for w in back:
			have[w] += back[w]
	var need := {Economy.Ware.PLANK: 0, Economy.Ware.STONE: 0}
	for type in goal["buildings"]:
		var open := int(goal["buildings"][type]) - count_active(type)
		for w in Economy.TYPES[type]["cost"]:
			need[w] += maxi(open, 0) * int(Economy.TYPES[type]["cost"][w])
	if ship != null:
		for i in range(ship.done + int(ship.working), ship.steps.size()):
			for w in need:
				need[w] += ship.steps[i].get(w, 0)
	var planks: int = have[Economy.Ware.PLANK]
	var stones: int = have[Economy.Ware.STONE]
	# A producer that works or can still be paid for ends the shortage.
	var more_stone := standing.has("quarry") or planks >= 2
	var chain := 0
	for type in Economy.PLANK_CHAIN:
		chain += 0 if standing.has(type) else 2
	var more_planks := planks >= chain and (standing.has("sawmill") or stones >= 2 or more_stone)
	return (planks < need[Economy.Ware.PLANK] and not more_planks) \
			or (stones < need[Economy.Ware.STONE] and not more_stone)


## True when there is nothing useful left to do but wait: everything the goal
## asks for is placed. The interface then offers to run faster.
func only_waiting() -> bool:
	if result != "" or not goal["type"] in ["build", "ship"] or (ship != null and ship.problem() == ""):
		return false
	for type in goal["buildings"]:
		if count_placed(type) < int(goal["buildings"][type]):
			return false
	return true


func count_placed(type: String) -> int:
	var n := 0
	for b in eco.buildings:
		if b["type"] == type and b["state"] != Economy.State.DESTROYED:
			n += 1
	return n


## Why the player cannot build `type` on `tile`, or "": the ground
## (Economy.site_problem) and the order this level asks for.
func build_problem(type: String, tile: int) -> String:
	var early := order_problem(type)
	return early if early != "" else eco.site_problem(type, tile)


## What has to stand before `type` may be built, as a problem, or "". Its
## puzzle comes first.
func order_problem(type: String) -> String:
	if type in locked:
		return "needs research"
	for before in after.get(type, []):
		if count_placed(before) == 0:
			return "needs %s first" % before
	return ""


## Goal progress as [done, total].
func progress() -> Array[int]:
	if endless != null:
		return [combat.waves_beaten(), endless.reached()]
	if goal["type"] == "chapters":
		return [chapters.size() if result == "won" else chapter, chapters.size()]
	if goal["type"] == "conquer":
		return [conquest.captured(), conquest.forts.size()]
	if goal["type"] == "ship":
		return [ship.done, ship.steps.size()]
	if goal["type"] != "build":
		var razed := 0 if army == null else army.goal_camps - army.camps_left()
		var all := 0 if army == null else army.goal_camps
		return [combat.waves_beaten() + razed, combat.waves.size() + all]
	var done := 0
	var total := 0
	for type in goal["buildings"]:
		total += int(goal["buildings"][type])
		done += mini(count_active(type), int(goal["buildings"][type]))
	if raid() > 0:
		total += 1
		done += int(not combat.waves.is_empty() and combat.waves_done())
	return [done, total]


## One line on what is left to do.
func goal_text() -> String:
	var p := progress()
	if goal["type"] == "chapters":
		return Lang.t("%d of %d chapters done") % p
	if goal["type"] == "build":
		return Lang.t("%d of %d tasks done") % p if raid() > 0 else Lang.t("%d of %d buildings finished") % p
	if goal["type"] == "ship":
		return Lang.t("%d of %d steps on the ship done") % p
	if goal["type"] == "conquer":
		return Lang.t("%d of %d towers captured") % p
	if army != null:
		return Lang.t("%d of %d waves and camps beaten") % p
	return Lang.t("%d of %d waves beaten") % p
