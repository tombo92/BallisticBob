class_name PhonePanel
extends SidePanel
## The side panel on a phone. What stands on a tile is told in the same card,
## but building has no menu beside the planet: a sheet with big, named houses
## comes up, and once one is picked only a low bar stays, so nearly the whole
## screen is free to move the house about.

const NEAR := 4  ## steps around the wanted place that are searched for a free one
const GAP := 6.0
const TILE := 80.0  ## height of a house in the sheet
const CALM := 0.3  ## seconds the new bar ignores a finger that taps twice
const LINE := 236.0  ## width of the words in the bar

var _dock: VBoxContainer  ## sheet or bar, in the middle of the lower edge
var _go: Button
var _swap: Button  ## the picked house in the bar: brings the sheet back
var _costs: HBoxContainer
var _told: Label


func _ready() -> void:
	super()
	_dock = UiKit.column(4)
	_dock.name = "Dock"
	_dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dock.offset_bottom = -6
	_dock.visible = false
	add_child(_dock)


func is_building() -> bool:
	return visible and _dock.visible


## The bar and the sheet take nothing from the planet's sides.
func taken() -> float:
	return 0.0 if _dock.visible else super()


func card_top() -> float:
	return INF if _dock.visible else super()


func part(name: String) -> Control:
	if not _dock.visible:
		return super(name)
	if type == "":
		return _tile_or_filter(name)
	if name == "build":
		return _go
	return _swap if name in level.allowed else null


func close() -> void:
	super()
	_dock.visible = false


func open(at: int, point := Vector3.ZERO) -> void:
	_dock.visible = false
	_card.visible = true
	super(at, point)


func _open_building(b: Dictionary) -> void:
	super(b)
	if _repair != null and _repair.visible:
		_make_room(true)


## A house that is hurt offers its repair and nothing else to press.
func _make_room(hurt: bool) -> void:
	super(hurt)
	if _pages.has("store"):
		for c: Node in _pages["store"].get_children():
			if c is Button:
				(c as Button).visible = not hurt


## All houses to choose from, for a place near `point`.
func offer(point: Vector3) -> void:
	close()
	_wish = point
	tile = view.nearest_tile(point)
	_start_dock()
	_show_sheet()


## Straight to the bar with a `wanted` near tile `at`.
func take(wanted: String, at: int) -> void:
	close()
	_wish = level.eco.planet.centers[at]
	tile = at
	_start_dock()
	pick(wanted)


func _start_dock() -> void:
	_start("hammer", "Build")
	_card.visible = false
	visible = true


func _open_build_menu() -> void:
	if type == "" and guide is FirstGuide:
		type = guide.step()["type"]
	_start_dock()
	if type == "":
		_show_sheet()
	else:
		pick(type)


func _empty_dock() -> void:
	for c in _dock.get_children():
		_dock.remove_child(c)
		c.queue_free()
	_tiles.clear()
	_filter = null
	_shown = ""
	_dock.visible = true


# --- The sheet ------------------------------------------------------------------------


func _show_sheet(fresh := true) -> void:
	type = ""
	view.hand.let_go()
	view.marks.mark_area(PackedInt32Array())
	_empty_dock()
	var top := UiKit.row(8)
	top.alignment = BoxContainer.ALIGNMENT_END
	_dock.add_child(top)
	if BuildFilter.needed(level.allowed):
		_filter = BuildFilter.new(level.allowed, _group)
		_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_filter.chosen.connect(_on_filter)
		top.add_child(_filter)
	var x := UiKit.icon_button("close")
	x.name = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	var card := UiKit.card(8)
	var rows := UiKit.column(int(GAP))
	card.add_child(rows)
	_dock.add_child(card)
	var all := level.allowed.size()
	var columns := all if all < 10 else ceili(all / 2.0)
	var full := size.x - 24.0
	var tile_size := Vector2(minf(104.0, floorf((full - GAP * (columns - 1)) / columns)), TILE)
	if _group != BuildFilter.ALL:
		# As big a sheet as with all of them, so the filters stay under the finger.
		rows.custom_minimum_size.x = tile_size.x * columns + GAP * (columns - 1)
		columns = _offered().size()
		tile_size = Vector2(minf(128.0, floorf((full - GAP * (columns - 1)) / columns)), TILE * 2.0 + GAP)
	var row: HBoxContainer
	for t: String in _offered():
		if _tiles.size() % columns == 0:
			row = UiKit.row(int(GAP))
			if _group != BuildFilter.ALL:
				row.alignment = BoxContainer.ALIGNMENT_CENTER
			rows.add_child(row)
		_tiles[t] = _sheet_tile(t, tile_size)
		row.add_child(_tiles[t])
	_dock.reset_size()
	if fresh:
		UiKit.arrive(card, 0, 0.96)


func _on_filter(group: String) -> void:
	_group = group
	_show_sheet(false)


func _sheet_tile(t: String, room: Vector2) -> Button:
	var b := UiKit.button("")
	b.name = "Tile_" + t
	b.custom_minimum_size = room
	var big := room.y > TILE
	var v := UiKit.column(0)
	v.name = "Column"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 16 if big else 4
	v.offset_bottom = -6
	var works := level.order_problem(t) == ""
	var pic := Icon.new(t, 76.0 if big else 34.0, Color(1, 1, 1, 1.0 if works else 0.45))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var l := UiKit.paragraph(Names.BUILDINGS[t], room.x - 4.0, 17 if big else 14,
			Color(Palette.TEXT, 1.0 if works else 0.7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", -3)
	v.add_child(l)
	b.add_child(v)
	_mark_locked(b, t)
	b.pressed.connect(pick.bind(t))
	return b


# --- The bar --------------------------------------------------------------------------


## Takes the house in the hand. Without room at the wanted place it goes to the
## nearest one that has some.
func pick(t: String) -> void:
	type = t
	if level.order_problem(t) in ["", "needs research"] and level.eco.sites.settle(t, _wish).is_empty():
		var free := free_near(t, tile)
		if free != -1:
			_wish = level.eco.planet.centers[free]
			tile = free
	_show_bar()
	view.hand.hold(t, _wish)
	view.focus_tile(tile)
	_refresh_build()


func free_near(t: String, at: int) -> int:
	for near in level.eco.planet.tiles_within(at, NEAR):
		if level.eco.site_problem(t, near) == "" \
				and not level.eco.sites.settle(t, level.eco.planet.centers[near]).is_empty():
			return near
	return -1


func _show_bar() -> void:
	_empty_dock()
	var card := UiKit.card(7)
	_dock.add_child(card)
	var row := UiKit.row(8)
	card.add_child(row)
	_swap = UiKit.icon_button(type)
	_swap.name = "Swap"
	_swap.pressed.connect(_show_sheet)
	row.add_child(_swap)
	var words := UiKit.column(1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.custom_minimum_size.x = LINE
	var head := UiKit.row(8)
	head.add_child(UiKit.label(Names.BUILDINGS[type], 17, Palette.TEXT, 600))
	_costs = UiKit.row(6)
	head.add_child(_costs)
	words.add_child(head)
	_told = UiKit.paragraph("", LINE, 14)
	_told.name = "Told"
	_told.max_lines_visible = 2
	_told.add_theme_constant_override("line_spacing", -2)
	words.add_child(_told)
	row.add_child(words)
	var turn := UiKit.icon_button("retry")
	turn.name = "Turn"
	turn.pressed.connect(view.hand.turn)
	row.add_child(turn)
	var research := type in level.locked
	_go = UiKit.button(Lang.t("Solve puzzle") if research else Lang.t("Build"), true, 116.0)
	_go.name = "Build"
	_go.pressed.connect(_research if research else build)
	row.add_child(_go)
	_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go.create_tween().tween_property(_go, "mouse_filter", Control.MOUSE_FILTER_STOP, 0.0).set_delay(CALM)
	var x := UiKit.icon_button("close")
	x.name = "Close"
	x.pressed.connect(close)
	row.add_child(x)
	_dock.reset_size()


func researched() -> void:
	super()
	if _dock.visible and type != "":
		pick(type)


func _light_menu() -> void:
	pass  # the sheet is gone by the time a house is picked


func _fill_detail(problem: String, cost: Dictionary, short: Array, reach: PackedInt32Array,
		path: PackedInt32Array) -> void:
	for c in _costs.get_children():
		_costs.remove_child(c)
		c.queue_free()
	for w: int in cost:
		_costs.add_child(Icon.new(Names.WARE_ICONS[w], 20.0))
		_costs.add_child(UiKit.label(str(cost[w]), 16, Palette.SHORT if w in short else Palette.TEXT, 600))
	var advice := _advice(problem, reach, path)
	_tell(advice[0], advice[1])
	_go.disabled = problem != "" and not type in level.locked


## The place weighs more than what the house is for.
func _tell_around(around: Dictionary, path: PackedInt32Array) -> void:
	if path.is_empty() and not type in level.locked:
		_tell(around["text"], Palette.GOOD if around["gain"] > 0.0 else Palette.SHORT)


func _tell(text: String, color: Color) -> void:
	_told.text = text
	_told.add_theme_color_override("font_color", color)
	_dock.reset_size()
