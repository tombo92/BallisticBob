class_name Meetings
extends RefCounted
## Chance meetings: once in some levels somebody turns up and the player
## answers one of two ways. Unlike the ideas (game/ideas.gd) neither answer
## belongs to a way. One is a gift now, the other a promise, and both have a
## price ("but").

const ALL := {
	"deserter": {
		"title": "Ein Rauscher gibt auf",
		"text": "Er will nicht mehr zum Baron zurück und zittert vor deiner Tür. Was tun wir?",
		"answers": {
			"friend": {
				"icon": "heart", "name": "Aufnehmen",
				"text": "Er bleibt im Dorf und verteidigt es, auch in späteren Leveln.",
				"but": "Der Baron ist wütend: Jede Welle bringt einen Rauscher mehr.",
			},
			"thanks": {
				"icon": "plank", "name": "Laufen lassen",
				"text": "Zum Dank verrät er sein Versteck: 8 Platten und 8 Steine.",
				"but": "Er plaudert: Die nächste Welle bringt zwei Rauscher mehr.",
			},
		},
	},
	"trader": {
		"title": "Ein Händler landet",
		"text": "Er kennt den Planeten der Rauscher und hat nur noch Platz für ein Geschäft.",
		"answers": {
			"map": {
				"icon": "path", "name": "Geheimer Plan",
				"text": "Hintertüren! In jedem Turm wartet ein Wächter weniger.",
				"but": "Er nimmt bis zu 6 Platten und 6 Steine.",
			},
			"cargo": {
				"icon": "stone", "name": "Volle Ladung",
				"text": "12 Platten und 12 Steine, sofort in deine Kapsel.",
				"but": "Der Lärm warnt sie: Im nächsten Turm warten zwei Wächter mehr.",
			},
		},
	},
}
const LASTING := ["friend"]  ## answers that go on in later levels


static func answers(meeting: String) -> Array:
	return ALL[meeting]["answers"].keys() if ALL.has(meeting) else []


static func apply(answer: String, lv: Level) -> void:
	match answer:
		"friend":
			lv.combat.friend = true
			lv.combat.anger(1, true)
		"thanks":
			_give(lv, 8)
			lv.combat.anger(2, false)
		"cargo":
			_give(lv, 12)
			lv.conquest.warn_next_fort(2)
		"map":
			for f in lv.conquest.forts:
				if not f["own"] and f["guards"].size() > 1:
					f["guards"].pop_back()
			_give(lv, -6)


## Puts planks and stones into the capsule, or takes what is there of them.
static func _give(lv: Level, amount: int) -> void:
	for w in [Economy.Ware.PLANK, Economy.Ware.STONE]:
		var stock: Dictionary = lv.eco.capsule()["stock"]
		stock[w] = maxi(0, stock[w] + amount)
