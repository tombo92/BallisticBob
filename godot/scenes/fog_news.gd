class_name FogNews
extends RefCounted
## Tells what comes out of the fog: camps that were found, patrols that came
## home, and those that did not.

var _level: Level
var _known := {}  ## ids of the camps that are known
var _back := 0
var _lost := 0


## What a kept run brings along is no news.
func _init(level: Level) -> void:
	_level = level
	_back = level.eco.patrols.back
	_lost = level.eco.patrols.lost
	_new_camps()


func _new_camps() -> Array:
	if _level.army == null:
		return []
	var out := _level.army.camps.filter(func(c: Dictionary) -> bool:
		return not c["razed"] and not _known.has(c["id"]) and _level.eco.sight.knows(c["tile"]))
	for camp: Dictionary in out:
		_known[camp["id"]] = true
	return out.filter(func(c: Dictionary) -> bool: return not c.has("stolen"))


## Calls `notify` (text, icon, seconds) for what is new.
func tell(notify: Callable) -> void:
	var patrols := _level.eco.patrols
	var found := _new_camps()
	if not found.is_empty():
		var text := Lang.t("Something stands in the fog: a Fizzer camp!")
		if found[0].has("ink"):
			text = Lang.t("Lights in the fog: here live the Inkcaps.")
		elif found[0].has("cold"):
			text = Lang.t("An icy breath out of the fog: a cold tower!")
		Sfx.play("wave")
		notify.call(text, "foe", 5.0)
	elif patrols.lost > _lost:
		Sfx.play("fall")
		notify.call(Lang.t("A patrol has not come back out of the fog"), "shield", 5.0)
	elif patrols.back > _back:
		Sfx.play("done")
		notify.call(Lang.t("The patrol is back at the ship"), "shield", 3.0)
	_lost = patrols.lost
	_back = patrols.back
