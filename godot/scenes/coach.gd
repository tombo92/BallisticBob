class_name Coach
extends Control
## Bob explains: a card with his face and what he says, and a hand that shows
## the gesture or points at what he means. What there is to say comes from the
## level's guide (game/tutorial.gd and its kin).

const WIDTH := 262.0
const WIDTH_SMALL := 430.0  ## on a phone the card is low and wide
const FOLD_AFTER := 6.0  ## seconds, and more for a long text, until only Bob's face stays on a phone
const TALK_GAP := 0.085  ## seconds between two sounds of Bob's voice

var guide: Tutorial
var ui: GameUI

var _card: PanelContainer
var _face: Icon
var _text: Label
var _chain: HBoxContainer
var _next: Button
var _hand := Icon.new("hand", 66.0)
var _halo := Panel.new()  ## frame around the part of the interface that is meant
var _said := ""
var _id := ""
var _talking := 0
var _talk_wait := 0.0
var _clock := 0.0
var _folds_in := 0.0  ## seconds until the card folds, on a phone
var _basis := Quaternion.IDENTITY
var _zoom := 0.0


func _init(tutorial: Tutorial, owner_ui: GameUI) -> void:
	guide = tutorial
	ui = owner_ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_card = UiKit.card(10)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = 12
	_card.offset_bottom = -10
	var box := UiKit.column(6)
	var row := UiKit.row(8)
	_face = Icon.new("bob", 50.0)
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_face)
	_text = UiKit.paragraph("", (WIDTH_SMALL if UiKit.small else WIDTH) - 58.0, 18, Palette.TEXT)
	row.add_child(_text)
	box.add_child(row)
	_chain = UiKit.row(3)
	_chain.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_chain)
	_next = UiKit.button(Lang.t("Continue"), true, 130.0)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.pressed.connect(_go_on)
	box.add_child(_next)
	_card.add_child(box)
	if UiKit.small:
		_next.reparent(row, false)
		_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_card.offset_left = 8
		_card.offset_bottom = -6
		_card.mouse_filter = Control.MOUSE_FILTER_STOP
		_card.gui_input.connect(_on_card_input)
	_card.visible = false
	add_child(_card)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.set_border_width_all(4)
	frame.border_color = Palette.ACCENT
	frame.set_corner_radius_all(20)
	_halo.add_theme_stylebox_override("panel", frame)
	for c: Control in [_halo, _hand]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		add_child(c)
	_hand.size = Vector2.ONE * 66.0
	_basis = _turn_now()
	_zoom = ui.view.zoom_goal


func is_shown() -> bool:
	return _card.visible


## On a phone a tap folds Bob's words away or brings them back.
func _on_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and not _next.visible:
		_fold(_text.visible)
		_folds_in = INF


func _fold(away: bool) -> void:
	_text.visible = not away
	_chain.visible = not away and _chain.get_child_count() > 0
	_card.reset_size()


## What was read long enough makes room, unless the clock waits for it.
func _fold_in_time(st: Dictionary, delta: float) -> void:
	if not UiKit.small or not _card.visible or not _text.visible or _next.visible or st.get("hold", false):
		return
	_folds_in -= delta
	if _folds_in <= 0.0:
		_fold(true)


func step_back() -> void:
	_card.visible = false


func _go_on() -> void:
	guide.read(_id)


func _turn_now() -> Quaternion:
	return ui.view.turn_now


## Called by GameUI every frame. Returns the step, for its beacons.
func update(delta: float) -> Dictionary:
	_clock += delta
	_watch()
	var st := guide.step()
	var quiet: bool = st["done"] or ui.level.result != "" or ui.cards.is_open()
	_card.visible = not quiet
	if not ui.cards.is_open() and guide is FirstGuide:
		ui.view.paused = st.get("hold", false)
	if st["text"] != _said and not quiet:
		_say(st)
	_fold_in_time(st, delta)
	_chatter(delta)
	_show_hand(st, quiet)
	return st


## What the player does with the planet and the menu, for the first guide.
func _watch() -> void:
	if not guide is FirstGuide:
		return
	var first := guide as FirstGuide
	var now := _turn_now()
	if ui.view.held:
		first.turned += _basis.angle_to(now)
	_basis = now
	first.zoomed += absf(ui.view.zoom_goal - _zoom)
	_zoom = ui.view.zoom_goal
	first.speed_used = first.speed_used or ui.view.speed_index > 0
	first.at_ship = ui.panel.visible and ui.panel.tile == ui.level.eco.capsule()["tile"]
	first.choosing = ui.panel.type if ui.panel.visible else ""


func _say(st: Dictionary) -> void:
	var was: String = _id
	_said = st["text"]
	_id = st.get("id", "")
	_text.text = _said
	_next.visible = st.get("next", false)
	for c in _chain.get_children():
		_chain.remove_child(c)
		c.queue_free()
	var parts: Array = st.get("chain", [])
	for i in parts.size():
		if i > 0:
			_chain.add_child(UiKit.label("›", 24, Palette.TEXT_DIM))
		var pic := Icon.new(parts[i], 36.0)
		_chain.add_child(pic)
		UiKit.arrive(pic, i * 4 + 2, 0.4)
	_chain.visible = not parts.is_empty()
	_folds_in = FOLD_AFTER + _said.length() / 14.0
	_text.visible = true
	_card.reset_size()
	UiKit.arrive(_card, 0, 0.94)
	_talking = clampi(_said.length() / 9, 3, 9)
	if was != "" and not was.begins_with("choose") and not was.begins_with("material"):
		Sfx.play("step", 300)
		_talk_wait = 0.25


## A few squeaks, and the face bobs along.
func _chatter(delta: float) -> void:
	_talk_wait -= delta
	if _talking > 0 and _talk_wait <= 0.0:
		_talking -= 1
		_talk_wait = TALK_GAP + randf() * 0.05
		if _card.visible:
			Sfx.play("talk")
	_face.pivot_offset = Vector2(25, 46)
	var speak := absf(sin(_clock * 19.0)) * 0.09 if _talking > 0 else 0.0
	_face.scale = Vector2(1.0 - speak * 0.5, 1.0 + speak)
	_face.rotation = sin(_clock * 2.1) * 0.05


func _show_hand(st: Dictionary, quiet: bool) -> void:
	var hand: String = "" if quiet or (UiKit.small and ui.panel.visible) else st.get("hand", "")
	var target := ui.part(st.get("point", "")) if not quiet else null
	_halo.visible = target != null
	if target != null:
		var grow := 5.0 + 3.0 * sin(_clock * 5.0)
		var box := target.get_global_rect().grow(grow)
		_halo.position = box.position - global_position
		_halo.size = box.size
	var middle := size * Vector2(0.58, 0.55)
	var tip := Vector2.ZERO  # where the finger is
	var press := 0.0
	if target != null and target is Button:
		tip = target.get_global_rect().get_center() + Vector2(0, 4) - global_position
		press = _tapping()
	elif hand == "tap" and st["tile"] != -1 and not ui.panel.visible and ui.view.facing(st["tile"]) > 0.35:
		tip = ui.view.tile_screen_pos(st["tile"]) - global_position
		press = _tapping()
	elif hand == "turn":
		tip = middle + Vector2(-cos(_clock * 1.9) * size.x * 0.16, sin(_clock * 3.8) * 6.0)
	elif hand == "zoom":
		tip = middle + Vector2(1.0, -0.6) * (18.0 + 42.0 * (0.5 - 0.5 * cos(_clock * 2.4)))
	_hand.visible = tip != Vector2.ZERO
	_hand.scale = Vector2.ONE * (1.0 - 0.14 * press)
	# The finger tip of the drawing is at the upper left of its middle.
	_hand.position = tip - Vector2(25, 9) + Vector2(5, 9) * (1.0 - press)
	_hand.modulate.a = 0.96


func _tapping() -> float:
	return smoothstep(0.3, 1.0, sin(_clock * 5.5))
