class_name PlanetView
extends Node3D
## The planet with Bob's settlement, which you turn with a finger or the
## mouse. Everything is built in code from primitive meshes, so the export
## stays small and needs no texture files.
##
## The simulation (sim/economy.gd, sim/combat.gd) runs on its own fixed tick;
## this node only reads its state each frame and moves the meshes. A tap
## (press and release without dragging) on the planet emits `tile_tapped`.

signal tile_tapped(tile: int)

const RADIUS := 1.0
const ZOOM_MIN := 1.7
const ZOOM_MAX := 4.5
const SPEEDS := [1.0, 3.0, 8.0]
const TAP_SLOP := 14.0  ## pixels a press may move and still count as a tap
const MAX_TURN := 0.12  ## radians one pointer event may turn the planet
const FOCUS_TIME := 0.7  ## seconds for a camera move to a tile
const PUFF_LIFE := 1.6

var eco: Economy
var level: Level  ## set with show_level(); without it the view runs the M0 demo
var speed_index := 0
var paused := false
var auto_spin := true
var marks: PlanetMarks  ## reach, attack path, ghost building, tap ripples
var side_shift := 0.0  ## interface pixels the planet moves left, to make room for a panel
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
var _press_pos := Vector2.ZERO
var _press_moved := 0.0
var _pinched := false
var _focus_from := Quaternion.IDENTITY
var _focus_to := Quaternion.IDENTITY
var _focus_time := -1.0
var _hint: Node3D
var _hint_tile := -1
var _warn: MeshInstance3D
var _warn_tile := -1

var _roads_drawn := 0
var _enemy_nodes := {}  ## enemy id -> Node3D
var _shot_nodes: Array[MeshInstance3D] = []
var _puffs: Array[Dictionary] = []  ## {node, age, rise}
var _puff_timers := {}  ## building id -> seconds to next puff
var _marker: MeshInstance3D
var _marker_tile := -1
var _shift_now := 0.0
var _backdrop: Backdrop
var _meadow: MultiMeshInstance3D
var _meadow_tiles := {}  ## tile -> [instance, transform] pairs while the tile is free
var _road_start: MeshInstance3D

var _building_nodes := {}  ## id -> {root, body, scaffold}
var _carriers: Array[Node3D] = []
var _builder_nodes: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _flags_root := Node3D.new()
var _materials := {}


## Call before adding the view to the tree.
func show_level(lv: Level) -> void:
	level = lv
	eco = lv.eco


func _ready() -> void:
	if eco == null:
		eco = DemoLevel.build()
	add_child(_pivot)
	_setup_world()
	_pivot.add_child(_planet_mesh())
	_add_decorations()
	_pivot.add_child(_flags_root)
	_add_markers()
	look_at_tile(eco.capsule()["tile"])


## Turns the planet so `tile` faces the camera.
func look_at_tile(tile: int) -> void:
	_pivot.basis = Basis(_facing(tile))
	_focus_time = -1.0


func _process(delta: float) -> void:
	_clock += delta
	if not paused:
		_sim_time += minf(delta, 0.25) * SPEEDS[speed_index]
		while _sim_time >= Economy.TICK:
			_sim_time -= Economy.TICK
			if level != null:
				level.tick()
			else:
				eco.tick()
	_idle += delta
	if _focus_time >= 0.0:
		_focus_time = minf(_focus_time + delta, FOCUS_TIME)
		var k := smoothstep(0.0, 1.0, _focus_time / FOCUS_TIME)
		_pivot.basis = Basis(_focus_from.slerp(_focus_to, k))
		if _focus_time >= FOCUS_TIME:
			_focus_time = -1.0
	elif auto_spin and _idle > 4.0 and not _dragging:
		_pivot.rotate_y(delta * 0.05)
	_camera.position = Vector3(0, 0, _zoom)
	_shift_now = lerpf(_shift_now, side_shift, 1.0 - exp(-delta * 9.0))
	_camera.h_offset = _shift_offset(_shift_now)
	_backdrop.camera_moved(_camera)
	while _roads_drawn < eco.roads.size():
		_add_road(eco.roads[_roads_drawn])
		_roads_drawn += 1
	_sync_buildings()
	_sync_flags()
	_sync_carriers()
	_sync_builders()
	if level != null:
		_sync_enemies()
		_sync_shots()
	_update_puffs(delta)
	_update_markers()
	_clear_meadow()
	for w in _wheels:
		w.rotate_object_local(Vector3.FORWARD, delta * 2.0)


# --- Input: drag turns the planet, wheel and pinch zoom ---------------------------


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			# A button that vanishes when it is pressed lets the release through
			# to here; only a press that began on the planet can be a tap.
			var began_here := _dragging
			_dragging = mb.pressed
			if mb.pressed:
				_press_pos = mb.position
				_press_moved = 0.0
				_focus_time = -1.0  # a finger takes over from any camera move
			else:
				if began_here and _press_moved < TAP_SLOP and not _pinched:
					var tile := tile_at(mb.position)
					if tile != -1:
						marks.ripple(tile)
						tile_tapped.emit(tile)
				if _touches.is_empty():
					_pinched = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom * 0.92, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom * 1.08, ZOOM_MIN, ZOOM_MAX)
	elif event is InputEventMouseMotion and _dragging and not _pinched:
		var mm := event as InputEventMouseMotion
		_press_moved = maxf(_press_moved, mm.position.distance_to(_press_pos))
		if _press_moved >= TAP_SLOP:
			_turn(mm.position - mm.relative, mm.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() >= 2:
			# A pinch is never a tap, and turning stays off until every finger
			# is lifted: the emulated mouse jumps when one finger goes first.
			_pinched = true
			_pinch_start = _touch_spread()
			_zoom_start = _zoom
		elif _touches.is_empty() and not _dragging:
			_pinched = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 2 and _pinch_start > 0.0:
			_zoom = clampf(_zoom_start * _pinch_start / maxf(_touch_spread(), 1.0), ZOOM_MIN, ZOOM_MAX)


## Turns the planet so the point under the finger follows the finger, like
## grabbing a globe. Positions are in the same space the camera uses, so the
## speed does not depend on the screen's pixel density. Off the planet the
## angle between the two view rays is used, and one event never turns more
## than MAX_TURN, so a jumpy pointer cannot spin the planet away.
func _turn(from: Vector2, to: Vector2) -> void:
	_idle = 0.0
	var a := _sphere_hit(from)
	var b := _sphere_hit(to)
	var axis: Vector3
	var angle: float
	if a != Vector3.ZERO and b != Vector3.ZERO:
		axis = a.cross(b)
		angle = a.angle_to(b)
	else:
		var ra := _camera.project_ray_normal(from)
		var rb := _camera.project_ray_normal(to)
		axis = Vector3(-(rb - ra).y, (rb - ra).x, 0.0)
		angle = ra.angle_to(rb) * _zoom
	if axis.length_squared() < 1e-12 or angle < 1e-5:
		return
	_pivot.global_rotate(axis.normalized(), minf(angle, MAX_TURN))


## Unit vector to where a screen position hits the planet (world space), or ZERO.
func _sphere_hit(screen_pos: Vector2) -> Vector3:
	var origin := _camera.project_ray_origin(screen_pos)
	var dir := _camera.project_ray_normal(screen_pos)
	var b := origin.dot(dir)
	var disc := b * b - (origin.length_squared() - RADIUS * RADIUS)
	if disc < 0.0:
		return Vector3.ZERO
	return (origin + dir * (-b - sqrt(disc))).normalized()


## `pixels` of side shift as the camera's sideways offset in world units.
func _shift_offset(pixels: float) -> float:
	var high := get_viewport().get_visible_rect().size.y
	return pixels * 2.0 * _zoom * tan(deg_to_rad(_camera.fov / 2.0)) / maxf(high, 1.0)


## Camera distance from the middle of the planet, in planet radii.
func zoom_to(distance: float) -> void:
	_zoom = clampf(distance, ZOOM_MIN, ZOOM_MAX)


## Jumps to the wanted shift without gliding (a new screen).
func settle_shift() -> void:
	_shift_now = side_shift


## Direction from the planet to the camera (a little above it), with the shift the
## planet is heading for.
func _to_camera() -> Vector3:
	return Vector3(_shift_offset(side_shift), 0.1 * _zoom, _zoom).normalized()


## How much of `tile` can be seen: 1 facing the camera, about 0.3 at the rim.
func facing(tile: int) -> float:
	return (_pivot.basis * eco.planet.centers[tile]).dot(_to_camera())


## Turns the planet smoothly until `tile` faces the camera.
func focus_tile(tile: int) -> void:
	_focus_from = _pivot.basis.get_rotation_quaternion()
	_focus_to = _facing(tile)
	_focus_time = 0.0
	_idle = 0.0


func _facing(tile: int) -> Quaternion:
	return Quaternion(eco.planet.centers[tile], _to_camera())


## The tile under a screen position, or -1 if the ray misses the planet.
func tile_at(screen_pos: Vector2) -> int:
	var origin := _camera.project_ray_origin(screen_pos)
	var dir := _camera.project_ray_normal(screen_pos)
	# Ray against the sphere of radius RADIUS around the origin.
	var b := origin.dot(dir)
	var c := origin.length_squared() - RADIUS * RADIUS
	var disc := b * b - c
	if disc < 0.0:
		return -1
	var hit := origin + dir * (-b - sqrt(disc))
	return nearest_tile(_pivot.global_transform.affine_inverse() * hit)


## Screen position of a tile, for tests and UI hints.
func tile_screen_pos(tile: int) -> Vector2:
	return _camera.unproject_position(_pivot.global_transform * (eco.planet.centers[tile] * RADIUS))


func nearest_tile(local: Vector3) -> int:
	var d := local.normalized()
	var best := -1
	var best_dot := -2.0
	for t in eco.planet.tile_count():
		var dot := eco.planet.centers[t].dot(d)
		if dot > best_dot:
			best_dot = dot
			best = t
	return best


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
	_backdrop = Backdrop.new(level.number if level != null else 0)
	add_child(_backdrop)
	var air := MeshInstance3D.new()
	air.mesh = _smooth_ball(1.13)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/atmosphere.gdshader")
	air.material_override = m
	add_child(air)


static func _smooth_ball(radius: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	return ball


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
	_add_meadow()


## Grass and flowers on free meadows. Positions come from the tile number, so
## the same planet always looks the same. A tile that gets used is cleared.
func _add_meadow() -> void:
	var spots := []
	var tint: Array[Color] = [Palette.GRASS, Palette.GRASS.lightened(0.12), Palette.GRASS, Palette.FLOWERS[0],
		Palette.GRASS.darkened(0.08), Palette.GRASS, Palette.FLOWERS[1]]
	for t in eco.planet.tile_count():
		if eco.planet.terrain[t] != Planet.Terrain.MEADOW:
			continue
		for i in 3:
			var turn := fposmod((t * 7 + i * 13) * 0.618, 1.0) * TAU
			var far := 0.018 + fposmod((t * 5 + i * 3) * 0.414, 1.0) * 0.03
			var xf := on_surface(eco.planet.centers[t], 1.0, turn)
			var dir := (xf.origin + xf.basis.x * far).normalized()
			var size := 0.7 + fposmod((t + i * 11) * 0.732, 1.0) * 0.6
			spots.append([t, on_surface(dir, size, turn), tint[(t * 3 + i * 5) % tint.size()]])
	var blade := _cone(0.005, 0.016)
	blade.radial_segments = 4
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	blade.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = spots.size()
	for i in spots.size():
		var xf: Transform3D = spots[i][1]
		xf.origin += xf.basis.y * 0.007
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, spots[i][2])
		if not _meadow_tiles.has(spots[i][0]):
			_meadow_tiles[spots[i][0]] = []
		_meadow_tiles[spots[i][0]].append(i)
	_meadow = MultiMeshInstance3D.new()
	_meadow.multimesh = mm
	_pivot.add_child(_meadow)


func _clear_meadow() -> void:
	for t in _meadow_tiles.keys():
		if eco.tile_use(t) != "":
			for i in _meadow_tiles[t]:
				_meadow.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
			_meadow_tiles.erase(t)


func _scatter(tiles: Array, mesh: Mesh, lift: Vector3, size: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = tiles.size()
	for i in tiles.size():
		var t: int = tiles[i]
		var xf := on_surface(eco.planet.centers[t], size * (0.85 + fposmod(t * 0.37, 0.4)), t * 1.3)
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
	var dt := get_process_delta_time()
	for b in eco.buildings:
		var node: Dictionary = _building_nodes.get(b["id"], {})
		if node.is_empty():
			node = _make_building(b)
			_building_nodes[b["id"]] = node
		var body: Node3D = node["body"]
		var scaffold: Node3D = node["scaffold"]
		var rubble: Node3D = node["rubble"]
		if b["state"] == Economy.State.DESTROYED:
			if body.visible:
				body.visible = false
				scaffold.visible = false
				rubble.visible = true
				node["bar"].visible = false
				for i in 5:
					_puff(eco.planet.centers[b["tile"]], 0.02 + i * 0.012, Palette.DUST)
			continue
		var done: bool = b["state"] == Economy.State.ACTIVE
		scaffold.visible = not done
		var grow: float = 1.0 if done else maxf(0.05, b["progress"])
		body.scale = Vector3(1.0, grow, 1.0)
		if done and node["pop"] < 1.0:
			node["pop"] = minf(1.0, node["pop"] + dt * 3.0)
			var s: float = 1.0 + sin(node["pop"] * PI) * 0.15
			body.scale = Vector3(s, s, s)
		_sync_damage(b, node)
		if done and _is_working(b):
			_puff_timers[b["id"]] = _puff_timers.get(b["id"], 0.0) - dt
			if _puff_timers[b["id"]] <= 0.0:
				_puff_timers[b["id"]] = 0.7
				_puff(eco.planet.centers[b["tile"]], 0.09, Palette.SMOKE)


## A thin bar over a hurt building, and a shake while it is being hit.
func _sync_damage(b: Dictionary, node: Dictionary) -> void:
	var share := Combat.health(b)
	var bar: Node3D = node["bar"]
	bar.visible = share < 0.999
	if not bar.visible:
		return
	var fill: MeshInstance3D = bar.get_child(1)
	fill.scale = Vector3(maxf(share, 0.02), 1, 1)
	fill.position.x = -0.04 * (1.0 - share)
	(fill.material_override as StandardMaterial3D).albedo_color = Palette.HURT.lerp(Palette.HEALTHY, share)
	if node["last_hp"] > b["hp"]:
		node["shake"] = 0.25
	node["last_hp"] = b["hp"]
	node["shake"] = maxf(0.0, node["shake"] - get_process_delta_time())
	(node["body"] as Node3D).rotation.z = sin(node["shake"] * 60.0) * 0.08 * node["shake"] / 0.25


func _is_working(b: Dictionary) -> bool:
	var spec: Dictionary = Economy.TYPES[b["type"]]
	return spec["output"] != -1 and b["timer"] > 0.0


func _make_building(b: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.transform = on_surface(eco.planet.centers[b["tile"]], 1.0, b["tile"] * 0.7)
	_add_shadow(root, 0.075)
	var body := building_body(b["type"])
	root.add_child(body)
	for w in body.find_children("Wheel*", "", true, false):
		_wheels.append(w)
	var scaffold := Node3D.new()
	for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		_part(scaffold, _box(Vector3(0.005, 0.1, 0.005)), Palette.SCAFFOLD, corner * 0.04 + Vector3(0, 0.05, 0))
	_part(scaffold, _box(Vector3(0.09, 0.005, 0.09)), Palette.SCAFFOLD, Vector3(0, 0.07, 0))
	root.add_child(scaffold)
	var rubble := Node3D.new()
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		_part(rubble, _sphere(0.014 + 0.004 * (i % 2)), Palette.RUBBLE, Vector3(cos(a) * 0.025, 0.006, sin(a) * 0.025))
	rubble.visible = false
	root.add_child(rubble)
	var bar := Node3D.new()
	bar.position = Vector3(0, 0.23, 0)
	_part(bar, _box(Vector3(0.08, 0.008, 0.008)), Palette.BAR_BACK, Vector3.ZERO)
	var fill := _part(bar, _box(Vector3(0.08, 0.01, 0.01)), Palette.HEALTHY, Vector3.ZERO)
	fill.material_override = fill.material_override.duplicate()
	bar.visible = false
	root.add_child(bar)
	_pivot.add_child(root)
	return {
		"root": root, "body": body, "scaffold": scaffold, "rubble": rubble, "bar": bar, "pop": 0.0,
		"last_hp": b["hp"], "shake": 0.0,
	}


## The finished look of a building type, standing at the origin.
func building_body(type: String) -> Node3D:
	var body := Node3D.new()
	match type:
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
			wheel.name = "Wheel"
		"quarry":
			_hut(body, Palette.STONE)
			_part(body, _sphere(0.018), Palette.BOULDER, Vector3(-0.045, 0.012, 0.02))
		"outpost":
			_part(body, _cylinder(0.03, 0.12), Palette.STONE, Vector3(0, 0.06, 0))
			_part(body, _cone(0.042, 0.05), Palette.ROOF, Vector3(0, 0.145, 0))
			_part(body, _sphere(0.014), Palette.CRYSTAL, Vector3(0, 0.185, 0), true)
		"wall":
			_part(body, _cylinder(0.05, 0.045), Palette.WALL, Vector3(0, 0.0225, 0))
			for i in 6:
				var a := TAU * i / 6.0
				_part(body, _box(Vector3(0.018, 0.018, 0.018)), Palette.WALL,
					Vector3(cos(a) * 0.04, 0.052, sin(a) * 0.04))
	return body


## A soft dark patch, so things stand on the planet instead of floating.
func _add_shadow(parent: Node3D, radius: float) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	if not _materials.has("shadow"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scenes/shadow.gdshader")
		_materials["shadow"] = m
	mi.material_override = _materials["shadow"]
	mi.position.y = 0.004
	parent.add_child(mi)


func _hut(parent: Node3D, wall: Color) -> void:
	_part(parent, _box(Vector3(0.07, 0.05, 0.06)), wall, Vector3(0, 0.025, 0))
	var roof := _part(parent, _prism(Vector3(0.08, 0.035, 0.07)), Palette.ROOF, Vector3(0, 0.0675, 0))
	roof.rotation = Vector3(0, PI / 2, 0)
	_part(parent, _box(Vector3(0.016, 0.026, 0.004)), Palette.DOOR, Vector3(0, 0.013, 0.031))
	_part(parent, _box(Vector3(0.012, 0.012, 0.004)), Palette.WINDOW, Vector3(0.022, 0.03, 0.031), true)
	_part(parent, _box(Vector3(0.012, 0.012, 0.004)), Palette.WINDOW, Vector3(-0.022, 0.03, 0.031), true)
	_part(parent, _cylinder(0.007, 0.03), Palette.STONE, Vector3(0.022, 0.085, -0.012))


func _sync_flags() -> void:
	for tile in eco.flags:
		if _flags_root.has_node(str(tile)):
			continue
		var f := Node3D.new()
		f.name = str(tile)
		f.transform = on_surface(eco.planet.centers[tile], 1.0, 0.0)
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
		node.transform = along(road["path"], c["pos"], 0.012 + (absf(sin(_clock * 12.0)) * 0.008 if walking else 0.0))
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
			node.transform = along(w["route"], w["pos"], 0.012 + absf(sin(_clock * 10.0)) * 0.01)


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


# --- Rauscher, shots, smoke, markers ---------------------------------------------------


func _sync_enemies() -> void:
	var seen := {}
	for e in level.combat.enemies:
		seen[e["id"]] = true
		var node: Node3D = _enemy_nodes.get(e["id"])
		if node == null:
			node = _rauscher()
			_enemy_nodes[e["id"]] = node
		var dir := level.combat.enemy_dir(e)
		var pod: Node3D = node.get_child(0)
		var body: Node3D = node.get_child(1)
		if e["phase"] == Combat.Phase.LANDING:
			var h := clampf(e["timer"] / Combat.LANDING_TIME, 0.0, 1.0)
			node.transform = on_surface(dir, 1.0, 0.0)
			node.position += dir * (0.02 + h * h * 0.9)
			pod.visible = true
			body.visible = false
			pod.get_child(1).scale = Vector3.ONE * (0.7 + 0.3 * sin(_clock * 40.0))
		else:
			if pod.visible:
				pod.visible = false
				body.visible = true
				_puff(dir, 0.01, Palette.DUST)
			var hop := absf(sin(_clock * 9.0 + e["id"])) * 0.012
			if e["phase"] == Combat.Phase.ATTACKING:
				hop = absf(sin(_clock * 16.0)) * 0.02
			node.transform = on_surface(dir, 1.0, _clock * 1.5 + e["id"])
			node.position += dir * (0.016 + hop)
			body.get_child(1).visible = fmod(_clock + e["id"] * 0.3, 1.2) > 0.12  # blink
	for id in _enemy_nodes.keys():
		if not seen.has(id):
			var gone: Node3D = _enemy_nodes[id]
			_puff(gone.position.normalized(), 0.02, Palette.SPARK)
			_puff(gone.position.normalized(), 0.04, Palette.SPARK)
			gone.queue_free()
			_enemy_nodes.erase(id)


## A Rauscher: a grey spiky ball with one red eye, and its landing pod.
func _rauscher() -> Node3D:
	var n := Node3D.new()
	var pod := Node3D.new()
	_part(pod, _capsule_mesh(0.03, 0.1), Palette.POD, Vector3(0, 0.05, 0))
	_part(pod, _sphere(0.012), Palette.EYE, Vector3(0, 0.075, 0.026), true)
	_part(pod, _cone(0.026, 0.08), Palette.FLAME, Vector3(0, -0.035, 0), true).rotation = Vector3(PI, 0, 0)
	n.add_child(pod)
	var body := Node3D.new()
	_part(body, _sphere(0.024), Palette.RAUSCHER, Vector3(0, 0.024, 0))
	_part(body, _sphere(0.009), Palette.EYE, Vector3(0, 0.03, 0.02), true)
	for i in 6:
		var a := TAU * i / 6.0
		var spike := _part(body, _cone(0.007, 0.022), Palette.RAUSCHER_DARK, Vector3(cos(a) * 0.02, 0.034, sin(a) * 0.02))
		spike.rotation = Vector3(sin(a) * 0.8, 0, -cos(a) * 0.8)
	var halo := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.026
	ring.outer_radius = 0.032
	ring.rings = 16
	ring.ring_segments = 4
	halo.mesh = ring
	halo.material_override = _mat(Palette.EYE, true)
	halo.position = Vector3(0, 0.002, 0)
	body.add_child(halo)
	body.visible = false
	n.add_child(body)
	_pivot.add_child(n)
	return n


func _sync_shots() -> void:
	var shots: Array[Dictionary] = level.combat.shots
	while _shot_nodes.size() < shots.size():
		var beam := MeshInstance3D.new()
		beam.mesh = _cylinder(0.004, 1.0)
		beam.material_override = _mat(Palette.CRYSTAL, true).duplicate()
		(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pivot.add_child(beam)
		_shot_nodes.append(beam)
	for i in _shot_nodes.size():
		var beam := _shot_nodes[i]
		beam.visible = i < shots.size()
		if not beam.visible:
			continue
		var s: Dictionary = shots[i]
		var a: Vector3 = s["from"] * (RADIUS + 0.185)
		var b: Vector3 = s["to"] * (RADIUS + 0.02)
		var up := (b - a).normalized()
		var side := up.cross(a.normalized()).normalized()
		if side.length_squared() < 0.5:
			side = up.cross(Vector3.RIGHT).normalized()
		var fwd := side.cross(up)
		beam.transform = Transform3D(Basis(side, up, fwd).scaled(Vector3(1, a.distance_to(b), 1)), (a + b) / 2.0)
		var mat := beam.material_override as StandardMaterial3D
		mat.albedo_color.a = 1.0 - s["age"] / Combat.SHOT_LIFE
		if s["age"] < 0.05:
			_puff(s["to"], 0.02, Palette.SPARK)


## A small ball that rises from `dir` and fades: smoke, dust or sparks.
func _puff(dir: Vector3, lift: float, color: Color) -> void:
	if _puffs.size() > 120:
		return
	var node := _part(_pivot, _sphere(0.012), color, Vector3.ZERO)
	node.material_override = node.material_override.duplicate()
	(node.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var up := dir.normalized()
	node.position = up * (RADIUS + lift)
	_puffs.append({"node": node, "age": 0.0, "up": up, "drift": up.cross(Vector3.UP + up * 0.1).normalized()})


func _update_puffs(delta: float) -> void:
	for p in _puffs.duplicate():
		p["age"] += delta
		var node: MeshInstance3D = p["node"]
		if p["age"] >= PUFF_LIFE:
			node.queue_free()
			_puffs.erase(p)
			continue
		var k: float = p["age"] / PUFF_LIFE
		node.position += (p["up"] * 0.045 + p["drift"] * 0.01) * delta
		node.scale = Vector3.ONE * (0.6 + k * 1.6)
		(node.material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - k)


func _add_markers() -> void:
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.05
	ring.outer_radius = 0.062
	ring.rings = 24
	ring.ring_segments = 6
	_marker.mesh = ring
	_marker.material_override = _mat(Palette.SELECT, true)
	_marker.visible = false
	_pivot.add_child(_marker)
	_road_start = MeshInstance3D.new()
	_road_start.mesh = ring
	_road_start.material_override = _mat(Palette.ROAD_MARK, true)
	_road_start.visible = false
	_pivot.add_child(_road_start)
	# Tutorial beacon: a soft light column with a ring, where to build next.
	_hint = Node3D.new()
	var beam := _part(_hint, _cylinder(0.018, 0.34), Palette.HINT, Vector3(0, 0.17, 0), true)
	beam.material_override = beam.material_override.duplicate()
	(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(beam.material_override as StandardMaterial3D).albedo_color.a = 0.45
	var hint_ring := MeshInstance3D.new()
	hint_ring.mesh = ring
	hint_ring.material_override = _mat(Palette.HINT, true)
	_hint.add_child(hint_ring)
	_hint.visible = false
	_pivot.add_child(_hint)
	_warn = MeshInstance3D.new()
	var big := TorusMesh.new()
	big.inner_radius = 0.17
	big.outer_radius = 0.19
	big.rings = 32
	big.ring_segments = 4
	_warn.mesh = big
	_warn.material_override = _mat(Palette.EYE, true)
	_warn.visible = false
	_pivot.add_child(_warn)
	marks = PlanetMarks.new(self)
	_pivot.add_child(marks)


## Shows the selection ring on `tile` (-1 hides it).
func mark_tile(tile: int) -> void:
	_marker_tile = tile


## Shows the tutorial beacon on `tile` (-1 hides it).
func mark_hint(tile: int) -> void:
	_hint_tile = tile


## Shows the red warning ring around a landing site (-1 hides it).
func mark_warning(tile: int) -> void:
	_warn_tile = tile


## Shows the ring that marks where a new road starts (-1 hides it).
func mark_road_start(tile: int) -> void:
	_road_start.visible = tile != -1
	if tile != -1:
		_road_start.transform = on_surface(eco.planet.centers[tile], 1.0, 0.0)
		_road_start.position += eco.planet.centers[tile] * 0.006


func _update_markers() -> void:
	_marker.visible = _marker_tile != -1
	if _marker.visible:
		var s := 1.0 + sin(_clock * 5.0) * 0.08
		_marker.transform = on_surface(eco.planet.centers[_marker_tile], s, _clock)
		_marker.position += eco.planet.centers[_marker_tile] * 0.008
	if _road_start.visible:
		_road_start.rotate_object_local(Vector3.UP, get_process_delta_time() * 2.0)
	_hint.visible = _hint_tile != -1
	if _hint.visible:
		_hint.transform = on_surface(eco.planet.centers[_hint_tile], 1.0 + sin(_clock * 4.0) * 0.1, _clock)
	_warn.visible = _warn_tile != -1
	if _warn_tile != -1:
		_warn.transform = on_surface(eco.planet.centers[_warn_tile], 1.0 + sin(_clock * 6.0) * 0.08, 0.0)
		_warn.position += eco.planet.centers[_warn_tile] * 0.01


## Transform for something standing at `pos` (a float index) along a tile path.
func along(path: PackedInt32Array, pos: float, lift: float) -> Transform3D:
	var i := clampi(floori(pos), 0, path.size() - 1)
	var j := mini(i + 1, path.size() - 1)
	var a := eco.planet.centers[path[i]]
	var b := eco.planet.centers[path[j]]
	var dir := a.slerp(b, pos - i).normalized()
	var xf := on_surface(dir, 1.0, 0.0)
	xf.origin += dir * lift
	return xf


## A frame standing on the sphere at `dir`, its up axis pointing outwards.
func on_surface(dir: Vector3, size: float, spin: float) -> Transform3D:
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

