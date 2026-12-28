class_name Stage
extends Node3D
## Light and air around the planet, in the mood of the level (Palette.LOOKS),
## and how much of it this device can afford: Stage measures the frame time
## and gives up shadows and some grass first, then bumps, insects and clouds,
## then sharpness.

const SLOW := 1.0 / 40.0  ## a mean frame time above this steps the quality down
const SETTLE := 1.5  ## seconds after a change that are not measured
const FRAMES := 80  ## measured frames per verdict
const PATIENCE := 1.5  ## seconds after which a slow device gets its verdict earlier
const CRAWL := 1.0 / 22.0  ## a mean frame time above this steps down twice
const SHARPNESS := [1.0, 1.0, 0.8, 0.62]
const GRASS := [1.0, 0.6, 0.4, 0.25]  ## how much of it grows

static var quality := 0  ## 0 is everything; it stays when the level changes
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
	for name in ["solid", "plant", "leafy", "ground", "water"]:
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


func camera_moved(camera: Camera3D, distance: float) -> void:
	backdrop.camera_moved(camera)
	if neighbour != null:
		neighbour.follow(camera, get_process_delta_time())
	_sun.directional_shadow_max_distance = distance + 0.15


func _process(delta: float) -> void:
	if fixed or quality >= SHARPNESS.size() - 1:
		return
	_wait -= delta
	if _wait > 0.0 or delta > 0.5:  # a tab that slept says nothing about speed
		return
	_time += delta
	_count += 1
	if _count >= FRAMES or (_time > PATIENCE and _time / _count > SLOW):
		if _time / _count > SLOW:
			quality = mini(quality + (2 if _time / _count > CRAWL else 1), SHARPNESS.size() - 1)
			_apply()
			_wait = SETTLE
		_time = 0.0
		_count = 0


func _apply() -> void:
	_sun.shadow_enabled = quality < 1
	Materials.draw_contours(quality < 2)
	Materials.draw_bumps(quality < 2)
	if _flora != null:
		_flora.thin(GRASS[quality])
	get_viewport().scaling_3d_scale = SHARPNESS[quality]
