class_name CaptainBar
extends PanelContainer
## The captain's two orders, big enough for a thumb and only there while he is
## out with a squad: storm or hold. The same button again takes the order back.

signal wanted_to_see(where: Vector3)
signal message(text: String, icon: String)

var army: Army
var buttons := {}  ## order -> Button

var _lit := ""
var _was_out := false


func _init(warriors: Army) -> void:
	army = warriors
	name = "CaptainBar"
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.CARD
	box.set_corner_radius_all(16)
	box.set_content_margin_all(6)
	add_theme_stylebox_override("panel", box)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -6.0 if UiKit.small else -16.0
	var row := UiKit.row(6)
	add_child(row)
	var see := UiKit.icon_button("flag")
	see.name = "See"
	see.pressed.connect(func() -> void: wanted_to_see.emit(_where()))
	row.add_child(see)
	for order: String in ["storm", "hold"]:
		var b := UiKit.action("", "wave" if order == "storm" else "shield", _command.bind(order))
		b.name = order.capitalize()
		b.custom_minimum_size.x = 142
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(b)
		buttons[order] = b
	visible = false


## Shown while the captain is out, unless something else needs the place.
func show_state(free: bool) -> void:
	var captain := army.captain
	var squad := _squad()
	var out: bool = not squad.is_empty() and not squad.get("home", false)
	visible = out and free
	if out and not _was_out:
		message.emit(Lang.t("The captain leads them: you give the orders"), "flag")
	_was_out = out
	if not visible:
		return
	var wait := ceili(captain.breath() / Economy.PACE)
	var storm: Button = buttons["storm"]
	storm.text = Lang.t("Storm") if wait == 0 or captain.order == "storm" else "%d s" % wait
	storm.disabled = wait > 0 and captain.order != "storm"
	(buttons["hold"] as Button).text = Lang.t("Hold")
	if captain.order != _lit:
		_lit = captain.order
		for order: String in buttons:
			UiKit.style(buttons[order], order == _lit)


func _squad() -> Dictionary:
	for squad in army.squads:
		if squad["id"] == army.captain.squad:
			return squad
	return {}


func _where() -> Vector3:
	return army.squad_dir(_squad())


func _command(order: String) -> void:
	if not army.captain.command(order):
		Sfx.play("no")
		return
	Sfx.play("fly" if army.captain.order == "storm" else "tap")
