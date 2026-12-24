class_name Iris
extends ColorRect
## The change between screens: the view closes on Bob's capsule and opens on
## it again in the next screen, instead of a hard cut. Only a picture; main.gd
## decides when the screens change.

const CLOSE := 0.34
const OPEN := 0.55

var _mat := ShaderMaterial.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://scenes/iris.gdshader")
	material = _mat
	visible = false


func close_on(at: Vector2) -> Tween:
	mouse_filter = Control.MOUSE_FILTER_STOP  # one change at a time
	return _run(at, _reach(at), 0.0, CLOSE)


func open_from(at: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_run(at, 0.0, _reach(at), OPEN).tween_callback(hide)


func _run(at: Vector2, from: float, to: float, seconds: float) -> Tween:
	visible = true
	_mat.set_shader_parameter("centre", at)
	_set_open(from)
	var tw := create_tween()
	tw.tween_method(_set_open, from, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


func _set_open(px: float) -> void:
	_mat.set_shader_parameter("open", px)


## Radius that leaves the whole screen free, seen from `at`.
func _reach(at: Vector2) -> float:
	var far := 0.0
	for corner in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		far = maxf(far, at.distance_to(corner))
	return far + 40.0
