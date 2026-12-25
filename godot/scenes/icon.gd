class_name Icon
extends Control
## One icon of IconArt as a Control, so it can sit in rows and buttons.

var icon := "":
	set(value):
		icon = value
		queue_redraw()
var tint := Color.WHITE:
	set(value):
		if value != tint:
			tint = value
			queue_redraw()


func _init(icon_name := "star", side := 24.0, colour := Color.WHITE) -> void:
	icon = icon_name
	tint = colour
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	IconArt.draw(self, icon, size / 2.0, minf(size.x, size.y) / 2.0, tint)
