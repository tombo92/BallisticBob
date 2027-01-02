class_name BedBox
extends VBoxContainer
## The bed of a mushroom gardener: how much of it stands, grows and is free, and
## where it lies. One tap on the button, one on the planet, and it has moved.
## Without that the gardener looks for a place himself, see sim/grove.gd.

signal told(text: String, icon: String)

var is_choosing := false  ## the next tap on the planet lays the bed
var _eco: Economy
var _house: Dictionary
var _marks: PlanetMarks
var _shown := PackedInt32Array()  ## the tiles that are marked now
var _count: Label
var _place: Button
var _size: Button


func _init(eco: Economy, house: Dictionary, marks: PlanetMarks, width: float) -> void:
	_eco = eco
	_house = house
	_marks = marks
	name = "Bed"
	add_theme_constant_override("separation", 9)
	_count = UiKit.label("", 16, Palette.TEXT, 500)
	_count.name = "Count"
	add_child(_count)
	_place = UiKit.button("", true, width)
	_place.name = "Place"
	_place.add_theme_font_size_override("font_size", 18)
	_place.pressed.connect(func() -> void:
		Sfx.play("tap")
		is_choosing = not is_choosing
		refresh())
	add_child(_place)
	_size = UiKit.button("", false, width)
	_size.name = "Size"
	_size.add_theme_font_size_override("font_size", 16)
	_size.pressed.connect(func() -> void:
		Sfx.play("tap")
		is_choosing = false
		Grove.resize_bed(_eco, _house)
		refresh())
	add_child(_size)
	refresh()


## The box in `panel` that waits for a tap on the planet, or null.
static func waiting_in(panel: Node) -> BedBox:
	var box := panel.find_child("Bed", true, false) as BedBox
	return box if box != null and box.is_choosing and box.is_visible_in_tree() else null


## Lays the bed to `tile`, or as near as the gardener walks.
func lay(tile: int) -> void:
	is_choosing = false
	var there := Grove.move_bed(_eco, _house, tile) == tile
	Sfx.play("build")
	told.emit(Lang.t("The gardener plants here now") if there else Lang.t("This is as far as the gardener walks"),
			"grower")
	refresh()


func refresh() -> void:
	var has := Grove.count(_eco, _house)
	_count.text = Lang.t("%d stand · %d grow · %d free") % [has["wood"], has["young"], has["free"]]
	_place.text = Lang.t("Now tap the planet") if is_choosing else Lang.t("Choose the place")
	_size.text = Lang.t("Smaller bed") if _house["bed_size"] == Grove.SIZES[1] else Lang.t("Larger bed")
	# While he waits for a place, all the ground he reaches is lit.
	var now := _eco.planet.tiles_within(_house["tile"], Grove.RANGE) if is_choosing else Grove.tiles(_eco, _house)
	if now != _shown:
		_shown = now
		_marks.mark_area(now)


func _process(_delta: float) -> void:
	if _house["state"] == Economy.State.ACTIVE and is_visible_in_tree():
		refresh()


## One line on what the gardener is doing.
static func status(eco: Economy, b: Dictionary) -> String:
	if b["timer"] > 0.0:
		return Lang.t("Plants a new mushroom")
	var has := Grove.count(eco, b)
	if has["free"] == 0 and has["young"] > 0:
		return Lang.t("All planted. Now the mushrooms need time")
	if has["free"] == 0 and has["wood"] > 0:
		return Lang.t("The bed is full. He waits for the cutters")
	if has["free"] == 0:
		return Lang.t("Nothing to plant here. Choose another place")
	return Lang.t("On the way to the bed")
