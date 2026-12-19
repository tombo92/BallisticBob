extends Node
## Entry scene: the start menu over the slowly turning demo planet, and the
## levels. Keeps the local save (game/progress.gd).

var progress: Progress
var view: PlanetView
var ui: CanvasLayer
var current_level: Level


func _ready() -> void:
	if progress == null:
		progress = Progress.open()
	get_tree().root.size_changed.connect(_fit_ui)
	_fit_ui()
	show_menu()


func _fit_ui() -> void:
	UiKit.fit(get_tree().root)


func _clear() -> void:
	for n in [ui, view]:
		if n != null:
			n.queue_free()
	ui = null
	view = null
	current_level = null


func show_menu() -> void:
	_clear()
	view = PlanetView.new()
	view.show_hud = false
	view.frame_offset = -0.95
	add_child(view)
	ui = CanvasLayer.new()
	add_child(ui)
	var root := UiKit.layer_root()
	ui.add_child(root)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	box.offset_left = 56
	box.offset_top = -170
	box.add_theme_constant_override("separation", 12)
	box.add_child(UiKit.label("Bob The Conqueror", 54, UiKit.BUTTON))
	box.add_child(UiKit.label("Besiedle kleine Planeten, halte die Rauscher auf.", 22, UiKit.SOFT))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	box.add_child(gap)
	for n in Level.COUNT:
		var number := n + 1
		var title := _level_title(number)
		var b := UiKit.button("Level %d · %s" % [number, title], 24, 360)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = number > progress.unlocked
		var best: Variant = progress.best.get(str(number))
		if best != null:
			b.text += "   Bestzeit %d:%02d" % [int(best) / 60, int(best) % 60]
		b.pressed.connect(start_level.bind(number))
		box.add_child(b)
	root.add_child(box)


func _level_title(number: int) -> String:
	var json: JSON = load(Level.path_for(number))
	return json.data.get("title", "") if json != null and json.data is Dictionary else ""


func start_level(number: int) -> void:
	_clear()
	current_level = Level.load_level(number)
	if current_level == null:
		show_menu()
		return
	view = PlanetView.new()
	view.show_level(current_level)
	add_child(view)
	var game_ui := GameUI.new(current_level, view)
	game_ui.leave_requested.connect(show_menu)
	game_ui.level_requested.connect(start_level)
	ui = game_ui
	add_child(ui)


func _process(_delta: float) -> void:
	if current_level != null and current_level.result == "won" and not current_level.get_meta("saved", false):
		current_level.set_meta("saved", true)
		progress.record_win(current_level.number, current_level.eco.time)
