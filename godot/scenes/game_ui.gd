class_name GameUI
extends CanvasLayer
## Interface of a running level: stock, goal and the next wave on the left,
## three system buttons at the top right, the guide in the lower left corner,
## and SidePanel and Cards for everything else. The planet stays free in the
## middle and moves aside when the panel opens.

signal leave_requested
signal level_requested(number: int)
signal puzzle_wanted(id: String)
signal sound_toggled
signal work_wanted(id: int)  ## the machine of this building site is to be put together

const WARN_BEFORE := 20.0  ## seconds before a landing that the red ring shows
const NARROW := 1100.0  ## below this width (phones) the side cards give way to the planet
const STUCK_AFTER := 1.2
const PARTY_TIME := 2.8  ## seconds of fireworks before the result card

const MEETING_AFTER := 1.6  ## seconds, so the moment that calls it can be seen
const HURRY_AFTER := 12.0  ## seconds of waiting before time runs faster; a little waiting belongs to it

var level: Level
var view: PlanetView
var road_from := -1
var panel: SidePanel
var cards: Cards
var progress: Progress  ## the player's save, for the leaderboard of the open world

var _stock := {}  ## ware -> its pill
var _people: Dictionary  ## the pill with the glimmers who have no job yet
var _free := 0
var _warriors: Dictionary  ## the pill with the warriors at home, {} without any
var _power: Dictionary  ## the pill of the reactor, hidden until one stands
var _powered := false
var _first_row: HBoxContainer
var _second_row: HBoxContainer  ## of the stock, for narrow screens in levels with metal
var _supper: HBoxContainer  ## the pills of water and food
var _hungry := false
var _taught := {}  ## building types somebody has learned
var _goal: Dictionary
var _wave_card: PanelContainer
var _wave_text: Label
var _call: Button
var _call_text: Label
var _system: HBoxContainer
var _speed: Button
var _speed_primary := false
var _secrets := Secrets.new()
var _toast: Dictionary
var _toast_time := 0.0
var greet := true  ## false right after the opening film: no card, Bob speaks at once
var _coach: Coach  ## null in a level without a guide
var _guide_said := ""
var _stock_card: PanelContainer
var _stored := {}  ## ware -> what the capsule held in the last frame
var _road_bar: PanelContainer
var _road_text: Label
var _seen_waves := 0
var _seen_freed := -1
var _seen_out := 0  ## stoves without fuel
var _told := {}  ## ids of buildings that were finished and announced
var _seen_fallen := 0
var _told_age := 0  ## the last age the village was ready for
var _seen_nests := 0
var _seen_changes := -1  ## of the sites, when cutters were last looked at
var _bare := {}  ## cutter id -> true once it was told that its woods are gone
var _stuck_for := 0.0
var _meeting_wait := 0.0
var _next_step: Button  ## what to do next; a tap flies there
var _crew: CrewBox
var _feast: Button  ## a feast for more Glimmers
var _gone := 0
var _next := {}  ## the Objective shown there
var _told_chapter := -1  ## the last chapter whose card was shown
var _bored := 0.0  ## seconds there has been nothing to do
var _hurried := false  ## time runs faster because of that
var _speed_chosen := false  ## the player touched the button: hands off
var _party := 0.0
var _path_key := ""
var foe_view: FoeView  ## the other planet, null in levels without a war
var fort_panel: FortPanel
var unit_panel: UnitPanel
var _seen_camps := 0  ## cold towers that stood when last looked
var _ruins := -1  ## ruins found when last looked
var _ruins_told: Array[int] = []
var camp_panel: CampPanel  ## null in levels without camps
var captain_bar: CaptainBar  ## null where there is no captain
var _mood: InkMood  ## null where there are no Inkcaps
var _travel: Button  ## flies to the other planet
var _home_button: Button
var _alarm := 0.0  ## seconds the home button stays lit after a hit
var _hit_seen := -INF
var _seen_forts := 0


func _init(lv: Level, planet_view: PlanetView) -> void:
	level = lv
	view = planet_view


func _ready() -> void:
	var root := UiKit.layer_root()
	add_child(root)
	var guide := _guide_for(level)
	if level.conquest != null:
		foe_view = FoeView.new(view)
		add_child(foe_view)
	root.add_child(_build_left())
	root.add_child(_build_system())
	root.add_child(_build_road_bar())
	panel = _make_panel(guide)
	panel.message.connect(notify)
	panel.road_wanted.connect(_start_road)
	panel.work_wanted.connect(func(id: int) -> void: work_wanted.emit(id))
	panel.research_wanted.connect(func(id: String) -> void: puzzle_wanted.emit(id))
	view.hand.drawn.connect(_on_drawn)
	root.add_child(panel)
	if foe_view != null:
		_connect_war(root)
	if level.army != null:
		camp_panel = CampPanel.new(level.army) if level.eco.ink == null else InkPanel.new(level.army)
		camp_panel.message.connect(notify)
		root.add_child(camp_panel)
		if level.army.captain != null:
			captain_bar = CaptainBar.new(level.army)
			captain_bar.message.connect(notify)
			captain_bar.wanted_to_see.connect(func(at: Vector3) -> void: view.focus_tile(view.nearest_tile(at)))
			root.add_child(captain_bar)
	_toast = UiKit.pill("check", "", Palette.TEXT, 19)
	var toast: PanelContainer = _toast["root"]
	(toast.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(Palette.CARD, 0.95)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 76
	toast.modulate.a = 0.0
	root.add_child(toast)
	if guide != null:
		_coach = Coach.new(guide, self)
		root.add_child(_coach)
	unit_panel = UnitPanel.new(level)
	unit_panel.message.connect(notify)
	root.add_child(unit_panel)
	cards = Cards.new(level)
	cards.progress = progress
	cards.leave_requested.connect(func() -> void: leave_requested.emit())
	cards.level_requested.connect(func(n: int) -> void: level_requested.emit(n))
	cards.sound_toggled.connect(func() -> void: sound_toggled.emit())
	cards.went_on.connect(func() -> void: view.paused = false)
	cards.chosen.connect(_on_choice)
	root.add_child(cards)
	view.tile_tapped.connect(func(tile: int) -> void: on_tile(tile, view.tap_at))
	view.sky_tapped.connect(func(at: Vector2) -> void:
		if view.backdrop.hits_moon(get_viewport().get_camera_3d(), at) and _uncover("moon"):
			view.backdrop.hop_moon())
	for b in level.eco.buildings:
		if b["state"] == Economy.State.ACTIVE:
			_told[b["id"]] = true
	for w in _stock:
		_stored[w] = level.eco.stored(w)
	_seen_waves = level.combat.next_wave
	_seen_fallen = level.eco.fallen
	if level.eco.time > 0.0:
		# A kept run: nothing is told twice, and it waits for the player.
		_told_chapter = level.chapter
		view.paused = true
		cards.show_pause()
	elif greet:
		view.paused = true
		cards.show_intro()
	else:
		view.paused = false


func _make_panel(guide: Tutorial) -> SidePanel:
	return SidePanel.new(level, view, guide)


static func _guide_for(lv: Level) -> Tutorial:
	match lv.guide:
		"first":
			return FirstGuide.new(lv)
		"waves":
			return WaveGuide.new(lv)
		"conquest":
			return WarGuide.new(lv)
		"frost":
			return FrostGuide.new(lv)
		"ink":
			return InkGuide.new(lv)
	return null


func _process(delta: float) -> void:
	_update_left()
	_update_wave()
	_update_guide(delta)
	_update_events()
	_update_next()
	if level.eco.border != null:
		view.marks.show_border(level.eco.border.tiles(), level.eco.ink.land() if level.eco.ink != null else {})
	view.marks.show_tar(level.eco.blight.tiles() if level.eco.blight != null else {})
	_update_speed(delta)
	_update_music()
	if foe_view != null:
		_update_war(delta)
	_update_layout()
	_toast_time -= delta
	_toast["root"].modulate.a = clampf(_toast_time * 3.0, 0.0, 1.0)
	_stuck_for = _stuck_for + delta if _stuck_for >= 0.0 and level.is_stuck() else minf(_stuck_for, 0.0)
	if _stuck_for > STUCK_AFTER and not cards.is_open():
		_stuck_for = -1.0  # offered once per run
		view.paused = true
		panel.close()
		cards.show_stuck()
	_meeting_wait = _meeting_wait + delta if level.decision() == "meeting" else 0.0
	if _meeting_wait > MEETING_AFTER and _free_to_talk():
		view.paused = true
		panel.close()
		_end_road()
		Sfx.play("bonus")
		_meeting_wait = 0.0
		cards.show_meeting()
	if level.result == "" and level.chapter > _told_chapter and _free_to_talk() and not level.chapters.is_empty():
		_tell_chapter()
	if level.result != "" and not cards.is_open():
		_finish(delta)


func _tell_chapter() -> void:
	_told_chapter = level.chapter
	view.paused = true
	panel.close()
	_end_road()
	if level.chapter > 0:
		Sfx.play("bonus")
	cards.show_chapter()


## A meeting does not burst into a fight or into what the player is doing.
func _free_to_talk() -> bool:
	return level.combat.enemies.is_empty() and not cards.is_open() and not panel.visible \
			and (foe_view == null or not (foe_view.is_leaving() or view.is_leaving()))


## The player has decided: everybody sees what comes of it.
func _on_choice(id: String) -> void:
	level.choose(id)
	view.paused = false
	Sfx.play("title")
	var idea: Dictionary = Ideas.ALL.get(id, {})
	if idea.is_empty():
		var done: Dictionary = Meetings.ALL[level.meeting["id"]]["answers"][id]
		notify(done["name"], done["icon"], 3.0)
		return
	if foe_view != null and foe_view.active:
		fly_home()
	view.focus_tile(level.eco.capsule()["tile"])
	view.settlement.restyle(level.way())
	_party = PARTY_TIME - 1.5  # a look at the village before the result
	var way: Dictionary = Ideas.WAYS[idea["way"]]
	notify("%s: %s" % [Lang.t(way["name"]), Lang.t(idea["name"])], way["icon"], 4.0)


## The end of a level. After a win the fireworks over Bob's capsule come
## first, then the card.
func _finish(delta: float) -> void:
	panel.close()
	_end_road()
	if fort_panel != null:
		fort_panel.close()
	if _party == 0.0:
		if level.result == "lost" and foe_view != null and foe_view.active:
			_switch()
		Sfx.play("win" if level.result == "won" else "fail")
		Music.duck(2.4)
		view.mark_warning(-1)
		view.focus_tile(level.eco.capsule()["tile"])
	view.mark_hint(-1)
	_party += delta
	if level.result == "lost" or _party > PARTY_TIME:
		if level.decision() == "council":
			Sfx.play("bonus")
			cards.show_council()
		else:
			cards.show_result()


func notify(text: String, icon := "check", seconds := 2.6) -> void:
	_toast["label"].text = text
	_toast["icon"].icon = icon
	_toast["root"].reset_size()
	_toast_time = seconds


# --- Stock, goal and waves (left) --------------------------------------------------------


func _build_left() -> Control:
	var left := UiKit.column(8)
	left.position = Vector2(12, 10)
	var stock := UiKit.card(8)
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := UiKit.row(6)
	_supper = UiKit.row(6)
	row.add_child(_supper)
	var shown := [Economy.Ware.WATER, Economy.Ware.FOOD, Economy.Ware.PLANK, Economy.Ware.STONE]
	if "smelter" in level.allowed:
		shown.append(Economy.Ware.METAL)
	for w in shown:
		_stock[w] = UiKit.pill(Names.WARE_ICONS[w], str(level.eco.stored(w)))
		_stock[w]["label"].custom_minimum_size.x = 24
		(_supper if w in Needs.WARES else row).add_child(_stock[w]["root"])
	_free = level.eco.people.free
	_people = UiKit.pill("glimmer", str(_free))
	row.add_child(_people["root"])
	_warriors = {}
	if level.eco.garrison != null:
		_warriors = UiKit.pill("shield", "")
		row.add_child(_warriors["root"])
	_power = UiKit.pill("power", "")
	_power["root"].visible = false
	row.add_child(_power["root"])
	_goal = UiKit.pill({"build": "hammer", "ship": "capsule", "conquer": "tower"}.get(level.goal["type"], "wave"),
			"", Palette.ACCENT)
	row.add_child(_goal["root"])
	_first_row = row
	_second_row = UiKit.row(6)
	_second_row.visible = false
	var rows := UiKit.column(6)
	rows.add_child(row)
	rows.add_child(_second_row)
	stock.add_child(rows)
	left.add_child(stock)
	_stock_card = stock
	_next_step = UiKit.button("")
	_next_step.name = "NextStep"
	_next_step.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_next_step.pressed.connect(_show_next)
	_feast = UiKit.button(Lang.t("Feast: 2 food, 2 water"))
	_feast.name = "Feast"
	_feast.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_feast.pressed.connect(_hold_feast)
	var line := UiKit.row(8)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var book := UiKit.icon_button("book")
	book.name = "Logbook"
	book.pressed.connect(_open_notes)
	line.add_child(book)
	var overview := UiKit.icon_button("chart")
	overview.name = "Overview"
	overview.pressed.connect(_open_overview)
	line.add_child(overview)
	var crew := UiKit.icon_button("glimmer")
	crew.name = "CrewButton"
	crew.visible = Crew.manned(level.eco)
	crew.pressed.connect(func() -> void: _crew.visible = not _crew.visible)
	line.add_child(crew)
	line.add_child(_next_step)
	if level.eco.ink != null:
		_mood = InkMood.new(level.eco.ink)
		_mood.pressed.connect(_see_hall)
		_mood.news.connect(notify)
		line.add_child(_mood)
	line.add_child(_feast)
	left.add_child(line)
	_crew = null
	if Crew.manned(level.eco):
		_crew = CrewBox.new(level.eco)
		_crew.hide()
		left.add_child(_crew)
	_wave_card = UiKit.card(10)
	_wave_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var v := BoxContainer.new()
	v.name = "Wave"
	v.vertical = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	_wave_text = UiKit.label("", 18, Palette.TEXT, 500)
	v.add_child(_wave_text)
	var buttons := UiKit.row(8)
	var look := UiKit.icon_button("path")
	look.pressed.connect(func() -> void:
		fly_home()
		view.focus_tile(level.combat.landing_tile))
	buttons.add_child(look)
	_call = UiKit.button("")
	_call.custom_minimum_size.x = 196
	var inside := UiKit.row(5)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.offset_bottom = -4
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	_call_text = UiKit.label("", 18, Palette.TEXT, 550)
	inside.add_child(_call_text)
	inside.add_child(Icon.new("plank", 24.0))
	inside.add_child(Icon.new("stone", 24.0))
	_call.add_child(inside)
	_call.pressed.connect(_call_wave)
	buttons.add_child(_call)
	v.add_child(buttons)
	_wave_card.add_child(v)
	left.add_child(_wave_card)
	return left


func _update_left() -> void:
	for w in _stock:
		var l: Label = _stock[w]["label"]
		var now := level.eco.stored(w)
		if now == _stored[w]:
			continue
		l.text = str(now)
		var pill: Control = _stock[w]["root"]
		UiKit.bump(pill, 1.16 if now > _stored[w] else 0.92)
		if now > _stored[w]:
			Sfx.play("ware", 120)
		_stored[w] = now
	for w in Needs.WARES:
		var l: Label = _stock[w]["label"]
		var out: bool = w in level.needs.missing
		l.modulate = Color(Palette.SHORT, 0.65 + 0.35 * sin(level.eco.time * 6.0)) if out else Color.WHITE
	var free := level.eco.people.free
	if free != _free:
		_people["label"].text = str(free)
		UiKit.bump(_people["root"], 1.16 if free > _free else 0.92)
		_free = free
	if _crew != null and _crew.visible:
		_crew.refresh()
	if not _warriors.is_empty():
		var ready := level.eco.garrison.home.size() + (level.army.at_home() if level.army != null else 0)
		_warriors["label"].text = str(ready)
	_update_power()
	_goal["label"].text = "%d/%d" % level.progress() if level.endless == null else str(level.endless.reached())
	_tell_finds()
	_update_feast()


## A ruin of the first village has just come inside the border.
func _tell_finds() -> void:
	if level.finds == null or level.finds.found() == _ruins:
		return
	for spot: Dictionary in level.finds.spots:
		if spot["found"] and not spot["tile"] in _ruins_told:
			_ruins_told.append(spot["tile"])
			# A run taken up again has told its ruins before.
			if _ruins >= 0:
				notify(Lang.t(spot["text"]), "capsule", 7.0)
				Sfx.play("bonus")
	_ruins = level.finds.found()


func _hold_feast() -> void:
	var people := level.eco.people
	match people.feast_problem():
		"no room":
			notify(Lang.t("No room: build a mushroom house first."), "glimmer", 4.0)
		"no food":
			notify(Lang.t("Not enough in the store for a feast."), "food", 4.0)
		"":
			var came := people.feast()
			if came == 0:
				notify(Lang.t("The fire burns, but the woods stay quiet."), "glimmer", 4.0)
			else:
				Sfx.play("bonus")
				notify(Lang.t("Glimmers join the feast: %d") % came, "glimmer", 4.0)


## The feast button shows once somebody could be wanted.
func _update_feast() -> void:
	var people := level.eco.people
	_feast.visible = level.eco.buildings.size() > 1 and people.free == 0 and level.result == ""
	_feast.disabled = people.feast_problem() == "resting"
	if people.gone > _gone:
		notify(Lang.t("Hungry Glimmers have moved on."), "food", 5.0)
	_gone = people.gone


func _update_power() -> void:
	_power["root"].visible = level.count_active("reactor") > 0
	var on := level.power.is_on()
	_power["label"].text = Lang.t("on") if on else Lang.t("off")
	_power["label"].modulate = Color.WHITE if on else Palette.SHORT
	if on != _powered:
		_powered = on
		UiKit.bump(_power["root"], 1.16)
		Sfx.play("power" if on else "no")
		if not on and level.count_active("reactor") > 0:
			notify(Lang.t("No more power: the reactor is out of fuel rods"), "power", 4.0)


func _update_wave() -> void:
	var combat := level.combat
	var next := combat.time_to_next_wave()
	var here := combat.enemies.size()
	_wave_card.visible = next >= 0.0 or here > 0
	if here > 0 and combat.fizzers() == 0:
		_wave_text.text = Lang.t("%d Inkcaps on a raid") % here
	elif here > 0:
		_wave_text.text = Lang.t("%d Fizzers left") % combat.fizzers()
	elif next >= 0.0:
		_wave_text.text = Lang.t("%d Fizzers in %s") % [combat.wave_size(combat.next_wave), Names.clock(next)]
		var heavy := combat.heavies(combat.next_wave)
		if heavy > 0:
			_wave_text.text += Lang.t(", %d armoured") % heavy
	var bonus := combat.call_bonus()
	_call.visible = bonus > 0 and level.raid() == 0 and not (foe_view != null and foe_view.active)
	_call_text.text = Lang.t("Call now +%d") % bonus
	view.mark_warning(combat.landing_tile if here > 0 or (next >= 0.0 and next < WARN_BEFORE) else -1)
	# The way changes only when buildings come or go.
	var key := "%d:%d:%s" % [level.eco.buildings.size(), level.eco.fallen, next >= 0.0]
	for b in level.eco.buildings:
		key += "x" if b["state"] == Economy.State.DESTROYED else "."
	if key != _path_key:
		_path_key = key
		view.marks.show_path(combat.attack_path() if next >= 0.0 else PackedInt32Array())


func _call_wave() -> void:
	var bonus := level.combat.call_next_wave()
	if bonus > 0:
		Sfx.play("bonus")
		notify(Lang.t("Bonus: %d planks, %d stone") % [bonus, bonus], "plank")


## The line under the stock: what to do next.
func _update_next() -> void:
	_next = Objective.of(level, _coach.guide if _coach != null else null)
	# While Fizzers are on their way their own card says it.
	_next_step.visible = not _next.is_empty() and not (_next["kind"] == "waves" and _wave_card.visible)
	if _next_step.visible and _next_step.text != "› " + _next["text"]:
		_next_step.text = "› " + _next["text"]
		_next_step.reset_size()
		UiKit.bump(_next_step, 1.08)


func _open_notes() -> void:
	if level.result != "" or cards.is_open():
		return
	panel.close()
	view.paused = true
	cards.show_notes(Notes.page_for(level, _next), _next.get("text", ""))


func _open_overview() -> void:
	if level.result != "" or cards.is_open():
		return
	panel.close()
	view.paused = true
	cards.show_overview()


func _show_next() -> void:
	if _next.is_empty() or level.result != "" or cards.is_open():
		return
	if _next["kind"] == "ink":
		_see_hall()
		return
	if _next["kind"] == "conquer":
		if foe_view != null and not foe_view.active:
			fly_over()
		return
	if foe_view != null and foe_view.active:
		fly_home()
	if _next["tile"] != -1:
		panel.close()
		view.focus_tile(_next["tile"], level.eco.capsule()["tile"])


## The Great Hall of the Inkcaps, with the window to talk to them.
func _see_hall() -> void:
	if level.result == "" and not cards.is_open():
		on_tile(level.eco.ink.hall()["tile"])


# --- System buttons (top right) -------------------------------------------------------------


func _build_system() -> Control:
	_system = UiKit.row(8)
	_system.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_system.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_system.offset_right = -12
	_system.offset_top = 10
	if foe_view != null:
		_travel = UiKit.icon_button("foe")
		_travel.pressed.connect(fly_over)
		_system.add_child(_travel)
	_home_button = UiKit.icon_button("capsule")
	_home_button.pressed.connect(func() -> void:
		if foe_view != null and foe_view.active:
			fly_home()
		else:
			view.focus_tile(level.eco.capsule()["tile"]))
	_system.add_child(_home_button)
	_speed = UiKit.button("1x", false, 64)
	_speed.pressed.connect(func() -> void:
		_speed_chosen = true
		_hurried = false
		set_speed((view.speed_index + 1) % PlanetView.SPEEDS.size()))
	_system.add_child(_speed)
	var pause := UiKit.icon_button("pause")
	pause.pressed.connect(_pause)
	_system.add_child(pause)
	return _system


## With metal or warriors there are too many pills for one row of a phone.
func _wrap_stock(two_rows: bool) -> void:
	if two_rows == _second_row.visible:
		return
	_second_row.visible = two_rows
	for pill in [_people, _warriors, _power, _goal].filter(func(p: Dictionary) -> bool: return not p.is_empty()):
		pill["root"].reparent(_second_row if two_rows else _first_row, false)
	_stock_card.reset_size()


func set_speed(index: int) -> void:
	view.speed_index = index
	_speed.text = "%dx" % PlanetView.SPEEDS[index]


## With nothing left to do but wait, time runs faster by itself and slows down
## again as soon as there is something to do. The button lights up meanwhile.
func _update_speed(delta: float) -> void:
	var idle := level.only_waiting() and level.combat.enemies.is_empty()
	if not idle:
		_bored = 0.0
		_speed_chosen = false
		if _hurried:
			_hurried = false
			set_speed(0)
	elif not _speed_chosen and not _hurried and not view.paused and view.speed_index == 0:
		_bored += delta
		if _bored > HURRY_AFTER:
			_hurried = true
			set_speed(1)
	if _hurried != _speed_primary:
		_speed_primary = _hurried
		UiKit.style(_speed, _hurried)


func _pause() -> void:
	if level.result != "" or cards.is_open():
		return
	panel.close()
	view.paused = true
	cards.show_pause()


## The planet makes room for the panel, and whatever the panel would cover
## steps back while it is open.
func _update_layout() -> void:
	var narrow := _system.get_viewport_rect().size.x < NARROW
	var left := 0.0
	var over := foe_view != null and foe_view.active
	var covered: bool = panel.visible or (over and fort_panel.visible)
	if narrow and not covered and (_wave_card.visible or (_coach != null and _coach.is_shown())):
		left = 120.0
	var aside_camp := camp_panel.taken() if camp_panel != null else 0.0
	view.side_shift = (maxf(maxf(panel.taken(), aside_camp), unit_panel.taken()) - left) / 2.0
	_wrap_stock(narrow and (_stock.has(Economy.Ware.METAL) or not _warriors.is_empty()))
	var toast: Control = _toast["root"]
	var aside := panel.taken() if panel.visible else 0.0
	toast.position.x = (_system.get_viewport_rect().size.x - aside - toast.size.x) / 2.0 - toast.get_parent().offset_left
	toast.position.y = 112.0 if _second_row.visible else 76.0
	if _mood != null and _mood.visible:
		toast.position.x = maxf(toast.position.x, _mood.get_global_rect().end.x + 10.0
				- (toast.get_parent() as Control).global_position.x)
	if captain_bar != null:
		var beside := panel.visible or unit_panel.visible or camp_panel.visible
		captain_bar.show_state(level.result == "" and road_from == -1 and not cards.is_open() and not (narrow and beside))
	if over:
		foe_view.side_shift = (fort_panel.taken() - left) / 2.0
	if narrow and covered:
		_wave_card.visible = false
		if _coach != null:
			_coach.step_back()
	var top := fort_panel.card_top() if over else panel.card_top()
	_system.visible = not covered or top > 76.0


# --- Guide, music and events ------------------------------------------------------------


## The beacon on a good tile and the lit buttons for what Bob is talking about.
func _update_guide(delta: float) -> void:
	if _coach == null:
		return
	if _coach.guide is WarGuide:
		(_coach.guide as WarGuide).over_there = foe_view.active
	var st := _coach.update(delta)
	var there: bool = st.get("foe", false)
	if st["text"] != _guide_said:
		_guide_said = st["text"]
		var show: bool = st["tile"] != -1 and not there and not st.get("own", false)
		if show and (view.facing(st["tile"]) < 0.8 or view.is_behind_ship(st["tile"])):
			view.focus_tile(st["tile"], level.eco.capsule()["tile"])
	var shown: bool = not st["done"] and not st.get("own", false) and road_from == -1
	var hint: int = st["tile"] if shown else -1
	# With a house in the hand its own ring shows where.
	view.mark_hint(-1 if there or panel.type != "" else hint)
	if foe_view != null:
		foe_view.marks.hint(hint if there and not fort_panel.visible else -1)
		_point_out(_travel, there and hint != -1 and not foe_view.active)


## The part of the interface a guide means, null if it is not on the screen.
func part(name: String) -> Control:
	var out: Control = {"stock": _stock_card, "supper": _supper, "people": _people["root"], "feast": _feast,
		"speed": _speed,
			"call": _call}.get(name)
	if panel.visible:
		out = panel.part(name)
	return out if out != null and out.is_visible_in_tree() else null


## The music follows what is going on.
func _update_music() -> void:
	var home := "village" if level.eco.frost == null else "moon"
	if level.result != "":
		Music.play(home)
	elif level.combat.fizzers() > 0 or level.eco.ink != null and level.eco.ink.storming():
		Music.play("battle")
	else:
		Music.play("foe" if foe_view != null and foe_view.active else home)


## Tells when somebody came out of the ice, and when a stove goes out.
func _update_frost() -> void:
	var freed := level.eco.frost.freed()
	if freed > _seen_freed and _seen_freed >= 0:
		Sfx.play("bonus")
		notify(Lang.t("The ice breaks: these Glimmers join you"), "glimmer", 4.0)
	_seen_freed = freed
	var camps := level.army.camps_left() if level.army != null else 0
	if camps < _seen_camps:
		var all_but_one: bool = camps == 1 and level.army.next_camp().get("last", false)
		notify(Lang.t("The cold machine stands alone now: storm it") if all_but_one
				else Lang.t("The tower turns round: now it warms the ground"), "tower", 5.0)
	_seen_camps = camps
	var out := level.eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == "stove" and Frost.heats(b) and b["timer"] <= 0.0).size()
	if out > _seen_out:
		Sfx.play("no")
		notify(Lang.t("A stove has gone out: it needs dried stalks"), "stove", 4.0)
	_seen_out = out


## Turns what happens in the simulation into notices and sounds.
func _update_events() -> void:
	var combat := level.combat
	if combat.next_wave > _seen_waves:
		_seen_waves = combat.next_wave
		set_speed(0)  # nobody should miss a landing in fast motion
		_hurried = false
		Sfx.play("wave")
		notify(Lang.t("Wave %d is landing") % _seen_waves if level.endless != null
				else Lang.t("Wave %d of %d is landing") % [_seen_waves, combat.waves.size()], "wave", 4.0)
	if not combat.shots.is_empty() and combat.shots[-1]["age"] < Economy.TICK * 1.5:
		Sfx.play("shot", 180)
	_look_for_wood()
	if level.eco.next_age > _told_age and Practice.is_enough(level.eco):
		_told_age = level.eco.next_age
		Sfx.play("bonus")
		notify(Lang.t("Enough practice! Build a Researchers' Hut.") if Practice.hut(level.eco).is_empty() \
				else Lang.t("Enough practice! The Researchers' Hut waits for you."), "lab", 5.0)
	var nests := level.eco.blight.nests().size() if level.eco.blight != null else 0
	if nests > _seen_nests:
		Sfx.play("no")
		notify(Lang.t("A Fizzer nest has grown: clean the spot"), "wave", 4.0)
	_seen_nests = nests
	if level.eco.frost != null:
		_update_frost()
	if _mood != null:
		_mood.refresh()
	if level.eco.fallen > _seen_fallen:
		_seen_fallen = level.eco.fallen
		Sfx.play("fall")
		notify(Lang.t("A building has fallen"), "wave")
	var hungry := not level.needs.missing.is_empty()
	if hungry != _hungry:
		_hungry = hungry
		if hungry:
			Sfx.play("no")
			notify(Lang.t("%s has run out! Everyone works at half speed") % Lang.t(Names.WARES[level.needs.missing[0]]),
				Names.WARE_ICONS[level.needs.missing[0]], 4.0)
	for b in level.eco.buildings:
		if level.natives and b["skill"] >= 1.0 and not _taught.has(b["type"]):
			_taught[b["type"]] = true
			Sfx.play("bonus")
			notify(Lang.t("Learned: %s") % Lang.t(People.JOBS[b["type"]]), "glimmer", 3.0)
		if b["state"] == Economy.State.ACTIVE and not _told.has(b["id"]):
			_told[b["id"]] = true
			Sfx.play("done")
			notify(Lang.t("%s finished") % Lang.t(Names.BUILDINGS[b["type"]]), b["type"])


## Tells once for each cutter that it has felled all it reaches.
func _look_for_wood() -> void:
	if level.eco.sites.changes == _seen_changes or not "grower" in level.allowed:
		return
	_seen_changes = level.eco.sites.changes
	for b in level.eco.buildings:
		if b["type"] == "woodcutter" and b["state"] == Economy.State.ACTIVE and not _bare.has(b["id"]) \
				and Land.next_to_clear(level.eco, b) == -1:
			_bare[b["id"]] = true
			Sfx.play("no")
			notify(Lang.t("A cutter has no mushrooms left. A gardener can plant new ones"), "grower", 5.0)


# --- Taps and roads ------------------------------------------------------------------------------


## `point` is where on the planet the finger was, ZERO: in the middle of the tile.
func on_tile(tile: int, point := Vector3.ZERO) -> void:
	if level.result != "" or cards.is_open():
		return
	var bed := BedBox.waiting_in(panel)
	if bed != null:
		bed.lay(tile)
		return
	if road_from != -1:
		var goal := level.eco.sites.thing_at(point) if point != Vector3.ZERO else -1
		_tell_road(level.eco.road_to(road_from, goal if goal != -1 else tile))
		return
	if camp_panel != null:
		var camp := level.army.camp_at(tile)
		camp_panel.close()
		if camp != -1:
			panel.close()
			Sfx.play("tap")
			camp_panel.open(camp)
			view.focus_tile(level.army.camps[camp]["tile"])
			return
	unit_panel.close()
	var who := UnitPanel.find(level, point)
	if who.get("kind", "") in ["builder", "carrier"]:
		_uncover("glimmer")
	elif tile == level.eco.capsule()["tile"]:
		_uncover("capsule")
	# A house or a flag under the finger counts before whoever walks past it.
	if not who.is_empty() and (who["kind"] in ["fizzer", "squad"] or level.eco.tile_use(tile) in ["", "road"]):
		panel.close()
		Sfx.play("tap")
		unit_panel.open(who)
		return
	Sfx.play("open")
	var thing := level.eco.sites.thing_at(point) if point != Vector3.ZERO else tile
	var site := level.eco.building_at(thing) if thing != -1 else {}
	if SidePanel.is_riddle(level.eco, site):
		panel.close()
		work_wanted.emit(site["id"])
		return
	panel.open(tile, point)
	# The planet makes room for the panel first, then a house that is still in the
	# hand comes to the middle, so there is ground around it to move it on.
	_update_layout()
	if view.facing(tile) < (0.97 if panel.type != "" else 0.55):
		view.focus_tile(tile)


## Counts a tap towards a hidden thing and tells when it is found.
func _uncover(key: String) -> bool:
	if not _secrets.tap(key, Time.get_ticks_msec()):
		return false
	Sfx.play("title")
	notify(_secrets.line(key), Secrets.ALL[key]["icon"], 6.0)
	return true


func _build_road_bar() -> Control:
	_road_bar = UiKit.card(10)
	_road_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_road_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_road_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_road_bar.offset_bottom = -10
	var row := UiKit.row(12)
	row.add_child(Icon.new("road", 30.0))
	_road_text = UiKit.label("", 18)
	row.add_child(_road_text)
	var stop := UiKit.icon_button("close", 50.0)
	stop.pressed.connect(_end_road)
	row.add_child(stop)
	_road_bar.add_child(row)
	_road_bar.visible = false
	return _road_bar


func _start_road(flag: int) -> void:
	panel.close()
	road_from = flag
	view.mark_road_start(flag)
	view.hand.take_chalk([level.eco.sites.spot(flag)] as Array[Vector3])
	_road_text.text = Lang.t("Swipe from the flag, or tap where the road should end")
	_road_bar.visible = true


func _on_drawn(line: PackedVector3Array) -> void:
	if road_from != -1:
		_tell_road(Roadworks.draw(level.eco, road_from, line))


## After a mistake the next tap or swipe simply tries again.
func _tell_road(problem: String) -> void:
	Sfx.play("build" if problem == "" else "no")
	notify(Lang.t("Road built") if problem == "" else Names.problem(problem), "road")
	if problem == "":
		_end_road()


func _end_road() -> void:
	road_from = -1
	view.hand.drop_chalk()
	view.mark_road_start(-1)
	_road_bar.visible = false


# --- The other planet ------------------------------------------------------------------------------


func _connect_war(root: Control) -> void:
	fort_panel = FortPanel.new(level.conquest, foe_view)
	fort_panel.message.connect(notify)
	root.add_child(fort_panel)
	foe_view.tile_tapped.connect(_on_foe_tile)
	view.sky_tapped.connect(func(at: Vector2) -> void:
		if view.hits_neighbour(at):
			fly_over())
	foe_view.sky_tapped.connect(func(at: Vector2) -> void:
		if foe_view.hits_neighbour(at):
			fly_home())
	view.left.connect(_switch)
	foe_view.left.connect(_switch)


func fly_over() -> void:
	if foe_view.active or view.is_leaving() or level.result != "" or cards.is_open():
		return
	panel.close()
	_end_road()
	Sfx.play("fly")
	view.leave_for()


func fly_home() -> void:
	if foe_view == null or not foe_view.active or foe_view.is_leaving():
		return
	fort_panel.close()
	Sfx.play("fly")
	foe_view.leave_for()


## Shows the other one of the two planets.
func _switch() -> void:
	if foe_view.active:
		foe_view.active = false
		view.active = true
		view.fly_in(Globe.MEET)
	else:
		view.active = false
		foe_view.arrive(level.conquest.target if level.conquest.target != -1 else level.conquest.next_fort())


func _on_foe_tile(tile: int) -> void:
	if level.result != "" or cards.is_open():
		return
	var fort := level.conquest.fort_at(tile)
	if fort == -1:
		fort_panel.close()
		return
	Sfx.play("tap")
	fort_panel.open(fort)
	foe_view.focus_tile(level.conquest.forts[fort]["tile"])


## Forts that fell, and the alarm when the village is hit while the player is
## away.
func _update_war(delta: float) -> void:
	var war := level.conquest
	if war.captured() > _seen_forts:
		_seen_forts = war.captured()
		notify(Lang.t("Tower captured! The attacks get weaker"), "tower", 4.0)
	_travel.visible = not foe_view.active
	var hit := -INF
	for b in level.eco.buildings:
		if b["state"] != Economy.State.DESTROYED:
			hit = maxf(hit, b["hit_at"])
	if hit > _hit_seen:
		_hit_seen = hit
		if foe_view.active and _alarm <= 0.0:
			Sfx.play("wave")
			notify(Lang.t("Your village is under attack!"), "wave", 4.0)
		_alarm = 4.0
	_alarm -= delta
	_point_out(_home_button, foe_view.active and _alarm > 0.0)


## Lights a button up in amber, or not.
func _point_out(b: Button, on: bool) -> void:
	if b.get_meta("lit", false) != on:
		b.set_meta("lit", on)
		UiKit.style(b, on)
