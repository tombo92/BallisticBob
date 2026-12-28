class_name ChoiceBox
extends VBoxContainer
## A row of tiles of which one is lit, and below it what that one is good for
## and what it costs. Used in SidePanel for what a watch post is fitted with
## and where the power of a reactor goes.

signal picked(id: String)

const GAP := 8.0

var choice := ""

var _tiles := {}
var _options: Dictionary
var _good: Label
var _but: Label


## `options`: id -> {icon, name, text, but}, as in Names.FITTINGS.
## `low`: names only, for a panel that has more to show.
func _init(options: Dictionary, width: float, low := false) -> void:
	_options = options
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	var row := UiKit.row(int(GAP))
	add_child(row)
	for id: String in options:
		var b := _tile(options[id], (width - GAP * (options.size() - 1)) / options.size(), low)
		b.pressed.connect(func() -> void: picked.emit(id))
		_tiles[id] = b
		row.add_child(b)
	_good = UiKit.paragraph("", width, 16, Palette.GOOD)
	_but = UiKit.paragraph("", width, 16, Palette.SHORT)
	add_child(_good)
	add_child(_but)


func tile(id: String) -> Button:
	return _tiles.get(id)


## Lights the tile `id` and says what it means.
func light(id: String) -> void:
	choice = id
	for t in _tiles:
		UiKit.style(_tiles[t], t == id)
		_tiles[t].get_node("Column/Name").add_theme_color_override("font_color",
			Palette.INK if t == id else Palette.TEXT)
	_good.text = "+ " + Lang.t(_options[id]["text"])
	_but.text = "− " + Lang.t(_options[id]["but"])


static func _tile(option: Dictionary, width: float, low: bool) -> Button:
	var b := UiKit.button("")
	b.custom_minimum_size = Vector2(width, 44 if low else 70)
	var v := UiKit.column(0)
	v.name = "Column"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 12 if low else 6
	if not low:
		var pic := Icon.new(option["icon"], 34.0)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
	var l := UiKit.label(option["name"], 15, Palette.TEXT, 500)
	l.name = "Name"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	b.add_child(v)
	return b
