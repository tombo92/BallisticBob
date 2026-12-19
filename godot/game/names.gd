class_name Names
extends RefCounted
## German names shown in the game. Code and saves use the English ids.

const BUILDINGS := {
	"capsule": "Landekapsel",
	"woodcutter": "Pilzfäller",
	"sawmill": "Plattensäge",
	"quarry": "Steinbruch",
	"outpost": "Wachposten",
	"wall": "Kraterwall",
}

const BUILDING_INFO := {
	"woodcutter": "fällt Riesenpilze in der Nähe",
	"sawmill": "macht aus Pilzstämmen Pilzplatten",
	"quarry": "bricht Gestein aus Felsen in der Nähe",
	"outpost": "schießt auf Rauscher in der Nähe",
	"wall": "hält Rauscher auf",
}

const WARES := ["Pilzstämme", "Pilzplatten", "Gestein"]
const WARE_ONE := ["Stamm", "Platte", "Stein"]
const WARE_MANY := ["Stämme", "Platten", "Steine"]

const TERRAIN := ["Wiese", "Pilzwald", "Fels", "Eis", "Krater"]

## Economy problem strings -> what the player reads.
const PROBLEMS := {
	"unknown building": "Unbekanntes Gebäude",
	"tile taken": "Hier steht schon etwas",
	"not buildable": "Hier ist kein Bauplatz",
	"flag must be next to the building": "Kein Platz für die Fahne",
	"no room for its flag": "Kein Platz für die Fahne",
	"needs forest nearby": "Braucht Pilzwald in der Nähe",
	"needs rock nearby": "Braucht Felsen in der Nähe",
	"no road": "Steht, braucht aber noch eine Straße",
	"no flag": "Hier ist keine Fahne",
	"same flag": "Tippe auf ein anderes Feld",
	"no room for a flag": "Dort passt keine Fahne hin",
	"no free way": "Kein freier Weg dorthin",
}


static func problem(code: String) -> String:
	return PROBLEMS.get(code, code)


static func cost_text(type: String) -> String:
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	var parts := []
	for w in cost:
		parts.append("%d %s" % [cost[w], WARE_ONE[w] if cost[w] == 1 else WARE_MANY[w]])
	return ", ".join(parts) if not parts.is_empty() else "kostenlos"
