class_name Backdrop
extends Node3D
## What lies behind the planet: a night sky with star mist and a glow in the
## level's own colour, twinkling stars in two depths, a ringed planet, a moon
## and now and then a shooting star. It hangs still while the planet turns.

const NEAR_STARS := 110
const FAR_STARS := 340
const DEEP := Color(0.07, 0.1, 0.27)  ## the sky far from any planet

var _far := Node3D.new()  ## moves with the camera's sideways shift, so it seems far away
var _comet := MeshInstance3D.new()
var _comet_time := 4.0  ## seconds until the next one starts
var _moon: MeshInstance3D
var _sky: ShaderMaterial
var _look: Dictionary


func _init(look: Dictionary) -> void:
	add_child(_far)
	_look = look
	_sky = _shaded("res://scenes/sky.gdshader", {"glow": look["glow"], "mist": look["mist"],
		"aurora": look.get("aurora", 0.0)})
	_far.add_child(_ball(40.0, Vector3.ZERO, _sky, 96))
	var haze := (look["glow"] as Color).lerp(Color(0.04, 0.055, 0.15), 0.6)
	var stone := _shaded("res://scenes/moon.gdshader", {"body": look["moon"], "haze": haze})
	var planet := _ball(1.7, look.get("far", Vector3(-7.4, 1.6, -13.0)), stone, 48)
	planet.add_child(_rings(1.7, (look["moon"] as Color).lightened(0.25)))
	_far.add_child(planet)
	_moon = _ball(0.7, Vector3(6.1, 3.9, -12.0), stone, 32)
	_far.add_child(_moon)
	_far.add_child(_stars(FAR_STARS, 26.0, 0.2, Color(0.62, 0.72, 1.0), 7))
	add_child(_stars(NEAR_STARS, 14.0, 0.17, Color(1.0, 0.95, 0.84), 11))
	_comet.mesh = QuadMesh.new()
	_comet.material_override = _shaded("res://scenes/star.gdshader", {})
	_comet.visible = false
	_far.add_child(_comet)


func _process(delta: float) -> void:
	_moon.rotate_y(delta * 0.02)
	_comet_time -= delta
	var k := -_comet_time / 0.9
	_comet.visible = k > 0.0
	if k <= 0.0:
		return
	# A long thin glow that crosses a piece of sky in under a second.
	var way := Vector3(7.0, -3.2, 0.0)
	_comet.position = Vector3(-7.0, 9.5, -22.0) + way * k
	_comet.basis = Basis(Vector3.BACK, atan2(way.y, way.x)) * Basis.from_scale(Vector3(4.0 * sin(k * PI) + 0.1, 0.16, 1.0))
	if k >= 1.0:
		_comet_time = randf_range(6.0, 16.0)


## Whether `at` on the screen is the moon, seen by `camera`.
func hits_moon(camera: Camera3D, at: Vector2) -> bool:
	var centre := _moon.global_position
	if camera.is_position_behind(centre):
		return false
	var rim := centre + camera.global_basis.x * 0.7
	var reach := camera.unproject_position(centre).distance_to(camera.unproject_position(rim))
	return camera.unproject_position(centre).distance_to(at) <= maxf(reach, 30.0)


func hop_moon() -> void:
	var rest := _moon.position
	var tween := _moon.create_tween()
	tween.tween_property(_moon, "position", rest + Vector3.UP * 0.8, 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_property(_moon, "position", rest, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Deep space (1) turns into the level's own sky (0), for the opening film.
func deepen(share: float) -> void:
	_sky.set_shader_parameter("glow", (_look["glow"] as Color).lerp(DEEP, share))


func camera_moved(camera: Camera3D) -> void:
	_far.position.x = camera.h_offset * 0.8


static func _shaded(path: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


static func _ball(radius: float, at: Vector3, material: Material, fine: int) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = fine
	mesh.rings = fine / 2
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _rings(radius: float, color: Color) -> Node3D:
	var out := Node3D.new()
	out.rotation = Vector3(0.38, 0.0, 0.32)
	for band in [[1.45, 1.62, 0.5], [1.68, 2.05, 0.3]]:
		var torus := TorusMesh.new()
		torus.inner_radius = radius * band[0]
		torus.outer_radius = radius * band[1]
		torus.rings = 72
		torus.ring_segments = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(color, band[2])
		var node := MeshInstance3D.new()
		node.mesh = torus
		node.scale.y = 0.02
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(node)
	return out


## Stars in every direction, for a camera that looks round (Opening).
static func stars_all_round() -> MultiMeshInstance3D:
	return _stars(420, 25.0, 0.17, Color(0.75, 0.83, 1.0), 23, true)


static func _stars(count: int, distance: float, size: float, color: Color, seed_value: int,
		all_round := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		# Only where the camera can look: ahead, and up to the sky when it leans.
		var high := rng.randf_range(-0.55, 1.25)
		var at := Vector3(rng.randf_range(-1.2, 1.2) * cos(high), sin(high), -cos(high)).normalized() * distance
		if all_round:
			at = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * distance
		var big := size * (0.4 + 1.5 * pow(rng.randf(), 3.0))
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(-at) * Basis.from_scale(Vector3.ONE * big), at))
		mm.set_instance_color(i, Color(color.lerp(Color(1.0, 0.75, 0.6), rng.randf() * 0.5), rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _shaded("res://scenes/star.gdshader", {})
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
