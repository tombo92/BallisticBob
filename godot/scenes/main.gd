extends Node
## Entry scene: the opening film each time the game is opened, the start menu
## over the slowly turning demo planet, and the levels. Keeps the local save
## (game/progress.gd) and changes screens through the iris.

const LEVEL_WIDE := 300.0
const LEVEL_SMALL := 232.0  ## on a phone: two of them leave room for OpenWorldTile
const BUILDING := 45  ## most pictures the iris waits for a new planet

const SAVE_EVERY := 10.0  ## seconds between two saves of a long level

var _unsaved := 0.0
var progress: Progress
var view: PlanetView
var ui: CanvasLayer
var film: Opening  ## while it runs
var workshop: PuzzleScreen  ## while a puzzle is open
var work: WorkScreen  ## while a machine is put together
var map: MapScreen  ## while the player looks at what the village knows
var current_level: Level
var starts_with_film := true  ## tools and tests that want the menu at once clear this
var iris := Iris.new()

var _menu_sound: Button


func _ready() -> void:
	if progress == null:
		progress = Progress.open()
	Lang.use(progress.language)
	Sfx.on = progress.sound
	add_child(Sfx.new())
	add_child(Music.new())
	add_child(Sideways.new())
	add_child(Pace.new(self))
	var top := CanvasLayer.new()
	top.layer = 20
	top.add_child(iris)
	add_child(top)
	get_tree().root.size_changed.connect(_fit_ui)
	_fit_ui()
	if starts_with_film:
		play_opening(true)
	else:
		show_menu()


func _fit_ui() -> void:
	UiKit.fit(get_tree().root)


func _clear() -> void:
	_keep_run()
	for n in [ui, film, view]:
		if n != null:
			n.queue_free()
	for n in [workshop, work, map]:
		if n != null:
			n.queue_free()
	workshop = null
	work = null
	map = null
	ui = null
	film = null
	view = null
	current_level = null


## Runs `change` (which swaps the screen) behind the closed iris.
func _through_iris(change: Callable) -> void:
	iris.close_on(_bob_on_screen()).tween_callback(func() -> void:
		change.call()
		# The first pictures of a planet take long; nobody has to watch them.
		for i in BUILDING:
			await get_tree().process_frame
			if i >= 2 and (view == null or view.settlement.crowd.is_dressed()):
				break
		iris.open_from(_bob_on_screen()))


## Where Bob's capsule is right now, or the middle if it is out of sight.
func _bob_on_screen() -> Vector2:
	if film != null:
		return get_viewport().get_visible_rect().size / 2.0
	var home: int = view.eco.capsule()["tile"]
	if view.facing(home) < 0.4:
		return get_viewport().get_visible_rect().size / 2.0
	return view.tile_screen_pos(home)


func toggle_sound() -> void:
	progress.sound = not progress.sound
	Sfx.on = progress.sound
	Music.sound_changed()
	progress.save()
	if is_instance_valid(_menu_sound):
		_menu_sound.get_node("Icon").icon = "sound" if Sfx.on else "mute"


func switch_language() -> void:
	progress.language = Lang.other()
	Lang.use(progress.language)
	progress.save()
	show_menu()


func show_menu() -> void:
	_clear()
	Music.play("menu")
	view = PlanetView.new()
	view.menu_way = Ideas.main_way(progress.chosen_before(Level.COUNT + 1))
	view.side_shift = -get_viewport().get_visible_rect().size.x * 0.21
	view.zoom_to(3.1)
	view.settle_shift()
	add_child(view)
	ui = CanvasLayer.new()
	add_child(ui)
	var root := UiKit.layer_root()
	ui.add_child(root)
	var box := UiKit.column(10)
	box.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.offset_left = 20 if UiKit.small else 36
	var title: BoxContainer = UiKit.row(10) if UiKit.small else UiKit.column(-10)
	title.add_child(UiKit.label("Bob", 36 if UiKit.small else 64, Palette.ACCENT, 700))
	title.add_child(UiKit.label("The Conqueror", 36 if UiKit.small else 40, Palette.TEXT, 600))
	box.add_child(title)
	if not UiKit.small:
		box.add_child(UiKit.paragraph(Lang.t("Settle little planets and conquer those of the Fizzers."), 340, 18))
	UiKit.arrive(title)
	var newest := mini(progress.unlocked, Level.COUNT)
	# Two beside each other: a list of all would not fit the height any more.
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 10)
	list.add_theme_constant_override("v_separation", 10)
	box.add_child(list)
	for n in Level.COUNT:
		var b := _level_button(n + 1, n + 1 == newest)
		list.add_child(b)
		UiKit.arrive(b, n + 2)
	var later := _coming_button(Level.COUNT + 1, Lang.t("The Mycelium"))
	list.add_child(later)
	UiKit.arrive(later, Level.COUNT + 2)
	root.add_child(box)
	_add_open_world(root, Level.COUNT + 2)
	_menu_sound = UiKit.icon_button("sound" if Sfx.on else "mute")
	_menu_sound.pressed.connect(toggle_sound)
	var corner := UiKit.row(8)
	corner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -12
	corner.offset_top = 10
	var again := UiKit.icon_button("film")
	again.pressed.connect(func() -> void: _through_iris(play_opening))
	corner.add_child(again)
	var language := UiKit.button(Lang.NAMES[Lang.other()], false, 110.0)
	language.name = "Language"
	language.pressed.connect(switch_language)
	corner.add_child(language)
	var knowledge := UiKit.button(Lang.t("Knowledge"), false, 130.0)
	knowledge.name = "Knowledge"
	knowledge.pressed.connect(open_map)
	corner.add_child(knowledge)
	corner.move_child(knowledge, 0)
	corner.add_child(_menu_sound)
	root.add_child(corner)


## The open world lies at the lower right, beside the story.
func _add_open_world(root: Control, order: int) -> void:
	var tile := OpenWorldTile.new(progress)
	tile.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tile.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tile.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tile.offset_right = -12
	tile.offset_bottom = -12
	tile.entered.connect(func() -> void: _through_iris(start_level.bind(Level.OPEN)))
	tile.board_wanted.connect(func() -> void:
		var cards := Cards.new(null)
		cards.progress = progress
		cards.went_on.connect(cards.queue_free)
		root.add_child(cards)
		cards.show_board())
	root.add_child(tile)
	UiKit.arrive(tile, order)


## What the village knows, from the menu or after `fresh` was learned in a level.
func open_map(fresh := "") -> void:
	if map != null:
		return
	if current_level != null:
		_freeze(true)
	map = MapScreen.new(progress.unlocked, progress.researched, current_level == null, fresh)
	map.play.connect(_replay)
	map.puzzle.connect(open_puzzle)
	map.closed.connect(func() -> void:
		map = null
		if current_level != null:
			_freeze(false))
	add_child(map)


## The one puzzle a building of the running level waits for; the level waits.
func open_puzzle(id: String) -> void:
	if current_level != null:
		_freeze(true)
	_add_workshop(PuzzleScreen.new(id, progress.researched, current_level))


## The machine of a building site: the camera dives down to it, the clock waits.
func open_work(id: int) -> void:
	if work != null or view == null or current_level == null:
		return
	var b: Dictionary = current_level.eco.buildings[id]
	var was_paused: bool = view.paused
	view.paused = true
	ui.visible = false
	ui.process_mode = Node.PROCESS_MODE_DISABLED
	view.marks.visible = false
	var what := Practice.work_at(current_level.eco, b)
	work = WorkScreen.new(what, CloseUp.new(view, b))
	work.solved.connect(func(type: String) -> void:
		_learn(type)
		view.settlement.cheer = 6.0
		view.paused = false)  # the house is finished before the player's eyes
	work.closed.connect(func(to_map: bool) -> void:
		var done := work.work.done
		work = null
		view.paused = was_paused
		view.marks.visible = true
		ui.visible = true
		ui.process_mode = Node.PROCESS_MODE_INHERIT
		if to_map:
			open_map(what)
		elif not done:
			(ui as GameUI).panel.open(b["tile"]))
	add_child(work)


## Once more for the fun of it, from the map in the menu.
func _replay(type: String) -> void:
	if work != null:
		return
	work = WorkScreen.new(type)
	work.closed.connect(func(_to_map: bool) -> void: work = null)
	add_child(work)


## The village knows how `type` works, in this level and all others.
func _learn(type: String) -> void:
	if not type in progress.researched:
		progress.researched.append(type)
	progress.save()
	current_level.research = progress.researched


## Stops planet, clock and interface, or lets them go on as they were. The
## guide decides about pausing itself, so a flag would not hold.
func _freeze(on: bool) -> void:
	for n: Node in [view, ui]:
		n.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## A puzzle or the map of what the village knows lies over the whole planet. At
## a building site (WorkScreen in a level) the planet stays in sight.
func is_covered() -> bool:
	return workshop != null or map != null


## The card that lies over the dimmed planet while its clock stands, or null.
func pause_card() -> Node:
	if current_level == null or current_level.result != "" or not ui is GameUI or not view.paused:
		return null
	var cards := (ui as GameUI).cards
	return cards.get_child(0) if cards.is_open() else null


func _add_workshop(screen: PuzzleScreen) -> void:
	if workshop != null:
		screen.free()
		return
	workshop = screen
	workshop.solved.connect(_on_researched)
	workshop.closed.connect(func() -> void:
		workshop = null
		if map != null:
			map.refresh()
		elif current_level != null:
			_freeze(false))
	add_child(workshop)


func _on_researched(id: String) -> void:
	progress.save()
	if current_level == null:
		return
	current_level.locked = Puzzles.locked(current_level, progress.researched)
	current_level.research = progress.researched
	if id == "drone":
		current_level.eco.build_speed *= Puzzles.BUILD_BONUS
	(ui as GameUI).panel.researched()


## A level in the menu: number, title, the stars earned and the best time.
func _level_button(number: int, primary: bool) -> Button:
	var b := UiKit.button("", primary, LEVEL_SMALL if UiKit.small else LEVEL_WIDE)
	b.custom_minimum_size.y = 66
	b.disabled = number > progress.unlocked
	var ink := Palette.INK if primary else Palette.TEXT
	if b.disabled:
		ink = Color(Palette.TEXT_DIM, 0.7)
	var row := UiKit.row(6 if UiKit.small else 12)
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14 if UiKit.small else 18
	row.offset_right = -10 if UiKit.small else -14
	row.offset_bottom = -5
	row.add_child(_number(number, ink))
	var v := UiKit.column(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.label(_level_title(number), 17 if UiKit.small else 21, ink, 600))
	var best: Variant = progress.best.get(str(number))
	var saved := Snapshot.saved_chapter(number)
	var below := UiKit.row(3)
	v.add_child(below)
	row.add_child(v)
	var idea: String = progress.ideas.get(str(number), "")
	if idea != "" and not b.disabled:
		row.add_child(Icon.new(Ideas.WAYS[Ideas.ALL[idea]["way"]]["icon"], 20.0 if UiKit.small else 24.0, ink))
	if b.disabled:
		row.add_child(Icon.new("lock", 20.0 if UiKit.small else 26.0, ink))
	else:
		for i in 3:
			var got := i < int(progress.stars.get(str(number), 0))
			var off := Palette.ACCENT_LIP if primary else Palette.KEY_LIP
			var on := Color.WHITE if primary else Palette.ACCENT
			below.add_child(Icon.new("star", 19.0, on if got else off))
	var note := ""
	if saved >= 0:
		note = (Lang.t("Chapter %d") if UiKit.small else Lang.t("Saved: chapter %d")) % (saved + 1)
	elif best != null:
		note = Names.clock(best) if UiKit.small else Lang.t("Best time %s") % Names.clock(best)
	if note != "":
		below.add_child(UiKit.label(" " + note, 15, Color(ink, 0.8)))
	b.add_child(row)
	b.pressed.connect(func() -> void: _through_iris(start_level.bind(number)))
	return b


## All titles start at the same place, however wide the number is.
func _number(number: int, ink: Color) -> Label:
	var out := UiKit.label(str(number), 32, ink, 700)
	out.custom_minimum_size.x = 22
	return out


## The level that is being built next: to be seen, not to be played.
func _coming_button(number: int, title: String) -> Button:
	var b := UiKit.button("", false, LEVEL_SMALL if UiKit.small else LEVEL_WIDE)
	b.name = "Coming"
	b.custom_minimum_size.y = 66
	b.disabled = true
	var ink := Color(Palette.TEXT_DIM, 0.85)
	var row := UiKit.row(6 if UiKit.small else 12)
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14 if UiKit.small else 18
	row.offset_right = -10 if UiKit.small else -14
	row.offset_bottom = -5
	row.add_child(_number(number, ink))
	var v := UiKit.column(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.label(title, 17 if UiKit.small else 21, ink, 600))
	v.add_child(UiKit.label(Lang.t("Coming soon"), 15, Palette.ACCENT))
	row.add_child(v)
	b.add_child(row)
	return b


func _level_title(number: int) -> String:
	var json: JSON = load(Level.path_for(number))
	return json.data.get("title", "") if json != null and json.data is Dictionary else ""


## The film, and level 1 without a cut after it. `at_start` is the first thing
## in the game: it begins with its poster, and whoever has seen it before finds
## the menu after it.
func play_opening(at_start := false) -> void:
	_clear()
	var known := progress.film > 0 or not progress.best.is_empty()
	current_level = Level.load_level(1, progress.perks())
	current_level.locked = Puzzles.locked(current_level, progress.researched)
	current_level.research = progress.researched
	_show_planet()
	view.zoom_to(Globe.ZOOM_START)
	film = Opening.new(view)
	film.waiting = true
	film.cold = at_start
	film.started.connect(Music.play.bind("opening"))
	film.finished.connect(func() -> void:
		film = null
		progress.film = Opening.CUT
		progress.save()
		if at_start and known:
			_through_iris(show_menu)
		else:
			_show_ui(false))
	add_child(film)


func start_level(number: int) -> void:
	_clear()
	current_level = Level.load_level(number, progress.perks(number))
	if current_level == null:
		show_menu()
		return
	if current_level.endless != null:
		current_level.endless.record = progress.best_wave
	Snapshot.resume(current_level)
	current_level.locked = Puzzles.locked(current_level, progress.researched)
	current_level.research = progress.researched
	_show_planet()
	view.fly_in()
	_show_ui(true)


func _show_planet() -> void:
	view = PlanetView.new()
	view.auto_spin = false
	view.show_level(current_level)
	add_child(view)


func _show_ui(greet: bool) -> void:
	var game_ui: GameUI = PhoneUI.new(current_level, view) if UiKit.small else GameUI.new(current_level, view)
	game_ui.greet = greet
	game_ui.progress = progress
	game_ui.leave_requested.connect(func() -> void: _through_iris(show_menu))
	game_ui.level_requested.connect(func(n: int) -> void:
		# "Restart" and "Again" begin afresh.
		if current_level != null and n == current_level.number:
			Snapshot.forget(n)
			current_level = null
		_through_iris(start_level.bind(n)))
	game_ui.sound_toggled.connect(toggle_sound)
	game_ui.puzzle_wanted.connect(open_puzzle)
	game_ui.work_wanted.connect(open_work)
	ui = game_ui
	add_child(ui)


## A phone may close the page at any time: a long level is kept as it goes.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_CLOSE_REQUEST]:
		_keep_run()


func _keep_run() -> void:
	_unsaved = 0.0
	if current_level != null and film == null:
		if current_level.endless != null:
			progress.record_wave(current_level.endless.reached())
		Snapshot.keep(current_level)


func _process(delta: float) -> void:
	_unsaved += delta
	if _unsaved >= SAVE_EVERY or (current_level != null and current_level.result != ""):
		_keep_run()
	# Again after the council, which meets once the level is won.
	if current_level != null and current_level.result == "won" \
			and current_level.get_meta("saved", "-") != current_level.chosen:
		current_level.set_meta("saved", current_level.chosen)
		if current_level.eco.ink != null:
			progress.answers["pact"] = "peace" if current_level.eco.ink.peace else "war"
		progress.record_win(current_level.number, current_level.eco.time, current_level.star_count(),
			current_level.chosen, current_level.answer)
