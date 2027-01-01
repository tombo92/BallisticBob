class_name FortPanel
extends Control
## The panel for a fort on the Rauscher's planet: its shield, who is inside,
## what the cannons are doing, and the button that sends the ships. Opening it
## already aims the cannons at the fort.

signal message(text: String, icon: String)

const MARGIN := SidePanel.MARGIN
const INNER := SidePanel.INNER

var war: Conquest
var view: FoeView
var fort := -1

var _card: PanelContainer
var _shield: SidePanel.Meter
var _guards: Dictionary
var _force: Dictionary
var _state: Label
var _go: Button
var _shown := ""


func _init(conquest: Conquest, foe_view: FoeView) -> void:
	war = conquest
	view = foe_view
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open(id: int) -> void:
	var was_open := visible
	fort = id
	war.aim(id)
	view.mark_fort(id)
	if is_instance_valid(_card):
		_card.queue_free()
	_card = UiKit.card()
	_card.custom_minimum_size.x = SidePanel.WIDTH
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_right = -MARGIN
	_card.offset_bottom = -MARGIN
	var box := UiKit.column(10)
	_card.add_child(box)
	var keep: bool = war.forts[id]["keep"]
	UiKit.heading(box, "keep" if keep else "tower", Lang.t("Fortress") if keep else Lang.t("Tower %d") % (id + 1), close)
	_shield = SidePanel.Meter.new("shield", Color(1.0, 0.45, 0.52), INNER)
	box.add_child(_shield)
	var row := UiKit.row(8)
	_guards = UiKit.pill("wave", "", Palette.TEXT)
	_force = UiKit.pill("glimmer", "", Palette.TEXT)
	row.add_child(_guards["root"])
	row.add_child(_force["root"])
	box.add_child(row)
	_state = UiKit.paragraph("", INNER, 18, Palette.TEXT)
	box.add_child(_state)
	_go = UiKit.action("", "ship", _land, true)
	box.add_child(_go)
	add_child(_card)
	visible = true
	_shown = ""
	_refresh()
	if not was_open:
		UiKit.arrive(_card, 0, 0.96)


func close() -> void:
	visible = false
	fort = -1
	view.mark_fort(-1)


func taken() -> float:
	return SidePanel.WIDTH + MARGIN if visible else 0.0


func card_top() -> float:
	return _card.position.y if visible else INF


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var f := war.forts[fort]
	_shield.share = f["shield"] / f["full"]
	var problem := war.landing_problem(fort)
	var coming := war.on_the_way(fort)
	var force := war.force_for(fort)
	var text := _state_text(f, coming)
	var key := "%s:%s:%s:%s:%s" % [f["guards"].size(), force, coming, problem, text]
	if key == _shown:
		return
	_shown = key
	_shield.visible = f["shield"] > 0.0 and not f["own"]
	_guards["root"].visible = not f["own"]
	_guards["label"].text = Lang.t("%d guards") % f["guards"].size() if f["guards"].size() != 1 else Lang.t("1 guard")
	_force["root"].visible = not f["own"]
	_force["label"].text = Lang.t("%d ready") % force
	_state.text = text
	_go.visible = not f["own"]
	_go.disabled = problem != ""
	_go.text = Lang.t("Land (%d Glimmers)") % force if problem == "" else Names.problem(problem)
	_go.add_theme_font_size_override("font_size", 20 if problem == "" else 16)
	_card.reset_size()


func _state_text(f: Dictionary, coming: int) -> String:
	var text := Lang.t("The shield is gone!")
	if f["own"]:
		text = Lang.t("It's yours. It helps to shoot at the next tower.")
	elif war.attack_problem(fort) != "":
		text = Lang.t("Still too far away.")
	elif coming > 0:
		text = Lang.t("%d Glimmers are attacking!") % coming
	elif f["shield"] > 0.0:
		text = _guns_text()
	elif war.force_for(fort) > 0 and war.force_for(fort) <= f["guards"].size():
		text = Lang.t("The shield is gone. More ships make it safer.")
	return text


func _guns_text() -> String:
	if war.needs_power(fort) and war.charge <= 1.0:
		return Lang.t("A hard shield: only cannons powered by the reactor can break it.")
	var guns := war.cannons()
	if guns.is_empty():
		return Lang.t("You need a cannon at home to break the shield.")
	var empty := guns.all(func(b: Dictionary) -> bool: return b["stock"][Economy.Ware.STONE] == 0)
	if empty and war.shells.is_empty():
		return Lang.t("Your cannons are waiting for stones.")
	return Lang.t("Your cannons are firing at the shield.")


func _land() -> void:
	var force := war.force_for(fort)
	var problem := war.land(fort)
	if problem == "":
		Sfx.play("fly")
		message.emit(Lang.t("%d Glimmers are on their way") % force, "ship")
	else:
		message.emit(Names.problem(problem), "close")
