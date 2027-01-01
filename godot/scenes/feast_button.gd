class_name FeastButton
extends Button
## A feast that brings more Glimmers. It shows once somebody could be wanted,
## and tells when hungry Glimmers have left.

signal news(text: String, icon: String, seconds: float)

var _level: Level
var _gone := 0


static func create(level: Level) -> FeastButton:
	var out := FeastButton.new()
	out._level = level
	out.name = "Feast"
	out.text = Lang.t("Feast: 2 food, 2 water")
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.custom_minimum_size.y = UiKit.touch
	UiKit.style(out, false)
	out.pressed.connect(func() -> void: Sfx.play("tap"))
	out.pressed.connect(out._hold)
	return out


func _hold() -> void:
	var people := _level.eco.people
	match people.feast_problem():
		"no room":
			news.emit(Lang.t("No room: build a mushroom house first."), "glimmer", 4.0)
		"no food":
			news.emit(Lang.t("Not enough in the store for a feast."), "food", 4.0)
		"":
			var came := people.feast()
			if came == 0:
				news.emit(Lang.t("The fire burns, but the woods stay quiet."), "glimmer", 4.0)
			else:
				Sfx.play("bonus")
				news.emit(Lang.t("Glimmers join the feast: %d") % came, "glimmer", 4.0)


## Call every frame.
func refresh() -> void:
	var people := _level.eco.people
	visible = _level.eco.buildings.size() > 1 and people.free == 0 and _level.result == ""
	disabled = people.feast_problem() == "resting"
	if people.gone > _gone:
		news.emit(Lang.t("Hungry Glimmers have moved on."), "food", 5.0)
	_gone = people.gone
