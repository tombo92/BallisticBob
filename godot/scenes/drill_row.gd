class_name DrillRow
extends VBoxContainer
## What a barracks drills: attackers for the squads, and guards for the posts.

signal chosen(text: String)

var _buttons := {}
var _barracks: Dictionary


func _init(level: Level, b: Dictionary, width: float) -> void:
	_barracks = b
	name = "Drill"
	_add(Army.KINDS, width)
	if level.eco.garrison != null:
		_add(Garrison.COST.keys(), width)
	_light()


func _add(kinds: Array, width: float) -> void:
	var row := UiKit.row(6)
	for kind: String in kinds:
		var one := UiKit.button(_title(kind), false, int((width - 6 * (kinds.size() - 1)) / kinds.size()))
		one.name = "Drill_" + kind
		one.add_theme_font_size_override("font_size", 14)
		one.pressed.connect(_pick.bind(kind))
		row.add_child(one)
		_buttons[kind] = one
	add_child(row)


static func _title(kind: String) -> String:
	if kind == "guard":
		return Lang.t("Guard")
	return Lang.t("Veteran") if kind == "veteran" else Lang.t(Names.KINDS[kind])


func _pick(kind: String) -> void:
	_barracks["drill"] = "" if _barracks.get("drill", "") == kind else kind
	Sfx.play("tap")
	_light()
	if _barracks["drill"] == "":
		return
	if kind == "guard":
		chosen.emit(Lang.t("Drilling guards: 1 metal each"))
	elif kind == "veteran":
		chosen.emit(Lang.t("Drilling veterans: 2 metal each, with power"))
	else:
		chosen.emit(Lang.t("Drilling: 1 food and 1 metal each"))


func _light() -> void:
	for kind: String in _buttons:
		UiKit.style(_buttons[kind], _barracks.get("drill", "") == kind)
