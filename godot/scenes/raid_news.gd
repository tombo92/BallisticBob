class_name RaidNews
extends RefCounted
## Tells of parties out of the camps, of towers they have taken, of
## buildings that fell, and of Glimmers who met Fizzers on the way.

const MOURN_EVERY := 20.0  ## seconds between two notices about somebody who fell

var _level: Level
var _gone := 0
var _taken := 0
var _slain := 0
var _fallen := 0
var _next_mourning := 0.0


## What a kept run brings along is no news.
func _init(level: Level) -> void:
	_level = level
	_slain = level.skirmish.slain
	_fallen = level.eco.fallen
	if level.raids != null:
		_gone = level.raids.gone
		_taken = level.raids.taken


## Calls `notify` (text, icon, seconds) for what is new.
func tell(notify: Callable) -> void:
	var raids := _level.raids
	var lost := raids != null and raids.taken > _taken
	if raids != null and raids.gone > _gone:
		Sfx.play("wave")
		var hidden := _level.combat.enemies.any(func(e: Dictionary) -> bool:
			return e.has("raid") and _level.eco.sight != null and not _level.eco.sight.knows(e["from"]))
		notify.call(Lang.t("Something moves in the fog: raiders want a watch post") if hidden
				else Lang.t("Raiders leave a camp: they want a watch post"), "wave", 4.0)
	if lost:
		Sfx.play("fall")
		notify.call(Lang.t("The Fizzers hold your watch post! Send a squad to win it back"), "tower", 6.0)
	elif _level.eco.fallen > _fallen:
		Sfx.play("fall")
		notify.call(Lang.t("A building has fallen"), "wave", 2.6)
	_fallen = _level.eco.fallen
	if raids != null:
		_gone = raids.gone
		_taken = raids.taken
	if _level.skirmish.slain > _slain and _level.eco.time > _next_mourning:
		_next_mourning = _level.eco.time + MOURN_EVERY
		notify.call(Lang.t("A Glimmer fell to the Fizzers on the way"), "glimmer", 3.0)
	_slain = _level.skirmish.slain
