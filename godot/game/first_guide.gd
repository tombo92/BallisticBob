class_name FirstGuide
extends Tutorial
## Bob's guide through level 1, one small thing at a time: who lives here,
## look around, what is left in the wreck, the first building with every tap
## shown, that Bob shows and the glimmers learn, what everybody lives on, and
## how the ship is rebuilt. The interface reports what the player did
## (`turned`, `zoomed`, read()); everything else is read from the level, so
## building ahead of the guide is fine and it catches up.
##
## More fields of a step: "next" shows a button to go on, "hand" is the
## gesture to show ("tap", "turn", "zoom"), "point" the part of the interface
## it means, "hold" stops the clock while Bob talks.

const TURN := 0.7  ## radians that count as having looked around
const ZOOM := 0.3
const OPENING := ["hello", "natives", "turn", "zoom", "stock"]
const TALKS := {
	"hello": "Aua! Hallo, ich bin Bob. Mein Raumschiff ist hin. Oh, und wer seid ihr?",
	"natives": "Das sind Glimmer, sie wohnen hier. Technik kennen sie nicht, aber sie sind neugierig und lernen schnell!",
	"turn": "Schau dich erst mal um: Wisch über den Planeten und dreh ihn.",
	"zoom": "Näher ran geht auch: Zieh zwei Finger auseinander oder dreh am Mausrad.",
	"stock": "Mehr war aus dem Wrack nicht zu retten: Wasser, Nahrung, Platten und Gestein. Erst überleben, "
			+ "dann reparieren!",
	"watch": "Ich mache es einmal vor, und alle schauen zu. Danach können sie es selbst, jedes Mal ein "
			+ "bisschen schneller.",
	"speed": "Geht dir das zu langsam? Tippe auf 1x, dann läuft die Zeit schneller.",
	"people": "Freie Glimmer sind kostbar: Jedes Gebäude braucht einen, der dort seinen Beruf lernt. Wer satt "
			+ "ist, holt Freunde dazu.",
	"chain": "So hängt es zusammen: Pilzfäller, Stamm, Säge, Platte, Vorrat. Fehlt ein Glied, steht alles still.",
	"supper": "Aus diesem Vorrat trinken und essen alle. Fehlt etwas, arbeiten wir nur noch halb so schnell.",
}
const PLACES := {
	"well": "Zuerst Wasser! Tippe auf den Lichtstrahl beim See, dort bauen wir eine Pumpe.",
	"woodcutter": "Jetzt Holz. Tippe auf die Wiese im Lichtstrahl, nah am Pilzwald.",
	"sawmill": "Stämme allein helfen nicht. Tippe auf den Lichtstrahl und baue eine Säge.",
	"quarry": "Gestein fehlt noch. Der Steinbruch muss nah an die Felsen. Tippe auf den Lichtstrahl.",
	"farm": "Und nun Nahrung! Der Garten braucht Wasser von der Pumpe. Tippe auf den Lichtstrahl.",
}
## What Bob talks about once a building is placed.
const AFTER := {"well": ["watch", "speed"], "woodcutter": ["people"], "sawmill": ["chain"], "farm": ["supper"]}

var turned := 0.0  ## radians the player has turned the planet
var zoomed := 0.0
var speed_used := false
var at_ship := false  ## the panel of the ship is open
var choosing := ""  ## building type picked in the open build menu, "" if it is closed

var _read := {}


## The player has tapped "Weiter".
func read(id: String) -> void:
	_read[id] = true


func step() -> Dictionary:
	if level.result != "":
		return _tell("", "", {"done": true})
	if level.eco.buildings.size() == 1:
		for id in OPENING:
			if not _passed(id):
				return _talk(id)
	var need: Dictionary = level.goal["buildings"]
	for type: String in need:
		if level.count_placed(type) < int(need[type]):
			return _place(type)
		for id in AFTER.get(type, []):
			if not _passed(id):
				return _talk(id)
	return _ship()


func _passed(id: String) -> bool:
	if _read.has(id):
		return true
	match id:
		"turn":
			return turned > TURN
		"zoom":
			return zoomed > ZOOM
		"speed":
			return speed_used
	return false


func _talk(id: String) -> Dictionary:
	var more := {"next": true, "hold": id in OPENING}
	match id:
		"turn", "zoom":
			more["hand"] = id
		"stock", "speed", "people", "supper":
			more["point"] = id
		"chain":
			more["chain"] = ["woodcutter", "log", "sawmill", "plank", "capsule"]
	return _tell(id, TALKS[id], more)


func _place(type: String) -> Dictionary:
	var tile := suggest(type)
	if choosing != "":
		var text := "Das kostet %s. Tippe auf „Bauen“." % Names.cost_text(type)
		if choosing != type:
			text = "Wähle zuerst: %s." % Names.BUILDINGS[type]
		return _tell("choose_" + type, text, {"type": type, "tile": tile, "point": "build" if choosing == type else type})
	return _tell("place_" + type, PLACES[type], {"type": type, "tile": tile, "hand": "tap"})


## Everything stands or is on its way: now the ship, step by step.
func _ship() -> Dictionary:
	var ship := level.ship
	if ship.working:
		return _tell("work%d" % ship.done, "Schau, wie alle mit anpacken!", {})
	var step_name: String = Names.SHIP[ship.done][1]
	if ship.problem() == "":
		if at_ship:
			return _tell("start%d" % ship.done, "Alles da! Tippe auf „%s“." % step_name, {"point": "ship"})
		return _tell("ship%d" % ship.done, "Genug Material fürs Raumschiff! Tippe darauf.",
			{"tile": level.eco.capsule()["tile"], "hand": "tap"})
	if not ship.allowed:
		return _tell("almost", "Alles geplant! Wenn alle Häuser stehen, kümmern wir uns ums Raumschiff.", {})
	var missing := []
	for w in ship.short():
		missing.append(Names.WARES[w])
	var text := "Als Nächstes: %s. Dafür fehlt noch %s. Schau den Glimmern solange zu." % [step_name,
		" und ".join(missing) if missing.size() < 3 else ", ".join(missing)]
	return _tell("material%d%s" % [ship.done, ship.short()], text, {})


func _tell(id: String, text: String, more: Dictionary) -> Dictionary:
	var out := {"index": 0, "count": 1, "id": id, "type": "", "tile": -1, "text": text, "done": false}
	out.merge(more, true)
	return out
