class_name PuzzleScreen
extends CanvasLayer
## The puzzle workshop: all puzzles to choose from, and one of them to play
## with its task beside it. Opened from the menu, or from the build menu for
## the one puzzle a building needs.

signal solved(id: String)
signal closed

const SIDE := 320.0
const CHEER_AFTER := 1.1  ## the solved puzzle is looked at before the card covers it

var puzzle: Puzzle  ## the one being played, null in the list
var info := {}

var _unlocked := 1  ## highest level the player has reached
var _researched: Array = []
var _level: Level  ## the running level, whose store pays for hints; null from the menu
var _single := false  ## opened for one puzzle: closing leaves the workshop
var _root: Control
var _status: Label
var _hint: Button
var _go: Button
var _banner: Label
var _pick := 0
var _stage := 1


func _init(unlocked: int, researched: Array, level: Level = null) -> void:
	layer = 10
	_unlocked = unlocked
	_researched = researched
	_level = level
	_pick = randi()


func _ready() -> void:
	_root = UiKit.layer_root()
	add_child(_root)
	if info.is_empty():
		show_list()
	else:
		play(info["id"])


## Opens straight into the puzzle `id` ("trees" or "trees:2") and leaves when
## it is closed.
func only(id: String) -> void:
	_single = true
	_stage = int(id.get_slice(":", 1)) if ":" in id else 1
	info = Puzzles.by_id(id.get_slice(":", 0))


func _clear() -> void:
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()
	puzzle = null
	var back := ColorRect.new()
	back.color = Palette.CARD.darkened(0.35)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SafeRoot.bleed(back)
	_root.add_child(back)


func show_list() -> void:
	_clear()
	info = {}
	var box := UiKit.column(12)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 18)
	var head := UiKit.row(12)
	var title := UiKit.label(Lang.t("Puzzle Workshop"), 30, Palette.TEXT, 650)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := UiKit.icon_button("close", 56.0)
	x.name = "Close"
	x.pressed.connect(close)
	head.add_child(x)
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for entry in Puzzles.ALL:
		grid.add_child(_tile(entry))
	box.add_child(grid)
	_root.add_child(box)


func _tile(entry: Dictionary) -> Button:
	var open: bool = entry["level"] <= _unlocked
	var done: bool = entry["unlocks"].all(func(t: String) -> bool: return t in _researched)
	var b := UiKit.button("")
	b.name = entry["id"]
	b.disabled = not open
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UiKit.column(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 6)
	v.offset_bottom = -10
	var pic := TextureRect.new()
	pic.texture = Brush.pic(entry["icon"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if open else Color(0.45, 0.45, 0.55)
	v.add_child(pic)
	var note := Lang.t("Opens with level %d") % entry["level"]
	if open:
		note = Lang.t("Researched") if done else Lang.t(entry["topic"])
	var tint := Palette.GOOD if done and open else Palette.TEXT_DIM
	for line: Array in [[entry["name"], 19, Palette.TEXT, 600], [note, 14, tint, 450]]:
		var l := UiKit.label(line[0], line[1], line[2], line[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		v.add_child(l)
	b.add_child(v)
	b.pressed.connect(play.bind(entry["id"]))
	return b


## What the puzzle researches, by name.
static func reward_text(entry: Dictionary) -> String:
	if "drone" in entry["unlocks"]:
		return Lang.t("All building sites 25 % faster")
	return ", ".join(entry["unlocks"].map(func(t: String) -> String: return Lang.t(Names.BUILDINGS[t])))


func play(id: String) -> void:
	_clear()
	info = Puzzles.by_id(id)
	_pick += 1
	puzzle = Puzzles.make(id, _pick, _stage)
	puzzle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	puzzle.offset_right = -SIDE
	puzzle.solved.connect(_on_solved)
	_root.add_child(puzzle)
	var card := UiKit.card()
	card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	card.offset_left = -SIDE + 8
	card.offset_top = 8
	card.offset_right = -8
	card.offset_bottom = -8
	var v := UiKit.column(5 if UiKit.small else 10)
	v.add_child(UiKit.label(info["name"], 26, Palette.TEXT, 650))
	var reward := reward_text(info) if _stage == 1 else Lang.t("Stage %d of 4") % _stage
	var topic := "%s · %s" % [Lang.t(info["topic"]), reward]
	v.add_child(UiKit.paragraph(topic, SIDE - 44, 14 if UiKit.small else 16, Palette.ACCENT))
	var words := Lang.t(info["rule"])
	if _stage > 1:
		words = "%s %s" % [Lang.t(Puzzles.STAGES[id][_stage - 2]), words]
	var rule := UiKit.paragraph(words, SIDE - 44, 16 if _stage == 1 and not UiKit.small else 14)
	rule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rule.clip_text = true
	v.add_child(rule)
	_status = UiKit.paragraph("", SIDE - 44, 18, Palette.ACCENT)
	_status.name = "Status"
	v.add_child(_status)
	_banner = UiKit.paragraph("", SIDE - 44, 20, Palette.GOOD)
	_banner.name = "Banner"
	_banner.visible = false
	v.add_child(_banner)
	_go = UiKit.button(puzzle.go_text, true)
	_go.name = "Go"
	_go.visible = puzzle.go_text != ""
	_go.pressed.connect(puzzle.go)
	v.add_child(_go)
	var keys := UiKit.row(8)
	_hint = UiKit.button(Lang.t("Hint: %d planks") % info["cost"] if _level != null else Lang.t("Hints in a level"))
	_hint.name = "Hint"
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.pressed.connect(take_hint)
	keys.add_child(_hint)
	var again := UiKit.icon_button("retry")
	again.name = "Again"
	again.pressed.connect(func() -> void: play(id))
	keys.add_child(again)
	var x := UiKit.icon_button("close")
	x.name = "Back"
	x.pressed.connect(close if _single else show_list)
	keys.add_child(x)
	v.add_child(keys)
	card.add_child(v)
	_root.add_child(card)
	_process(0.0)


## A hint is paid with planks from the store of the running level. It is not
## given if the level could not be finished without them.
func take_hint() -> void:
	if not can_pay() or puzzle == null:
		Sfx.play("no")
		return
	if puzzle.hint():
		_level.eco.capsule()["stock"][Economy.Ware.PLANK] -= info["cost"]


func can_pay() -> bool:
	if _level == null:
		return false
	var stock: Dictionary = _level.eco.capsule()["stock"]
	var have: int = stock.get(Economy.Ware.PLANK, 0)
	if have < info["cost"]:
		return false
	stock[Economy.Ware.PLANK] = have - info["cost"]
	var stuck := _level.is_stuck()
	stock[Economy.Ware.PLANK] = have
	return not stuck


func _on_solved() -> void:
	var learned: Array = info["unlocks"] if _stage == 1 else ["%s:%d" % [info["id"], _stage]]
	for t: String in learned:
		if not t in _researched:
			_researched.append(t)
	solved.emit(info["id"])
	_banner.text = Lang.t("Researched: %s") % (reward_text(info) if _stage == 1 else Lang.t("Stage %d of 4") % _stage)
	_banner.visible = true
	UiKit.arrive(_banner)
	Sfx.play("win")
	var x: Button = _root.find_child("Back", true, false)
	UiKit.style(x, true)
	_celebrate()


## The card that says it is done and leads straight back.
func _celebrate() -> void:
	var sheet := CenterContainer.new()
	sheet.name = "Done"
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_right = -SIDE
	sheet.modulate.a = 0.0
	sheet.visible = false
	var card := UiKit.card()
	var v := UiKit.column(12)
	for line: Array in [[Lang.t("Solved!"), 34, Palette.GOOD], [_banner.text, 18, Palette.TEXT]]:
		var l := UiKit.label(line[0], line[1], line[2], 650)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var on := UiKit.button(Lang.t("Back to the village") if _level != null else Lang.t("All puzzles"), true, 280.0)
	on.name = "Onward"
	on.pressed.connect(close if _single else show_list)
	v.add_child(on)
	card.add_child(v)
	sheet.add_child(card)
	_root.add_child(sheet)
	var tween := sheet.create_tween()
	tween.tween_interval(CHEER_AFTER)
	tween.tween_callback(sheet.show)
	tween.tween_property(sheet, "modulate:a", 1.0, 0.3)


func close() -> void:
	closed.emit()
	queue_free()


func _process(_delta: float) -> void:
	if puzzle == null:
		return
	_status.text = puzzle.status()
	_hint.disabled = puzzle.done or not can_pay()
	if not puzzle.done:
		_banner.visible = puzzle.is_lost()
		if _banner.visible:
			_banner.text = puzzle.lost_text
			_banner.add_theme_color_override("font_color", Palette.SHORT)
		else:
			_banner.add_theme_color_override("font_color", Palette.GOOD)
