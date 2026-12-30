class_name CrewBox
extends PanelContainer
## Who carries and who builds: a glimmer more or less with one tap.

const SIGNS := {"carrier": "road", "builder": "hammer", "cleaner": "trash"}

var _eco: Economy
var _count := {}
var _free: Label


func _init(eco: Economy) -> void:
	_eco = eco
	name = "Crew"
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var card := UiKit.card(10)
	add_theme_stylebox_override("panel", card.get_theme_stylebox("panel"))
	card.free()
	var rows := UiKit.column(6)
	var head := UiKit.row(8)
	head.add_child(Icon.new("glimmer", 30.0))
	_free = UiKit.label("", 18, Palette.TEXT, 600)
	head.add_child(_free)
	rows.add_child(head)
	for role: String in Crew.ROLES:
		var row := UiKit.row(8)
		row.add_child(Icon.new(SIGNS[role], 28.0))
		var title := UiKit.label(_title(role), 17)
		title.custom_minimum_size.x = 110
		row.add_child(title)
		row.add_child(_step(role, -1))
		_count[role] = UiKit.label("", 18, Palette.TEXT, 600)
		_count[role].custom_minimum_size.x = 56
		_count[role].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(_count[role])
		row.add_child(_step(role, 1))
		rows.add_child(row)
	add_child(rows)
	refresh()


static func _title(role: String) -> String:
	if role == "carrier":
		return Lang.t("Carriers")
	return Lang.t("Builders") if role == "builder" else Lang.t("Cleaners")


func _step(role: String, delta: int) -> Button:
	var button := UiKit.button("+" if delta > 0 else "-", false, 52.0)
	button.name = "%s%s" % [role, "More" if delta > 0 else "Less"]
	button.pressed.connect(func() -> void:
		if not Crew.assign(_eco, role, delta):
			Sfx.play("no")
		refresh())
	return button


## Busy of all, and who is still free.
func refresh() -> void:
	_free.text = Lang.t("%d free") % _eco.people.free
	for role: String in Crew.ROLES:
		_count[role].text = "%d/%d" % [mini(Crew.busy(_eco, role), Crew.limit(_eco, role)), Crew.limit(_eco, role)]
