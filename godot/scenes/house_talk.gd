class_name HouseTalk
extends RefCounted
## Lines of the side panel on houses and ground that need more than a word.


## Why `b` does nothing: the cold, or nobody is there.
static func rest(eco: Economy, b: Dictionary) -> String:
	if warmth(eco, b) != "":
		return warmth(eco, b)
	if b["type"] == "outpost" and eco.garrison != null:
		return Lang.t("No warrior inside. Until one comes the post does nothing")
	return lesson(b)


## Nobody works here yet, or somebody is still learning how.
static func lesson(b: Dictionary) -> String:
	if b["type"] == "outpost":
		if b["skill"] < 0.0:
			return Lang.t("Empty: a warrior needs a free Glimmer and a portion of food")
		return Lang.t("A Glimmer is training as a warrior. Until then the post does nothing")
	if b["skill"] < 0.0:
		return Lang.t("Waiting for a free Glimmer. New ones come when there is enough water and food")
	return Lang.t("A Glimmer is learning this job: ") + Lang.t(People.JOBS[b["type"]])


## That there is nothing left to fetch around `b`, or "".
static func used_up(eco: Economy, b: Dictionary) -> String:
	if b["type"] == "hunter" and Land.game_near(eco, b) == -1:
		return Lang.t("No animals left: hunted out, or the woods are felled")
	if b["type"] in ["quarry", "mine"] and Land.next_to_clear(eco, b) == -1:
		return Lang.t("No rock left nearby: work has stopped. Tear it down and build where there is more")
	if b["type"] == "woodcutter" and Land.next_to_clear(eco, b) == -1:
		return Lang.t("No mushrooms left nearby. A gardener can plant new ones")
	return ""


## The notice when `b` has run out of things to fetch.
static func stopped(level: Level, b: Dictionary) -> String:
	if b["type"] == "woodcutter" and "grower" in level.allowed:
		return Lang.t("A cutter has no mushrooms left. A gardener can plant new ones")
	return Lang.t("%s: nothing left nearby, work has stopped") % Lang.t(Names.BUILDINGS[b["type"]])


## Whether the house is too cold, and how long a stove still keeps the frost away; or "".
static func warmth(eco: Economy, b: Dictionary) -> String:
	if eco.frost == null or b["state"] != Economy.State.ACTIVE:
		return ""
	if b["type"] == "stove":
		var left := Frost.freezes_in(b)
		if left < 0.0:
			return Lang.t("Burning. Fuel in reserve: %d") % b["stock"][Economy.Ware.DRIED]
		if left == 0.0:
			return Lang.t("Cold: it waits for dried stalks")
		return Lang.t("Out of fuel! The ground freezes in %s") % Names.clock(left)
	if eco.frost.warm(b["tile"]) or b["type"] in ["outpost", "grower"]:
		return ""
	return Lang.t("Too cold to work. A stove close by has to burn")


## What can be done with ground where nothing can be built.
static func ground(eco: Economy, tile: int) -> String:
	var kind := eco.planet.terrain[tile]
	if eco.frost != null:
		var icy := _icy_ground(eco, tile)
		if icy != "":
			return icy
	if kind == Planet.Terrain.FOREST:
		return Lang.t("A mushroom cutter nearby clears this in time. Then you can build here.")
	if eco.planet.ore.has(tile):
		return Lang.t("Rock full of ore. An ore mine close by digs it, and it never runs out.")
	if kind == Planet.Terrain.ROCK:
		return Lang.t("A quarry or mine nearby clears this in time. Then you can build here.")
	return Lang.t("Nothing can be built here. Tap a meadow.")


## The same where there is ice.
static func _icy_ground(eco: Economy, tile: int) -> String:
	var asleep := eco.frost.asleep_at(tile)
	if not asleep.is_empty():
		return Lang.t("%d Glimmers sit in the ice. Bring warmth here and they join you.") % asleep["count"]
	if eco.planet.frozen.has(tile):
		return Lang.t("Frozen water. Fizzers walk over it. Where it is warm it thaws and stops them.")
	if eco.frost.cursed(tile):
		return Lang.t("A cold tower freezes this ground, and no fire helps. Take the tower and it warms the land.")
	if eco.planet.terrain[tile] == Planet.Terrain.SPRING:
		return Lang.t("Hot water from the deep. A heat well on it warms the ground without fuel.")
	return ""


## What neighbours give or take, in one line.
static func gains(list: Array[Dictionary]) -> String:
	var parts := []
	for n in list:
		var part := "%s %+d%%" % [Lang.t(Names.BUILDINGS[n["type"]]), roundi(n["gain"] * 100.0)]
		if not part in parts:
			parts.append(part)
	return ", ".join(parts)


## What a workshop turns into what, and how often on average ground.
static func rate(t: String) -> String:
	var spec: Dictionary = Economy.TYPES[t]
	if spec["output"] == -1:
		return ""
	var out := "%s %d/min" % [Lang.t(Names.WARES[spec["output"]]), roundi(60.0 / spec["cycle"])]
	return out if spec["input"] == -1 else "%s › %s" % [Lang.t(Names.WARES[spec["input"]]), out]
