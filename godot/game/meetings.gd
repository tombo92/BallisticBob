class_name Meetings
extends RefCounted
## Chance meetings: once in some levels somebody turns up and the player
## answers one of two ways. Unlike the ideas (game/ideas.gd) neither answer
## belongs to a way. One is a gift now, the other a promise, and both have a
## price ("but").

const ALL := {
	"deserter": {
		"title": "A Fizzer Gives Up",
		"text": "It never wants to go back to the Baron and is shivering at your door. What do we do?",
		"answers": {
			"friend": {
				"icon": "heart", "name": "Take it in",
				"text": "It stays and defends the village, in later levels too.",
				"but": "The Baron is furious: every wave brings one more Fizzer.",
			},
			"thanks": {
				"icon": "plank", "name": "Let it go",
				"text": "It thanks you with its hidden stash: 8 planks and 8 stones.",
				"but": "It talks: the next wave brings two more Fizzers.",
			},
		},
	},
	"trader": {
		"title": "A Trader Lands",
		"text": "The trader knows the Fizzers' planet and has room for just one deal.",
		"answers": {
			"map": {
				"icon": "path", "name": "Secret Map",
				"text": "Back doors! One guard less in every tower.",
				"but": "It costs up to 6 planks and 6 stones.",
			},
			"cargo": {
				"icon": "stone", "name": "Full Load",
				"text": "12 planks and 12 stones, straight into your store.",
				"but": "The noise warns them: two more guards in the next tower.",
			},
		},
	},
	"crystal": {
		"title": "A Crystallite Knocks",
		"text": "A being of living crystal comes out of the snow. It has never seen a fire.",
		"answers": {
			"hearth": {
				"icon": "stove", "name": "A place by the fire",
				"text": "It shoots at Fizzers near the ship.",
				"but": "The ship warms one ring less.",
			},
			"trade": {
				"icon": "metal", "name": "Trade with it",
				"text": "It brings 10 metal at once.",
				"but": "The next wave brings three more Fizzers.",
			},
		},
	},
	"envoy": {
		"title": "An Envoy of the Inkcaps",
		"text": "A tall cap drips at your door. Its owner wants to know what you will do with the woods.",
		"answers": {
			"listen": {
				"icon": "heart", "name": "We plant with you",
				"text": "Their anger cools at once.",
				"but": "They take your word for it: felling angers them half as much again.",
			},
			"refuse": {
				"icon": "shield", "name": "We take what we need",
				"text": "Four swordfighters join you at once.",
				"but": "Their anger flares up, and they come at once.",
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
		"hearth":
			lv.combat.crystal = true
			lv.eco.frost.home -= 1
		"listen":
			lv.eco.ink.answer(true)
		"refuse":
			lv.eco.ink.answer(false)
			lv.army.pool["sword"] += 4
		"trade":
			lv.eco.capsule()["stock"][Economy.Ware.METAL] += 10
			lv.combat.anger(3, false)


## Puts planks and stones into the capsule, or takes what is there of them.
static func _give(lv: Level, amount: int) -> void:
	for w in [Economy.Ware.PLANK, Economy.Ware.STONE]:
		var stock: Dictionary = lv.eco.capsule()["stock"]
		stock[w] = maxi(0, stock[w] + amount)
