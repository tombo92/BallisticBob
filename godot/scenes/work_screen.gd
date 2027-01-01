class_name WorkScreen
extends CanvasLayer
## A machine is put together (puzzles/workpieces.gd): at its building site in
## the running level, with the real house beside it, or once more from the map
## of what the village knows.

signal solved(type: String)
signal closed(to_map: bool)

const ARRIVE := 0.55  ## share of the dive after which the wall is there
const SAY := 300.0  ## width of what Bob says
const SAY_SMALL := 232.0

var type := ""
var work: Workpiece

var _dive: CloseUp  ## null without a level
var _root: Control
var _stage: Control  ## what fades in once the camera is there
var _said: Label
var _keys: HBoxContainer
var _end: PanelContainer


func _init(building: String, dive: CloseUp = null) -> void:
	layer = 11
	type = building
	_dive = dive


func _ready() -> void:
	_root = UiKit.layer_root()
	add_child(_root)
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_stage)
	work = Workpieces.make(type)
	work.live = _dive != null
	work.backdrop = work.entry["backdrop"]
	work.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	work.solved.connect(_on_solved)
	_stage.add_child(work)
	if _dive != null:
		_stage.modulate.a = 0.0
	_stage.add_child(_speech())
	_keys = UiKit.row(8)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var later := UiKit.button(Lang.t("Later"), false, 100.0)
	later.name = "Later"
	later.pressed.connect(close)
	_keys.add_child(later)
	var help := UiKit.button(Lang.t("Help me"), false, 120.0)
	help.name = "Help"
	help.pressed.connect(func() -> void: work.hint())
	_keys.add_child(help)
	_stage.add_child(_keys)


## Bob and what he says, at the top left.
func _speech() -> Control:
	var card := UiKit.card(8.0)
	card.position = Vector2(10, 8)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.row(8)
	var bob := TextureRect.new()
	bob.texture = Brush.pic("bob")
	bob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bob.custom_minimum_size = Vector2(44, 60)
	row.add_child(bob)
	var wide := (SAY_SMALL if UiKit.small else SAY) - 52.0
	_said = UiKit.paragraph(work.say(), wide, 15 if UiKit.small else 18, Palette.TEXT)
	_said.name = "Said"
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_said)
	card.add_child(row)
	return card


func _process(_delta: float) -> void:
	if _dive != null and is_instance_valid(_dive) and _end == null:
		_stage.modulate.a = smoothstep(ARRIVE, 1.0, _dive.share)
	if _said.text != work.say():
		_said.text = work.say()
		(_said.get_parent().get_parent() as Control).reset_size()
	if _end == null and work.is_open():
		_show_end()


func _on_solved() -> void:
	_keys.visible = false
	solved.emit(type)
	Sfx.play("win")


## What the village has learned, and the way on.
func _show_end() -> void:
	(_said.get_parent().get_parent() as Control).visible = false
	_end = UiKit.card()
	_end.name = "End"
	_end.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_end.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var v := UiKit.column(8)
	var wide := SAY_SMALL + 60.0 if UiKit.small else SAY + 60.0
	v.add_child(UiKit.paragraph(Lang.t(work.entry["learned"]), wide, 22, Palette.ACCENT))
	v.add_child(UiKit.paragraph(Lang.t(work.entry["more"]), wide, 16, Palette.TEXT))
	var keys := UiKit.row(8)
	var on := UiKit.button(Lang.t("Go on"), true, 120.0)
	on.name = "Onward"
	on.pressed.connect(close)
	keys.add_child(on)
	var map := UiKit.button(Lang.t("What we know"), false, 150.0)
	map.name = "Map"
	map.pressed.connect(close.bind(true))
	keys.add_child(map)
	v.add_child(keys)
	_end.add_child(v)
	_stage.add_child(_end)
	UiKit.arrive(_end)


func close(to_map := false) -> void:
	if _stage.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return  # on its way out already
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _dive == null:
		_leave(to_map)
		return
	set_process(false)
	_stage.create_tween().tween_property(_stage, "modulate:a", 0.0, 0.25)
	_dive.leave(_leave.bind(to_map))


func _leave(to_map: bool) -> void:
	closed.emit(to_map)
	queue_free()
