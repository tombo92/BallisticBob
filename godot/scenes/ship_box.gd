class_name ShipBox
extends VBoxContainer
## The part of the side panel that rebuilds Bob's ship: the steps with what is
## done, what the next one is for and costs, and the button that starts it.

signal started(text: String)

var _ship: Shipwright
var _eco: Economy
var _width := 0.0
var _go: Button
var _work: Meter
var _shown := ""


func _init(level: Level, width: float) -> void:
	_ship = level.ship
	_eco = level.eco
	_width = width
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)


## The button, for the guide to point at.
func button() -> Button:
	return _go


## Call every frame. True when the box was built anew and may have grown.
func refresh() -> bool:
	if _work != null:
		_work.share = _ship.progress
	var short := _ship.short()
	var key := "%d:%s:%s" % [_ship.done, _ship.problem(), short]
	if key == _shown:
		return false
	_shown = key
	_work = null
	_go = null
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(_steps())
	if _ship.is_whole():
		add_child(UiKit.paragraph(Lang.t("It stands again!"), _width, 18, Palette.GOOD))
		return true
	var step: Array = Names.SHIP[_ship.done]
	add_child(UiKit.paragraph(step[2], _width, 17))
	if _ship.working:
		_work = Meter.new("hammer", Palette.ACCENT, _width)
		add_child(_work)
		return true
	var costs := UiKit.row(6)
	var need := _ship.cost()
	for w in need:
		var text := "%d/%d" % [mini(_eco.stored(w), need[w]), need[w]] if w in short else str(need[w])
		costs.add_child(UiKit.pill(Names.WARE_ICONS[w], text, Palette.SHORT if w in short else Palette.TEXT, 18)["root"])
	add_child(costs)
	if not _ship.allowed:
		add_child(UiKit.paragraph(Names.problem("ship later"), _width, 17, Palette.SHORT))
	_go = UiKit.action(step[1], "hammer", _start, true)
	_go.disabled = _ship.problem() != ""
	add_child(_go)
	return true


## One sign per step: done ones are green with a tick, the next one is lit.
func _steps() -> Control:
	var row := UiKit.row(5)
	for i in _ship.steps.size():
		var color := Palette.TEXT_DIM
		if i <= _ship.done:
			color = Palette.GOOD if i < _ship.done else Palette.ACCENT
		var title := Lang.t(Names.SHIP[i][0])
		if i < _ship.done:
			row.add_child(Icon.new("check", 18.0, color))
		else:
			title = "%d %s" % [i + 1, title]
		row.add_child(UiKit.label(title, 15, color, 550))
	return row


func _start() -> void:
	if _ship.start() == "":
		Sfx.play("build")
		started.emit(Lang.t(Names.SHIP[_ship.done][0]) + Lang.t(": everyone lends a hand"))
