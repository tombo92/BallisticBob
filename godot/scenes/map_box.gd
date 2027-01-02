class_name MapBox
extends PanelContainer
## The map, folded out under the stock: PlanetMap and how much is explored.

signal picked(tile: int)

const SIDE := 340.0
const SIDE_SMALL := 236.0  ## on a phone

var _level: Level
var _map: PlanetMap
var _share: Label


func _init(level: Level, view: PlanetView) -> void:
	_level = level
	name = "Map"
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var card := UiKit.card(10)
	add_theme_stylebox_override("panel", card.get_theme_stylebox("panel"))
	card.free()
	_map = PlanetMap.new(level, view, SIDE_SMALL if UiKit.small else SIDE)
	_map.picked.connect(func(tile: int) -> void: picked.emit(tile))
	_share = UiKit.label("", 16, Palette.TEXT_DIM)
	if UiKit.small:
		# Beside the disc: there is no height to give away.
		var line := UiKit.row(8)
		line.add_child(_map)
		var side := UiKit.column(6)
		var shut := UiKit.icon_button("close", 50.0)
		shut.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		shut.pressed.connect(hide)
		side.add_child(shut)
		_share.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_share.custom_minimum_size.x = 84
		side.add_child(_share)
		line.add_child(side)
		add_child(line)
	else:
		var all := UiKit.column(6)
		UiKit.heading(all, "map", Lang.t("Map"), hide)
		all.add_child(_map)
		_share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		all.add_child(_share)
		add_child(all)
	refresh()


## Call every frame while it is open.
func refresh() -> void:
	var text := Lang.t("Explored: %d of 100") % floori(_level.eco.sight.share() * 100.0 + 0.001)
	if text != _share.text:
		_share.text = text
