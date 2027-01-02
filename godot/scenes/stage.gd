class_name Stage
extends Node3D
## Light and air around the planet, in the mood of the level (Palette.LOOKS),
## and how much of it this device can afford: Stage measures the frame time
## and gives up a little sharpness and grass first, then bumps, contours,
## insects and clouds, and the shadows only at the very end.

const SLOW := 1.0 / 50.0  ## a mean frame time above this steps the quality down
const SETTLE := 1.5  ## seconds after a change that are not measured
const FRAMES := 80  ## measured frames per verdict
const WOKEN := 0.25  ## seconds after a calm time that are not measured either
const PATIENCE := 1.5  ## seconds after which a slow device gets its verdict earlier
const CRAWL := 1.0 / 22.0  ## a mean frame time above this steps down twice
const SHARPNESS := [1.0, 0.86, 0.74, 0.6]
const GRASS := [1.0, 0.6, 0.4, 0.25]  ## how much of it grows
const CLOUD := [12, 9, 7, 6]  ## steps through the clouds over unknown land
const ENOUGH := 1.7e6  ## pixels; a phone has three million, too small to tell apart
const NEARLY := 0.96
const LEAST := 0.7  ## a big screen is never drawn coarser than that for ENOUGH
## So near that nothing throws one. To switch shadows off would stop the picture,
## because all looks have to be prepared anew for that.
const NO_SHADOW := 0.1
const TRIAL := 3  ## at this step it must have helped,
const HELP := 0.9  ## with a frame time below this share of the first one

static var quality := 0  ## 0 is everything; it stays when the level changes
static var hopeless := false  ## a simpler picture does not help, say because the phone saves power
static var fixed := false  ## tools and tests that must not adapt set this

var backdrop: Backdrop
var neighbour: SkyPlanet  ## the other planet in the sky, null where there is none
var _environment := Environment.new()
var _air: Color
var _sun := DirectionalLight3D.new()
var _flora: Flora
var _wait := SETTLE
var _time := 0.0
var _count := 0
var _tried := false  ## there is nothing left to give up
var _first := 0.0  ## mean frame time when the picture still had everything


func _init(look: Dictionary, flora: Flora, other: SkyPlanet = null) -> void:
	_flora = flora
	_air = look["air"]
	var env := _environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.SPACE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look["shade"]
	env.ambient_light_energy = 0.68
	_sun.light_color = look["sun"]
	_sun.light_energy = 0.92
	_sun.rotation = Vector3(deg_to_rad(-44), deg_to_rad(-38), 0)
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.shadow_enabled = true  # always, see NO_SHADOW
	_sun.shadow_opacity = 0.85
	_sun.shadow_blur = 1.4
	_sun.shadow_bias = 0.02
	_sun.shadow_normal_bias = 0.6
	add_child(_sun)
	backdrop = Backdrop.new(look)
	add_child(backdrop)
	add_child(air(look["air"], 1.12))
	neighbour = other
	if neighbour != null:
		add_child(neighbour)


## This planet is the one that is shown now.
func enter(camera: Camera3D) -> void:
	camera.environment = _environment
	for name in ["solid", "peak", "distant", "plant", "leafy", "ground", "water"]:
		Materials.shaded(name).set_shader_parameter("sky", _air)
	_wait = SETTLE
	if is_inside_tree():
		_apply()


## The rim of air around a planet.
static func air(color: Color, radius: float) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = preload("res://scenes/atmosphere.gdshader")
	node.material_override.set_shader_parameter("air", color)
	return node


func _ready() -> void:
	_apply()
	get_viewport().size_changed.connect(_sharpen)


func camera_moved(camera: Camera3D, distance: float) -> void:
	backdrop.camera_moved(camera)
	if neighbour != null:
		neighbour.follow(camera, get_process_delta_time())
	_sun.directional_shadow_max_distance = distance + 0.15 if quality < 3 else NO_SHADOW


func _process(delta: float) -> void:
	if fixed or hopeless or _tried:
		return
	if Pace.calm or get_viewport().disable_3d:
		_wait = maxf(_wait, WOKEN)
		return
	_wait -= delta
	if _wait > 0.0 or delta > 0.5:  # a tab that slept says nothing about speed
		return
	_time += delta
	_count += 1
	if _count >= FRAMES or (_time > PATIENCE and _time / _count > SLOW):
		if _time / _count > SLOW:
			_step_down(_time / _count)
		_time = 0.0
		_count = 0


func _step_down(mean: float) -> void:
	if quality == 0:
		_first = mean
	if quality >= TRIAL:
		_tried = true
		if _first > 0.0 and mean > _first * HELP:
			quality = 0  # it is no faster, so it may as well be beautiful
			hopeless = true
	else:
		quality = mini(quality + (2 if mean > CRAWL else 1), SHARPNESS.size() - 1)
	_apply()
	_wait = SETTLE


func _apply() -> void:
	Materials.draw_contours(quality < 2)
	Materials.draw_bumps(quality < 2)
	Fog.steps = CLOUD[quality]
	if _flora != null:
		_flora.thin(GRASS[quality])
	_sharpen()


func _sharpen() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var share: float = SHARPNESS[quality]
	if not fixed:
		share *= _cap(get_viewport().size)
		if DisplayServer.is_touchscreen_available():
			# Below 1 the engine draws by another way, for which all looks have to be
			# prepared anew. A phone takes that way from the start, not in mid game.
			share = minf(share, NEARLY)
	get_viewport().scaling_3d_scale = share


## The share of the pixels along each side that is enough on a screen that size.
static func _cap(size: Vector2i) -> float:
	return clampf(sqrt(ENOUGH / maxf(size.x * size.y, 1.0)), LEAST, 1.0)
