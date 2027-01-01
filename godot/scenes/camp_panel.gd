class_name CampPanel
extends Control
## The panel for a Fizzer camp on Bob's planet: who guards it, which warriors
## are ready, and the button that sends the chosen squad.

signal message(text: String, icon: String)

var army: Army
var camp := -1
var wanted := {}  ## kind -> how many shall go

var _card: PanelContainer
var _counts := {}  ## kind -> Label
var _go: Button


func _init(warriors: Army) -> void:
	army = warriors
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open(id: int) -> void:
	camp = id
	# Everybody who is ready, until the player says otherwise.
	wanted = army.pool.duplicate()
	wanted["guard"] = 0  # the posts keep theirs unless told otherwise
	if is_instance_valid(_card):
		_card.queue_free()
	_counts.clear()
	_go = null
	_card = UiKit.card()
	_card.custom_minimum_size.x = SidePanel.WIDTH
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_right = -SidePanel.MARGIN
	_card.offset_bottom = -SidePanel.MARGIN
	var box := UiKit.column(3 if UiKit.small else 6)
	_card.add_child(box)
	_fill(box)
	add_child(_card)
	visible = true
	_refresh()
	UiKit.arrive(_card, 0, 0.96)


## What the window says about the camp and how to fight it.
func _fill(box: VBoxContainer) -> void:
	var last: bool = army.camps[camp].get("last", false)
	UiKit.heading(box, "keep" if last else "tower", title(army.camps[camp]), close)
	var size := 14 if UiKit.small else 16
	var guards := PackedStringArray()
	var names: Dictionary = Names.INK_KINDS if army.camps[camp].has("ink") else Names.KINDS
	for kind: String in Army.GUARDS:
		var n: int = army.camps[camp]["guards"].filter(func(g: Dictionary) -> bool: return g["kind"] == kind).size()
		if n > 0:
			guards.append("%s %d" % [Lang.t(names[kind]), n])
	var told := UiKit.paragraph(Lang.t("Guards: %s") % ", ".join(guards), SidePanel.INNER, size, Palette.TEXT)
	box.add_child(told)
	var chief: Array = army.camps[camp]["guards"].filter(func(g: Dictionary) -> bool: return g.get("chief", false))
	if not chief.is_empty() and army.weakness(chief[0]["kind"]) != "":
		var weak: String = army.weakness(chief[0]["kind"])
		box.add_child(UiKit.paragraph(Lang.t("Their chieftain's weakness: %s") % Lang.t(Names.KINDS[weak]),
				SidePanel.INNER, size, Warfront.TINT[weak]))
	for kind: String in army.kinds:
		box.add_child(_row(kind))
	if army.eco.garrison != null and army.guards_near(camp) > 0:
		box.add_child(_row("guard"))
	if army.captain != null and army.captain.is_home() and not UiKit.small:
		box.add_child(UiKit.paragraph(Lang.t("The captain goes along: storm or hold, as you say."), SidePanel.INNER, 15,
				Palette.ACCENT))
	_go = UiKit.action("", "wave", _send, true)
	box.add_child(_go)


static func title(one: Dictionary) -> String:
	if one.has("ink"):
		return Lang.t("The Great Hall") if one.get("last", false) else Lang.t("Post of the Inkcaps")
	if one.get("last", false):
		return Lang.t("Cold machine")
	if one.get("stolen", false):
		return Lang.t("Lost watch post")
	return Lang.t("Cold tower") if one.has("cold") else Lang.t("Fizzer camp")


func close() -> void:
	visible = false
	camp = -1


func taken() -> float:
	return SidePanel.WIDTH + SidePanel.MARGIN if visible else 0.0


func card_top() -> float:
	return _card.position.y if visible else INF


func _row(kind: String) -> Control:
	var row := UiKit.row(8)
	var name := UiKit.label(Lang.t(Names.KINDS[kind]), 16, Warfront.TINT[kind], 600)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	for step: int in [-1, 1]:
		var b := UiKit.button("-" if step < 0 else "+", false, 44)
		b.name = "%s%+d" % [kind, step]
		b.pressed.connect(_change.bind(kind, step))
		row.add_child(b)
		if step < 0:
			_counts[kind] = UiKit.label("", 17)
			_counts[kind].custom_minimum_size.x = 48
			_counts[kind].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(_counts[kind])
	return row


func _change(kind: String, step: int) -> void:
	wanted[kind] = clampi(wanted[kind] + step, 0, _ready_of(kind))
	Sfx.play("tap")
	_refresh()


## How many of `kind` could go; guards come from the posts close to the camp.
func _ready_of(kind: String) -> int:
	return army.guards_near(camp) if kind == "guard" else army.pool[kind]


func _process(_delta: float) -> void:
	if not visible:
		return
	if army.camps[camp]["razed"]:
		close()
		return
	_refresh()


func _refresh() -> void:
	if _go == null:
		return
	var total := 0
	for kind: String in _counts:
		wanted[kind] = mini(wanted[kind], _ready_of(kind))
		total += wanted[kind]
		_counts[kind].text = "%d/%d" % [wanted[kind], _ready_of(kind)]
	if army.send_problem(camp) == "towers first":
		_go.disabled = true
		_go.text = Lang.t("Take the three towers first") if army.eco.ink == null else Lang.t("Take their posts first")
		return
	if army.send_problem(camp) == "needs bridge":
		_go.disabled = true
		_go.text = Lang.t("Build a bridge first")
		return
	_go.disabled = total == 0
	_go.text = Lang.t("Send %d warriors") % total if total > 0 else Lang.t("No warriors ready")


func _send() -> void:
	var total: int = wanted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if army.send(camp, wanted) == "":
		Sfx.play("fly")
		message.emit(Lang.t("%d warriors set out") % total, "wave")
		close()
