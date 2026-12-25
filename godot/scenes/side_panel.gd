class_name SidePanel
extends Control
## The panel on the right for whatever tile was tapped: the build menu, a
## building's state with repair and tear down, a flag or plain ground. The
## planet moves aside for it, so it never covers the tile it talks about.

signal closed
signal message(text: String, icon: String)
signal road_wanted(flag: int)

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
var _repair: Button
var _tear: Button
var _choice: ChoiceBox  ## fittings of a watch post, or uses of a reactor
var _fit: Button
var _ship: ShipBox  ## in the panel of Bob's ship while it is rebuilt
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
		return _detail.get_node_or_null("Build") if type != "" else null
	return _tiles.get(name) if type != "" else null


func close() -> void:
	if not visible:
		return
	visible = false
	tile = -1
	type = ""
	view.mark_tile(-1)
	view.marks.show_ghost("", -1)
	view.marks.mark_area(PackedInt32Array())
	closed.emit()


func open(at: int) -> void:
	var was_open := visible
	var eco := level.eco
	tile = at
	view.mark_tile(at)
	view.marks.mark_area(PackedInt32Array())
	var use := eco.tile_use(at)
	if use == "" and eco.planet.is_buildable(at):
		_open_build_menu()
	else:
		type = ""
		view.marks.show_ghost("", -1)
		match use:
			"building":
				_open_building(eco.building_at(at))
			"flag":
				_start("flag", Lang.t("Flag"))
				_box.add_child(UiKit.paragraph(Lang.t("Carriers hand goods on here."), INNER))
				_box.add_child(UiKit.action(Lang.t("Road from here"), "road", func() -> void: road_wanted.emit(at), true))
			"road":
				_start("road", Lang.t("Road"))
				_box.add_child(UiKit.paragraph(Lang.t("A carrier brings goods from flag to flag here."), INNER))
			_:
				_start("close", Names.TERRAIN[eco.planet.terrain[at]])
				_box.add_child(UiKit.paragraph(Lang.t("Nothing can be built here. Tap a meadow."), INNER))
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
	_choice = null
	_fit = null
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
	_refresh_build()


## The type the guide asks for, else the first that works on this tile.
func _first_choice() -> String:
	if guide != null and guide.step()["type"] != "":
		return guide.step()["type"]
	for t in level.allowed:
		if level.build_problem(t, tile) == "":
			return t
	return level.allowed[0]


## Many buildings get smaller tiles without names; the heading says the name.
func _columns() -> int:
	var many := level.allowed.size()
	return 3 if many <= 6 else 4 if many <= 8 else 5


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
	var l := UiKit.label(Names.BUILDINGS[t], 15, Palette.TEXT, 500)
	l.name = "Name"
	l.visible = columns == 3
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.name = "Column"
	b.add_child(v)
	b.pressed.connect(pick.bind(t))
	return b


## Chooses what to build; the ghost on the planet shows it at once.
func pick(t: String) -> void:
	type = t
	_refresh_build()


func _refresh_build() -> void:
	var eco := level.eco
	var problem := level.build_problem(type, tile)
	var cost: Dictionary = Economy.TYPES[type]["cost"]
	var short := []
	for w in cost:
		if eco.stored(w) < cost[w]:
			short.append(w)
	var path := level.combat.attack_path() if type == "outpost" and not level.combat.waves.is_empty() \
			else PackedInt32Array()
	var key := "%s:%d:%s:%s:%s" % [type, tile, problem, short, path]
	if key == _shown:
		return
	_shown = key
	_title.text = Lang.t("Build") if _columns() == 3 else Names.BUILDINGS[type]
	for t in _tiles:
		var b: Button = _tiles[t]
		var works := level.build_problem(t, tile) == ""
		UiKit.style(b, t == type)
		b.get_node("Column/Icon").tint = Color(1, 1, 1, 1.0 if works else 0.35)
		var ink := Palette.INK if t == type else Palette.TEXT
		b.get_node("Column/Name").add_theme_color_override("font_color", Color(ink, 1.0 if works else 0.55))
	view.marks.show_ghost(type if problem == "" else "", tile)
	var reach := level.combat.reach_of(type, tile) if problem == "" else PackedInt32Array()
	view.marks.mark_area(reach)
	_fill_detail(problem, cost, short, reach, path)


func _fill_detail(problem: String, cost: Dictionary, short: Array, reach: PackedInt32Array,
		path: PackedInt32Array) -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var costs := UiKit.row(8)
	for w in cost:
		var p := UiKit.pill(Names.WARE_ICONS[w], str(cost[w]), Palette.SHORT if w in short else Palette.TEXT)
		costs.add_child(p["root"])
	var ready := Lang.t("ready in store") if short.is_empty() else Lang.t("red is missing")
	costs.add_child(UiKit.label(ready, 16, Palette.TEXT_DIM))
	_detail.add_child(costs)
	var text := _info(type)
	var color := Palette.TEXT_DIM
	if problem != "":
		text = Names.problem(problem)
		color = Palette.SHORT
	elif not path.is_empty():
		var hit := 0
		for t in path:
			if t in reach:
				hit += 1
		text = Lang.t("Covers %d tiles of the attack path") % hit if hit > 0 else Lang.t("The attack path is out of reach")
		color = Palette.GOOD if hit > 0 else Palette.SHORT
	_detail.add_child(UiKit.paragraph(text, INNER, 17, color))
	var go := UiKit.action(Lang.t("Build"), "hammer", build, true)
	go.name = "Build"
	go.disabled = problem != ""
	_detail.add_child(go)
	_card.reset_size()


func _info(t: String) -> String:
	if t == "outpost" and level.combat.more_reach > 0:
		return Lang.t("Shoots at Fizzers up to four tiles away")
	return Names.BUILDING_INFO[t]


func build() -> void:
	var name := type
	var problem := level.eco.build_with_road(name, tile)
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
	_state = UiKit.paragraph("", INNER, 18, Palette.TEXT)
	_box.add_child(_state)
	_work = Meter.new("hammer" if b["state"] == Economy.State.CONSTRUCTION else "clock", Palette.ACCENT, INNER)
	_box.add_child(_work)
	_health = Meter.new("heart", Palette.GOOD, INNER)
	_box.add_child(_health)
	view.marks.mark_area(level.combat.reach_of(b["type"], tile))
	_add_choice(b)
	if b["id"] != level.eco.capsule_id:
		_tear = UiKit.action("", "trash", _on_tear)
	else:
		_tear = null
	_repair = UiKit.action("", "hammer", _on_repair, true)
	_box.add_child(_repair)
	if _tear != null:
		_tear.set_meta("sure", false)
		_box.add_child(_tear)
	_refresh_building()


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
		_box.add_child(_choice)
		_choice.light(Power.use_of(b))
	elif Forge.problem(level.eco, b) != "no fitting" and "smelter" in level.allowed:
		_choice = ChoiceBox.new(Names.FITTINGS, INNER)
		_choice.picked.connect(func(id: String) -> void:
			_choice.light(id)
			_card.reset_size())
		_box.add_child(_choice)
		_choice.light("plate")
		_fit = UiKit.action("", "metal", _on_fit, true)
		_box.add_child(_fit)


## A phone has no room for a repair and a decision at once: first things first.
func _make_room(hurt: bool) -> void:
	if _fit != null:
		_choice.visible = not hurt
		_fit.visible = not hurt
	elif _choice != null:
		_tear.visible = not hurt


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
	_state.text = status_text(eco, b)
	_state.visible = _fit == null or not _fit.visible
	var spec: Dictionary = Economy.TYPES[b["type"]]
	_work.visible = site or spec["output"] != -1 or b["type"] == "reactor"
	_work.share = b["progress"] if site else b["timer"] / (spec["cycle"] if spec["cycle"] > 0.0 else Power.BURN)
	_health.share = Combat.health(b)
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


## One line on what a building is doing or waiting for.
static func status_text(eco: Economy, b: Dictionary) -> String:
	if b["state"] == Economy.State.CONSTRUCTION:
		return _site_text(eco, b)
	if not Craft.is_manned(eco, b):
		return _lesson_text(b)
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


## What a workshop makes, or why it does not.
static func _maker_text(eco: Economy, b: Dictionary, spec: Dictionary) -> String:
	if b["timer"] == 0.0 and spec["input"] != -1 and b["stock"][spec["input"]] == 0:
		return Lang.t("Waiting for ") + Lang.t(Names.WARE_MANY[spec["input"]])
	if b["timer"] == 0.0 and Craft.is_idle(eco, b):
		return Lang.t("On a break: the store is full")
	if (eco.flags[b["flag"]] as Array).size() >= Economy.FLAG_CAPACITY - Economy.MAKER_LEAVES:
		return Lang.t("The flag is full, the carriers can't keep up")
	return Lang.t("Working. So far ") + Names.count(spec["output"], b["produced"])


## Nobody works here yet, or somebody is still learning how.
static func _lesson_text(b: Dictionary) -> String:
	if b["skill"] < 0.0:
		return Lang.t("Waiting for a free Glimmer. New ones come when there is enough water and food")
	return Lang.t("A Glimmer is learning this job: ") + Lang.t(People.JOBS[b["type"]])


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


static func _site_text(eco: Economy, b: Dictionary) -> String:
	var missing := []
	var cost: Dictionary = Economy.TYPES[b["type"]]["cost"]
	for w in cost:
		if cost[w] > b["delivered"][w]:
			missing.append(Names.count(w, cost[w] - b["delivered"][w]))
	if not missing.is_empty():
		return Lang.t("Waiting for ") + Lang.t(" and ").join(missing)
	if b["builder_here"]:
		return Lang.t("Being built")
	return Lang.t("The builder is on the way") if Upkeep.builder_coming(eco, b) else Lang.t("Needs a road")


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

	func _init(icon: String, color: Color, width: float) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 8)
		add_child(Icon.new(icon, 22.0))
		_bar.custom_minimum_size = Vector2(width - 30.0, 10)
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
