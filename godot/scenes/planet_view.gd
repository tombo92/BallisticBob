class_name PlanetView
extends Node3D
## The planet with Bob's settlement, which you turn with a finger or the
## mouse: input, camera and the clock. What stands on it is drawn by world/
## (PlanetGround, Flora, Roads, Settlement), light and sky by Stage.
##
## The simulation (sim/economy.gd, sim/combat.gd) runs on its own fixed tick;
## this node only reads its state each frame. A tap (press and release without
## dragging) on the planet emits `tile_tapped`.

signal tile_tapped(tile: int)

const RADIUS := 1.0
const ZOOM_MIN := 1.55
const ZOOM_MAX := 4.5
const SPEEDS := [1.0, 3.0, 8.0]
const TAP_SLOP := 14.0  ## pixels a press may move and still count as a tap
const MAX_TURN := 0.12  ## radians one pointer event may turn the planet
const FOCUS_TIME := 0.7  ## seconds for a camera move to a tile
const ZOOM_START := 2.35  ## where a level begins, after the flight down
const MAX_SPIN := 4.0  ## radians per second after a swipe
const TILT := deg_to_rad(54.0)  ## how far the camera leans to the horizon when it is close
const TILT_FROM := 3.9  ## it starts to lean when it comes closer than this

var eco: Economy
var level: Level  ## set with show_level(); without it the view runs the M0 demo
var speed_index := 0
var paused := false
var auto_spin := true
var marks: PlanetMarks  ## reach, attack path, ghost building, tap ripples
var ground: PlanetGround
var roads: Roads
var settlement: Settlement
var side_shift := 0.0  ## interface pixels the planet moves left, to make room for a panel
var _sim_time := 0.0
var _pivot := Node3D.new()
var _camera := Camera3D.new()
var _zoom := ZOOM_START
var _zoom_goal := ZOOM_START
var _turned := Vector3.ZERO  ## axis * angle the finger turned since the last frame
var _spin := Vector3.ZERO  ## axis * speed the planet keeps when it is let go
var _shake := 0.0
var _arriving := false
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
var _shift_now := 0.0
var _stage: Stage
var _grid := 0.0
var _choosing := false
var _roads_drawn := 0


## Call before adding the view to the tree.
func show_level(lv: Level) -> void:
	level = lv
	eco = lv.eco


func _ready() -> void:
	if eco == null:
		eco = DemoLevel.build()
	add_child(_pivot)
	_camera.fov = 45
	add_child(_camera)
	ground = PlanetGround.new(eco.planet)
	roads = Roads.new(ground)
	settlement = Settlement.new(self)
	var flora := Flora.new(eco, ground)
	marks = PlanetMarks.new(self)
	for layer in [ground, roads, flora, settlement, marks]:
		_pivot.add_child(layer)
	var number := level.number if level != null else 0
	settlement.dusk = Palette.LOOKS[number % Palette.LOOKS.size()]["lamps"]
	_stage = Stage.new(number, flora)
	add_child(_stage)
	while _roads_drawn < eco.roads.size():
		roads.add(eco.roads[_roads_drawn]["path"], false)
		_roads_drawn += 1
	var home := eco.capsule()
	look_at_tile(home["tile"])
	# Turned so that Bob's door, which looks at his flag, shows to the player.
	var door := _pivot.basis * (eco.planet.centers[home["flag"]] - eco.planet.centers[home["tile"]])
	_pivot.basis = Basis(_to_camera(), Vector2(door.x, door.y).angle_to(Vector2(-0.4, -1.0))) * _pivot.basis
	_place_camera()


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
			settlement.remember()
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
	elif _spin.length_squared() > 1e-5 and not _dragging:
		# Let go in full swing: it rolls on and comes to rest.
		_pivot.global_rotate(_spin.normalized(), _spin.length() * delta)
		_spin *= exp(-delta * 3.2)
	elif auto_spin and _idle > 4.0 and not _dragging:
		_pivot.rotate_y(delta * 0.05)
	if _dragging:
		_spin = _spin.lerp(_turned / maxf(delta, 0.001), 1.0 - exp(-delta * 18.0)).limit_length(MAX_SPIN)
	_turned = Vector3.ZERO
	_zoom = lerpf(_zoom, _zoom_goal, 1.0 - exp(-delta * (1.9 if _arriving else 10.0)))
	_arriving = _arriving and absf(_zoom - _zoom_goal) > 0.02
	_shift_now = lerpf(_shift_now, side_shift, 1.0 - exp(-delta * 9.0))
	_shake = maxf(0.0, _shake - delta * 0.03)
	_place_camera()
	while _roads_drawn < eco.roads.size():
		roads.add(eco.roads[_roads_drawn]["path"], true)
		_roads_drawn += 1
	_grid = move_toward(_grid, 1.0 if _choosing else 0.0, delta * 3.0)
	ground.show_grid(_grid)
	var turn := _pivot.basis.inverse()
	settlement.show_state(delta, clampf(_sim_time / Economy.TICK, 0.0, 1.0), turn * _camera.position,
		turn * _camera.basis)


## The camera looks at the front of the planet. Far away it faces it squarely;
## the closer it comes, the more it leans back towards the horizon.
func _place_camera() -> void:
	var lean := _lean(_zoom)
	var back := Vector3(0, -sin(lean), cos(lean))
	var wobble := Vector3(sin(_clock * 71.0), sin(_clock * 83.0 + 1.0), 0) * _shake
	_camera.transform = Transform3D(Basis(Vector3.RIGHT, back.cross(Vector3.RIGHT), back),
		Vector3(0, 0, RADIUS) + back * (_zoom - RADIUS) + wobble)
	_camera.h_offset = _shift_offset(_shift_now)
	_stage.camera_moved(_camera, _zoom)


static func _lean(zoom: float) -> float:
	return TILT * smoothstep(TILT_FROM, ZOOM_MIN, zoom)


## Something heavy hit the ground.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


## Starts far out and comes down to the settlement.
func fly_in() -> void:
	_zoom = ZOOM_MAX
	_arriving = true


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
				_spin = Vector3.ZERO
			else:
				if began_here and _press_moved < TAP_SLOP and not _pinched:
					var tile := tile_at(mb.position)
					if tile != -1:
						marks.ripple(tile)
						tile_tapped.emit(tile)
				if _touches.is_empty():
					_pinched = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_goal = clampf(_zoom_goal * 0.92, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_goal = clampf(_zoom_goal * 1.08, ZOOM_MIN, ZOOM_MAX)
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
			_spin = Vector3.ZERO
		elif _touches.is_empty() and not _dragging:
			_pinched = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 2 and _pinch_start > 0.0:
			_zoom_goal = clampf(_zoom_start * _pinch_start / maxf(_touch_spread(), 1.0), ZOOM_MIN, ZOOM_MAX)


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
	angle = minf(angle, MAX_TURN)
	_pivot.global_rotate(axis.normalized(), angle)
	_turned += axis.normalized() * angle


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
	_zoom_goal = clampf(distance, ZOOM_MIN, ZOOM_MAX)
	_zoom = _zoom_goal


## Jumps to the wanted shift without gliding (a new screen).
func settle_shift() -> void:
	_shift_now = side_shift


## Direction from the planet to the camera (a little above it), with the shift the
## planet is heading for.
func _to_camera() -> Vector3:
	return Vector3(_shift_offset(side_shift), 0.1 * _zoom * (1.0 - _lean(_zoom_goal) / TILT), _zoom).normalized()


## How much of `tile` can be seen: 1 facing the camera, about 0.3 at the rim.
func facing(tile: int) -> float:
	var lean := _lean(_zoom_goal)
	var eye := Vector3(0, -sin(lean), cos(lean)) * (_zoom_goal - RADIUS) + Vector3(0, 0, RADIUS)
	eye.x = _shift_offset(side_shift)
	return (_pivot.basis * eco.planet.centers[tile]).dot(eye.normalized())


## Turns the planet smoothly until `tile` faces the camera.
func focus_tile(tile: int) -> void:
	_focus_from = _pivot.basis.get_rotation_quaternion()
	_focus_to = _facing(tile)
	_focus_time = 0.0
	_spin = Vector3.ZERO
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
	return _camera.unproject_position(_pivot.global_transform * on_tile(tile, 1.0, 0.0).origin)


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


# --- Marks ------------------------------------------------------------------------


## Shows the selection ring on `tile` (-1 hides it).
func mark_tile(tile: int) -> void:
	marks.choose(tile)
	_choosing = tile != -1


## Shows the tutorial beacon on `tile` (-1 hides it).
func mark_hint(tile: int) -> void:
	marks.hint(tile)


## Shows the red warning ring around a landing site (-1 hides it).
func mark_warning(tile: int) -> void:
	marks.warn(tile)


## Shows the ring that marks where a new road starts (-1 hides it).
func mark_road_start(tile: int) -> void:
	marks.start_road(tile)
	_choosing = tile != -1


## A frame standing on the ground in the middle of `tile`, up pointing outwards.
func on_tile(tile: int, size: float, spin: float) -> Transform3D:
	var up := eco.planet.centers[tile]
	return Flora.stand(up, ground.height_at(up, tile), Flora.tangent(up).rotated(up, spin), size)
