class_name PhoneUI
extends GameUI
## GameUI on a phone (UiKit.small), where every pixel and every tap counts: the
## stock is one thin line that opens the overview, one button builds from
## anywhere, the next step leads straight to the house it asks for, and a tap
## beside the planet closes whatever is open. Tablets and computers keep GameUI.

const START_ZOOM := 2.0  ## closer than elsewhere, so houses are big enough to hit
const BESIDE := 14.0  ## room between the stock and the buttons at the right

var _line: HBoxContainer  ## logbook, next step and feast
var _build: Button
var _pace := 0  ## speed to go back to once a wave is beaten


func _ready() -> void:
	super()
	view.zoom_to(START_ZOOM, true)
	view.sky_tapped.connect(_on_sky)
	if foe_view != null:
		foe_view.sky_tapped.connect(_on_sky)


func _make_panel(guide: Tutorial) -> SidePanel:
	return PhonePanel.new(level, view, guide)


# --- Layout ----------------------------------------------------------------------------


func _build_left() -> Control:
	var left := super()
	left.position = Vector2(8, 6)
	left.add_theme_constant_override("separation", 6)
	_tighten_stock()
	_line = _next_step.get_parent()
	# The stock opens the overview and the glimmers their jobs.
	(_line.get_node("Overview") as Control).visible = false
	_line.get_node("CrewButton").visible = false
	_line.get_node("MusterButton").visible = false
	_next_step.clip_text = false
	_next_step.add_theme_font_size_override("font_size", 18)
	_feast.add_theme_font_size_override("font_size", 16)
	var wave: BoxContainer = _wave_text.get_parent()
	wave.vertical = false
	_call.custom_minimum_size.x = 180
	return left


func _tighten_stock() -> void:
	(_stock_card.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(4)
	_first_row.add_theme_constant_override("separation", 3)
	_supper.add_theme_constant_override("separation", 3)
	for pill: Dictionary in _stock.values() + [_people, _warriors, _power, _goal]:
		if pill.is_empty():
			continue
		var box := (pill["root"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
		box.content_margin_left = 5
		box.content_margin_right = 5
		box.content_margin_top = 7
		box.content_margin_bottom = 7
		(pill["icon"] as Icon).custom_minimum_size = Vector2(21, 21)
		(pill["icon"] as Icon).get_parent().add_theme_constant_override("separation", 3)
		(pill["label"] as Label).add_theme_font_size_override("font_size", 17)
		(pill["label"] as Label).custom_minimum_size.x = 0
	_lay_button(_stock_card, "StockButton", _open_overview)
	if Crew.manned(level.eco):
		_lay_button(_people["root"], "PeopleButton", _toggle_crew)
		((_people["root"] as Control).get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Palette.KEY
	if not _warriors.is_empty():
		_lay_button(_warriors["root"], "WarriorsButton", _toggle_muster)
		((_warriors["root"] as Control).get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Palette.KEY


## An unseen button under what `on` holds. Its contents let the finger through.
func _lay_button(on: PanelContainer, title: String, pressed: Callable) -> void:
	var b := Button.new()
	b.name = title
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: Sfx.play("tap"))
	b.pressed.connect(pressed)
	on.add_child(b)
	on.move_child(b, 0)


func _toggle_crew() -> void:
	panel.close()
	super()


func _toggle_muster() -> void:
	panel.close()
	super()


func _toggle_map() -> void:
	panel.close()
	unit_panel.close()
	super()


func _build_system() -> Control:
	var out := super()
	_system.offset_right = -8
	_system.offset_top = 6
	return out


## The big button at the right thumb.
func _build_road_bar() -> Control:
	_build = UiKit.action(Lang.t("Build"), "hammer", _open_build, true)
	_build.name = "BuildButton"
	_build.custom_minimum_size = Vector2(132, 58)
	_build.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_build.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_build.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_build.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build.offset_right = -8
	_build.offset_bottom = -6
	var both := Control.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.set_anchors_preset(Control.PRESET_FULL_RECT)
	both.add_child(_build)
	both.add_child(super())
	return both


func _wrap_stock(_two_rows: bool) -> void:
	# One line always. Where it gets too long the goal goes: the next step says it.
	var room: float = _system.position.x - BESIDE - 8.0
	_goal["root"].visible = true
	_stock_card.reset_size()
	_goal["root"].visible = _stock_card.get_combined_minimum_size().x <= room


func _update_layout() -> void:
	super()
	var over := foe_view != null and foe_view.active
	var box := _open_box()
	var busy := panel.visible or unit_panel.visible or (camp_panel != null and camp_panel.visible) \
			or (over and fort_panel.visible)
	if box != null and (busy or over):
		box.visible = false
		box = null
	if busy or box != null or road_from != -1:
		_wave_card.visible = false
		if _coach != null:
			_coach.step_back()
	_line.visible = box == null and not (panel as PhonePanel).is_building()
	var top := minf(panel.card_top() if panel.visible else INF, minf(camp_panel.card_top() if camp_panel != null else INF,
			unit_panel.card_top()))
	_system.visible = (fort_panel.card_top() if over else top) > _system.size.y + 8.0
	_build.visible = not busy and not over and road_from == -1 and level.result == ""
	# The low cards leave the middle free: only what stands at the right moves the planet.
	view.side_shift = maxf(panel.taken(), maxf(camp_panel.taken() if camp_panel != null else 0.0,
			unit_panel.taken())) / 2.0
	if over:
		foe_view.side_shift = fort_panel.taken() / 2.0
	var room := (_stock_card.get_parent().get_parent() as Control).size.y - 14.0
	for holder: Control in [panel, unit_panel, camp_panel, fort_panel, cards]:
		if holder != null and holder.is_visible_in_tree():
			for card in holder.get_children():
				if card is PanelContainer and not card.is_queued_for_deletion():
					_shrink(card, room, holder == cards)
	var toast: Control = _toast["root"]
	toast.position.y = 62.0
	if _line.visible or box != null:
		var beside: Control = _line if _line.visible else box
		toast.position.x = maxf(toast.position.x, beside.get_global_rect().end.x + 10.0
				- (toast.get_parent() as Control).global_position.x)
		var wide := get_viewport().get_visible_rect().size.x - maxf(panel.taken() if panel.visible else 0.0,
				camp_panel.taken() if camp_panel != null else 0.0)
		if toast.global_position.x + toast.size.x > wide - 8.0:  # no room beside it: below
			toast.position.x -= toast.global_position.x + toast.size.x - wide + 8.0
			toast.position.y = beside.get_global_rect().end.y + 8.0 - (toast.get_parent() as Control).global_position.y


## The list under the stock that is open: the crew, the warriors or the map, or null.
func _open_box() -> Control:
	for box: Control in [_crew, _muster, _map]:
		if box != null and box.visible:
			return box
	return null


## Safari's bars take more height on some days than on others: what would stick
## out of the screen gets a little smaller instead.
static func _shrink(card: Control, room: float, centred: bool) -> void:
	if card.size.y > card.get_combined_minimum_size().y + 0.5:
		card.reset_size()  # a text that has found its lines since
	if card.size.y > room:
		card.pivot_offset = card.size * (0.5 if centred else 1.0)
		card.scale = Vector2.ONE * room / card.size.y
		card.set_meta("shrunk", true)
	elif card.has_meta("shrunk"):
		card.scale = Vector2.ONE
		card.remove_meta("shrunk")


# --- Fewer taps -------------------------------------------------------------------------


## A landing slows time down; once it is beaten the chosen speed comes back.
func _update_events() -> void:
	var before := 0 if _hurried else view.speed_index
	super()
	if before > 0 and view.speed_index == 0:
		_pace = before
	elif view.speed_index > 0:
		_pace = 0
	elif _pace > 0 and level.combat.enemies.is_empty():
		set_speed(_pace)
		_pace = 0


## Builds near the middle of what the player looks at.
func _open_build() -> void:
	if level.result != "" or cards.is_open():
		return
	unit_panel.close()
	if camp_panel != null:
		camp_panel.close()
	var at := view.point_at(view.get_viewport().get_visible_rect().size / 2.0)
	(panel as PhonePanel).offer(at if at != Vector3.ZERO else level.eco.sites.spot(level.eco.capsule()["tile"]))


## The next step puts the house it asks for into the hand, or opens the menu to choose one.
func _show_next() -> void:
	if _next.get("kind", "") == "build" and _next["type"] == "" and not (foe_view != null and foe_view.active):
		_open_build()
		return
	if _next.get("kind", "") != "build" or not _next["type"] in level.allowed \
			or level.result != "" or cards.is_open():
		super()
		return
	if foe_view != null and foe_view.active:
		fly_home()
		return
	unit_panel.close()
	var at: int = _next["tile"] if _next["tile"] != -1 else level.eco.capsule()["tile"]
	(panel as PhonePanel).take(_next["type"], at)


## Whoever carries or builds only has something to tell: no window to close.
func on_tile(tile: int, point := Vector3.ZERO) -> void:
	super(tile, point)
	if unit_panel.visible and unit_panel.unit.get("kind", "") in ["carrier", "builder"]:
		notify(unit_panel.about(), "glimmer", 4.0)
		unit_panel.close()


func _on_sky(_at: Vector2) -> void:
	panel.close()
	unit_panel.close()
	if camp_panel != null:
		camp_panel.close()
	if fort_panel != null and fort_panel.visible:
		fort_panel.close()
	var box := _open_box()
	if box != null:
		box.visible = false
