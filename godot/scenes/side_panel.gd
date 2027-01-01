class_name SidePanel
extends Control
## The panel on the right for whatever tile was tapped: the build menu, a
## building's state with repair and tear down, a flag or plain ground. The
## planet moves aside for it, so it never covers the tile it talks about.

signal closed
signal message(text: String, icon: String)
signal road_wanted(flag: int)
signal research_wanted(id: String)  ## the puzzle a building waits for
signal work_wanted(id: int)  ## the building site whose machine is missing

const WIDTH := 326.0
const MARGIN := 10.0
const INNER := WIDTH - 28.0

var level: Level
var view: PlanetView
var guide: Tutorial
var tile := -1
var type := ""  ## building type picked in the build menu

var _card: PanelContainer
var _box: VBoxContainer
var _tiles := {}  ## building type -> its button in the build menu
var _title: Label
var _detail: VBoxContainer
var _state: Label
var _health: Meter
var _work: Meter
var _holds: Label  ## what lies in the house and at its flag
var _repair: Button
var _tear: Button
var _chips: HFlowContainer
var _tab := "store"
var _built_for := ""  ## see GrowSigns.state_key
var _upgrade: Button  ## while the house can still grow
var _upgrade_text: Label
var _growable := -1  ## the building whose "up" tab offers a next stage
var _pages := {}  ## "store", "up", "info" -> the box of that tab
var _tabs := {}  ## the same -> its button
var _asked := false  ## the growing was tapped once: a second tap starts it
var _pause: Button
var _choice: ChoiceBox  ## fittings of a watch post, or uses of a reactor
var _fit: Button
var _ship: ShipBox  ## in the panel of Bob's ship while it is rebuilt
var _wish := Vector3.ZERO  ## where the player tapped to build
var _lit := ""  ## for which place the build menu shows what works
var _shown := ""  ## what the detail part shows, to rebuild it only on change


func _init(lv: Level, planet_view: PlanetView, tutorial: Tutorial) -> void:
	level = lv
	view = planet_view
	guide = tutorial
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_card = UiKit.card()
	_card.custom_minimum_size.x = WIDTH
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_right = -MARGIN
	_card.offset_bottom = -MARGIN
	_box = UiKit.column(9)
	_card.add_child(_box)
	add_child(_card)
	visible = false
	view.hand.moved.connect(_on_moved)


func _process(_delta: float) -> void:
	if not visible:
		return
	if type != "":
		_refresh_build()
	elif _ship != null:
		if _ship.refresh():
			_card.reset_size()
	elif _state != null:
		_refresh_building()


## The part of the screen the panel takes from the planet, in pixels.
func taken() -> float:
	return WIDTH + MARGIN if visible else 0.0


func card_top() -> float:
	return _card.position.y


## The button a guide points at: "build", or a building type in the menu.
func part(name: String) -> Control:
	if name == "fit":
		return _fit if _choice != null and type == "" else null
	if name == "cannons":
		return _choice.tile(name) if _choice != null and type == "" else null
	if name == "ship":
		return _ship.button() if _ship != null and type == "" else null
	if name == "build":
		return _detail.get_node_or_null("Keys/Build") if type != "" else null
	return _tiles.get(name) if type != "" else null


func close() -> void:
	if not visible:
		return
	visible = false
	tile = -1
	view.settlement.blueprint = -1
	type = ""
	view.mark_tile(-1)
	view.hand.let_go()
	view.marks.mark_area(PackedInt32Array())
	closed.emit()


## Opens for what stands on tile `at`. With a `point` (unit vector) it is what the
## finger really touched: a house beside the middle of its tile, or free ground.
func open(at: int, point := Vector3.ZERO) -> void:
	var was_open := visible
	var eco := level.eco
	var use := eco.tile_use(at)
	if point != Vector3.ZERO:
		var thing := eco.sites.thing_at(point)
		use = eco.tile_use(thing) if thing != -1 else ""
		at = thing if thing != -1 else at
	tile = at
	view.mark_tile(at)
	view.marks.mark_area(PackedInt32Array())
	# A river under the finger offers the bridge, a hot spring the heat well.
	var only := "bridge" if eco.planet.is_open_river(at) else "heatwell" if eco.site_problem("heatwell", at) == "" else ""
	if not only in level.allowed:
		only = ""
	if use == "" and (only != "" or Land.is_open(eco, at)):
		type = only if only != "" else "" if type in ["bridge", "heatwell"] else type
		_wish = point if point != Vector3.ZERO else eco.planet.centers[at]
		_open_build_menu()
	else:
		type = ""
		view.hand.let_go()
		match use:
			"building":
				_open_building(eco.building_at(at))
			"flag":
				_start("flag", Lang.t("Flag"))
				_box.add_child(UiKit.paragraph(Lang.t("Carriers hand goods on here."), INNER))
				_box.add_child(UiKit.action(Lang.t("Road from here"), "road", func() -> void: road_wanted.emit(at), true))
			"road":
				var level := Roadworks.way_level(eco, at)
				_start("road", Lang.t(Names.ROADS[level]))
				if level < Names.ROADS.size() - 1:
					_box.add_child(UiKit.paragraph(Lang.t("The more Glimmers walk here, the better the road gets."), INNER))
				if level > 0:
					_box.add_child(UiKit.paragraph(Lang.t("Carriers are %d%% faster here.")
							% roundi((Roadworks.PACE[level] - 1.0) * 100.0), INNER))
				_box.add_child(UiKit.paragraph(Lang.t("A carrier brings goods from flag to flag here."), INNER))
				_box.add_child(UiKit.action(Lang.t("Remove the road"), "trash", _remove_road))
			_:
				_start("close", Names.TERRAIN[eco.planet.terrain[at]])
				_box.add_child(UiKit.paragraph(HouseTalk.ground(eco, at), INNER))
				if PostBox.fits(self.level, at):
					_box.add_child(PostBox.new(self.level.army, at, INNER, open.bind(at)))
	visible = true
	_card.reset_size()
	if not was_open:
		UiKit.arrive(_card, 0, 0.96)


## Empties the panel and gives it a heading with a close button.
func _start(icon: String, title: String) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_tiles.clear()
	_state = null
	_repair = null
	_ship = null
	_pause = null
	_upgrade = null
	_growable = -1
	if view != null and view.settlement != null:
		view.settlement.blueprint = -1
	_choice = null
	_fit = null
	_pages = {}
	_tabs = {}
	_shown = ""
	_title = UiKit.heading(_box, icon, title, close)


# --- Build menu ---------------------------------------------------------------------


func _open_build_menu() -> void:
	if type == "":
		type = _first_choice()
	if _tiles.is_empty():
		_start("hammer", Lang.t("Build"))
		var row: HBoxContainer
		for i in level.allowed.size():
			if i % _columns() == 0:
				row = UiKit.row(8)
				_box.add_child(row)
			var b := _type_button(level.allowed[i])
			_tiles[level.allowed[i]] = b
			row.add_child(b)
		_detail = UiKit.column(8)
		_box.add_child(_detail)
	_shown = ""
	_lit = ""
	view.hand.hold(type, _wish)
	_refresh_build()


## The type the guide asks for, else the first that works on this tile.
func _first_choice() -> String:
	if guide != null and guide.step()["type"] != "":
		return guide.step()["type"]
	for t in level.allowed:
		if _problem(t) == "":
			return t
	return level.allowed[0]


## Why `t` cannot be built around the chosen place, or "".
func _problem(t: String) -> String:
	var early := level.order_problem(t)
	if early != "":
		return early
	if not level.eco.sites.settle(t, _wish).is_empty():
		return ""
	var why := level.eco.site_problem(t, tile)
	return why if why != "" else "too close"


func _remove_road() -> void:
	var problem := Roadworks.remove(level.eco, tile)
	Sfx.play("fall" if problem == "" else "no")
	message.emit(Lang.t("Road removed") if problem == "" else Names.problem(problem), "road")
	if problem == "":
		close()


## The house in the player's hand has moved.
func _on_moved() -> void:
	if type == "" or view.hand.site.is_empty():
		return
	_wish = view.hand.wish
	tile = view.hand.site["tile"]


## Many buildings get smaller tiles without names; the heading says the name.
func _columns() -> int:
	var many := level.allowed.size()
	return 3 if many <= 6 else 4 if many <= 8 else 5 if many <= 15 else 6 if many <= 18 else 7


func _type_button(t: String) -> Button:
	var b := UiKit.button("")
	var columns := _columns()
	var crowded := level.allowed.size() > 10  # three rows have to fit a phone
	b.custom_minimum_size = Vector2((INNER - 8.0 * (columns - 1)) / columns, 74 if columns == 3 else 54)
	if crowded:
		b.custom_minimum_size.y = 46
	var v := UiKit.column(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 3 if crowded else 6
	var pic := Icon.new(t, 33.0 if crowded else 36.0)
	pic.name = "Icon"
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var l := UiKit.label(Names.BUILDINGS[t], 15 if Lang.t(Names.BUILDINGS[t]).length() < 13 else 12, Palette.TEXT, 500)
	l.name = "Name"
	l.visible = columns == 3
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.name = "Column"
	b.add_child(v)
	_mark_locked(b, t)
	b.pressed.connect(pick.bind(t))
	b.gui_input.connect(_pull_out.bind(b, t))
	return b


## Chooses what to build; the ghost on the planet shows it at once.
func pick(t: String) -> void:
	type = t
	view.hand.hold(t, _wish)
	_refresh_build()


## A finger that goes from a button of the menu to the planet takes the house along.
func _pull_out(event: InputEvent, b: Button, t: String) -> void:
	if not event is InputEventMouseMotion or not (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		return
	var at: Vector2 = b.get_global_transform_with_canvas() * (event as InputEventMouseMotion).position
	if at.x > _card.global_position.x:
		return
	var point := view.point_at(at)
	if point == Vector3.ZERO:
		return
	type = t
	if not level.eco.sites.settle(t, point).is_empty():
		view.hand.hold(t, point)


func _refresh_build() -> void:
	var eco := level.eco
	var hand := view.hand
	if hand.site.is_empty() or eco.site_problem(type, hand.site["tile"]) != "":
		hand.look_again()  # something else was built there, or room was made
	var problem := level.order_problem(type)
	if problem == "" and hand.site.is_empty():
		problem = _problem(type)
	view.marks.choose(tile, hand.site.get("at", Vector3.ZERO))
	_light_menu()
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	var short := []
	for w in cost:
		if eco.stored(w) < cost[w]:
			short.append(w)
	var path := level.combat.attack_path() if type == "outpost" and not level.combat.waves.is_empty() \
			else PackedInt32Array()
	# The place can be judged before the puzzle is solved, too.
	var judge: bool = problem in ["", "needs research"] and not hand.site.is_empty()
	var around := _around(hand.site["at"]) if judge else {}
	var key := "%s:%d:%s:%s:%s:%s" % [type, tile, problem, short, path, around]
	if key == _shown:
		return
	_shown = key
	_title.text = Lang.t("Build") if _columns() == 3 else Names.BUILDINGS[type]
	var reach := level.combat.reach_of(type, tile) if problem == "" else PackedInt32Array()
	view.marks.mark_area(reach)
	_fill_detail(problem, cost, short, reach, path)
	if not around.is_empty():
		_tell_around(around, path)


func _tell_around(around: Dictionary, path: PackedInt32Array) -> void:
	var line := UiKit.paragraph(around["text"], INNER, 14, Palette.GOOD if around["gain"] > 0.0 else Palette.SHORT)
	line.name = "Around"
	_detail.add_child(line)
	_detail.move_child(line, 1 if path.is_empty() else 2)
	if path.is_empty():
		_detail.get_child(2).visible = false  # what it is for was said before
	_card.reset_size()


## What a house at `at` would bring: {text, gain}, or {} if the place does not matter.
func _around(at: Vector3) -> Dictionary:
	var sites := level.eco.sites
	var spot_tile: int = view.hand.site["tile"]
	var own := sites.neighbours_of(type, at)
	var others := sites.effect_on(type, at)
	var found := sites.feeding(type, spot_tile)
	if found < 0 and own.is_empty() and others.is_empty():
		return {}
	var lines := []
	var gain := 0.0
	if Economy.TYPES[type]["output"] != -1:
		var share := sites.forecast(type, spot_tile, at)
		var first: String = Lang.t("Output %d %%") % roundi(share * 100.0)
		if found >= 0:
			first += " · %s %d" % [Lang.t(Names.FEEDS[type]), found]
		lines.append(first)
		gain = share - 1.0
	if not own.is_empty() or not others.is_empty():
		# The two that weigh most: more does not fit beside the menu on a phone.
		var near := own + others
		near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["gain"]) > absf(b["gain"]))
		lines.append(_gains(near.slice(0, 2)))
	for n in others:
		gain += n["gain"]
	return {"text": "\n".join(lines), "gain": gain}


static func _gains(list: Array[Dictionary]) -> String:
	var parts := []
	for n in list:
		var part := "%s %+d%%" % [Lang.t(Names.BUILDINGS[n["type"]]), roundi(n["gain"] * 100.0)]
		if not part in parts:
			parts.append(part)
	return ", ".join(parts)


## Which buildings work around here; looked up again when the place changes.
func _light_menu() -> void:
	var key := "%s:%d:%d:%d" % [type, tile, level.eco.buildings.size(), level.eco.sites.changes]
	if key == _lit:
		return
	_lit = key
	for t in _tiles:
		var b: Button = _tiles[t]
		var works := _problem(t) == ""
		UiKit.style(b, t == type)
		b.get_node("Column/Icon").tint = Color(1, 1, 1, 1.0 if works else 0.35)
		var ink := Palette.INK if t == type else Palette.TEXT
		b.get_node("Column/Name").add_theme_color_override("font_color", Color(ink, 1.0 if works else 0.55))


func _fill_detail(problem: String, cost: Dictionary, short: Array, reach: PackedInt32Array,
		path: PackedInt32Array) -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var costs := UiKit.row(8)
	for w in cost:
		var p := UiKit.pill(Names.WARE_ICONS[w], str(cost[w]), Palette.SHORT if w in short else Palette.TEXT)
		costs.add_child(p["root"])
	# Beside the price: what it makes, or whether the store can pay for it.
	var rate := _rate(type) if short.is_empty() else ""
	var ready := Lang.t("ready in store") if short.is_empty() else Lang.t("red is missing")
	var told := UiKit.label(rate if rate != "" else ready, 16 if rate == "" else 14, Palette.TEXT_DIM)
	told.name = "Rate"
	costs.add_child(told)
	_detail.add_child(costs)
	var advice := _advice(problem, reach, path)
	_detail.add_child(UiKit.paragraph(advice[0], INNER, 17, advice[1]))
	var research := type in level.locked
	var go := UiKit.action(Lang.t("Solve puzzle") if research else Lang.t("Build"), "hammer",
			_research if research else build, true)
	go.name = "Build"
	go.disabled = problem != "" and not research
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var turn := UiKit.icon_button("retry", 50.0)
	turn.name = "Turn"
	turn.disabled = problem != ""
	turn.pressed.connect(view.hand.turn)
	var keys := UiKit.row(8)
	keys.name = "Keys"
	keys.add_child(go)
	keys.add_child(turn)
	_detail.add_child(keys)
	_card.reset_size()


## What there is to say about the place or the house: [text, colour].
func _advice(problem: String, reach: PackedInt32Array, path: PackedInt32Array) -> Array:
	if problem != "":
		return [Names.problem(problem), Palette.SHORT]
	if path.is_empty():
		return [_info(type), Palette.TEXT_DIM]
	var hit := 0
	for t in path:
		if t in reach:
			hit += 1
	if hit > 0:
		return [Lang.t("Covers %d tiles of the attack path") % hit, Palette.GOOD]
	return [Lang.t("The attack path is out of reach"), Palette.SHORT]


## What a workshop turns into what, and how often on average ground.
static func _rate(t: String) -> String:
	var spec: Dictionary = Economy.TYPES[t]
	if spec["output"] == -1:
		return ""
	var out := "%s %d/min" % [Lang.t(Names.WARES[spec["output"]]), roundi(60.0 / spec["cycle"])]
	return out if spec["input"] == -1 else "%s → %s" % [Lang.t(Names.WARES[spec["input"]]), out]


func _info(t: String) -> String:
	if t == "outpost" and level.combat.more_reach > 0:
		return Lang.t("Shoots at Fizzers up to four tiles away")
	return Names.BUILDING_INFO[t]


func _research() -> void:
	research_wanted.emit(Puzzles.for_type(type)["id"])


## A puzzle was solved: what waited for it can be built now.
func researched() -> void:
	_shown = ""
	_lit = ""
	for t: String in _tiles:
		_mark_locked(_tiles[t], t)


## A locked building wears a small lock.
func _mark_locked(b: Button, t: String) -> void:
	var lock := b.get_node_or_null("Lock")
	if lock != null and not t in level.locked:
		lock.queue_free()
	elif lock == null and t in level.locked:
		var pic := Icon.new("lock", 20.0, Palette.TEXT)
		pic.name = "Lock"
		pic.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
		b.add_child(pic)


func build() -> void:
	var name := type
	var problem := level.order_problem(name)
	if problem == "":
		var site := view.hand.site
		problem = _problem(name) if site.is_empty() \
				else level.eco.build_with_road(name, site["tile"], site["at"], view.hand.door)
	if problem == "" or problem == "no road":
		Sfx.play("build")
		var done := Lang.t("%s: site is ready") % Lang.t(Names.BUILDINGS[name])
		message.emit(done if problem == "" else Names.problem(problem), name)
		close()
	else:
		message.emit(Names.problem(problem), "close")


# --- A building ------------------------------------------------------------------------


func _open_building(b: Dictionary) -> void:
	_start(b["type"], Names.BUILDINGS[b["type"]])
	if b["id"] == level.eco.capsule_id and level.ship != null:
		_open_ship()
		return
	_add_tabs(b)
	var store: VBoxContainer = _pages["store"]
	_state = UiKit.paragraph("", INNER, 18, Palette.TEXT)
	store.add_child(_state)
	_work = Meter.new("hammer" if b["state"] == Economy.State.CONSTRUCTION else "clock", Palette.ACCENT, INNER)
	store.add_child(_work)
	_holds = UiKit.label("", 14, Palette.TEXT, 500)
	_holds.name = "Holds"
	store.add_child(_holds)
	view.marks.mark_area(level.combat.reach_of(b["type"], tile))
	_add_choice(b)
	_add_drill(b)
	_add_upgrade(b)
	_add_pause(b)
	if Economy.TYPES[b["type"]]["output"] != -1 and b["state"] == Economy.State.ACTIVE:
		_pages["store"].add_child(GrowSigns.carry_button(level.eco, b, _reopen))
	if is_riddle(level.eco, b):
		var help := UiKit.action(Lang.t("Work it out together"), "hammer", func() -> void: work_wanted.emit(b["id"]), true)
		help.name = "Work"
		store.add_child(help)
	if b["state"] == Economy.State.CONSTRUCTION:
		store.add_child(GrowSigns.first_button(level.eco, b, _reopen))
	_built_for = GrowSigns.state_key(b, is_riddle(level.eco, b))
	var about := UiKit.paragraph(Lang.t(Names.BUILDING_INFO[b["type"]]), INNER, 14, Palette.TEXT_DIM)
	_pages["info"].add_child(about)
	_health = Meter.new("heart", Palette.GOOD, INNER)
	_pages["info"].add_child(_health)
	if b["id"] != level.eco.capsule_id:
		_tear = UiKit.action("", "trash", _on_tear)
		_tear.set_meta("sure", false)
		_pages["info"].add_child(_tear)
	else:
		_tear = null
	_repair = UiKit.action("", "hammer", _on_repair, true)
	_box.add_child(_repair)
	# A watch post that can be fitted opens at its fittings.
	_show_tab("up" if _fit != null else "store")
	_refresh_building()


## The three tabs of a finished house: what is in it, how it grows, what it is.
## A construction site has nothing to choose yet.
func _add_tabs(b: Dictionary) -> void:
	_pages = {}
	_tabs = {}
	var row := UiKit.row(6)
	for id: Array in [["store", Lang.t("Store")], ["up", Lang.t("Upgrade")], ["info", Lang.t("Info")]]:
		var tab := UiKit.button(id[1], false, int((INNER - 12) / 3.0))
		tab.name = "Tab_" + id[0]
		tab.add_theme_font_size_override("font_size", 14)
		tab.pressed.connect(func() -> void:
			Sfx.play("tap")
			_show_tab(id[0]))
		_tabs[id[0]] = tab
		row.add_child(tab)
	row.visible = b["state"] == Economy.State.ACTIVE
	_box.add_child(row)
	for id: String in _tabs:
		_pages[id] = UiKit.column(9)
		_box.add_child(_pages[id])


func _show_tab(tab: String) -> void:
	_tab = tab
	for id: String in _pages:
		_pages[id].visible = id == tab
		UiKit.style(_tabs[id], id == tab)
	view.settlement.blueprint = _growable if tab == "up" else -1
	_card.reset_size()


## The next stage of a house: signs for what it brings and costs. Once ordered,
## for what is still missing.
func _add_upgrade(b: Dictionary) -> void:
	_upgrade = null
	_upgrade_text = null
	_chips = null
	_asked = false
	if b["state"] != Economy.State.ACTIVE:
		return
	_upgrade_text = UiKit.paragraph(GrowSigns.stage_text(b), INNER, 14, Palette.TEXT_DIM)
	_upgrade_text.name = "UpgradeText"
	_pages["up"].add_child(_upgrade_text)
	_chips = HFlowContainer.new()
	_chips.name = "Price"
	_chips.custom_minimum_size.x = INNER
	_chips.add_theme_constant_override("h_separation", 5)
	_chips.add_theme_constant_override("v_separation", 5)
	_pages["up"].add_child(_chips)
	if Upgrades.is_ordered(b):
		_growable = b["id"]
		_pages["up"].add_child(GrowSigns.first_button(level.eco, b, _reopen))
		var back := UiKit.action(Lang.t("Cancel order"), "close", func() -> void:
			Orders.cancel(level.eco, b)
			Sfx.play("tap")
			_reopen())
		back.name = "Cancel"
		back.add_theme_font_size_override("font_size", 16)
		_pages["up"].add_child(back)
		return
	var to := Upgrades.next(b)
	if to == 0:
		return
	_growable = b["id"]
	_upgrade = UiKit.button(Lang.t("Grow: %s") % Lang.t(Upgrades.STAGES[to]["name"]), false, INNER)
	_upgrade.name = "Grow"
	_upgrade.add_theme_font_size_override("font_size", 16)
	_upgrade.pressed.connect(_on_upgrade.bind(b))
	if _choice != null:
		# Under a watch post's fittings there is no room until it is asked for.
		_upgrade_text.hide()
		_chips.hide()
		_pages["up"].add_theme_constant_override("separation", 3)
		_upgrade.custom_minimum_size.y = 40
	_pages["up"].add_child(_upgrade)


## Rebuilds the panel on the tab it shows.
func _reopen() -> void:
	var tab := _tab
	open(tile)
	if _pages.has(tab):
		_show_tab(tab)


## One tap orders it. A watch post shows the price first: its page is full.
func _on_upgrade(b: Dictionary) -> void:
	if Upgrades.next(b) == 0:
		return
	var lock: String = Puzzles.stage_lock(b, level.research) if level.research != null else ""
	if _choice != null and not _asked:
		_asked = true
		UiKit.style(_upgrade, true)
		_upgrade_text.show()
		_chips.show()
		_choice.hide()
		_fit.hide()
		Sfx.play("tap")
		_card.reset_size()
		return
	if lock != "":
		var hut := Practice.hut(level.eco)
		if Practice.calls(level.eco, hut):
			work_wanted.emit(hut["id"])
		else:
			message.emit(GrowSigns.age_text(level.eco), "lab")
		return
	var why := Orders.order(b)
	if why != "":
		message.emit(Names.problem(why), "close")
		return
	Sfx.play("build")
	message.emit(Lang.t("Ordered"), "hammer")
	_reopen()
	_show_tab("up")


## A workshop can be told to rest, so its goods stay for others.
func _add_pause(b: Dictionary) -> void:
	_pause = null
	if Economy.TYPES[b["type"]]["output"] == -1 or b["state"] != Economy.State.ACTIVE:
		return
	_pause = UiKit.action("", "pause", func() -> void:
		b["paused"] = not b.get("paused", false)
		Sfx.play("tap")
		_refresh_building())
	_pause.name = "Rest"
	_pages["store"].add_child(_pause)


## What a barracks drills, and who holds a watch post.
func _add_drill(b: Dictionary) -> void:
	if level.army == null or b["state"] != Economy.State.ACTIVE:
		return
	if b["type"] == "barracks":
		var row := DrillRow.new(level, b, INNER)
		row.chosen.connect(func(text: String) -> void: message.emit(text, "hammer"))
		_pages["store"].add_child(row)
	elif b["type"] == "outpost" and level.eco.garrison != null:
		var box := GarrisonBox.new(level.eco, b)
		box.told.connect(func(text: String, icon: String) -> void: message.emit(text, icon))
		_pages["store"].add_child(box)


## The decisions a building offers: metal for a watch post, a use for power.
func _add_choice(b: Dictionary) -> void:
	if b["state"] != Economy.State.ACTIVE:
		return
	if b["type"] == "reactor":
		_choice = ChoiceBox.new(Names.POWER, INNER)
		_choice.picked.connect(func(id: String) -> void:
			b["use"] = id
			_choice.light(id)
			Sfx.play("power")
			message.emit(Lang.t("Power for: %s") % Lang.t(Names.POWER[id]["name"]), Names.POWER[id]["icon"])
			_card.reset_size())
		_pages["up"].add_child(_choice)
		_choice.light(Power.use_of(b))
	elif Forge.problem(level.eco, b) != "no fitting" and "smelter" in level.allowed:
		_choice = ChoiceBox.new(Names.FITTINGS, INNER, level.army != null)
		_choice.picked.connect(func(id: String) -> void:
			_choice.light(id)
			_card.reset_size())
		_pages["up"].add_child(_choice)
		_choice.light("plate")
		_fit = UiKit.action("", "metal", _on_fit, true)
		_pages["up"].add_child(_fit)


## A phone has no room for a repair and a decision at once: first things first.
func _make_room(hurt: bool) -> void:
	if _fit != null:
		_choice.visible = not hurt
		_fit.visible = not hurt


func _on_fit() -> void:
	var b := level.eco.building_at(tile)
	var problem := Forge.fit(level.eco, b, _choice.choice)
	if problem != "":
		message.emit(Names.problem(problem), "close")
		return
	Sfx.play("forge")
	message.emit(Lang.t("%s fitted") % Lang.t(Names.FITTINGS[b["fitting"]]["name"]), b["fitting"])
	open(tile)


func _open_ship() -> void:
	_ship = ShipBox.new(level, INNER)
	_ship.started.connect(func(text: String) -> void: message.emit(text, "hammer"))
	_box.add_child(_ship)
	_ship.refresh()


func _refresh_building() -> void:
	var eco := level.eco
	var b := eco.building_at(tile)
	if b.is_empty():
		close()
		return
	var site: bool = b["state"] == Economy.State.CONSTRUCTION
	_state.text = GrowSigns.hut_text(eco) if b["type"] == "lab" and not site else status_text(eco, b)
	_state.visible = _fit == null or not _fit.visible
	var spec: Dictionary = Economy.TYPES[b["type"]]
	_work.visible = site or spec["output"] != -1 or b["type"] == "reactor" or eco.next_age > 0 and b["type"] == "lab"
	_work.share = b["progress"] if site else Practice.share(eco) if b["type"] == "lab" \
			else b["timer"] / (spec["cycle"] if spec["cycle"] > 0.0 else Power.BURN)
	_health.share = Combat.health(b)
	var left := seconds_left(eco, b)
	_work.note(Lang.t("%d s") % ceili(left / Economy.PACE) if left >= 0.0 else "")
	_holds.text = holds_text(eco, b)
	var made: int = Economy.TYPES[b["type"]]["output"]
	if made != -1 and b["state"] == Economy.State.ACTIVE:
		_holds.text += ("\n" if _holds.text != "" else "") + Lang.t("In the village: %d of %d") % [eco.stored(made),
			Upgrades.store_room(eco, made)]
		if b.get("walk", 1.0) > 1.0:
			_holds.text += "\n" + Lang.t("Long way to work: %d%% slower") % roundi((1.0 - 1.0 / b["walk"]) * 100.0)
	_holds.visible = _holds.text != ""
	if _built_for != GrowSigns.state_key(b, is_riddle(level.eco, b)):
		_reopen()
		return
	if _upgrade_text != null and Upgrades.is_growing(b):
		_upgrade_text.text = "%s · %s" % [GrowSigns.stage_text(b), Names.clock(b["upgrade_left"])]
	if _chips != null:
		if Upgrades.is_growing(b):
			_chips.hide()
		else:
			GrowSigns.fill(_chips, level, b)
	if _pause != null:
		_pause.text = Lang.t("Resume work") if b.get("paused", false) else Lang.t("Pause work")
	if _fit != null:
		var lack := Forge.problem(eco, b)
		_fit.disabled = lack != ""
		_fit.text = Lang.t("Fit it (%d metal)") % Forge.COST if lack == "" else Names.problem(lack)
		_fit.add_theme_font_size_override("font_size", 20 if lack == "" else 16)
	var stones := Upkeep.repair_cost(b)
	var why := Upkeep.repair_problem(eco, b)
	if _repair.visible != (stones > 0 and not site):
		_repair.visible = stones > 0 and not site
		_make_room(_repair.visible)
		_card.reset_size()
	_repair.disabled = why != ""
	_repair.text = Lang.t("Repair (%d stone)") % stones if why == "" else Names.problem(why)
	_repair.add_theme_font_size_override("font_size", 20 if why == "" else 16)
	if _tear != null:
		var back := []
		var refund := Upkeep.refund(b)
		for w in refund:
			back.append("+%d %s" % [refund[w], Lang.t(Names.WARES[w])])
		if _tear.get_meta("sure"):
			_tear.text = Lang.t("Really? ") + (", ".join(back) if not back.is_empty() else Lang.t("Nothing back"))
			_tear.add_theme_font_size_override("font_size", 16)
		else:
			_tear.text = Lang.t("Tear down")


## Seconds until the house is built or the next ware is done, -1 if neither runs.
static func seconds_left(eco: Economy, b: Dictionary) -> float:
	var spec: Dictionary = Economy.TYPES[b["type"]]
	var pace := eco.vigor * eco.sites.share(b)
	if b["state"] == Economy.State.CONSTRUCTION:
		var built: float = b["progress"]
		pace = eco.build_speed * eco.vigor
		if built <= 0.0 or pace <= 0.0 or is_riddle(eco, b):
			return -1.0
		return (1.0 - built) * spec["build_time"] / pace
	pace *= eco.work_speed * eco.current * Upgrades.work(b) / b.get("walk", 1.0)
	if spec["output"] == -1 or b["timer"] <= 0.0 or b.get("paused", false) or Upgrades.is_growing(b) \
			or pace <= 0.0:
		return -1.0
	return maxf(0.0, spec["cycle"] - b["timer"]) / pace


## What the next stage of `b` adds to the stores.
static func room_text(b: Dictionary) -> String:
	var spec: Dictionary = Economy.TYPES[b["type"]]
	var out: int = spec["output"]
	var text := Lang.t("Store holds %s more") % Names.count(out, Upgrades.more_room(out))
	if spec["input"] != -1:
		text += ", " + Lang.t("%s more wait inside") % Names.count(spec["input"], Upgrades.MORE_INPUT)
	return text


## What a workshop has in the house and what waits at its flag to be fetched.
static func holds_text(eco: Economy, b: Dictionary) -> String:
	if b["state"] != Economy.State.ACTIVE or Economy.TYPES[b["type"]]["output"] == -1:
		return ""
	var house: Dictionary = b["stock"]
	var flag := {}
	for id: int in eco.flags.get(b["flag"], []):
		if eco.wares.has(id):
			var type: int = eco.wares[id]["type"]
			flag[type] = flag.get(type, 0) + 1
	var parts := PackedStringArray()
	for pair: Array in [[Lang.t("Inside: %s"), house], [Lang.t("At the flag: %s"), flag]]:
		var goods := PackedStringArray()
		for type: int in pair[1]:
			if pair[1][type] > 0:
				goods.append(Names.count(type, pair[1][type]))
		if not goods.is_empty():
			parts.append(pair[0] % ", ".join(goods))
	return " · ".join(parts)


## One line on what a building is doing or waiting for.
static func status_text(eco: Economy, b: Dictionary) -> String:
	if b["state"] == Economy.State.CONSTRUCTION:
		return _site_text(eco, b)
	if HouseTalk.warmth(eco, b) != "" or not Craft.is_manned(eco, b):
		return HouseTalk.rest(eco, b)
	if b.get("paused", false):
		return Lang.t("Paused: it uses nothing and makes nothing")
	var spec: Dictionary = Economy.TYPES[b["type"]]
	if b["type"] in ["cannon", "shipyard"]:
		return _arms_text(b, b["stock"][spec["input"]] == 0)
	return _calm_text(b) if spec["output"] == -1 else _maker_text(eco, b, spec)


## What stands there and makes no wares.
static func _calm_text(b: Dictionary) -> String:
	if b["type"] == "reactor":
		return Lang.t("Makes power") if Power.is_burning(b) else Lang.t("Waiting for fuel rods")
	if b["fitting"] != "":
		return Lang.t("Fitted with: ") + Lang.t(Names.FITTINGS[b["fitting"]]["name"])
	return Names.BUILDING_INFO[b["type"]]


## That there is nothing left to fetch around `b`, or "".
static func _used_up(eco: Economy, b: Dictionary) -> String:
	if b["type"] == "hunter" and Land.game_near(eco, b) == -1:
		return Lang.t("No animals left: hunted out, or the woods are felled")
	if b["type"] == "quarry" and Land.next_to_clear(eco, b) == -1:
		return Lang.t("No rock left nearby")
	return ""


## What a workshop makes, or why it does not.
static func _maker_text(eco: Economy, b: Dictionary, spec: Dictionary) -> String:
	if b["timer"] == 0.0 and spec["input"] != -1 and b["stock"][spec["input"]] == 0:
		return Lang.t("Waiting for ") + Lang.t(Names.WARE_MANY[spec["input"]])
	if b["timer"] == 0.0 and _used_up(eco, b) != "":
		return _used_up(eco, b)
	if b["timer"] == 0.0 and Craft.is_idle(eco, b):
		return Lang.t("On a break: the store is full")
	if absf(eco.sites.share(b) - 1.0) > 0.01:
		return Lang.t("Working. So far ") + Names.count(spec["output"], b["produced"]) + "\n" \
				+ Lang.t("Output %d %%") % roundi(eco.sites.share(b) * 100.0)
	if (eco.flags[b["flag"]] as Array).size() >= Economy.FLAG_CAPACITY - Economy.MAKER_LEAVES:
		return Lang.t("The flag is full, the carriers can't keep up")
	return Lang.t("Working. So far ") + Names.count(spec["output"], b["produced"])


## What a cannon or a shipyard is up to.
static func _arms_text(b: Dictionary, empty: bool) -> String:
	if b["type"] == "cannon":
		return Lang.t("Waiting for stones") if empty else Lang.t("Loaded. Pick targets on the enemy planet")
	var ready: int = b.get("ships", 0)
	if ready == Conquest.SHIPS_PER_YARD:
		return Lang.t("Two ships are ready")
	var waits: bool = b["timer"] == 0.0 and empty
	return Lang.t("%d of 2 ships ready. %s") % [ready,
		Lang.t("Waiting for planks") if waits else Lang.t("Building the next one")]


## Is a machine to be put together here: at a building site, or a masterpiece in the hut?
static func is_riddle(eco: Economy, b: Dictionary) -> bool:
	return Practice.is_riddle(eco, b)


static func _site_text(eco: Economy, b: Dictionary) -> String:
	var missing := []
	var cost: Dictionary = Economy.TYPES[b["type"]]["cost"]
	for w in cost:
		if cost[w] > b["delivered"][w]:
			missing.append(Names.count(w, cost[w] - b["delivered"][w]))
	if not missing.is_empty():
		return Lang.t("Waiting for ") + Lang.t(" and ").join(missing)
	if b["builder_here"] and is_riddle(eco, b) and b["progress"] >= Craft.HOLD:
		return Lang.t("Only the machine is missing. The Glimmers wait for you.")
	if b["builder_here"]:
		return Lang.t("Being built")
	if Upkeep.builder_coming(eco, b):
		return Lang.t("The builder is on the way")
	var full := Crew.busy(eco, "builder") >= Crew.limit(eco, "builder")
	return Lang.t("All builders are busy") if full else Lang.t("Needs a road")


func _on_repair() -> void:
	var problem := Upkeep.repair(level.eco, level.eco.building_at(tile))
	if problem == "":
		Sfx.play("build")
	message.emit(Lang.t("Good as new") if problem == "" else Names.problem(problem), "hammer")


## The first tap asks, the second one does it.
func _on_tear() -> void:
	if not _tear.get_meta("sure"):
		_tear.set_meta("sure", true)
		return
	Upkeep.demolish(level.eco, level.eco.building_at(tile))
	Sfx.play("fall")
	message.emit(Lang.t("Torn down"), "trash")
	close()

## An icon with a bar next to it.
class Meter extends HBoxContainer:
	var share := 0.0:
		set(value):
			if not is_equal_approx(value, share):
				share = value
				_bar.queue_redraw()
	var _bar := Control.new()
	var _note := UiKit.label("", 14, Palette.TEXT, 600)
	var _wide := 0.0

	func _init(icon: String, color: Color, width: float) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 8)
		add_child(Icon.new(icon, 22.0))
		_wide = width - 30.0
		_note.visible = false
		_bar.custom_minimum_size = Vector2(_wide, 10)
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bar.draw.connect(func() -> void:
			var y := _bar.size.y / 2.0
			var right := _bar.size.x - 5.0
			for part in [[1.0, Color(1, 1, 1, 0.12)], [clampf(share, 0.0, 1.0), color]]:
				if part[0] > 0.0:
					_bar.draw_line(Vector2(5, y), Vector2(lerpf(5.0, right, part[0]), y), part[1], 10.0)
					_bar.draw_circle(Vector2(5, y), 5.0, part[1])
					_bar.draw_circle(Vector2(lerpf(5.0, right, part[0]), y), 5.0, part[1]))
		add_child(_bar)
		add_child(_note)

	## Words after the bar, such as the seconds left.
	func note(text: String) -> void:
		if _note.text == text:
			return
		_note.text = text
		_note.visible = text != ""
		_bar.custom_minimum_size.x = _wide - (40.0 if text != "" else 0.0)
