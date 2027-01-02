class_name Names
extends RefCounted
## Names shown in the game (German ones: game/german.json). Code and saves
## use the ids.

const KINDS := {
	"sword": "Swordfighters", "archer": "Archers", "ram": "Battering rams", "catapult": "Catapults",
	"guard": "Guards", "shield": "Shields", "thrower": "Throwers", "hopper": "Hoppers",
}
## The same three, as the Inkcaps fight.
const INK_KINDS := {"shield": "Cap bearers", "thrower": "Ink throwers", "hopper": "Robbers"}
const BUILDINGS := {
	"capsule": "Bob's Ship",
	"woodcutter": "Mushroom Cutter",
	"grower": "Mushroom Gardener",
	"dryer": "Drying Racks",
	"sawmill": "Sawmill",
	"quarry": "Quarry",
	"well": "Water Pump",
	"hunter": "Hunting Lodge",
	"farm": "Garden",
	"mine": "Ore Mine",
	"smelter": "Smelter",
	"pit": "Uranium Mine",
	"enricher": "Centrifuge",
	"reactor": "Reactor",
	"outpost": "Watch Post",
	"barracks": "Barracks",
	"house": "Mushroom House",
	"lab": "Researchers' Hut",
	"wall": "Crater Wall",
	"bridge": "Bridge",
	"cannon": "Cannon",
	"shipyard": "Shipyard",
	"stove": "Mushroom Stove",
	"heatwell": "Heat Well",
}

## The filters of the build menu. Every house one can build is in exactly one.
const BUILD_GROUPS := [
	{"id": "mushrooms", "icon": "log", "name": "Mushrooms", "types": ["woodcutter", "grower", "dryer", "sawmill"]},
	{"id": "food", "icon": "food", "name": "Food", "types": ["well", "hunter", "farm"]},
	{"id": "materials", "icon": "ore", "name": "Materials",
		"types": ["quarry", "mine", "smelter", "pit", "enricher", "reactor"]},
	{"id": "military", "icon": "shield", "name": "Military",
		"types": ["outpost", "barracks", "wall", "cannon", "shipyard"]},
	{"id": "village", "icon": "home", "name": "Village", "types": ["house", "lab", "stove", "heatwell", "bridge"]},
]

const BUILDING_INFO := {
	"capsule": "Bob's home and store. If it falls, the level is lost.",
	"woodcutter": "Fells giant mushrooms at the forest's edge",
	"grower": "Plants new giant mushrooms in a bed you choose",
	"dryer": "Dries fresh mushrooms into hard stalks",
	"sawmill": "Saws dried stalks into planks",
	"quarry": "Breaks stone from the rocks",
	"well": "Pumps drinking water from the lake",
	"hunter": "Hunts the animals of the mushroom woods for food",
	"farm": "Grows fruit and vegetables with water",
	"mine": "Digs ore from the rocks",
	"smelter": "Melts ore into metal",
	"pit": "Digs uranium from the glowing rock",
	"enricher": "Spins uranium until it becomes fuel rods",
	"reactor": "Turns fuel rods into power. If it falls, it blows up",
	"outpost": "Shoots at Fizzers up to three tiles away",
	"barracks": "Drills Glimmers for an attack",
	"house": "Room for more Glimmers: 3, later up to 8",
	"lab": "From practice to a masterpiece: here a new age begins",
	"wall": "Holds Fizzers up so that watch posts can hit them",
	"bridge": "A way over the river, for your people and for theirs",
	"cannon": "Fires stone at the Fizzers' planet",
	"shipyard": "Builds a ship for three Glimmers from three planks",
	"stove": "Warms the ground three tiles around, burns dried stalks",
	"heatwell": "Warms the ground four tiles around and needs no fuel",
}

const WARE_ICONS := ["log", "plank", "stone", "water", "food", "ore", "metal", "uranium", "fuel", "dried"]
const WARES := [
	"Fresh mushrooms", "Mushroom planks", "Stone", "Water", "Food", "Ore", "Metal", "Uranium", "Fuel rods",
	"Dried stalks",
]
const WARE_ONE := ["fresh mushroom", "plank", "stone", "bucket of water", "basket of food", "ore", "metal", "uranium",
		"fuel rod", "dried stalk"]
const WARE_MANY := [
	"fresh mushrooms", "planks", "stones", "buckets of water", "baskets of food", "ore", "metal", "uranium", "fuel rods",
	"dried stalks",
]

const TERRAIN := [
	"Meadow", "Mushroom forest", "Rock", "Ice", "Lake", "Uranium rock", "Mountain", "Bridge", "Hot spring",
]

## Economy problem strings -> what the player reads.
const PROBLEMS := {
	"unknown building": "Unknown building",
	"tile taken": "Something already stands here",
	"not buildable": "You can't build here",
	"too close": "Too close to what stands there",
	"no road there": "There is no road here",
	"road is needed": "Somebody needs this road",
	"flag must be next to the building": "No room for its flag",
	"needs research": "Solve its puzzle first",
	"no room for its flag": "No room for its flag",
	"needs forest nearby": "Too far from the mushroom forest",
	"needs rock nearby": "Too far from the rocks",
	"needs ore nearby": "Too far from the ore",
	"ink ore": "This ore belongs to the Inkcaps",
	"needs lake nearby": "Too far from the lake",
	"needs vein nearby": "Too far from the glowing rock",
	"needs spring nearby": "Only on a hot spring",
	"frozen ground": "Frozen ground. Warm it first, with a stove close by.",
	"cold tower": "A cold tower freezes this ground. Take the tower first.",
	"needs mine first": "Build the ore mine first",
	"needs pit first": "Build the uranium mine first",
	"needs enricher first": "Build the centrifuge first",
	"no fitting": "Nothing can be fitted here",
	"no metal": "Not enough metal in store",
	"needs well first": "Build the water pump first",
	"needs sawmill first": "Build the sawmill first",
	"needs quarry first": "Build the quarry first",
	"no road": "Placed, but it still needs a road",
	"no flag": "There is no flag here",
	"same flag": "Tap another tile",
	"no room for a flag": "No room for a flag there",
	"no free way": "No free way to get there",
	"not hurt": "Nothing is broken here",
	"under attack": "Only once the attack is over",
	"no stone": "Not enough stone in store",
	"cannot demolish": "This one stays",
	"ship whole": "The ship is finished",
	"ship in work": "Already being worked on",
	"ship later": "The whole village has to run first",
	"ship material": "Material is still missing",
	"already yours": "Already yours",
	"no upgrade": "No upgrade possible",
	"no material": "Not enough material in store",
	"no metal yet": "Needs metal: dig ore and melt it first.",
	"no power yet": "Needs power: a reactor has to burn.",
	"no warriors": "No warriors ready",
	"no scouts": "No warrior at the ship can be spared",
	"patrols out": "Two patrols are out already",
	"not found": "Nobody has found this camp yet",
	"no way there": "No way leads there. A river needs a bridge",
	"ink land": "This land belongs to the Inkcaps.",
	"outside border": "Outside your border. A watch post widens it.",
	"infected ground": "Infected ground. Beat the Fizzers, then your Glimmers clean it.",
	"fort before it": "Capture the tower before it first",
	"not yet": "That tower has to wait for a later chapter",
	"shield up": "The shield has to go first",
	"no ship": "No ship ready yet",
}


## What a watch post can be fitted with (sim/forge.gd).
const FITTINGS := {
	"plate": {
		"icon": "plate", "name": "Steel Coat",
		"text": "Twice as tough and pierces armour", "but": "Shoots a quarter slower",
	},
	"twin": {
		"icon": "twin", "name": "Twin Barrel",
		"text": "Shoots twice as fast and pierces armour", "but": "Much less tough",
	},
}

## Where the power of a reactor can go (sim/power.gd).
const POWER := {
	"works": {
		"icon": "hammer", "name": "Workshops",
		"text": "All workshops run half as fast again", "but": "Nothing for cannons and village",
	},
	"cannons": {
		"icon": "cannon", "name": "Cannons",
		"text": "Load twice as fast and break hard shields", "but": "They use twice as much stone",
	},
	"field": {
		"icon": "field", "name": "Force Field",
		"text": "The whole village takes less than half the damage", "but": "Nothing for workshops and cannons",
	},
}


## A road by level (sim/roadworks.gd).
const ROADS := ["Trail", "Dirt road", "Cobbled road", "Paved road"]


## The steps in which Bob's ship is rebuilt: name, button, what it is for.
## What a place offers a workshop, for the build menu.
const FEEDS := {
	"woodcutter": "Mushrooms", "quarry": "Rocks", "mine": "Rocks", "well": "Lake", "pit": "Uranium",
	"farm": "Meadow",
	"hunter": "Mushrooms", "heatwell": "Hot spring",
}

const SHIP := [
	["Hull", "Patch the hull", "The holes must be closed, or the rain gets in."],
	["Legs", "Raise the ship", "On strong legs it stands upright again."],
	["Engine", "Fire up the engine", "Water becomes fuel, fruit becomes provisions."],
]


## "1 plank", "3 planks".
static func count(ware: int, n: int) -> String:
	return "%d %s" % [n, Lang.t(WARE_ONE[ware] if n == 1 else WARE_MANY[ware])]


## Seconds as m:ss.
## `seconds` of village time as the time it takes on the player's clock.
static func clock(seconds: float) -> String:
	var real := int(seconds / Economy.PACE)
	return "%d:%02d" % [real / 60, real % 60]


static func problem(code: String) -> String:
	return Lang.t(PROBLEMS.get(code, code))


static func either(types: Array) -> String:
	return Lang.t(" or ").join(types.map(func(type: String) -> String: return Lang.t(BUILDINGS[type])))


static func cost_text(type: String) -> String:
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	var parts := []
	for w in cost:
		parts.append(count(w, cost[w]))
	return ", ".join(parts) if not parts.is_empty() else Lang.t("free")
