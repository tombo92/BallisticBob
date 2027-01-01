class_name OpenWorldTile
extends HBoxContainer
## The way into the open world from the menu, apart from the levels of the
## story, and beside it the leaderboard.

signal entered
signal board_wanted


func _init(progress: Progress) -> void:
	name = "OpenWorld"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var open := progress.unlocked > 1
	var ink := Palette.TEXT if open else Color(Palette.TEXT_DIM, 0.7)
	var b := UiKit.button("", false, 290)
	b.name = "Enter"
	b.custom_minimum_size.y = 66
	b.disabled = not open
	var row := UiKit.row(12)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.offset_bottom = -5
	row.add_child(Icon.new("home" if open else "lock", 32.0, ink))
	var v := UiKit.column(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.label(Lang.t("Open World"), 21, ink, 600))
	v.add_child(UiKit.label(_about(progress, open), 15, Color(ink, 0.8)))
	row.add_child(v)
	b.add_child(row)
	b.pressed.connect(func() -> void: entered.emit())
	add_child(b)
	var board := UiKit.icon_button("chart", 66.0)
	board.name = "Board"
	board.pressed.connect(func() -> void: board_wanted.emit())
	add_child(board)


static func _about(progress: Progress, open: bool) -> String:
	if not open:
		return Lang.t("Opens after level 1")
	var saved := Snapshot.saved_wave()
	if saved >= 0:
		return Lang.t("Saved: wave %d") % saved
	if progress.best_wave > 0:
		return Lang.t("Your best: wave %d") % progress.best_wave
	return Lang.t("Build in peace, then hold out")
