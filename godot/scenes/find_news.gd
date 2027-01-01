class_name FindNews
extends RefCounted
## Tells of the ruins of the first village as soon as they lie inside the border.

var _level: Level
var _told: Array[int] = []  ## tiles of the ruins that were told


## A run taken up again has told its ruins before.
func _init(level: Level) -> void:
	_level = level
	_new_finds()


func _new_finds() -> Array:
	if _level.finds == null or _level.finds.found() == _told.size():
		return []
	var out := _level.finds.spots.filter(func(s: Dictionary) -> bool: return s["found"] and not s["tile"] in _told)
	for spot: Dictionary in out:
		_told.append(spot["tile"])
	return out


## Calls `notify` (text, icon, seconds) for what is new.
func tell(notify: Callable) -> void:
	for spot: Dictionary in _new_finds():
		notify.call(Lang.t(spot["text"]), "capsule", 7.0)
		Sfx.play("bonus")
