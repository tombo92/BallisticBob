class_name Ideas
extends RefCounted
## The decisions that make every village its own. In each level the glimmers
## hold a council once and the player follows one of three ideas, one for each
## way: craft (more and faster goods), guard (a strong defence) and star (sky
## technology). An idea works at once and in every later level, and the way
## that was followed most shows in the houses, flags and gardens (world/style.gd).
##
## What is chosen in a level can be chosen differently by playing it again.

const WAYS := {
	"craft": {"name": "Handwerk", "icon": "hammer", "look": "Goldene Dächer, bunte Märkte"},
	"guard": {"name": "Wacht", "icon": "shield", "look": "Dunkle Dächer, Fackeln und Zelte"},
	"star": {"name": "Sterne", "icon": "star", "look": "Türkise Dächer und leuchtende Kristalle"},
}
## id -> the level it belongs to, its way, and what the player reads.
const ALL := {
	"carry": {
		"level": 1, "way": "craft", "name": "Flinke Träger",
		"text": "Träger und Baumeister sind um die Hälfte schneller.",
	},
	"rapid": {
		"level": 1, "way": "guard", "name": "Scharfe Augen",
		"text": "Wachposten schießen ein Drittel schneller.",
	},
	"solar": {
		"level": 1, "way": "star", "name": "Sonnenkraft",
		"text": "Alle Betriebe arbeiten ein Viertel schneller.",
	},
	"market": {
		"level": 2, "way": "craft", "name": "Markttag",
		"text": "Alle 20 Sekunden kommen eine Platte und ein Stein dazu.",
	},
	"stout": {
		"level": 2, "way": "guard", "name": "Dicke Mauern",
		"text": "Rauscher richten ein Drittel weniger Schaden an.",
	},
	"lens": {
		"level": 2, "way": "star", "name": "Sternenlinse",
		"text": "Die Kapsel schießt so weit und schnell wie ein Wachposten.",
	},
	"crew": {
		"level": 3, "way": "craft", "name": "Größere Schiffe",
		"text": "In jedem Schiff fliegen vier statt drei Glimmer.",
	},
	"helmet": {
		"level": 3, "way": "guard", "name": "Harte Helme",
		"text": "Gelandete Glimmer halten doppelt so viel aus.",
	},
	"comet": {
		"level": 3, "way": "star", "name": "Kometenkugeln",
		"text": "Jede Kanonenkugel bricht zwei Schilde statt einem.",
	},
}
const MARKET_TIME := 20.0


## The three ideas of a level, always in the order of WAYS.
static func offers(level: int) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id]["level"] == level)


## Gives a level what an idea promises.
static func apply(id: String, lv: Level) -> void:
	match id:
		"carry":
			lv.eco.carrier_speed *= 1.5
			lv.eco.build_speed *= 1.5
		"solar":
			lv.eco.work_speed *= 1.25
		"market":
			lv.eco.market_every = MARKET_TIME
			lv.eco.market_at = lv.eco.time + MARKET_TIME
		"stout":
			lv.eco.softness *= 2.0 / 3.0
		"rapid":
			lv.combat.haste *= 4.0 / 3.0
		"lens":
			lv.combat.lens = true
	if lv.conquest != null:
		match id:
			"crew":
				lv.conquest.crew += 1
			"helmet":
				lv.conquest.troop_hp *= 2.0
			"comet":
				lv.conquest.shell_power += 1.0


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
