class_name OpenWorldTile
extends BoxContainer
## The way into the open world from the menu, apart from the levels of the
## story, and beside it the leaderboard. On a phone the leaderboard lies below
## it, so that both stay clear of the levels.

signal entered
signal board_wanted

const SMALL_WIDE := 200.0


func _init(progress: Progress) -> void:
	name = "OpenWorld"
	vertical = UiKit.small
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var open := progress.unlocked > 1
	var ink := Palette.TEXT if open else Color(Palette.TEXT_DIM, 0.7)
	var b := UiKit.button("", false, SMALL_WIDE if UiKit.small else 290.0)
	b.name = "Enter"
	b.custom_minimum_size.y = 66
	b.disabled = not open
	var row := UiKit.row(12)
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.offset_bottom = -5
	var title := UiKit.row(6)
	var icon := Icon.new("home" if open else "lock", 20.0 if UiKit.small else 32.0, ink)
	(title if UiKit.small else row).add_child(icon)
	title.add_child(UiKit.label(Lang.t("Open World"), 21, ink, 600))
	var v := UiKit.column(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(UiKit.label(_about(progress, open), 15, Color(ink, 0.8)))
	row.add_child(v)
	b.add_child(row)
	b.pressed.connect(func() -> void: entered.emit())
	add_child(b)
	add_child(_board_button())


func _board_button() -> Button:
	var want := func() -> void: board_wanted.emit()
	var out: Button
	if UiKit.small:
		out = UiKit.button("")
		var row := UiKit.row(8)
		row.name = "Row"
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -14
		row.offset_bottom = -5
		row.add_child(Icon.new("chart", 20.0))
		row.add_child(UiKit.label(Lang.t("Leaderboard"), 19, Palette.TEXT, 600))
		out.add_child(row)
	else:
		out = UiKit.icon_button("chart", 66.0)
	out.name = "Board"
	out.pressed.connect(want)
	return out


static func _about(progress: Progress, open: bool) -> String:
	if not open:
		return Lang.t("Opens after level 1")
	var saved := Snapshot.saved_wave()
	if saved >= 0:
		return Lang.t("Saved: wave %d") % saved
	if progress.best_wave > 0:
		return Lang.t("Your best: wave %d") % progress.best_wave
	return Lang.t("Build, then hold out") if UiKit.small else Lang.t("Build in peace, then hold out")
