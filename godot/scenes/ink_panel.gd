class_name InkPanel
extends CampPanel
## The window of a post or the Great Hall of the Inkcaps: one page to talk
## (mood, gifts, pact) and one to fight, as at any camp.

const MOODS := {"calm": "Calm", "wary": "Wary", "angry": "Angry", "friends": "Friends"}
const TINTS := {"calm": Palette.GOOD, "friends": Palette.GOOD, "wary": Palette.ACCENT, "angry": Palette.SHORT}

var page := ""  ## "talk" or "fight"

var _mood: Label
var _bar: ProgressBar
var _points: Label
var _gift: Button
var _pact: Button


func open(id: int) -> void:
	if page == "" or army.eco.ink.peace:
		page = "fight" if army.eco.ink.course == "war" else "talk"
	super.open(id)


func _fill(box: VBoxContainer) -> void:
	_mood = null
	var one: Dictionary = army.camps[camp]
	if page == "fight" and not army.eco.ink.peace:
		super._fill(box)
	else:
		UiKit.heading(box, "keep" if one.get("last", false) else "tower", title(one), close)
		_talk(box)
	if army.eco.ink.peace:
		return
	var tabs := UiKit.row(8)
	for name: String in ["talk", "fight"]:
		var b := UiKit.button(Lang.t("Talk") if name == "talk" else Lang.t("Fight"), name == page, 40)
		b.name = name.capitalize()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_turn_to.bind(name))
		tabs.add_child(b)
	box.add_child(tabs)
	box.move_child(tabs, 1)


func _turn_to(name: String) -> void:
	if name != page:
		page = name
		open(camp)


func _talk(box: VBoxContainer) -> void:
	var size := 15 if UiKit.small else 16
	_mood = UiKit.label("", size + 1, Palette.TEXT, 600)
	box.add_child(_mood)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(SidePanel.INNER, 10)
	var back := StyleBoxFlat.new()
	back.bg_color = Palette.KEY_LIP
	back.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("background", back)
	var fill := back.duplicate() as StyleBoxFlat
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
	_points = UiKit.paragraph("", SidePanel.INNER, size, Palette.TEXT)
	box.add_child(_points)
	_gift = UiKit.action("", "heart", _give)
	_gift.name = "Gift"
	_pact = UiKit.action(Lang.t("Make the pact"), "check", _agree, true)
	_pact.name = "Pact"
	if not army.eco.ink.peace:
		box.add_child(_gift)
		box.add_child(_pact)


func _refresh() -> void:
	if _mood == null:
		super._refresh()
		return
	var ink := army.eco.ink
	var mood := ink.mood()
	_mood.text = Lang.t("Inkcaps: %s") % Lang.t(MOODS[mood])
	_mood.modulate = TINTS[mood]
	_bar.visible = not ink.peace
	_bar.value = ink.anger
	(_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = TINTS[mood]
	_points.text = Lang.t("Their posts shoot at Fizzers, and you may build on their land.") if ink.peace else wishes(ink)
	if ink.peace:
		return
	var problem := ink.gift_problem()
	_gift.disabled = problem != ""
	match problem:
		"":
			_gift.text = Lang.t("Gift: 10 planks, 6 food")
		"angry":
			_gift.text = Lang.t("Too angry for gifts")
		"resting":
			_gift.text = Lang.t("Next gift in %d s") % ceili((ink.gift_at - ink._eco.time) / Economy.PACE)
		_:
			_gift.text = Lang.t("Needs 10 planks, 6 food")
	_pact.disabled = not ink.open_points().is_empty()


## What a pact still asks for, one line each.
static func wishes(ink: Inkfolk) -> String:
	var calm := ink.open_points().all(func(point: Dictionary) -> bool: return point["kind"] != "calm")
	var lines := PackedStringArray([Lang.t("For a pact they want:"),
		"– " + Lang.t("Gifts: %d of %d") % [mini(ink.gifts, Inkfolk.GIFTS), Inkfolk.GIFTS],
		"– " + Lang.t("Mushrooms planted: %d of %d") % [mini(ink.trees, Inkfolk.TREES), Inkfolk.TREES],
		"– " + (Lang.t("Calm: yes") if calm else Lang.t("Calm: fell less, plant more"))])
	return "\n".join(lines)


func _give() -> void:
	if army.eco.ink.give() == "":
		Sfx.play("bonus")
		var digs := army.eco.ink.gifts == Inkfolk.WELCOME and not army.eco.planet.ore.is_empty()
		message.emit(Lang.t("The Inkcaps let you dig for ore on their land") if digs
				else Lang.t("The Inkcaps take your gift and nod"), "heart")
	else:
		Sfx.play("no")


func _agree() -> void:
	if army.eco.ink.make_pact():
		Sfx.play("title")
		message.emit(Lang.t("The pact is made. The Baron rages and sends all he has!"), "heart")
		close()
