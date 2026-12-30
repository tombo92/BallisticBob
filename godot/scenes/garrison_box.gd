class_name GarrisonBox
extends VBoxContainer
## The warriors of a watch post: how many are inside, one more or one less.

var _eco: Economy
var _post: Dictionary
var _count: Label
var _home: Label


func _init(eco: Economy, post: Dictionary) -> void:
	_eco = eco
	_post = post
	name = "Garrison"
	var row := UiKit.row(8)
	row.add_child(Icon.new("shield", 30.0))
	_count = UiKit.label("", 20, Palette.TEXT, 600)
	_count.custom_minimum_size.x = 56
	row.add_child(_count)
	for delta in [-1, 1]:
		var button := UiKit.button("+" if delta > 0 else "-", false, 52.0)
		button.name = "GuardMore" if delta > 0 else "GuardLess"
		button.pressed.connect(func() -> void:
			if not _eco.garrison.move(_post, delta):
				Sfx.play("no")
			refresh())
		row.add_child(button)
	row.add_child(Icon.new("capsule", 24.0))
	_home = UiKit.label("", 16)
	row.add_child(_home)
	add_child(row)
	refresh()


func refresh() -> void:
	_count.text = "%d/%d" % [Garrison.inside(_post), Garrison.room(_post)]
	_home.text = str(_eco.garrison.home.size())


func _process(_delta: float) -> void:
	if _post["state"] == Economy.State.ACTIVE:
		refresh()
