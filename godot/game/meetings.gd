class_name Meetings
extends RefCounted
## Chance meetings: once in some levels somebody turns up and the player
## answers one of two ways. Unlike the ideas (game/ideas.gd) neither answer
## belongs to a way; one is a gift now, the other a promise.

const ALL := {
	"deserter": {
		"title": "Ein Rauscher gibt auf",
		"text": "Er will nicht mehr zum Baron zurück und zittert vor deiner Tür. Was tun wir?",
		"answers": {
			"friend": {
				"icon": "heart", "name": "Aufnehmen",
				"text": "Er bleibt im Dorf und verteidigt es, auch in späteren Leveln.",
			},
			"thanks": {
				"icon": "plank", "name": "Laufen lassen",
				"text": "Zum Dank verrät er sein Versteck: 8 Platten und 8 Steine.",
			},
		},
	},
	"trader": {
		"title": "Ein Händler landet",
		"text": "Er kennt den Planeten der Rauscher und hat nur noch Platz für ein Geschäft.",
		"answers": {
			"map": {
				"icon": "path", "name": "Geheimer Plan",
				"text": "Du kennst die Hintertüren: In jedem Turm wartet ein Wächter weniger.",
			},
			"cargo": {
				"icon": "stone", "name": "Volle Ladung",
				"text": "12 Platten und 12 Steine, sofort in deine Kapsel.",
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
		"thanks":
			_give(lv, 8)
		"cargo":
			_give(lv, 12)
		"map":
			for f in lv.conquest.forts:
				if not f["own"] and f["guards"].size() > 1:
					f["guards"].pop_back()


static func _give(lv: Level, amount: int) -> void:
	for w in [Economy.Ware.PLANK, Economy.Ware.STONE]:
		lv.eco.capsule()["stock"][w] += amount
