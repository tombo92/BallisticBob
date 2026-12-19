extends Node3D
## Prototype view for milestone M0: the demo settlement on a planet you can
## turn with a finger or the mouse. Everything is built in code from
## primitive meshes, so the export stays small and needs no texture files.
##
## The simulation (sim/economy.gd) runs on its own fixed tick; this node only
## reads its state each frame and moves the meshes.

const RADIUS := 1.0
const ZOOM_MIN := 1.7
const ZOOM_MAX := 4.5
const SPEEDS := [1.0, 3.0, 8.0]

var eco: Economy
var speed_index := 0
var _sim_time := 0.0
var _pivot := Node3D.new()
var _camera := Camera3D.new()
var _zoom := 2.9
var _dragging := false
var _touches := {}
var _pinch_start := 0.0
var _zoom_start := 0.0
var _idle := 0.0
var _clock := 0.0

var _building_nodes := {}  ## id -> {root, body, scaffold}
var _carriers: Array[Node3D] = []
var _builder_nodes: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _flags_root := Node3D.new()
var _hud: Label
var _speed_button: Button
var _materials := {}


func _ready() -> void:
	eco = DemoLevel.build()
	add_child(_pivot)
	_setup_world()
	_pivot.add_child(_planet_mesh())
	_add_decorations()
	_pivot.add_child(_flags_root)
	for r in eco.roads:
		_add_road(r)
	_add_hud()
	# Turn the capsule towards the camera.
	var home := eco.planet.centers[eco.capsule()["tile"]]
	_pivot.basis = Basis(Quaternion(home, Vector3(0, 0.1, 1).normalized()))


func _process(delta: float) -> void:
	_clock += delta
	_sim_time += minf(delta, 0.25) * SPEEDS[speed_index]
	while _sim_time >= Economy.TICK:
		_sim_time -= Economy.TICK
		eco.tick()
	_idle += delta
	if _idle > 4.0 and not _dragging:
		_pivot.rotate_y(delta * 0.05)
	_camera.position = Vector3(0, 0, _zoom)
	_sync_buildings()
	_sync_flags()
	_sync_carriers()
	_sync_builders()
	for w in _wheels:
		w.rotate_object_local(Vector3.FORWARD, delta * 2.0)
	_update_hud()


# --- Input: drag turns the planet, wheel and pinch zoom ---------------------------


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom * 0.92, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom * 1.08, ZOOM_MIN, ZOOM_MAX)
	elif event is InputEventMouseMotion and _dragging and _touches.size() < 2:
		_turn((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() == 2:
			_pinch_start = _touch_spread()
			_zoom_start = _zoom
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 2 and _pinch_start > 0.0:
			_zoom = clampf(_zoom_start * _pinch_start / maxf(_touch_spread(), 1.0), ZOOM_MIN, ZOOM_MAX)


func _turn(relative: Vector2) -> void:
	_idle = 0.0
	var k := 0.005 * _zoom / 2.9
	_pivot.global_rotate(Vector3.UP, relative.x * k)
	_pivot.global_rotate(Vector3.RIGHT, relative.y * k)


func _touch_spread() -> float:
	var pts := _touches.values()
	return (pts[0] as Vector2).distance_to(pts[1])


# --- World, planet and decorations -----------------------------------------------


func _setup_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.SPACE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.AMBIENT
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Palette.SUN
	sun.light_energy = 1.1
	sun.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-40), 0)
	add_child(sun)
	_camera.position = Vector3(0, 0, _zoom)
	_camera.fov = 45
	add_child(_camera)
	_add_stars()


func _add_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var star := SphereMesh.new()
	star.radius = 0.012
	star.height = 0.024
	star.radial_segments = 4
	star.rings = 2
	star.material = _mat(Color(1, 1, 0.95), true)
	mm.mesh = star
	mm.instance_count = 220
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in mm.instance_count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var s := rng.randf_range(0.5, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), d * 9.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	add_child(node)


## One flat polygon per tile (the dual of the triangle grid), coloured by terrain.
func _planet_mesh() -> MeshInstance3D:
	var p := eco.planet
	var corners := []  # per tile: Array of triangle centroids
	for t in p.tile_count():
		corners.append([])
	for i in range(0, p.triangles.size(), 3):
		var a := p.triangles[i]
		var b := p.triangles[i + 1]
		var c := p.triangles[i + 2]
		var centroid := ((p.centers[a] + p.centers[b] + p.centers[c]) / 3.0).normalized()
		for t in [a, b, c]:
			corners[t].append(centroid)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in p.tile_count():
		var center := p.centers[t]
		var ring: Array = corners[t]
		var ref := (ring[0] as Vector3 - center).normalized()
		var side := center.cross(ref)
		ring.sort_custom(func(u: Vector3, v: Vector3) -> bool:
			return atan2((u - center).dot(side), (u - center).dot(ref)) < atan2((v - center).dot(side), (v - center).dot(ref)))
		var col: Color = Palette.TERRAIN[p.terrain[t]]
		col = col.lightened(fposmod(float(t) * 0.618, 1.0) * 0.08)
		var h := RADIUS * (0.985 if p.terrain[t] == Planet.Terrain.CRATER else 1.0)
		st.set_color(col)
		st.set_normal(center)
		for i in ring.size():
			st.add_vertex(center * h)
			st.add_vertex((ring[(i + 1) % ring.size()] as Vector3) * h)
			st.add_vertex((ring[i] as Vector3) * h)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	mi.material_override = m
	return mi


func _add_decorations() -> void:
	var p := eco.planet
	var mushrooms := []
	var boulders := []
	for t in p.tile_count():
		if p.terrain[t] == Planet.Terrain.FOREST:
			mushrooms.append(t)
		elif p.terrain[t] == Planet.Terrain.ROCK:
			boulders.append(t)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.008
	stem.bottom_radius = 0.011
	stem.height = 0.05
	stem.material = _mat(Palette.MUSHROOM_STEM)
	_scatter(mushrooms, stem, Vector3(0, 0.025, 0), 1.0)
	for i in Palette.MUSHROOM_CAPS.size():
		var cap := SphereMesh.new()
		cap.radius = 0.028
		cap.height = 0.03
		cap.is_hemisphere = true
		cap.material = _mat(Palette.MUSHROOM_CAPS[i])
		_scatter(mushrooms.filter(func(t: int) -> bool: return t % 3 == i), cap, Vector3(0, 0.048, 0), 1.0)
	var rock := SphereMesh.new()
	rock.radius = 0.03
	rock.height = 0.04
	rock.radial_segments = 6
	rock.rings = 3
	rock.material = _mat(Palette.BOULDER)
	_scatter(boulders, rock, Vector3(0, 0.012, 0), 1.0)


func _scatter(tiles: Array, mesh: Mesh, lift: Vector3, size: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = tiles.size()
	for i in tiles.size():
		var t: int = tiles[i]
		var xf := _on_surface(eco.planet.centers[t], size * (0.85 + fposmod(t * 0.37, 0.4)), t * 1.3)
		xf.origin += xf.basis * lift
		mm.set_instance_transform(i, xf)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	_pivot.add_child(node)


# --- Settlement ---------------------------------------------------------------------


func _add_road(road: Dictionary) -> void:
	var path: PackedInt32Array = road["path"]
	for i in range(1, path.size()):
		var a := eco.planet.centers[path[i - 1]] * RADIUS
		var b := eco.planet.centers[path[i]] * RADIUS
		var seg := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.022, 0.006, a.distance_to(b))
		box.material = _mat(Palette.ROAD)
		seg.mesh = box
		var mid := (a + b) / 2.0
		var up := mid.normalized()
		var fwd := (b - a).normalized()
		var right := up.cross(fwd).normalized()
		seg.transform = Transform3D(Basis(right, up, fwd), mid)
		_pivot.add_child(seg)


func _sync_buildings() -> void:
	for b in eco.buildings:
		var node: Dictionary = _building_nodes.get(b["id"], {})
		if node.is_empty():
			node = _make_building(b)
			_building_nodes[b["id"]] = node
		var done: bool = b["state"] == Economy.State.ACTIVE
		var body: Node3D = node["body"]
		var scaffold: Node3D = node["scaffold"]
		scaffold.visible = not done
		var grow: float = 1.0 if done else maxf(0.05, b["progress"])
		body.scale = Vector3(1.0, grow, 1.0)
		if done and node["pop"] < 1.0:
			node["pop"] = minf(1.0, node["pop"] + get_process_delta_time() * 3.0)
			var s: float = 1.0 + sin(node["pop"] * PI) * 0.15
			body.scale = Vector3(s, s, s)


func _make_building(b: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.transform = _on_surface(eco.planet.centers[b["tile"]], 1.0, b["tile"] * 0.7)
	var body := Node3D.new()
	root.add_child(body)
	match b["type"]:
		"capsule":
			_part(body, _capsule_mesh(0.045, 0.16), Palette.METAL, Vector3(0, 0.08, 0))
			_part(body, _cone(0.05, 0.05), Palette.ROOF, Vector3(0, 0.02, 0))
			_part(body, _sphere(0.02), Palette.GLIMMER, Vector3(0, 0.12, 0.035), true)
		"woodcutter":
			_hut(body, Palette.WOOD)
		"sawmill":
			_hut(body, Palette.WOOD)
			var wheel := _part(body, _cylinder(0.03, 0.008), Palette.STONE, Vector3(0.05, 0.035, 0))
			wheel.rotation = Vector3(0, 0, PI / 2)
			_wheels.append(wheel)
		"quarry":
			_hut(body, Palette.STONE)
			_part(body, _sphere(0.018), Palette.BOULDER, Vector3(-0.045, 0.012, 0.02))
		"outpost":
			_part(body, _cylinder(0.03, 0.12), Palette.STONE, Vector3(0, 0.06, 0))
			_part(body, _cone(0.042, 0.05), Palette.ROOF, Vector3(0, 0.145, 0))
	var scaffold := Node3D.new()
	for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		_part(scaffold, _box(Vector3(0.005, 0.1, 0.005)), Palette.SCAFFOLD, corner * 0.04 + Vector3(0, 0.05, 0))
	_part(scaffold, _box(Vector3(0.09, 0.005, 0.09)), Palette.SCAFFOLD, Vector3(0, 0.07, 0))
	root.add_child(scaffold)
	_pivot.add_child(root)
	return {"root": root, "body": body, "scaffold": scaffold, "pop": 0.0}


func _hut(parent: Node3D, wall: Color) -> void:
	_part(parent, _box(Vector3(0.07, 0.05, 0.06)), wall, Vector3(0, 0.025, 0))
	var roof := _part(parent, _prism(Vector3(0.08, 0.035, 0.07)), Palette.ROOF, Vector3(0, 0.0675, 0))
	roof.rotation = Vector3(0, PI / 2, 0)


func _sync_flags() -> void:
	for tile in eco.flags:
		if _flags_root.has_node(str(tile)):
			continue
		var f := Node3D.new()
		f.name = str(tile)
		f.transform = _on_surface(eco.planet.centers[tile], 1.0, 0.0)
		_part(f, _cylinder(0.003, 0.06), Palette.FLAG_POLE, Vector3(0, 0.03, 0))
		_part(f, _box(Vector3(0.025, 0.016, 0.002)), Palette.FLAG, Vector3(0.0125, 0.052, 0))
		_flags_root.add_child(f)
	for f in _flags_root.get_children():
		# A little wave so the settlement never stands completely still.
		f.get_child(1).rotation.y = sin(_clock * 3.0 + f.get_index()) * 0.35


func _sync_carriers() -> void:
	while _carriers.size() < eco.roads.size():
		_carriers.append(_glimmer(Palette.GLIMMER, false))
	for i in eco.roads.size():
		var road: Dictionary = eco.roads[i]
		var c: Dictionary = road["carrier"]
		var node := _carriers[i]
		var walking: bool = c["target"] >= 0.0
		node.transform = _along(road["path"], c["pos"], 0.012 + (absf(sin(_clock * 12.0)) * 0.008 if walking else 0.0))
		var load: MeshInstance3D = node.get_child(1)
		load.visible = c["ware"] != -1
		if load.visible:
			(load.material_override as StandardMaterial3D).albedo_color = Palette.WARES[eco.wares[c["ware"]]["type"]]


func _sync_builders() -> void:
	while _builder_nodes.size() < eco.builders.size():
		_builder_nodes.append(_glimmer(Palette.BUILDER_HAT, true))
	for i in _builder_nodes.size():
		var node := _builder_nodes[i]
		node.visible = i < eco.builders.size()
		if node.visible:
			var w: Dictionary = eco.builders[i]
			node.transform = _along(w["route"], w["pos"], 0.012 + absf(sin(_clock * 10.0)) * 0.01)


func _glimmer(accent: Color, hat: bool) -> Node3D:
	var n := Node3D.new()
	_part(n, _sphere(0.013), Palette.GLIMMER, Vector3(0, 0.013, 0), true)
	var load := _part(n, _box(Vector3(0.016, 0.012, 0.016)), Palette.WARES[0], Vector3(0, 0.034, 0))
	load.material_override = load.material_override.duplicate()  # tinted per ware
	load.visible = false
	if hat:
		_part(n, _cone(0.012, 0.014), accent, Vector3(0, 0.029, 0))
	_pivot.add_child(n)
	return n


## Transform for something standing at `pos` (a float index) along a tile path.
func _along(path: PackedInt32Array, pos: float, lift: float) -> Transform3D:
	var i := clampi(floori(pos), 0, path.size() - 1)
	var j := mini(i + 1, path.size() - 1)
	var a := eco.planet.centers[path[i]]
	var b := eco.planet.centers[path[j]]
	var dir := a.slerp(b, pos - i).normalized()
	var xf := _on_surface(dir, 1.0, 0.0)
	xf.origin += dir * lift
	return xf


## A frame standing on the sphere at `dir`, its up axis pointing outwards.
func _on_surface(dir: Vector3, size: float, spin: float) -> Transform3D:
	var up := dir.normalized()
	var helper := Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT
	var right := helper.cross(up).normalized()
	var back := right.cross(up).normalized()
	var basis := Basis(right, up, back).rotated(up, spin).scaled(Vector3.ONE * size)
	return Transform3D(basis, up * RADIUS)


# --- Mesh helpers -----------------------------------------------------------------------


func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, glow)
	mi.position = at
	parent.add_child(mi)
	return mi


func _mat(color: Color, glow := false) -> StandardMaterial3D:
	var key := [color, glow]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.75
		if glow:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.6
		_materials[key] = m
	return _materials[key]


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _prism(size: Vector3) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	return m


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 12
	return m


func _cone(radius: float, height: float) -> CylinderMesh:
	var m := _cylinder(radius, height)
	m.top_radius = 0.0
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 6
	return m


func _capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	return m


# --- HUD ---------------------------------------------------------------------------------


func _add_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(24, 18)
	_hud.add_theme_font_size_override("font_size", 22)
	_hud.add_theme_color_override("font_color", Color(1, 1, 1))
	_hud.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.15))
	_hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(_hud)
	_speed_button = Button.new()
	_speed_button.text = "1x"
	_speed_button.custom_minimum_size = Vector2(72, 56)
	_speed_button.anchor_left = 1.0
	_speed_button.anchor_right = 1.0
	_speed_button.offset_left = -96
	_speed_button.offset_right = -24
	_speed_button.offset_top = 18
	_speed_button.offset_bottom = 74
	_speed_button.add_theme_font_size_override("font_size", 22)
	_speed_button.pressed.connect(_next_speed)
	layer.add_child(_speed_button)


func _next_speed() -> void:
	speed_index = (speed_index + 1) % SPEEDS.size()
	_speed_button.text = "%dx" % SPEEDS[speed_index]


func _update_hud() -> void:
	var sites := 0
	for b in eco.buildings:
		if b["state"] == Economy.State.CONSTRUCTION:
			sites += 1
	_hud.text = "Bob The Conqueror · Prototyp M0\nPilzplatten %d   Gestein %d   Baustellen %d" % [
		eco.stored(Economy.Ware.PLANK), eco.stored(Economy.Ware.STONE), sites]
