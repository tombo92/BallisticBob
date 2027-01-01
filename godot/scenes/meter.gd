class_name Meter
extends HBoxContainer
## An icon with a bar next to it.

var share := 0.0:
	set(value):
		if not is_equal_approx(value, share):
			share = value
			_bar.queue_redraw()
var _bar := Control.new()
var _note := UiKit.label("", 14, Palette.TEXT, 600)
var _wide := 0.0


func _init(icon: String, color: Color, width: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	add_child(Icon.new(icon, 22.0))
	_wide = width - 30.0
	_note.visible = false
	_bar.custom_minimum_size = Vector2(_wide, 10)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(func() -> void:
		var y := _bar.size.y / 2.0
		var right := _bar.size.x - 5.0
		for part in [[1.0, Color(1, 1, 1, 0.12)], [clampf(share, 0.0, 1.0), color]]:
			if part[0] > 0.0:
				_bar.draw_line(Vector2(5, y), Vector2(lerpf(5.0, right, part[0]), y), part[1], 10.0)
				_bar.draw_circle(Vector2(5, y), 5.0, part[1])
				_bar.draw_circle(Vector2(lerpf(5.0, right, part[0]), y), 5.0, part[1]))
	add_child(_bar)
	add_child(_note)


## Words after the bar, such as the seconds left.
func note(text: String) -> void:
	if _note.text == text:
		return
	_note.text = text
	_note.visible = text != ""
	_bar.custom_minimum_size.x = _wide - (40.0 if text != "" else 0.0)
