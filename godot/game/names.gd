class_name Names
extends RefCounted
## German names shown in the game. Code and saves use the English ids.

const BUILDINGS := {
	"capsule": "Bobs Raumschiff",
	"woodcutter": "Pilzfäller",
	"sawmill": "Plattensäge",
	"quarry": "Steinbruch",
	"well": "Wasserpumpe",
	"farm": "Garten",
	"mine": "Erzmine",
	"smelter": "Schmelze",
	"pit": "Uranmine",
	"enricher": "Zentrifuge",
	"reactor": "Reaktor",
	"outpost": "Wachposten",
	"wall": "Kraterwall",
	"cannon": "Kanone",
	"shipyard": "Werft",
}

const BUILDING_INFO := {
	"capsule": "Bobs Zuhause und Lager. Fällt es, ist das Level verloren.",
	"woodcutter": "Fällt Riesenpilze am Waldrand",
	"sawmill": "Sägt Platten aus Pilzstämmen",
	"quarry": "Bricht Gestein aus den Felsen",
	"well": "Pumpt Trinkwasser aus dem See",
	"farm": "Zieht mit Wasser Obst und Gemüse",
	"mine": "Holt Erz aus den Felsen",
	"smelter": "Schmilzt Erz zu Metall",
	"pit": "Holt Uran aus dem leuchtenden Felsen",
	"enricher": "Schleudert Uran, bis Brennstäbe daraus werden",
	"reactor": "Macht aus Brennstäben Strom. Fällt er, platzt er",
	"outpost": "Schießt drei Felder weit auf Rauscher",
	"wall": "Hält Rauscher lange auf, damit Wachposten treffen",
	"cannon": "Verschießt Gestein auf den Planeten der Rauscher",
	"shipyard": "Baut aus drei Platten ein Schiff mit drei Glimmern",
}

const WARE_ICONS := ["log", "plank", "stone", "water", "food", "ore", "metal", "uranium", "fuel"]
const WARES := [
	"Pilzstämme", "Pilzplatten", "Gestein", "Wasser", "Nahrung", "Erz", "Metall", "Uran", "Brennstäbe",
]
const WARE_ONE := ["Stamm", "Platte", "Stein", "Eimer Wasser", "Korb Nahrung", "Erz", "Metall", "Uran", "Brennstab"]
const WARE_MANY := [
	"Stämme", "Platten", "Steine", "Eimer Wasser", "Körbe Nahrung", "Erz", "Metall", "Uran", "Brennstäbe",
]

const TERRAIN := ["Wiese", "Pilzwald", "Fels", "Eis", "See", "Uranfelsen"]

## Economy problem strings -> what the player reads.
const PROBLEMS := {
	"unknown building": "Unbekanntes Gebäude",
	"tile taken": "Hier steht schon etwas",
	"not buildable": "Hier ist kein Bauplatz",
	"flag must be next to the building": "Kein Platz für die Fahne",
	"no room for its flag": "Kein Platz für die Fahne",
	"needs forest nearby": "Zu weit weg vom Pilzwald",
	"needs rock nearby": "Zu weit weg von den Felsen",
	"needs lake nearby": "Zu weit weg vom See",
	"needs vein nearby": "Zu weit weg vom leuchtenden Felsen",
	"needs mine first": "Baue zuerst die Erzmine",
	"needs pit first": "Baue zuerst die Uranmine",
	"needs enricher first": "Baue zuerst die Zentrifuge",
	"no fitting": "Hier lässt sich nichts einbauen",
	"no metal": "Dafür fehlt Metall im Lager",
	"needs well first": "Baue zuerst die Wasserpumpe",
	"needs sawmill first": "Baue zuerst die Plattensäge",
	"needs quarry first": "Baue zuerst den Steinbruch",
	"no road": "Steht, braucht aber noch eine Straße",
	"no flag": "Hier ist keine Fahne",
	"same flag": "Tippe auf ein anderes Feld",
	"no room for a flag": "Dort passt keine Fahne hin",
	"no free way": "Kein freier Weg dorthin",
	"not hurt": "Hier ist nichts kaputt",
	"under attack": "Erst wenn der Angriff vorbei ist",
	"no stone": "Dafür fehlt Gestein im Lager",
	"cannot demolish": "Das bleibt stehen",
	"ship whole": "Das Schiff ist fertig",
	"ship in work": "Daran wird schon gearbeitet",
	"ship later": "Erst müssen Pumpe, Säge und Garten laufen",
	"ship material": "Dafür fehlt noch Material",
	"already yours": "Gehört schon dir",
	"fort before it": "Erobere zuerst den Turm davor",
	"shield up": "Erst muss der Schild weg",
	"no ship": "Noch kein Schiff bereit",
}


## What a watch post can be fitted with (sim/forge.gd).
const FITTINGS := {
	"plate": {
		"icon": "plate", "name": "Stahlmantel",
		"text": "Hält doppelt so viel aus und durchschlägt Panzer", "but": "Schießt ein Viertel langsamer",
	},
	"twin": {
		"icon": "twin", "name": "Doppelrohr",
		"text": "Schießt doppelt so schnell und durchschlägt Panzer", "but": "Hält viel weniger aus",
	},
}

## Where the power of a reactor can go (sim/power.gd).
const POWER := {
	"works": {
		"icon": "hammer", "name": "Betriebe",
		"text": "Alle Betriebe arbeiten um die Hälfte schneller", "but": "Kanonen und Dorf gehen leer aus",
	},
	"cannons": {
		"icon": "cannon", "name": "Kanonen",
		"text": "Laden doppelt so schnell und brechen harte Schilde", "but": "Sie verbrauchen doppelt so viel Gestein",
	},
	"field": {
		"icon": "field", "name": "Kraftfeld",
		"text": "Das ganze Dorf spürt weniger als halb so viel", "but": "Betriebe und Kanonen gehen leer aus",
	},
}


## The steps in which Bob's ship is rebuilt: name, button, what it is for.
const SHIP := [
	["Rumpf", "Rumpf flicken", "Die Löcher müssen zu, sonst regnet es herein."],
	["Gestell", "Schiff aufrichten", "Auf starken Beinen steht es wieder gerade."],
	["Triebwerk", "Triebwerk anwerfen", "Wasser wird zu Treibstoff, Obst zu Proviant."],
]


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
