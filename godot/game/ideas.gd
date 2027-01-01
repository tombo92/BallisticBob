class_name Ideas
extends RefCounted
## The decisions that make every village its own. In each level the glimmers
## hold a council once and the player follows one of three ideas, one for each
## way: craft (more and faster goods), guard (a strong defence) and star (sky
## technology). Every idea has a price as well ("but"), so none of them is simply
## the best one. An idea works at once and in every later level, and the way
## that was followed most shows in the houses, flags and gardens (world/style.gd).
##
## What is chosen in a level can be chosen differently by playing it again.

const WAYS := {
	"craft": {"name": "Craft", "icon": "hammer", "look": "Double roofs and markets"},
	"guard": {"name": "Watch", "icon": "shield", "look": "Battlements, stakes and torches"},
	"star": {"name": "Stars", "icon": "star", "look": "Domes, rings and crystals"},
}
## id -> the level it belongs to, its way, and what the player reads.
const ALL := {
	"carry": {
		"level": 1, "way": "craft", "name": "Swift Carriers",
		"text": "Carriers and builders are half as fast again.",
		"but": "Fewer hands: workshops run a tenth slower.",
	},
	"larder": {
		"level": 1, "way": "guard", "name": "Full Larders",
		"text": "Careful rations: water and food last half as long again.",
		"but": "Detours to the larder: carriers walk a tenth slower.",
	},
	"solar": {
		"level": 1, "way": "star", "name": "Solar Power",
		"text": "All workshops run a quarter faster.",
		"but": "Hard work: everyone eats and drinks a quarter more often.",
	},
	"market": {
		"level": 2, "way": "craft", "name": "Market Day",
		"text": "One plank and one stone arrive every 20 seconds.",
		"but": "Carriers trade too: a sixth slower.",
	},
	"stout": {
		"level": 2, "way": "guard", "name": "Thick Walls",
		"text": "Fizzers do a third less damage.",
		"but": "New buildings take a third longer.",
	},
	"lens": {
		"level": 2, "way": "star", "name": "Star Lens",
		"text": "Bob's ship shoots as far and fast as a watch post.",
		"but": "It needs a lot of power: workshops run a tenth slower.",
	},
	"crew": {
		"level": 3, "way": "craft", "name": "Bigger Ships",
		"text": "Ships carry four Glimmers, not three. Feasts bring one more.",
		"but": "Ships fly twice as long, feasts are rarer.",
	},
	"helmet": {
		"level": 3, "way": "guard", "name": "Hard Helmets",
		"text": "Landed Glimmers are twice as tough, guards a quarter.",
		"but": "Too heavy to run: a third slower.",
	},
	"comet": {
		"level": 3, "way": "star", "name": "Comet Shells",
		"text": "Shells break two shields, watch posts hit half as hard again.",
		"but": "Both take a third longer to load.",
	},
	"parts": {
		"level": 4, "way": "craft", "name": "Ready-Made Parts",
		"text": "Every house grows half as fast again to its next stage.",
		"but": "Parts have to fit: new buildings take a sixth longer.",
	},
	"oath": {
		"level": 4, "way": "guard", "name": "Banner Oath",
		"text": "All warriors stand half as much again.",
		"but": "The oath takes time: drills last twice as long.",
	},
	"aurora": {
		"level": 4, "way": "star", "name": "Aurora Veil",
		"text": "Dazzled Fizzers walk a quarter slower.",
		"but": "Nobody sleeps: workshops run a tenth slower.",
	},
	"paths": {
		"level": 5, "way": "craft", "name": "Woodland Paths",
		"text": "Carriers are a quarter faster.",
		"but": "Soft ground: new buildings take a sixth longer.",
	},
	"spores": {
		"level": 5, "way": "guard", "name": "Spore Arrows",
		"text": "Watch posts shoot a third faster.",
		"but": "Light arrows: every hit is an eighth weaker.",
	},
	"mycel": {
		"level": 5, "way": "star", "name": "Threads Underground",
		"text": "A feast brings one more Glimmer, and the next comes sooner.",
		"but": "The threads drink too: everyone eats and drinks a tenth more often.",
	},
}
const MARKET_TIME := 20.0


## The three ideas of a level, always in the order of WAYS.
static func offers(level: int) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id]["level"] == level)


## Gives a level what an idea promises, and what it costs.
static func apply(id: String, lv: Level) -> void:
	match id:
		"carry":
			lv.eco.carrier_speed *= 1.5
			lv.eco.build_speed *= 1.5
			lv.eco.work_speed *= 0.9
		"larder":
			lv.needs.every *= 1.5
			lv.eco.carrier_speed *= 0.9
		"solar":
			lv.eco.work_speed *= 1.25
			lv.needs.every *= 0.8
		"market":
			lv.eco.market_every = MARKET_TIME
			lv.eco.market_at = lv.eco.time + MARKET_TIME
			lv.eco.carrier_speed *= 5.0 / 6.0
		"stout":
			lv.eco.softness *= 2.0 / 3.0
			lv.eco.build_speed *= 0.75
		"lens":
			lv.combat.lens = true
			lv.eco.work_speed *= 0.9
		"crew":
			lv.eco.people.guests += 1
			lv.eco.people.rest *= 4.0 / 3.0
		"helmet":
			if lv.eco.garrison != null:
				lv.eco.garrison.toughness *= 1.25
			if lv.army != null:
				lv.army.walk_speed *= 2.0 / 3.0
		"comet":
			lv.combat.punch *= 1.5
			lv.combat.haste *= 0.75
		"parts":
			lv.eco.grow_speed *= 1.5
			lv.eco.build_speed *= 6.0 / 7.0
		"oath":
			if lv.eco.garrison != null:
				lv.eco.garrison.toughness *= 1.5
			if lv.army != null:
				lv.army.toughness *= 1.5
				lv.army.drill_speed *= 0.5
		"aurora":
			lv.combat.drag *= 0.75
			lv.eco.work_speed *= 0.9
		"paths":
			lv.eco.carrier_speed *= 1.25
			lv.eco.build_speed *= 6.0 / 7.0
		"spores":
			lv.combat.haste *= 4.0 / 3.0
			lv.combat.punch *= 7.0 / 8.0
		"mycel":
			lv.eco.people.guests += 1
			lv.eco.people.rest *= 0.75
			lv.needs.every *= 0.9
	if lv.conquest != null:
		match id:
			"crew":
				lv.conquest.crew += 1
				lv.conquest.ship_time *= 2.0
			"helmet":
				lv.conquest.troop_hp *= 2.0
				lv.conquest.walk_speed *= 2.0 / 3.0
			"comet":
				lv.conquest.shell_power += 1.0
				lv.conquest.shell_wait *= 4.0 / 3.0
			"oath":
				lv.conquest.troop_hp *= 1.5


## The way most of `ideas` follow, the latest one if it is a draw; "" for none.
static func main_way(ideas: Array) -> String:
	var votes := {}
	var best := ""
	for id in ideas:
		if ALL.has(id):
			var way: String = ALL[id]["way"]
			votes[way] = votes.get(way, 0) + 1
			if votes[way] >= votes.get(best, 0):
				best = way
	return best
