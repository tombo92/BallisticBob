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
	"cannon": "Kanone",
	"shipyard": "Werft",
}

const BUILDING_INFO := {
	"capsule": "Bobs Zuhause und Lager. Fällt sie, ist das Level verloren.",
	"woodcutter": "Fällt Riesenpilze am Waldrand",
	"sawmill": "Sägt Platten aus Pilzstämmen",
	"quarry": "Bricht Gestein aus den Felsen",
	"outpost": "Schießt drei Felder weit auf Rauscher",
	"wall": "Hält Rauscher lange auf, damit Wachposten treffen",
	"cannon": "Verschießt Gestein auf den Planeten der Rauscher",
	"shipyard": "Baut aus drei Platten ein Schiff mit drei Glimmern",
}

const WARE_ICONS := ["log", "plank", "stone"]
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
	"needs forest nearby": "Zu weit weg vom Pilzwald",
	"needs rock nearby": "Zu weit weg von den Felsen",
	"needs sawmill first": "Baue zuerst die Plattensäge",
	"needs quarry first": "Baue zuerst den Steinbruch",
	"no road": "Steht, braucht aber noch eine Straße",
	"no flag": "Hier ist keine Fahne",
	"same flag": "Tippe auf ein anderes Feld",
	"no room for a flag": "Dort passt keine Fahne hin",
	"no free way": "Kein freier Weg dorthin",
	"not hurt": "Hier ist nichts kaputt",
	"under attack": "Erst wenn der Angriff vorbei ist",
	"no stone": "Dafür fehlt Gestein in der Kapsel",
	"cannot demolish": "Das bleibt stehen",
	"already yours": "Gehört schon dir",
	"fort before it": "Erobere zuerst den Turm davor",
	"shield up": "Erst muss der Schild weg",
	"no ship": "Noch kein Schiff bereit",
}


## "1 Platte", "3 Platten".
static func count(ware: int, n: int) -> String:
	return "%d %s" % [n, WARE_ONE[ware] if n == 1 else WARE_MANY[ware]]


## Seconds as m:ss.
static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


static func problem(code: String) -> String:
	return PROBLEMS.get(code, code)


static func cost_text(type: String) -> String:
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	var parts := []
	for w in cost:
		parts.append(count(w, cost[w]))
	return ", ".join(parts) if not parts.is_empty() else "kostenlos"
