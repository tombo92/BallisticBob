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
	"craft": {"name": "Handwerk", "icon": "hammer", "look": "Doppeldächer und Märkte"},
	"guard": {"name": "Wacht", "icon": "shield", "look": "Zinnen, Pfähle und Fackeln"},
	"star": {"name": "Sterne", "icon": "star", "look": "Kuppeln, Ringe und Kristalle"},
}
## id -> the level it belongs to, its way, and what the player reads.
const ALL := {
	"carry": {
		"level": 1, "way": "craft", "name": "Flinke Träger",
		"text": "Träger und Baumeister sind um die Hälfte schneller.",
		"but": "Weniger Hände: Betriebe arbeiten ein Zehntel langsamer.",
	},
	"larder": {
		"level": 1, "way": "guard", "name": "Volle Kammern",
		"text": "Vorräte einteilen: Wasser und Nahrung reichen um die Hälfte länger.",
		"but": "Umwege zur Kammer: Träger gehen ein Zehntel langsamer.",
	},
	"solar": {
		"level": 1, "way": "star", "name": "Sonnenkraft",
		"text": "Alle Betriebe arbeiten ein Viertel schneller.",
		"but": "Harte Arbeit: Alle essen und trinken ein Viertel öfter.",
	},
	"market": {
		"level": 2, "way": "craft", "name": "Markttag",
		"text": "Alle 20 Sekunden kommen eine Platte und ein Stein dazu.",
		"but": "Träger handeln mit: ein Sechstel langsamer.",
	},
	"stout": {
		"level": 2, "way": "guard", "name": "Dicke Mauern",
		"text": "Rauscher richten ein Drittel weniger Schaden an.",
		"but": "Neue Gebäude brauchen ein Drittel länger.",
	},
	"lens": {
		"level": 2, "way": "star", "name": "Sternenlinse",
		"text": "Bobs Schiff schießt so weit und schnell wie ein Wachposten.",
		"but": "Sie braucht viel Strom: Betriebe arbeiten ein Zehntel langsamer.",
	},
	"crew": {
		"level": 3, "way": "craft", "name": "Größere Schiffe",
		"text": "In jedem Schiff fliegen vier statt drei Glimmer.",
		"but": "Volle Schiffe brauchen doppelt so lang für den Flug.",
	},
	"helmet": {
		"level": 3, "way": "guard", "name": "Harte Helme",
		"text": "Gelandete Glimmer halten doppelt so viel aus.",
		"but": "Zu schwer zum Rennen: Sie laufen ein Drittel langsamer.",
	},
	"comet": {
		"level": 3, "way": "star", "name": "Kometenkugeln",
		"text": "Jede Kanonenkugel bricht zwei Schilde statt einem.",
		"but": "Kanonen laden ein Drittel länger.",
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
