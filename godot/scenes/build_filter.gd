class_name BuildFilter
extends HBoxContainer
## The row of filters over the houses to build (Names.BUILD_GROUPS): all of
## them, or only those for mushrooms, food, and so on. A level with few houses
## shows them all at once and has no such row.

signal chosen(group: String)

const FROM := 11  ## that many houses need filters
const ALL := ""
const EVERY := {"id": ALL, "icon": "hammer", "name": "All"}
const GAP := 4

var _keys := {}  ## group -> its button


## For the houses of `allowed`, with `now` pressed. Signs only, as wide as `wide`
## together; with `wide` 0 each has its name beside the sign.
func _init(allowed: Array, now: String, wide := 0.0) -> void:
	name = "Filter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", GAP)
	var shown: Array = [EVERY]
	for g: Dictionary in Names.BUILD_GROUPS:
		if not houses(allowed, g["id"]).is_empty():
			shown.append(g)
	for g: Dictionary in shown:
		var b := _key(g, floorf((wide - GAP * (shown.size() - 1)) / shown.size()), g["id"] == now)
		b.pressed.connect(func() -> void: chosen.emit(g["id"]))
		_keys[g["id"]] = b
		add_child(b)


static func _key(g: Dictionary, wide: float, on: bool) -> Button:
	var b := UiKit.button("")
	b.name = "Filter_" + (g["id"] if g["id"] != ALL else "all")
	UiKit.style(b, on)
	b.tooltip_text = Lang.t(g["name"])
	if wide > 0.0:
		b.custom_minimum_size = Vector2(wide, UiKit.TOUCH_SMALL)
		UiKit.put_icon(b, g["icon"], 28.0, Palette.INK if on and g["id"] == ALL else Color.WHITE)
		return b
	var text := Lang.t(g["name"])
	var both := UiKit.row(5)
	both.name = "Row"
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	both.offset_bottom = -4  # the lower lip
	both.add_child(Icon.new(g["icon"], 24.0, Palette.INK if on and g["id"] == ALL else Color.WHITE))
	both.add_child(UiKit.label(text, 15, Palette.INK if on else Palette.TEXT, 550))
	b.add_child(both)
	# A label knows its width only once it is on the screen.
	b.custom_minimum_size.x = ceilf(UiKit.font(550).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 51.0
	return b


## The button that brings up `type`.
func key_for(type: String) -> Button:
	return _keys.get(group_of(type))


static func needed(allowed: Array) -> bool:
	return allowed.size() >= FROM


static func group_of(type: String) -> String:
	for g: Dictionary in Names.BUILD_GROUPS:
		if type in g["types"]:
			return g["id"]
	return ALL


## Those of `allowed` that belong to `group`, in the order of the group.
static func houses(allowed: Array, group: String) -> Array:
	for g: Dictionary in Names.BUILD_GROUPS:
		if g["id"] == group:
			return g["types"].filter(func(t: String) -> bool: return t in allowed)
	return allowed


static func title(group: String) -> String:
	for g: Dictionary in Names.BUILD_GROUPS:
		if g["id"] == group:
			return g["name"]
	return "Build"
