class_name GameUI
extends CanvasLayer
## Interface of a running level: goal and stock at the top, speed and pause
## at the top right, a bottom sheet for whatever tile was tapped (build menu,
## building info, road from a flag), short notices, and the intro and result
## panels. Touch first: every control is at least 56 px high.

signal leave_requested
signal level_requested(number: int)

var level: Level
var view: PlanetView
var road_from := -1

var _status: Label
var _goal: Label
var _wave: Label
var _speed: Button
var _sheet: PanelContainer
var _sheet_box: VBoxContainer
var _toast: Label
var _toast_time := 0.0
var _overlay: Control
var _seen_waves := 0
var _sheet_tile := -1
var _info: Label


func _init(lv: Level, planet_view: PlanetView) -> void:
	level = lv
	view = planet_view


func _ready() -> void:
	var root := UiKit.layer_root()
	add_child(root)
	_build_top(root)
	_build_sheet(root)
	_toast = UiKit.label("", 24)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.offset_top = 150
	_toast.offset_left = -400
	_toast.offset_right = 400
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast)
	_overlay = UiKit.layer_root()
	root.add_child(_overlay)
	view.tile_tapped.connect(_on_tile)
	view.paused = true
	_show_intro()


func _process(delta: float) -> void:
	var eco := level.eco
	_status.text = "%s %d   %s %d   %s %d" % [
		Names.WARES[1], eco.stored(Economy.Ware.PLANK), Names.WARES[2], eco.stored(Economy.Ware.STONE),
		Names.WARES[0], eco.stored(Economy.Ware.LOG)]
	_goal.text = level.goal_text()
	var next := level.combat.time_to_next_wave()
	_wave.visible = next >= 0.0 or not level.combat.enemies.is_empty()
	if next >= 0.0:
		_wave.text = "Nächste Welle in %d:%02d" % [int(next) / 60, int(next) % 60]
	else:
		_wave.text = "Rauscher übrig: %d" % level.combat.enemies.size()
	if level.combat.next_wave > _seen_waves:
		_seen_waves = level.combat.next_wave
		notify("Die Rauscher landen! Welle %d von %d" % [_seen_waves, level.combat.waves.size()], 4.0)
	_toast_time -= delta
	_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	if _sheet.visible and _sheet_tile != -1 and road_from == -1:
		_refresh_info()
	if level.result != "" and _overlay.get_child_count() == 0:
		_show_result()


func notify(text: String, seconds := 2.5) -> void:
	_toast.text = text
	_toast_time = seconds


# --- Top bar ------------------------------------------------------------------------


func _build_top(root: Control) -> void:
	var box := UiKit.panel()
	box.position = Vector2(16, 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(UiKit.label("Level %d · %s" % [level.number, level.title], 22, UiKit.BUTTON))
	_goal = UiKit.label("", 18)
	v.add_child(_goal)
	_status = UiKit.label("", 18, UiKit.SOFT)
	v.add_child(_status)
	_wave = UiKit.label("", 18, Palette.EYE.lightened(0.3))
	v.add_child(_wave)
	box.add_child(v)
	root.add_child(box)
	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -220
	right.offset_right = -16
	right.offset_top = 12
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 10)
	_speed = UiKit.button("1x", 22, 72)
	_speed.pressed.connect(_next_speed)
	right.add_child(_speed)
	var pause := UiKit.button("Pause", 20, 96)
	pause.pressed.connect(_show_pause)
	right.add_child(pause)
	root.add_child(right)


func _next_speed() -> void:
	view.speed_index = (view.speed_index + 1) % PlanetView.SPEEDS.size()
	_speed.text = "%dx" % PlanetView.SPEEDS[view.speed_index]


# --- Bottom sheet: build menu, info, roads ---------------------------------------------


func _build_sheet(root: Control) -> void:
	_sheet = UiKit.panel(true)
	_sheet.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sheet.offset_bottom = -14
	_sheet_box = VBoxContainer.new()
	_sheet_box.add_theme_constant_override("separation", 8)
	_sheet.add_child(_sheet_box)
	_sheet.visible = false
	root.add_child(_sheet)


func _clear_sheet() -> void:
	for c in _sheet_box.get_children():
		_sheet_box.remove_child(c)
		c.queue_free()
	_info = null
	_sheet.visible = true
	# Shrink to the new content on the next layout pass.
	_sheet.reset_size()


func close_sheet() -> void:
	_sheet.visible = false
	_sheet_tile = -1
	road_from = -1
	view.mark_tile(-1)
	view.mark_road_start(-1)


func _sheet_header(title: String, sub: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label(title, 22, UiKit.BUTTON))
	if sub != "":
		v.add_child(UiKit.label(sub, 17, UiKit.SOFT))
	row.add_child(v)
	var close := UiKit.button("×", 28, 56)
	close.pressed.connect(close_sheet)
	row.add_child(close)
	_sheet_box.add_child(row)
	return row


func _on_tile(tile: int) -> void:
	if level.result != "":
		return
	var eco := level.eco
	if road_from != -1:
		var problem := eco.road_to(road_from, tile)
		notify("Straße gebaut" if problem == "" else Names.problem(problem))
		close_sheet()
		return
	view.mark_tile(tile)
	_sheet_tile = tile
	var use := eco.tile_use(tile)
	if use == "building":
		_show_building(eco.building_at(tile))
	elif use == "flag":
		_show_flag(tile)
	elif use == "road":
		_clear_sheet()
		_sheet_header("Straße", "Ein Träger bringt hier Waren von Fahne zu Fahne.")
	elif eco.planet.is_buildable(tile):
		_show_build_menu(tile)
	else:
		_clear_sheet()
		_sheet_header(Names.TERRAIN[eco.planet.terrain[tile]], "Hier kann nichts gebaut werden.")


func _show_build_menu(tile: int) -> void:
	_clear_sheet()
	_sheet_header("Bauen", "Die Fahne und die Straße setzt Bob selbst.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for type in level.allowed:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var b := UiKit.button("%s\n%s" % [Names.BUILDINGS[type], Names.cost_text(type)], 18, 150)
		b.custom_minimum_size.y = 72
		var problem := level.eco.site_problem(type, tile)
		b.disabled = problem != ""
		b.pressed.connect(_build.bind(type, tile))
		col.add_child(b)
		var hint := UiKit.label(Names.problem(problem) if problem != "" else Names.BUILDING_INFO[type], 14, UiKit.SOFT)
		hint.custom_minimum_size.x = 150
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(hint)
		row.add_child(col)
	_sheet_box.add_child(row)
	_sheet_tile = -1  # no live refresh for the menu


func _build(type: String, tile: int) -> void:
	var problem := level.eco.build_with_road(type, tile)
	if problem == "" or problem == "no road":
		notify("%s wird gebaut" % Names.BUILDINGS[type] if problem == "" else Names.problem(problem))
		_sheet_tile = tile
		_show_building(level.eco.building_at(tile))
	else:
		notify(Names.problem(problem))


func _show_flag(tile: int) -> void:
	_clear_sheet()
	_sheet_header("Fahne", "Hier geben Träger Waren weiter.")
	var b := UiKit.button("Straße von hier ziehen", 20)
	b.pressed.connect(_start_road.bind(tile))
	_sheet_box.add_child(b)
	_sheet_tile = -1


func _start_road(tile: int) -> void:
	road_from = tile
	view.mark_tile(-1)
	view.mark_road_start(tile)
	_clear_sheet()
	_sheet_header("Straße ziehen", "Tippe auf eine Fahne oder ein freies Feld.")


func _show_building(b: Dictionary) -> void:
	_clear_sheet()
	_sheet_header(Names.BUILDINGS[b["type"]], "")
	_info = UiKit.label("", 18)
	_sheet_box.add_child(_info)
	_refresh_info()


func _refresh_info() -> void:
	if _info == null:
		return
	var b := level.eco.building_at(_sheet_tile)
	if b.is_empty():
		_info.text = "Zerstört"
		return
	var lines := []
	if b["state"] == Economy.State.CONSTRUCTION:
		lines.append("Baustelle: %d %%" % roundi(b["progress"] * 100.0))
		var cost: Dictionary = Economy.TYPES[b["type"]]["cost"]
		var parts := []
		for w in cost:
			parts.append("%s %d/%d" % [Names.WARES[w], b["delivered"][w], cost[w]])
		if not parts.is_empty():
			lines.append("Geliefert: " + ", ".join(parts))
		if not b["builder_here"]:
			lines.append("Der Bauarbeiter ist unterwegs" if _builder_coming(b) else "Braucht eine Straße")
	else:
		lines.append(Names.BUILDING_INFO.get(b["type"], "Bobs Landekapsel und Lager"))
		if b["produced"] > 0:
			lines.append("Hergestellt: %d" % b["produced"])
	lines.append("Zustand: %d %%" % roundi(Combat.health(b) * 100.0))
	_info.text = "\n".join(lines)


func _builder_coming(b: Dictionary) -> bool:
	for w in level.eco.builders:
		if w["building"] == b["id"]:
			return true
	return false


# --- Intro, pause and result -------------------------------------------------------------


func _overlay_panel(title: String, text: String) -> VBoxContainer:
	for c in _overlay.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.1, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var p := UiKit.panel(true)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(560, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var t := UiKit.label(title, 34, UiKit.BUTTON)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var body := UiKit.label(text, 20)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(520, 0)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)
	p.add_child(v)
	_overlay.add_child(p)
	return v


func _buttons(v: VBoxContainer, items: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for item in items:
		var b := UiKit.button(item[0], 22, 150)
		b.pressed.connect(item[1])
		row.add_child(b)
	v.add_child(row)


func _close_overlay() -> void:
	for c in _overlay.get_children():
		c.queue_free()
	view.paused = false


func _show_intro() -> void:
	var tips := "\n\nTippe auf eine Wiese, um zu bauen. Ziehe, um den Planeten zu drehen."
	var v := _overlay_panel("Level %d · %s" % [level.number, level.title], level.intro + tips)
	_buttons(v, [["Los geht's", _close_overlay]])


func _show_pause() -> void:
	if level.result != "":
		return
	view.paused = true
	var v := _overlay_panel("Pause", level.goal_text())
	_buttons(v, [
		["Weiter", _close_overlay],
		["Neu starten", func() -> void: level_requested.emit(level.number)],
		["Menü", func() -> void: leave_requested.emit()],
	])


func _show_result() -> void:
	close_sheet()
	var won := level.result == "won"
	var minutes := int(level.eco.time) / 60
	var seconds := int(level.eco.time) % 60
	var text := "Geschafft in %d:%02d." % [minutes, seconds] if won else "Die Rauscher haben Bobs Landekapsel zerstört."
	var v := _overlay_panel("Gewonnen!" if won else "Verloren", text)
	var items := [["Menü", func() -> void: leave_requested.emit()]]
	items.append(["Nochmal", func() -> void: level_requested.emit(level.number)])
	if won and level.number < Level.COUNT:
		items.append(["Nächstes Level", func() -> void: level_requested.emit(level.number + 1)])
	_buttons(v, items)
