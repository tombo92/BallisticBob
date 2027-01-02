class_name MapScreen
extends CanvasLayer
## The map of what the village knows, with a card about the chosen building
## and the way to play again what was solved before.

signal closed
signal play(type: String)  ## a machine once more
signal puzzle(id: String)  ## one of the workshop

const WIDE := 232.0

var map: KnowledgeMap

var _unlocked := 1
var _researched: Array = []
var _from_menu := false
var _root: Control
var _card: PanelContainer


## `fresh` is the type that was just learned. From the menu everything that was
## reached can be played; in a level the village waits, so the map only shows.
func _init(unlocked: int, researched: Array, from_menu: bool, fresh := "") -> void:
	layer = 9
	_unlocked = unlocked
	_researched = researched
	_from_menu = from_menu
	map = KnowledgeMap.new(researched, fresh)


func _ready() -> void:
	_root = UiKit.layer_root()
	add_child(_root)
	var back := ColorRect.new()  # beside the notch, where the map does not reach
	back.color = Color("2a160e")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SafeRoot.bleed(back)
	_root.add_child(back)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.picked.connect(show_type)
	_root.add_child(map)
	var x := UiKit.icon_button("close", 56.0)
	x.name = "Close"
	x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	x.pressed.connect(close)
	_root.add_child(x)
	show_type(map.chosen)


func show_type(type: String) -> void:
	if _card != null:
		_root.remove_child(_card)
		_card.queue_free()
	_card = UiKit.card(12.0)
	_card.name = "About"
	_card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.offset_right = -8
	var v := UiKit.column(6)
	if type == "":
		v.add_child(UiKit.paragraph(Lang.t("What the village knows"), WIDE, 22, Palette.ACCENT))
		v.add_child(UiKit.paragraph(Lang.t("Tap a building to see how it was learned."), WIDE, 16, Palette.TEXT))
	elif KnowledgeMap.age_of(type) > 0:
		_tell_age(v, type)
	else:
		_tell(v, type)
	_card.add_child(v)
	_root.add_child(_card)


## An age: its masterpiece, and how one gets there.
func _tell_age(v: VBoxContainer, key: String) -> void:
	var knows := key in map.known
	var age := KnowledgeMap.age_of(key)
	v.add_child(UiKit.paragraph(Lang.t(Upgrades.STAGES[age]["name"]), WIDE, 22, Palette.ACCENT))
	v.add_child(UiKit.paragraph(Lang.t("Reached") if knows else Lang.t("Still in the dark"), WIDE, 15,
			Palette.GOOD if knows else Palette.TEXT_DIM))
	var title := Lang.t("Masterpiece: %s") % Lang.t(Workpieces.master(age)["name"])
	v.add_child(UiKit.paragraph(title, WIDE, 16, Palette.TEXT))
	if not knows:
		v.add_child(UiKit.paragraph(Lang.t("Needs a Researchers' Hut and %d goods made in the village.") \
				% Practice.NEED[age], WIDE, 16, Palette.TEXT))
	elif _from_menu:
		_button(v, Lang.t("Build it again"), play.emit.bind(key))


func _tell(v: VBoxContainer, type: String) -> void:
	var node: Array = KnowledgeMap.NODES[type]
	var knows := type in map.known
	v.add_child(UiKit.paragraph(KnowledgeMap.name_of(type), WIDE, 22, Palette.ACCENT))
	var state := Lang.t("Still in the dark")
	if knows:
		state = Lang.t("Always known") if node[0] == 0 else Lang.t("Learned")
	elif map.is_next(type):
		state = Lang.t("Possible next")
	v.add_child(UiKit.paragraph(state, WIDE, 15, Palette.GOOD if knows else Palette.TEXT_DIM))
	v.add_child(UiKit.paragraph(Lang.t(node[3]), WIDE, 16, Palette.TEXT))
	if not _from_menu:
		return
	if knows and not Workpieces.for_type(type).is_empty():
		_button(v, Lang.t("Build it again"), play.emit.bind(type))
	elif node[4] != "" and Puzzles.by_id(node[4])["level"] <= _unlocked:
		_button(v, Lang.t("Play: %s") % Lang.t(Puzzles.by_id(node[4])["name"]), puzzle.emit.bind(node[4]))


func _button(v: VBoxContainer, text: String, pressed: Callable) -> void:
	var b := UiKit.button(text, true, WIDE)
	b.name = "Play"
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(pressed)
	v.add_child(b)


## A puzzle played from here may have taught the village something.
func refresh() -> void:
	var at := map.chosen
	for type: String in KnowledgeMap.NODES:
		if type in _researched and not type in map.known:
			map.known.append(type)
			map.fresh = type
			map.time = 0.0
	show_type(at)


func close() -> void:
	closed.emit()
	queue_free()
