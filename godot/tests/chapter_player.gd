class_name ChapterPlayer
extends RefCounted
## Plays a level in chapters the way a sensible player would, one decision a
## second: what tests use to see that it can be won and how long that takes.

const EVERY := 5  ## seconds between two new buildings

var level: Level
var log := PackedStringArray()  ## when each chapter ended
var _guide: Tutorial
var _posts: WaveGuide
var _second := 0


func _init(lv: Level) -> void:
	level = lv
	_guide = Tutorial.new(lv) if lv.eco.frost == null else FrostGuide.new(lv)
	_posts = WaveGuide.new(lv)


func play(limit := 3600) -> void:
	var chapter := 0
	while _second < limit and level.result == "":
		_second += 1
		_decide()
		level.advance(1.0)
		if level.chapter != chapter or level.result != "":
			chapter = level.chapter
			log.append("%s (%d lost, %d posts)" % [Names.clock(level.eco.time), level.eco.fallen,
				level.count_active("outpost")])


func _decide() -> void:
	if level.decision() != "":
		level.choose(Ideas.offers(level.number)[0] if level.decision() == "council"
				else Meetings.ALL[level.meeting["id"]]["answers"].keys()[0])
	for b in level.eco.buildings:
		if b["state"] != Economy.State.ACTIVE:
			continue
		Upkeep.repair(level.eco, b)
		if b["type"] == "reactor":
			b["use"] = "cannons"
		elif b["type"] == "outpost":
			# What metal is left over makes better warriors.
			if level.eco.garrison != null:
				level.eco.garrison.set_promoting(b, not _saving() and level.eco.stored(Economy.Ware.METAL) >= Forge.COST + 4)
			if level.eco.stored(Economy.Ware.METAL) >= Forge.COST + 3 and b["fitting"] == "" and not _saving():
				Forge.fit(level.eco, b, "twin" if b["id"] % 2 == 0 else "plate")
		elif b["type"] == "barracks":
			_drill(b)
	var people := level.eco.people
	if people.free < 4 and level.eco.stored(Economy.Ware.FOOD) >= 6 and level.eco.stored(Economy.Ware.WATER) >= 4:
		people.feast()
	if people.free == 0 and people.cap == 0 and people.crew.get("carrier", 0) > 12:
		Crew.assign(level.eco, "carrier", -1)  # nobody else is left on this planet
	if _second % EVERY == 0:
		_build()
	if _second % 40 == 0:
		_defend()
	if _second % 30 == 0 and level.finds != null:
		_explore()
	if level.army != null:
		_attack()
	if level.conquest != null:
		_war()


## A post right where Fizzers have got through.
func _defend() -> void:
	# The ship first: without it the level is lost.
	var home: int = level.eco.capsule()["tile"]
	var close := level.eco.planet.tiles_within(home, 4)
	if level.combat.enemies.any(func(e: Dictionary) -> bool: return e["tile"] in close) \
			and DemoLevel.place_near(level.eco, "outpost", home) != -1:
		return
	for e in level.combat.enemies:
		if e["target"] != -1 and level.count_placed("outpost") < 16 \
				and level.eco.buildings[e["target"]]["state"] == Economy.State.ACTIVE:
			DemoLevel.place_near(level.eco, "outpost", e["tile"])
			return


func _foes_near(tile: int) -> bool:
	var near := level.eco.planet.tiles_within(tile, 2)
	return level.combat.enemies.any(func(e: Dictionary) -> bool: return e["tile"] == tile or e["tile"] in near)


## A post near the next ruin, so that the border reaches it.
func _explore() -> void:
	if level.chapter == 0 or level.count_placed("outpost") >= 24:
		return
	for spot in level.finds.spots:
		if not spot["found"]:
			DemoLevel.place_near(level.eco, "outpost", spot["tile"])
			return


func people_full() -> bool:
	var people := level.eco.people
	# A ship takes three at once.
	var crew := 3 if level.conquest != null else 1
	if level.eco.frost != null and level.chapter > 0:
		# Warm ground is short: the houses for those out of the ice come before it is all taken.
		return people.count() >= people.room() and level.count_placed("house") < 7 \
				and level.count_placed("house") == level.count_active("house")
	return people.free < crew and people.count() >= people.room() and level.count_placed("house") < 8 \
			and level.count_placed("house") == level.count_active("house") \
			and (crew > 1 or level.eco.buildings.any(People.needs_somebody) or _recruiting())


## A barracks that waits for a glimmer to drill.
func _recruiting() -> bool:
	return level.eco.garrison != null and level.count_active("barracks") > 0


func _dry(b: Dictionary, type := "quarry") -> bool:
	return b["type"] == type and b["state"] == Economy.State.ACTIVE and Land.next_to_clear(level.eco, b) == -1


## What the chapter asks for first, then what keeps the village alive.
func _build() -> void:
	var wanted := {"woodcutter": 2, "dryer": 2, "quarry": 2, "sawmill": 2, "hunter": 1, "farm": 3, "well": 3,
		"grower": 1 + int(level.eco.buildings.any(_dry.bind("woodcutter")))}
	if level.chapter > 0:
		wanted["mine"] = 1
		wanted["smelter"] = 1
	if level.army != null and level.chapter >= (2 if level.eco.garrison == null else 1):
		wanted["barracks"] = 2
	var asked: Dictionary = level.chapters[level.chapter]["goal"].get("buildings", {})
	if level.eco.frost != null:
		wanted["stove"] = _fires()
		wanted["barracks"] = level.chapter
		if level.chapter > 0:  # every fire eats stalks that would make planks
			wanted.merge({"woodcutter": 3, "dryer": 2 + level.chapter}, true)
		wanted["heatwell"] = 1 if level.chapter < 2 else 3
	# Watch posts first, as the guide says.
	var most := 13 if level.eco.frost == null else 3 + 2 * level.chapter + int(_shut_out()) + _further()
	wanted["outpost"] = mini(2 + int(level.eco.time / 110.0), most)
	var order: Array = ["outpost"] + asked.keys() + wanted.keys()
	# Without planks nothing is ever built again: that chain comes first.
	if level.eco.frost != null:
		order.insert(1, "stove")
	for type: String in ["sawmill", "dryer", "woodcutter"]:
		if level.count_placed(type) == 0:
			order.push_front(type)
	if _guide is FrostGuide and level.chapter > 0 and (_guide as FrostGuide).crossing() != -1:
		order.push_front("bridge")
		wanted["bridge"] = 1
	if level.eco.frost != null and level.chapter > 1 and level.count_placed("barracks") == 0:
		order.push_front("barracks")  # before a stove takes the place that was cleared for it
	if people_full():
		wanted["house"] = level.count_placed("house") + 1
		order.insert(1 + asked.size(), "house")
	for type: String in order:
		var need := maxi(int(asked.get(type, 0)), int(wanted.get(type, 0)))
		# A quarry or a mine that has nothing left to break does not count: build another.
		var have: int = level.count_placed(type)
		if type in ["quarry", "mine"]:
			have -= level.eco.buildings.filter(_dry.bind(type)).size()
		if have < need and asked.has(type) and _guide is FrostGuide and _enough(Economy.TYPES["stove"]["cost"]):
			if _guide.suggest(type) == -1 and _make_room(_guide, type):
				return
		var pressing: bool = have < need and (type == "house" or type == "barracks" and have == 0)
		if pressing and level.chapter > 1 and _guide is FrostGuide and _guide.suggest(type) == -1 \
				and _enough(Economy.TYPES["stove"]["cost"]) and _make_room(_guide, type):
			return
		if have >= need or not type in level.allowed or level.order_problem(type) != "":
			continue
		if not _enough(Economy.TYPES[type]["cost"]):
			continue
		var tile := _posts.best_post() if type == "outpost" and not _shut_out() and _further() == 0 else _guide.suggest(type)
		# A site right beside Fizzers is torn down before it stands.
		if tile != -1 and not _foes_near(tile) and level.eco.build_with_road(type, tile) == "":
			return


## What a player does who finds no place for what the chapter asks for: a fire,
## a post further out, or one house less.
func _make_room(guide: FrostGuide, type: String) -> bool:
	if level.eco.buildings.any(func(b: Dictionary) -> bool: return b["state"] == Economy.State.CONSTRUCTION):
		return true  # first see what that brings
	var fire := guide.make_room(type)
	if fire != -1:
		return level.eco.build_with_road("stove", fire) == ""
	var post := guide.suggest("outpost")
	if post != -1 and level.count_placed("outpost") < 12:
		return level.eco.build_with_road("outpost", post) == ""
	for spare: String in ["farm", "quarry", "well", "house"]:
		if level.count_active(spare) > 1:
			for b in level.eco.buildings:
				if b["type"] == spare and b["state"] == Economy.State.ACTIVE:
					Upkeep.demolish(level.eco, b)
					return true
	return false


## More posts on the moon once no stove fits inside the border any more.
func _further() -> int:
	if level.eco.frost == null or level.chapter < 2 or _guide.suggest("stove") != -1:
		return 0
	return mini(level.count_active("outpost"), 6)


func _enough(cost: Dictionary) -> bool:
	return cost.keys().all(func(w: int) -> bool: return level.eco.stored(w) >= cost[w])


## The next group in the ice lies beyond the border.
func _shut_out() -> bool:
	return _guide is FrostGuide and (_guide as FrostGuide).beyond() != -1


## One more stove once those that stand have fuel, until nobody is left in the ice.
func _fires() -> int:
	var placed := level.count_placed("stove")
	var all_burn := level.eco.buildings.all(func(b: Dictionary) -> bool:
		return b["type"] != "stove" or b["state"] == Economy.State.DESTROYED or b["timer"] > 0.0)
	var most := mini(12 if level.chapter < 2 else 24, 2 + int(level.eco.time / 60.0))
	return placed + int(all_burn and placed < most and (placed < 3 or not _shut_out()))


## The attacks are over and the chapter still wants metal: it all goes into the store.
func _saving() -> bool:
	return level.combat.waves_done() and level.chapters[level.chapter]["goal"].get("store", {}).has("metal")


func _drill(b: Dictionary) -> void:
	var garrison := level.eco.garrison
	if _saving() and garrison != null and not garrison.home.is_empty():
		b["drill"] = ""
		return
	if garrison != null and garrison.home.size() < 3 \
			and (b["id"] % 2 == 0 or level.chapter < 2 or level.eco.frost != null):
		b["drill"] = "guard"
		return
	var camp := _camp()
	if camp.is_empty() or level.chapter < 2:
		b["drill"] = ""
		return
	# The kind that beats the guard it will meet, by turns.
	var guard: String = camp["guards"][b["id"] % camp["guards"].size()]["kind"]
	b["drill"] = level.army.weakness(guard)
	if b["drill"] == "":
		b["drill"] = "sword"


## A tower the Fizzers have taken first, then the camps.
func _camp() -> Dictionary:
	if level.army == null:
		return {}
	for camp in level.army.camps:
		if camp.get("stolen", false) and level.army.send_problem(camp["id"]) == "":
			return camp
	return level.army.next_camp()


## A bridge to the camp behind the river, and before it a post that holds the bank.
func _cross(tile: int) -> void:
	if level.count_placed("bridge") > level.eco.bridged.size():
		return
	if level.eco.build_with_road("bridge", tile) == "outside border" and level.count_placed("outpost") < 20:
		DemoLevel.place_near(level.eco, "outpost", tile)


func _attack() -> void:
	var camp := _camp()
	if not camp.is_empty() and level.army.fords.to(camp["tile"]) != -1:
		if _second % 20 == 0:
			_cross(level.army.fords.to(camp["tile"]))
		return
	var captain := level.army.captain
	if captain != null and captain.order == "" and level.army.squads.any(func(s: Dictionary) -> bool:
			return s["id"] == captain.squad and s["fighting"]):
		captain.command("storm")
	if not camp.is_empty() and level.army.squads.is_empty() and level.army.at_home() >= camp["guards"].size() + 3:
		level.army.send(camp["id"], level.army.pool.duplicate())


func _war() -> void:
	var war := level.conquest
	var next := war.next_fort()
	if next == -1:
		return
	war.aim(next)
	var need: int = war.forts[next]["guards"].size() + 2
	if war.landing_problem(next) == "" and war.force_for(next) >= need and war.on_the_way(next) == 0:
		war.land(next)
