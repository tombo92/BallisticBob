class_name DrillRow
extends VBoxContainer
## What a barracks drills: attackers for the squads, and guards for the posts.

signal chosen(text: String)

var _buttons := {}
var _barracks: Dictionary
var _level: Level
var _now: Label


func _init(level: Level, b: Dictionary, width: float) -> void:
	_barracks = b
	_level = level
	name = "Drill"
	_add(level.army.kinds, width)
	if level.eco.garrison != null:
		_add(Garrison.COST.keys(), width)
	_now = UiKit.paragraph("", width, 15, Palette.TEXT)
	_now.name = "Drilling"
	add_child(_now)
	_light()
	_tell()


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


func _process(_delta: float) -> void:
	_tell()


## Who is in the drill at `b` and for how long still, or "".
static func training_text(level: Level, b: Dictionary) -> String:
	var kind: String = b.get("training", "")
	if kind == "":
		return ""
	var left: float = (Army.DRILL - b["drilled"]) / level.eco.vigor / level.army.drill_speed / Economy.PACE
	return Lang.t("In training: %s, %d s") % [_title(kind), ceili(left)]


## That, or what the next one waits for, and how many are at home.
func _tell() -> void:
	var eco := _level.eco
	var chosen_kind: String = _barracks.get("drill", "")
	var text := training_text(_level, _barracks)
	if text == "" and chosen_kind != "":
		var price: Dictionary = Garrison.COST.get(chosen_kind, Army.COST)
		if not price.keys().all(func(w: int) -> bool: return eco.stored(w) >= price[w]):
			text = Lang.t("Waiting for wares")
		elif eco.people != null and eco.people.free < 1:
			text = Lang.t("Waiting for a free Glimmer")
		elif chosen_kind == "veteran" and not eco.powered:
			text = Lang.t("Waiting for power")
		elif not Garrison.COST.has(chosen_kind) and _level.army.count() >= Army.CAP:
			text = Lang.t("No room for more attackers")
	var guards := eco.garrison.home.size() if eco.garrison != null else 0
	_now.text = Lang.t("At home: %d guards, %d attackers") % [guards, _level.army.at_home()]
	if text != "":
		_now.text = text + "\n" + _now.text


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
