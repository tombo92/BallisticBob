class_name GarrisonBox
extends VBoxContainer
## The warriors of a watch post in one row: how many are inside and how many the
## player wants there, and whether carriers bring metal to promote them. The rest goes by itself, see sim/garrison.gd.

signal told(text: String, icon: String)

var _eco: Economy
var _post: Dictionary
var _count: Label
var _ranks: Button


func _init(eco: Economy, post: Dictionary) -> void:
	_eco = eco
	_post = post
	name = "Garrison"
	var row := UiKit.row(6)
	row.add_child(Icon.new("shield", 28.0))
	_count = UiKit.label("", 20, Palette.TEXT, 600)
	_count.custom_minimum_size.x = 40
	row.add_child(_count)
	for delta in [-1, 1]:
		var button := UiKit.button("+" if delta > 0 else "-", false, 46.0)
		button.name = "GuardMore" if delta > 0 else "GuardLess"
		button.pressed.connect(func() -> void:
			if not _eco.garrison.want(_post, delta):
				Sfx.play("no")
			refresh())
		row.add_child(button)
	_ranks = UiKit.button("", false, 84.0)
	_ranks.name = "Promote"
	_ranks.add_theme_font_size_override("font_size", 16)
	_ranks.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var pic := Icon.new("star", 24.0)
	pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	_ranks.add_child(pic)
	_ranks.pressed.connect(_switch)
	row.add_child(_ranks)
	add_child(row)
	refresh()


func _switch() -> void:
	var on: bool = not _post.get("promote", false)
	_eco.garrison.set_promoting(_post, on)
	told.emit(Lang.t("Promoting: 1 metal per warrior and rank") if on else Lang.t("No more metal for promotions"), "metal")
	refresh()


func refresh() -> void:
	_count.text = "%d/%d" % [Garrison.inside(_post), Garrison.wish(_post)]
	var better: int = _post.get("men", []).filter(func(m: Dictionary) -> bool: return m["rank"] > 0).size()
	_ranks.text = "%d/%d" % [better, Garrison.inside(_post)]
	UiKit.style(_ranks, _post.get("promote", false))


func _process(_delta: float) -> void:
	if _post["state"] == Economy.State.ACTIVE:
		refresh()
