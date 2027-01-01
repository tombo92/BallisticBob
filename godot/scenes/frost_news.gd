class_name FrostNews
extends RefCounted
## Tells on the moon when somebody came out of the ice, when a cold tower turns
## round, and when a stove goes out.

var _level: Level
var _freed := -1
var _camps := 0
var _out := 0


func _init(level: Level) -> void:
	_level = level


## Calls `notify` (text, icon, seconds) for what is new.
func tell(notify: Callable) -> void:
	var freed := _level.eco.frost.freed()
	if freed > _freed and _freed >= 0:
		Sfx.play("bonus")
		notify.call(Lang.t("The ice breaks: these Glimmers join you"), "glimmer", 4.0)
	_freed = freed
	var camps := _level.army.camps_left() if _level.army != null else 0
	if camps < _camps:
		var all_but_one: bool = camps == 1 and _level.army.next_camp().get("last", false)
		notify.call(Lang.t("The cold machine stands alone now: storm it") if all_but_one
				else Lang.t("The tower turns round: now it warms the ground"), "tower", 5.0)
	_camps = camps
	var out := _level.eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == "stove" and Frost.heats(b) and b["timer"] <= 0.0).size()
	if out > _out:
		Sfx.play("no")
		notify.call(Lang.t("A stove has gone out: it needs dried stalks"), "stove", 4.0)
	_out = out
