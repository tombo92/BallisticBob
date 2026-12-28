class_name SafeRoot
extends Control
## The root of an interface layer, kept clear of the notch and the home bar.
## The 3D world and the backgrounds still fill the screen (page/shell.html asks
## for viewport-fit=cover), only words and buttons move inwards.

## How far a background has to reach beyond this control to fill the screen.
const BLEED := 200.0
const SIDES := ["left", "top", "right", "bottom"]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## Lets a full-screen background of a child reach the edges of the screen again.
static func bleed(c: Control) -> void:
	c.offset_left = -BLEED
	c.offset_right = BLEED
	c.offset_top = minf(c.anchor_top * 2.0 - 1.0, 0.0) * BLEED
	c.offset_bottom = BLEED


## The page's safe area (CSS points: left, top, right, bottom); zero in the app.
static func page_insets() -> Vector4:
	var out := Vector4.ZERO
	if not OS.has_feature("web"):
		return out
	var window := JavaScriptBridge.get_interface("window")
	var style: JavaScriptObject = window.getComputedStyle(window.document.documentElement)
	for i in 4:
		out[i] = String(style.getPropertyValue("--safe-" + SIDES[i])).to_float()
	return out


func _fit() -> void:
	var insets := page_insets()
	if insets != Vector4.ZERO:
		var width: float = JavaScriptBridge.get_interface("window").innerWidth
		insets *= get_viewport().get_visible_rect().size.x / maxf(width, 1.0)
	offset_left = insets.x
	offset_top = insets.y
	offset_right = -insets.z
	offset_bottom = -insets.w
