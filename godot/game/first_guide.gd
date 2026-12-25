class_name FirstGuide
extends Tutorial
## Bob's guide through level 1, one small thing at a time: look around, what
## the stock is, the first building with every tap shown, the chain from log
## to plank, and a first Rauscher to shoot. The interface reports what the
## player did (`turned`, `zoomed`, read()); everything else is read from the
## level, so building ahead of the guide is fine and it catches up.
##
## More fields of a step: "next" shows a button to go on, "hand" is the
## gesture to show ("tap", "turn", "zoom"), "point" the part of the interface
## it means, "hold" stops the clock while Bob talks.

const TURN := 0.7  ## radians that count as having looked around
const ZOOM := 0.3
const TALKS := {
	"hello": "Aua! Hallo, ich bin Bob. Mein Raumschiff ist hin, aber der Krater ist hübsch. Hier fangen wir an!",
	"turn": "Schau dich erst mal um: Wisch über den Planeten und dreh ihn.",
	"zoom": "Näher ran geht auch: Zieh zwei Finger auseinander oder dreh am Mausrad.",
	"stock": "Mehr war aus dem Wrack nicht zu retten. Das reicht genau für drei Gebäude, also gut überlegen!",
	"watch": "Schau: Ein Träger bringt das Material, der Bauarbeiter hämmert. Das machen sie ganz allein.",
	"speed": "Geht dir das zu langsam? Tippe auf 1x, dann läuft die Zeit schneller.",
	"chain": "So hängt es zusammen: Pilzfäller, Stamm, Säge, Platte, Vorrat. Fehlt ein Glied, steht alles still.",
}
const PLACES := {
	"woodcutter": "Wir brauchen Holz! Tippe auf die Wiese im Lichtstrahl.",
	"quarry": "Jetzt Gestein. Der Steinbruch muss nah an die Felsen. Tippe auf den Lichtstrahl.",
	"sawmill": "Stämme allein helfen nicht. Tippe auf den Lichtstrahl und baue eine Säge.",
	"outpost": "Der Baron weiß jetzt, wo wir sind. Wir brauchen einen Wachposten, er schießt auf Rauscher.",
}

var turned := 0.0  ## radians the player has turned the planet
var zoomed := 0.0
var speed_used := false
var choosing := ""  ## building type picked in the open build menu, "" if it is closed

var _read := {}


## The player has tapped "Weiter".
func read(id: String) -> void:
	_read[id] = true


func step() -> Dictionary:
	if level.result != "":
		return _tell("", "", {"done": true})
	var began := level.eco.buildings.size() > 1
	if not began:
		for id in ["hello", "turn", "zoom", "stock"]:
			if not _passed(id):
				return _talk(id)
	var need: Dictionary = level.goal["buildings"]
	for type: String in need:
		if level.count_placed(type) < int(need[type]):
			return _place(type)
		for id in {"woodcutter": ["watch", "speed"], "sawmill": ["chain"]}.get(type, []):
			if not _passed(id):
				return _talk(id)
	return _wait()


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
	var more := {"next": true, "hold": id in ["hello", "turn", "zoom", "stock"]}
	match id:
		"turn", "zoom":
			more["hand"] = id
		"stock", "speed":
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


## Everything stands or is on its way.
func _wait() -> Dictionary:
	var combat := level.combat
	if not combat.enemies.is_empty():
		return _tell("fight", "Da ist einer! Keine Angst, der Wachposten passt auf. Dreh den Planeten und schau zu.", {})
	if combat.time_to_next_wave() >= 0.0:
		return _tell("alarm", "Alarm! Ein Rauscher ist unterwegs. Die roten Punkte zeigen, wo er laufen wird.", {})
	var post := {}
	for b in level.eco.buildings:
		if b["type"] == "outpost" and b["state"] != Economy.State.DESTROYED:
			post = b
	if not post.is_empty():
		for ware in [Economy.Ware.PLANK, Economy.Ware.STONE]:
			var missing: int = Economy.TYPES["outpost"]["cost"][ware] - post["delivered"].get(ware, 0)
			if missing > 0 and post["state"] == Economy.State.CONSTRUCTION:
				var maker := "Säge" if ware == Economy.Ware.PLANK else "Steinbruch"
				var text := "Dem Wachposten fehlen noch %s. %s liefert sie." % [
					Names.count(ware, missing), "Deine Säge" if maker == "Säge" else "Dein Steinbruch"]
				if missing == 1:
					text = text.replace("fehlen", "fehlt").replace("liefert sie", "liefert ihn" if maker != "Säge" else "liefert sie")
				return _tell("material%d%d" % [ware, missing], text, {})
	return _tell("wait", "Gleich fertig! Schau zu, wie die Glimmer bauen.", {})


func _tell(id: String, text: String, more: Dictionary) -> Dictionary:
	var out := {"index": 0, "count": 1, "id": id, "type": "", "tile": -1, "text": text, "done": false}
	out.merge(more, true)
	return out
