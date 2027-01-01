class_name ScoreBoard
extends VBoxContainer
## The best players of the open world, inside a card. Sends `wave`, the end of
## the run just lost, before it asks for them; without one a best wave that has
## not reached the arcade yet, because nobody was logged in then.

const SHOWN := 5

var _progress: Progress
var _wave := 0
var _state: Label
var _list: VBoxContainer


func _init(progress: Progress, wave := 0) -> void:
	_progress = progress
	_wave = wave
	if wave == 0 and progress.best_wave > progress.sent_wave:
		_wave = progress.best_wave
	name = "ScoreBoard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_list = UiKit.column(2)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_list)
	_state = UiKit.paragraph("", 480.0, 16)
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_state)


func _ready() -> void:
	if not ArcadeBoard.is_there():
		_state.text = Lang.t("The leaderboard is part of the arcade on the web.")
		return
	_state.text = Lang.t("Asking the arcade ...")
	if _wave > 0:
		ArcadeBoard.send(_wave, _on_sent)
	else:
		ArcadeBoard.top(show_rows.bind(""))


func _on_sent(how: String) -> void:
	if how == "saved":
		_progress.sent_wave = maxi(_progress.sent_wave, _wave)
		_progress.save()
	if is_instance_valid(self) and is_inside_tree():
		ArcadeBoard.top(show_rows.bind(how))


## `rows` as ArcadeBoard.top() gives them; `how` is what became of the own wave.
func show_rows(rows: Variant, how: String) -> void:
	if not is_inside_tree():
		return
	for c in _list.get_children():
		c.queue_free()
	if rows == null:
		_state.text = Lang.t("The leaderboard cannot be reached right now.")
		return
	for i in mini(SHOWN, rows.size()):
		_list.add_child(_line(i + 1, rows[i]))
	_state.text = {
		"saved": Lang.t("Your wave is on the leaderboard."),
		"guest": Lang.t("Log in to the arcade, and your best wave appears here."),
		"failed": Lang.t("Your wave could not be sent. It is tried again next time."),
	}.get(how, "" if rows.size() > 0 else Lang.t("Nobody is on the leaderboard yet."))
	_state.visible = _state.text != ""


func _line(rank: int, row: Dictionary) -> Control:
	var line := UiKit.row(12)
	var ink := Palette.ACCENT if rank == 1 else Palette.TEXT
	var place := UiKit.label("%d." % rank, 18, ink, 600)
	place.custom_minimum_size.x = 30
	line.add_child(place)
	var who := UiKit.label(row["name"], 18, ink)
	who.custom_minimum_size.x = 250
	who.clip_text = true
	line.add_child(who)
	line.add_child(UiKit.label(Lang.t("Wave %d") % row["wave"], 18, ink, 600))
	return line
