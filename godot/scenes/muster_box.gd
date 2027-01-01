class_name MusterBox
extends PanelContainer
## The warriors at a glance: how many of each kind wait at the ship and can be
## placed, how many are out already, and who is in the drill.

const WIDTH := 330.0
const COLUMN := 62.0

var _level: Level
var _rows: GridContainer
var _shown := []
var _posts: Label
var _drill: Label


func _init(level: Level) -> void:
	_level = level
	name = "Muster"
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var card := UiKit.card(10)
	add_theme_stylebox_override("panel", card.get_theme_stylebox("panel"))
	card.free()
	var all := UiKit.column(6)
	_rows = GridContainer.new()
	_rows.columns = 3
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("h_separation", 8)
	_rows.add_theme_constant_override("v_separation", 3)
	all.add_child(_rows)
	_posts = UiKit.paragraph("", WIDTH, 15, Palette.TEXT)
	_posts.visible = level.eco.garrison != null
	all.add_child(_posts)
	_drill = UiKit.paragraph("", WIDTH, 15, Palette.ACCENT)
	all.add_child(_drill)
	if level.army != null:
		all.add_child(UiKit.paragraph(
				Lang.t("Guards walk to the posts by themselves. Send the others: tap a camp, a rock or a wood."), WIDTH, 14))
	add_child(all)
	refresh()


static func title(kind: String) -> String:
	if kind == "sergeant":
		return Lang.t("Sergeants")
	return Lang.t("Veterans") if kind == "veteran" else Lang.t(Names.KINDS[kind])


## Call every frame while it is open.
func refresh() -> void:
	var now := Muster.of(_level)
	if now != _shown:
		_shown = now
		_fill()
	if _posts.visible:
		_posts.text = Lang.t("Places in watch posts filled: %d of %d") % Muster.posts(_level)
	var lines := PackedStringArray()
	for b in _level.eco.buildings:
		if b["type"] == "barracks" and b["state"] == Economy.State.ACTIVE and _level.army != null:
			var text := DrillRow.training_text(_level, b)
			if text != "":
				lines.append(text)
	_drill.text = "\n".join(lines)
	_drill.visible = not lines.is_empty()


func _fill() -> void:
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_line(Lang.t("Warriors"), Lang.t("Ready"), Lang.t("Out"), 14, Palette.TEXT_DIM)
	for one: Dictionary in _shown:
		_line(title(one["kind"]), str(one["home"]), str(one["out"]), 18, Palette.TEXT, one["home"] > 0)


func _line(what: String, home: String, away: String, size_of: int, color: Color, lit := false) -> void:
	var first := UiKit.label(what, size_of, color)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(first)
	for text: String in [home, away]:
		var number := UiKit.label(text, size_of, Palette.ACCENT if lit and text == home else color, 600)
		number.custom_minimum_size.x = COLUMN
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(number)
