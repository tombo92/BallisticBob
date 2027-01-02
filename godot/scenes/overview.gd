class_name Overview
extends VBoxContainer
## The village at a glance: every house at its stage, the warriors, and how
## well it all works.

const WIDE := 640.0
const HIGH := 244.0  ## what a phone has left under the title and tabs

signal closed
const CARD := 152.0
const HEADS := ["Ware", "Made per minute", "Used per minute", "In store"]
const TABS := [["houses", "Buildings"], ["army", "Army"], ["work", "Performance"]]

var tab := ""

var _level: Level
var _way := ""
var _tabs := {}
var _page: ScrollContainer


func _init(level: Level) -> void:
	_level = level
	_way = level.way()
	add_theme_constant_override("separation", 8)
	var row := UiKit.row(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for one: Array in TABS:
		var button := UiKit.button(Lang.t(one[1]), false, 170.0)
		button.name = "Tab_" + one[0]
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(show_tab.bind(one[0]))
		_tabs[one[0]] = button
		row.add_child(button)
	var x := UiKit.icon_button("close", 50.0)
	x.name = "Close"
	x.pressed.connect(func() -> void: closed.emit())
	row.add_child(x)
	add_child(row)
	_page = ScrollContainer.new()
	_page.custom_minimum_size = Vector2(WIDE, HIGH)
	_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_page)
	show_tab("houses")


func show_tab(id: String) -> void:
	tab = id
	for one: String in _tabs:
		UiKit.style(_tabs[one], one == id)
	for old in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	var page: Control = {"houses": _houses, "army": _army, "work": _work}[id].call()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(page)
	_page.scroll_vertical = 0


## type -> its buildings, in the order of Names.BUILDINGS.
func houses() -> Dictionary:
	var found := {}
	for type: String in Names.BUILDINGS:
		var all := _level.eco.buildings.filter(func(b: Dictionary) -> bool:
			return b["type"] == type and b["state"] != Economy.State.DESTROYED and type != "capsule")
		if not all.is_empty():
			found[type] = all
	return found


func _houses() -> Control:
	var found := houses()
	if found.is_empty():
		return _note(Lang.t("Nothing built yet"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for type: String in found:
		grid.add_child(_card_of(type, found[type]))
	return grid


func _card_of(type: String, all: Array) -> Control:
	var card := UiKit.card(6)
	card.name = "House_" + type
	card.custom_minimum_size.x = CARD
	var v := UiKit.column(2)
	var best := 1
	var stages := {}
	for b: Dictionary in all:
		best = maxi(best, Upgrades.stage(b))
		stages[Upgrades.stage(b)] = stages.get(Upgrades.stage(b), 0) + 1
	v.add_child(picture(type, best, _way))
	v.add_child(_centred("%d× %s" % [all.size(), Lang.t(Names.BUILDINGS[type])], 14, Palette.TEXT))
	if type in StageArt.TYPES and Upgrades.grows(all[0]):
		var parts := []
		for at in range(1, Upgrades.TOP + 1):
			if stages.has(at):
				parts.append(Lang.t("%d at stage %d") % [stages[at], at])
		v.add_child(_centred(", ".join(parts), 12, Palette.TEXT_DIM))
	var state := _state_of(all)
	if state != "":
		v.add_child(_centred(state, 12, Palette.ACCENT))
	card.add_child(v)
	return card


## What these houses are doing: the one thing that matters most.
func _state_of(all: Array) -> String:
	var count := func(what: Callable) -> int: return all.filter(what).size()
	var sites: int = count.call(func(b: Dictionary) -> bool: return b["state"] == Economy.State.CONSTRUCTION)
	if sites > 0:
		return Lang.t("%d being built") % sites
	var growing: int = count.call(Upgrades.is_growing)
	if growing > 0:
		return Lang.t("%d growing") % growing
	var empty: int = count.call(People.needs_somebody)
	if empty > 0:
		return Lang.t("%d with nobody in") % empty
	var resting: int = count.call(func(b: Dictionary) -> bool: return b.get("paused", false))
	if resting > 0:
		return Lang.t("%d resting") % resting
	var share := _level.eco.report.busy_share(all.map(func(b: Dictionary) -> int: return b["id"]))
	return "" if share < 0.0 else Lang.t("busy %d%%") % roundi(share * 100.0)


func _army() -> Control:
	var v := UiKit.column(10)
	var posts := _level.eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["type"] == "outpost" and b["state"] == Economy.State.ACTIVE)
	var manned := posts.filter(func(b: Dictionary) -> bool: return not People.needs_somebody(b))
	var army := _level.army
	var top := _tiles()
	top.add_child(_stat("tower", "%d / %d" % [manned.size(), posts.size()], Lang.t("Watch posts with a guard")))
	if army != null:
		top.add_child(_stat("foe", str(army.camps_left()),
				Lang.t("Fizzer camps left") if _level.eco.ink == null else Lang.t("Posts of the Inkcaps")))
	v.add_child(top)
	if army == null:
		v.add_child(_note(Lang.t("No warriors yet: they come when the Fizzers have camps")))
		return v
	var kinds := _tiles()
	for kind: String in army.kinds:
		var away := 0
		for squad in army.squads:
			away += int(squad["units"].filter(func(u: Dictionary) -> bool: return u["kind"] == kind).size())
		away += army.posts.filter(func(p: Dictionary) -> bool: return p["kind"] == kind).size()
		var one := _stat("shield", str(army.pool[kind] + away), Lang.t(Names.KINDS[kind]), Warfront.TINT[kind])
		one.get_child(0).add_child(_centred(Lang.t("%d at home, %d out") % [army.pool[kind], away], 13,
				Palette.TEXT_DIM, 180.0))
		kinds.add_child(one)
	v.add_child(kinds)
	return v


func _work() -> Control:
	var v := UiKit.column(10)
	var eco := _level.eco
	var share := eco.report.busy_share(eco.buildings.map(func(b: Dictionary) -> int: return b["id"]))
	var top := _tiles()
	top.add_child(_stat("hammer", "%d%%" % roundi(maxf(share, 0.0) * 100.0), Lang.t("Workshops busy")))
	if eco.people != null:
		top.add_child(_stat("glimmer", str(eco.people.free), Lang.t("Free Glimmers")))
	var standing := eco.buildings.filter(func(b: Dictionary) -> bool:
		return b["state"] == Economy.State.ACTIVE and b["type"] != "capsule")
	top.add_child(_stat("home", str(standing.size()), Lang.t("Buildings")))
	v.add_child(top)
	var table := GridContainer.new()
	table.name = "Wares"
	table.columns = 4
	table.add_theme_constant_override("h_separation", 34)
	table.add_theme_constant_override("v_separation", 4)
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for title: String in HEADS:
		table.add_child(UiKit.label(Lang.t(title), 13, Palette.TEXT_DIM, 500))
	for ware in Names.WARES.size():
		var made := eco.report.rate(ware, "made")
		var used := eco.report.rate(ware, "used")
		var kept := eco.stored(ware)
		if made == 0.0 and used == 0.0 and kept == 0:
			continue
		var name_row := UiKit.row(6)
		name_row.add_child(Icon.new(Names.WARE_ICONS[ware], 22.0))
		name_row.add_child(UiKit.label(Lang.t(Names.WARES[ware]), 15, Palette.TEXT, 500))
		table.add_child(name_row)
		table.add_child(UiKit.label("%.1f" % made, 15, Palette.GOOD, 500))
		table.add_child(UiKit.label("%.1f" % used, 15, Palette.SHORT if used > made else Palette.TEXT, 500))
		table.add_child(UiKit.label(str(kept), 15, Palette.TEXT, 500))
	v.add_child(table)
	return v


func _tiles() -> HBoxContainer:
	var row := UiKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	return row


## A tile with a sign, a big number and what it counts.
func _stat(icon: String, value: String, label: String, tint := Color.WHITE) -> PanelContainer:
	var card := UiKit.card(8)
	card.custom_minimum_size.x = 196
	var v := UiKit.column(0)
	var head := UiKit.row(10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(Icon.new(icon, 34.0, tint))
	head.add_child(UiKit.label(value, 28, Palette.ACCENT, 650))
	v.add_child(head)
	v.add_child(_centred(label, 13, Palette.TEXT, 180.0))
	card.add_child(v)
	return card


func _note(text: String) -> Label:
	return _centred(text, 16, Palette.TEXT_DIM, WIDE - 20.0)


static func _centred(text: String, size: int, colour: Color, wide := CARD - 12.0) -> Label:
	var l := UiKit.paragraph(text, wide, size, colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The house as it stands in the village, drawn once into a small picture.
static func picture(type: String, stage: int, way: String) -> Control:
	var port := SubViewport.new()
	port.size = Vector2i(260, 184)
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_2X
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var house := Node3D.new()
	house.rotation = Vector3(0.45, -0.3, 0)
	port.add_child(house)
	var pieces := [[Houses.body(type, way), Vector3.ZERO]]
	for part in Houses.parts(type):
		pieces.append([Houses.part_mesh(part["name"]), part["at"]])
	if stage > 1 and type in StageArt.TYPES:
		pieces.append([StageArt.mesh(type, stage, way), Vector3.ZERO])
		for moving: Array in StageArt.moving(type, stage, 0.0, 0.0):
			var extra := MeshInstance3D.new()
			extra.mesh = StageArt.part(moving[0])
			extra.transform = moving[1]
			extra.material_override = Materials.shaded("solid")
			house.add_child(extra)
	for piece in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = piece[0]
		mi.position = piece[1]
		mi.material_override = Materials.shaded("solid")
		house.add_child(mi)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.4
	eye.position = Vector3(0, 0.62, 8)
	port.add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	port.add_child(sun)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.55, 0.55, 0.75)
	port.add_child(sky)
	var shown := TextureRect.new()
	shown.custom_minimum_size = Vector2(CARD - 12.0, 98)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.add_child(port)
	shown.texture = port.get_texture()
	return shown
