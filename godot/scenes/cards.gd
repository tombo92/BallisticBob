class_name Cards
extends Control
## The big cards in the middle: before a level, pause, the result, and the
## offer to start again when the material is gone. All are built by _card(),
## so they look and behave the same; each has one main button.

signal leave_requested
signal level_requested(number: int)
signal sound_toggled
signal chosen(id: String)  ## an idea or an answer
signal went_on  ## the card is gone and the level runs

const WIDTH := 600.0
const WIDTH_SMALL := 740.0  ## low and wide on a phone

var level: Level  ## null in the menu
var progress: Progress
var _wide := WIDTH_SMALL if UiKit.small else WIDTH


func _init(lv: Level) -> void:
	level = lv
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func is_open() -> bool:
	return get_child_count() > 0


func close() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	went_on.emit()


func _card(title: String) -> VBoxContainer:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.09, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	SafeRoot.bleed(dim)
	add_child(dim)
	var p := UiKit.card(12 if UiKit.small else 20)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(_wide, 0)
	var v := UiKit.column(8 if UiKit.small else 14)
	var t := UiKit.label(title, 26 if UiKit.small else 32, Palette.TEXT, 650)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	p.add_child(v)
	add_child(p)
	UiKit.arrive(p)
	return v


func _text(v: VBoxContainer, text: String) -> void:
	var l := UiKit.paragraph(text, _wide - 60.0, 19)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)


## Items are [text, callable]; the last one is the main button.
func _buttons(v: VBoxContainer, items: Array) -> void:
	var row := UiKit.row(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in items.size():
		var main: bool = i == items.size() - 1
		var b := UiKit.button(items[i][0], main, 200.0 if main else 130.0)
		b.pressed.connect(items[i][1])
		row.add_child(b)
	v.add_child(row)


func _leave() -> void:
	leave_requested.emit()


func _restart() -> void:
	level_requested.emit(level.number)


## The level's three picture cards; also shown in the pause.
func _briefing(v: VBoxContainer) -> void:
	var row := UiKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in level.briefing.size():
		var part: Dictionary = level.briefing[i]
		var cell := UiKit.column(6)
		cell.custom_minimum_size.x = 176
		var pic := Icon.new(part["icon"], 58.0)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(pic)
		var l := UiKit.paragraph(part["text"], 176, 17, Palette.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		row.add_child(cell)
		UiKit.arrive(cell, i + 2)
	v.add_child(row)


func show_intro() -> void:
	var v := _card(level.title)
	_text(v, level.intro)
	_briefing(v)
	_buttons(v, [[Lang.t("Let's go"), close]])


## The council of the glimmers: three ideas, each a big button that says what
## it does and how the village will look.
func show_council() -> void:
	var options := []
	for id in Ideas.offers(level.number):
		var idea: Dictionary = Ideas.ALL[id]
		var way: Dictionary = Ideas.WAYS[idea["way"]]
		options.append({"id": id, "icon": way["icon"], "way": way["name"], "name": idea["name"],
			"text": idea["text"], "but": idea["but"], "look": way["look"]})
	_choice(Lang.t("Council of the Glimmers"), Lang.t("Which idea shapes our village? It counts from now on."), options)


func show_meeting() -> void:
	var meeting: Dictionary = Meetings.ALL[level.meeting["id"]]
	var options := []
	for id in meeting["answers"]:
		options.append({"id": id}.merged(meeting["answers"][id]))
	_choice(meeting["title"], meeting["text"], options)


func _choice(title: String, text: String, options: Array) -> void:
	var v := _card(title)
	_text(v, text)
	var row := UiKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var wide := 206.0 if options.size() > 2 else 270.0
	for i in options.size():
		var b := _option(options[i], wide)
		row.add_child(b)
		UiKit.arrive(b, i * 2 + 2)
	v.add_child(row)


func _option(option: Dictionary, wide: float) -> Button:
	var b := UiKit.button("")
	b.name = option["id"]
	b.custom_minimum_size = Vector2(wide, 266 if option.has("way") else 190)
	var c := UiKit.column(5)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 10
	c.offset_right = -10
	c.offset_top = 10
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Icon.new(option["icon"], 34.0, Palette.ACCENT)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(pic)
	# What is good about it in green, what it costs in red.
	for line in [["way", "", 14, Palette.ACCENT], ["name", "", 20, Palette.TEXT], ["text", "+ ", 15, Palette.GOOD],
			["but", "− ", 15, Palette.SHORT], ["look", "", 13, Palette.TEXT_DIM]]:
		if option.has(line[0]):
			var l := UiKit.paragraph(line[1] + Lang.t(option[line[0]]), wide - 20.0, line[2], line[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
	b.add_child(c)
	b.pressed.connect(func() -> void:
		close()
		chosen.emit(option["id"]))
	return b


## A new part of a long level: what happens and what it asks for.
func show_chapter() -> void:
	var now: Dictionary = level.chapters[level.chapter]
	var v := _card(Lang.t("Chapter %d of %d: %s") % [level.chapter + 1, level.chapters.size(), Lang.t(now["title"])])
	_text(v, Lang.t(now["text"]))
	if not UiKit.small:  # a phone has no room for both: NoveltyNews brings them right after
		_introduce(v)
	_text(v, Chapters.summary(level))
	_buttons(v, [[Lang.t("Continue"), close]])


## What the player has not met before, see game/novelties.gd.
func novelties() -> Array:
	return Novelties.due(level, progress.seen) if progress != null else []


func show_novelties() -> void:
	var v := _card(Lang.t("New"))
	_introduce(v)
	_buttons(v, [[Lang.t("Continue"), close]])


## A tile with picture, name and a sentence for each novelty. They count as known from now on.
func _introduce(v: VBoxContainer) -> void:
	var news := novelties()
	if news.is_empty():
		return
	var row := UiKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var wide := minf((_wide - 60.0) / news.size(), 360.0)
	for i in news.size():
		var tile := PanelContainer.new()
		tile.name = news[i]["id"]
		tile.add_theme_stylebox_override("panel", UiKit._surface(Color(Palette.ACCENT, 0.12), 14, 10.0))
		var cell := UiKit.column(4)
		var head := UiKit.row(8)
		head.add_child(Icon.new(news[i]["icon"], 36.0))
		var title := UiKit.paragraph(news[i]["title"], wide - 64.0, 17, Palette.ACCENT)
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(title)
		cell.add_child(head)
		cell.add_child(UiKit.paragraph(news[i]["text"], wide - 20.0, 16, Palette.TEXT))
		tile.add_child(cell)
		row.add_child(tile)
		UiKit.arrive(tile, i + 2)
		progress.seen.append(news[i]["id"])
	progress.save()
	v.add_child(row)


func show_pause() -> void:
	var v := _card("Pause")
	_text(v, level.goal_text() if level.endless == null else level.endless.summary())
	if level.chapters.is_empty():
		_briefing(v)
	else:
		_text(v, Chapters.summary(level))
	var sound := func() -> void:
		sound_toggled.emit()
		show_pause()
	_buttons(v, [
		[Lang.t("Menu"), _leave], [Lang.t("Restart"), _restart],
		[Lang.t("Sound off") if Sfx.on else Lang.t("Sound on"), sound], [Lang.t("Continue"), close],
	])


## Every house and warrior, and how well the village works.
func show_overview() -> void:
	var v := _card(Lang.t("Village overview"))
	var over := Overview.new(level)
	over.closed.connect(close)
	v.add_child(over)


## Bob's logbook, opened at `page`, with what is to be done next on top.
func show_notes(page: String, next: String) -> void:
	var v := _card(Lang.t("Bob's logbook"))
	if next != "":
		_text(v, Lang.t("Next: %s") % next)
	var row := UiKit.row(12)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(230, 200)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UiKit.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	row.add_child(scroll)
	var body := UiKit.paragraph("", _wide - 290.0, 17, Palette.TEXT)
	var chosen: Button = null
	for entry: Dictionary in Notes.pages(level.number if level.endless == null else Level.COUNT):
		var b := UiKit.button(Lang.t(entry["title"]), entry["id"] == page)
		b.name = entry["id"]
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size.y = 44
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger may scroll the list from here
		b.pressed.connect(func() -> void:
			body.text = Lang.t(entry["text"])
			for other: Button in list.get_children():
				UiKit.style(other, other == b))
		list.add_child(b)
		if entry["id"] == page or body.text == "":
			body.text = Lang.t(entry["text"])
			chosen = b
	row.add_child(body)
	v.add_child(row)
	_buttons(v, [[Lang.t("Close"), close]])
	if chosen != null:
		scroll.ensure_control_visible.call_deferred(chosen)


func show_stuck() -> void:
	var v := _card(Lang.t("Out of material"))
	_text(v, Lang.t("There is not enough left for the missing buildings, and nothing makes more. Just start again."))
	_buttons(v, [[Lang.t("Keep watching"), close], [Lang.t("Again"), _restart]])


## The leaderboard of the open world, from the menu.
func show_board() -> void:
	var v := _card(Lang.t("Leaderboard: Open World"))
	if progress.best_wave > 0:
		_text(v, Lang.t("Your best: wave %d") % progress.best_wave)
	v.add_child(ScoreBoard.new(progress))
	_buttons(v, [[Lang.t("Close"), close]])


## The end of every run in the open world: how far it came, and who came further.
func _show_run() -> void:
	var wave := level.endless.reached()
	var v := _card(Lang.t("You reached wave %d") % wave)
	var lasted := Lang.t("Bob's ship has fallen after %s.") % Names.clock(level.eco.time)
	var best := Lang.t("New best!") if wave > level.endless.record else Lang.t("Your best: wave %d") % level.endless.record
	_text(v, "%s %s" % [lasted, best])
	if progress != null:
		v.add_child(ScoreBoard.new(progress, wave))
	_buttons(v, [[Lang.t("Menu"), _leave], [Lang.t("Again"), _restart]])


func show_result() -> void:
	if level.endless != null:
		_show_run()
		return
	var won := level.result == "won"
	var v := _card(Lang.t("%s complete!") % Lang.t(level.title) if won else Lang.t("Bob's ship has fallen"))
	if won:
		_stars(v)
		if Endings.text(level) != "":
			_text(v, Endings.text(level))
		if not level.reward.is_empty():
			_text(v, level.reward["text"])
		elif level.way() != "":
			var way: Dictionary = Ideas.WAYS[level.way()]
			_text(v, Lang.t("Your village follows the way of %s: %s.") % [Lang.t(way["name"]), Lang.t(way["look"])])
		_buttons(v, _after_win())
	else:
		_text(v, level.goal_text() + Lang.t(". Put watch posts by the red dots, that's where the Fizzers walk."))
		_buttons(v, [[Lang.t("Menu"), _leave], [Lang.t("Again"), _restart]])


func _after_win() -> Array:
	var items := [[Lang.t("Menu"), _leave], [Lang.t("Again"), _restart]]
	if level.number < Level.COUNT:
		items.append([Lang.t("Next level"), func() -> void: level_requested.emit(level.number + 1)])
	return items


## Three stars that arrive one after another, each with what it is for.
func _stars(v: VBoxContainer) -> void:
	var row := UiKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var stars := level.stars()
	for i in stars.size():
		var earned: bool = stars[i]["earned"]
		var cell := UiKit.column(6)
		cell.custom_minimum_size.x = 176
		var pic := Icon.new("star", 76.0, Palette.ACCENT if earned else Palette.KEY)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(pic)
		var l := UiKit.paragraph(stars[i]["text"], 176, 17, Palette.TEXT if earned else Palette.TEXT_DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		row.add_child(cell)
		UiKit.arrive(cell, 4 + i * 4, 0.5)
		if earned:
			var tw := cell.create_tween()
			tw.tween_interval((4 + i * 4) * UiKit.STAGGER)
			tw.tween_callback(Sfx.play.bind("star"))
	v.add_child(row)
	_text(v, Lang.t("Your time: %s") % Names.clock(level.eco.time))
