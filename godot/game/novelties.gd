class_name Novelties
extends RefCounted
## What is new in the game, each introduced once in a sentence or two as soon as
## it matters. Everything a level brings that no level before it had belongs in
## here, unless the guide of level 1 shows it: tests/test_novelties.gd asks for
## every building.

const AT_ONCE := 3  ## most of them on one card
const ARMOUR_AHEAD := 45.0  ## seconds before armoured Fizzers land

## `level` is where it is new. It comes up with the card of `chapter`, or on a
## card of its own once `when` holds, see _has_come(). An id that is a building
## type is no news any more once one has been placed; `also` names the types
## that are introduced along with it.
const ALL: Array[Dictionary] = [
	{"id": "fog", "level": 1, "when": "post", "icon": "map", "title": "Fog and patrols",
		"text": "Watch posts push the fog back. Or tap the fog and send a warrior to look round."},
	{"id": "grower", "level": 1, "when": "felled", "icon": "grower", "title": "Mushroom Gardener",
		"text": "Felled woods hardly grow back. If yours run out, a gardener plants new mushrooms."},
	{"id": "lab", "level": 1, "when": "practised", "icon": "lab", "title": "Researchers' Hut",
		"text": "Your Glimmers have had enough practice. Here they build a masterpiece, and every house may grow."},

	{"id": "farm", "level": 2, "chapter": 0, "icon": "farm", "title": "Garden",
		"text": "Needs water and feeds you for good. A lodge is quicker, but only while there are animals."},
	{"id": "bridge", "level": 2, "chapter": 0, "icon": "bridge", "title": "Rivers and bridges",
		"text": "Rivers stop everyone. A bridge opens the far bank, for Fizzers too."},
	{"id": "wall", "level": 2, "chapter": 0, "icon": "wall", "title": "Crater Wall",
		"text": "Holds Fizzers up while your watch posts shoot."},
	{"id": "mine", "level": 2, "chapter": 1, "icon": "metal", "title": "Ore and metal", "also": ["smelter"],
		"text": "A mine digs ore, a smelter beside it makes metal. Posts and warriors get stronger with it."},
	{"id": "raiders", "level": 2, "chapter": 1, "icon": "foe", "title": "Raiders",
		"text": "Camps send parties to take your watch posts. Three warriors inside hold one."},
	{"id": "ruins", "level": 2, "chapter": 1, "icon": "capsule", "title": "Ruins",
		"text": "Widen your border over a ruin and what lies there is yours."},
	{"id": "armour", "level": 2, "when": "armour", "icon": "shield", "title": "Armoured Fizzers",
		"text": "Most shots bounce off them. Tap a watch post and fit it with metal."},
	{"id": "barracks", "level": 2, "chapter": 2, "icon": "barracks", "title": "Barracks",
		"text": "Drills swordfighters and archers who go out and attack."},
	{"id": "camps", "level": 2, "chapter": 2, "icon": "tower", "title": "Fizzer camps",
		"text": "Find them in the fog, tap one and send a squad. Its tower is yours then."},
	{"id": "nest", "level": 2, "when": "nest", "icon": "wave", "title": "Fizzer nest",
		"text": "It grew where a watch post was lost and adds to every attack. Drive them off and clean the spot."},

	{"id": "cannon", "level": 3, "chapter": 0, "icon": "cannon", "title": "Cannon",
		"text": "Shoots stones at the other planet and breaks the shields there."},
	{"id": "shipyard", "level": 3, "chapter": 0, "icon": "shipyard", "title": "Shipyard",
		"text": "Builds landing ships out of planks. They carry your Glimmers across."},
	{"id": "forts", "level": 3, "chapter": 1, "icon": "keep", "title": "Towers over there",
		"text": "Once its shield is gone, tap the tower and land. Every one you take weakens the attacks."},
	{"id": "pit", "level": 3, "chapter": 2, "icon": "pit", "title": "Uranium Mine",
		"text": "Digs at the glowing rock, as soon as your border reaches it."},
	{"id": "enricher", "level": 3, "chapter": 2, "icon": "enricher", "title": "Centrifuge",
		"text": "Turns uranium into fuel rods."},
	{"id": "reactor", "level": 3, "chapter": 2, "icon": "reactor", "title": "Reactor",
		"text": "Powers cannons or the village. If it falls it blows up, so keep it safe."},

	{"id": "stove", "level": 4, "chapter": 0, "icon": "stove", "title": "Mushroom Stove",
		"text": "Warms three tiles around it, as long as it gets dried stalks."},
	{"id": "ice", "level": 4, "chapter": 0, "icon": "path", "title": "Frozen ground",
		"text": "Only watch posts stand out there, and stoves at its edge. Everything else needs warm ground."},
	{"id": "heatwell", "level": 4, "chapter": 1, "icon": "heatwell", "title": "Heat Well",
		"text": "Stands on a hot spring, warms four tiles and needs no fuel."},
	{"id": "sleepers", "level": 4, "chapter": 1, "icon": "glimmer", "title": "Glimmers in the ice",
		"text": "Warm the ground they sit in, and they join you."},
	{"id": "cold", "level": 4, "chapter": 2, "icon": "tower", "title": "Cold towers",
		"text": "No fire burns beside them. Take one, and it gives warmth."},
	{"id": "captain", "level": 4, "chapter": 2, "icon": "shield", "title": "The captain",
		"text": "Goes along with one squad. Storm is fast and hard, hold is slow and safe."},

	{"id": "mood", "level": 5, "chapter": 0, "icon": "glimmer", "title": "The Inkcaps",
		"text": "Felling mushrooms angers them, planting calms them. The sign at the top shows their mood."},
	{"id": "robbers", "level": 5, "chapter": 0, "icon": "road", "title": "Robbers",
		"text": "Wary Inkcaps take wares from roads that no watch post sees."},
	{"id": "pact", "level": 5, "chapter": 2, "icon": "heart", "title": "Gifts and a pact",
		"text": "Tap their Great Hall. Two gifts open the way to the ore. A pact wants five, new mushrooms and calm."},
]


## What `level` has to introduce right now to somebody who knows `seen`.
static func due(level: Level, seen: Array) -> Array:
	return ALL.filter(func(n: Dictionary) -> bool:
		return n["level"] == level.number and not n["id"] in seen and level.count_placed(n["id"]) == 0 \
				and _has_come(level, n)).slice(0, AT_ONCE)


static func _has_come(level: Level, novelty: Dictionary) -> bool:
	if novelty.has("chapter"):
		return level.chapter == novelty["chapter"]
	var out := false
	match novelty["when"]:
		"post":
			out = level.count_active("outpost") > 0
		"felled":
			out = level.eco.cleared.keys().any(func(t: int) -> bool:
				return level.eco.planet.terrain[t] == Planet.Terrain.FOREST)
		"practised":
			out = Practice.is_enough(level.eco)
		"armour":
			var ahead := level.combat.time_to_next_wave()
			out = ahead >= 0.0 and ahead < ARMOUR_AHEAD and level.combat.heavies(level.combat.next_wave) > 0
		"nest":
			out = not level.eco.blight.nests().is_empty()
	return out
