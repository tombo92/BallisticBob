class_name Globe
extends Node3D
## A planet you turn with a finger or the mouse: input and camera. PlanetView
## (Bob's settlement) and FoeView (the Rauscher's planet) put on it what
## stands there. Only one globe is `active` at a time: it is seen and gets the
## taps.
##
## A tap (press and release without dragging) on the planet emits
## `tile_tapped`, one beside it `sky_tapped`.

signal tile_tapped(tile: int)
signal sky_tapped(screen_pos: Vector2)
signal left  ## the camera has reached the other planet, see leave_for()

const RADIUS := 1.0
const ZOOM_MIN := 1.55
const ZOOM_MAX := 4.5
const TAP_SLOP := 14.0  ## pixels a press may move and still count as a tap
const MAX_TURN := 0.12  ## radians one pointer event may turn the planet
const FOCUS_TIME := 0.7  ## seconds for a camera move to a tile
const ZOOM_START := 2.35  ## where a level begins, after the flight down
const MAX_SPIN := 4.0  ## radians per second after a swipe
const TILT := deg_to_rad(54.0)  ## how far the camera leans to the horizon when it is close
const TILT_FROM := 3.9  ## it starts to lean when it comes closer than this
const FLIGHT := 1.1  ## seconds to the other planet
const MEET := 3.0  ## how near the camera gets to the other planet before the view changes

var planet: Planet
var hand: Hand  ## what the finger can do besides turning the planet, null for nothing
var tap_at := Vector3.ZERO  ## where exactly the last tap was (unit vector on the planet)
var ground: PlanetGround
var marks: PlanetMarks  ## reach, attack path, ghost building, tap ripples
var active := true:
	set = set_active
var auto_spin := true
var resting := false  ## nobody sees it move, see Pace
var held: bool:  ## the player has a finger on the planet
	get: return _dragging
var moving: bool:  ## the camera is on its way, or the planet still rolls
	get: return _dragging or _leaving >= 0.0 or _focus_time >= 0.0 or _shake > 0.0 \
			or absf(_zoom - _zoom_goal) > 0.01 or absf(_shift_now - side_shift) > 1.0 \
			or _spin.length_squared() > 1e-3
var turn_now: Quaternion:
	get: return _pivot.basis.get_rotation_quaternion()
var zoom_goal: float:
	get: return _zoom_goal
var backdrop: Backdrop:  ## the sky behind it
	get: return _stage.backdrop
var camera_place: Transform3D:  ## where the player's camera stands
	get: return _camera.transform
var side_shift := 0.0  ## interface pixels the planet moves left, to make room for a panel
var _nearest := 0  ## what nearest_tile() found last
var _stage: Stage
var _pivot := Node3D.new()
var _camera := Camera3D.new()
var film_camera: Camera3D  ## set while the opening film looks at this planet instead
var _zoom := ZOOM_START
var _zoom_goal := ZOOM_START
var _turned := Vector3.ZERO  ## axis * angle the finger turned since the last frame
var _spin := Vector3.ZERO  ## axis * speed the planet keeps when it is let go
var _shake := 0.0
var _arriving := false
var _leaving := -1.0  ## seconds since leave_for(), -1 while staying
var _dragging := false
var _touches := {}
var _pinch_start := 0.0
var _zoom_start := 0.0
var _idle := 0.0
var _clock := 0.0
var _press_pos := Vector2.ZERO
var _press_moved := 0.0
var _pinched := false
var _handed := false  ## the finger on the planet belongs to `hand`
var _focus_from := Quaternion.IDENTITY
var _focus_to := Quaternion.IDENTITY
var _focus_time := -1.0
var _shift_now := 0.0


## Puts the planet, its layers and the light into the tree.
func _set_up(layers: Array, stage: Stage) -> void:
	add_child(_pivot)
	_camera.fov = 45
	add_child(_camera)
	marks = PlanetMarks.new(self)
	for layer in layers + [marks]:
		_pivot.add_child(layer)
	_stage = stage
	add_child(_stage)
	set_active(active)


func set_active(on: bool) -> void:
	active = on
	if _stage == null:
		return
	visible = on
	set_process_unhandled_input(on)
	_dragging = false
	_let_go(false)
	_touches.clear()
	_leaving = -1.0
	_spin = Vector3.ZERO
	_stage.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on:
		_camera.make_current()
		_stage.enter(_camera)


## Turns the planet so `tile` faces the camera.
func look_at_tile(tile: int) -> void:
	_pivot.basis = Basis(_facing(tile))
	_focus_time = -1.0


## Turning, zoom and shift of one frame.
func _move(delta: float) -> void:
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
	if _leaving >= 0.0:
		_leaving += delta
	_place_camera()
	if _leaving >= FLIGHT:
		_leaving = -1.0
		left.emit()


## The camera looks at the front of the planet. Far away it faces it squarely;
## the closer it comes, the more it leans back towards the horizon.
func _place_camera() -> void:
	var lean := _lean(_zoom)
	var back := Vector3(0, -sin(lean), cos(lean))
	var wobble := Vector3(sin(_clock * 71.0), sin(_clock * 83.0 + 1.0), 0) * _shake
	_camera.transform = Transform3D(Basis(Vector3.RIGHT, back.cross(Vector3.RIGHT), back),
		Vector3(0, 0, RADIUS) + back * (_zoom - RADIUS) + wobble)
	_camera.h_offset = _shift_offset(_shift_now)
	if film_camera != null:
		_stage.camera_moved(film_camera, film_camera.position.length())
		return
	_stage.camera_moved(_camera, _zoom)
	if _leaving >= 0.0 and _stage.neighbour != null:
		var k := clampf(_leaving / FLIGHT, 0.0, 1.0)
		var there := _stage.neighbour.position
		var back_off := (_camera.position - there).normalized() * MEET
		var goal := Transform3D(Basis.looking_at(-back_off, _camera.basis.y), there + back_off)
		_camera.h_offset *= 1.0 - k
		_camera.transform = _camera.transform.interpolate_with(goal, k * k * (3.0 - 2.0 * k))


static func _lean(zoom: float) -> float:
	return TILT * smoothstep(TILT_FROM, ZOOM_MIN, zoom)


## The film is over (or begins): who looks at the planet from now on. The planet
## in the sky hangs in the player's view, so the film has it hidden.
func film_with(camera: Camera3D) -> void:
	film_camera = camera
	set_process_unhandled_input(camera == null and active)
	if _stage.neighbour != null:
		_stage.neighbour.visible = camera == null
	if camera == null:
		_camera.make_current()
		_place_camera()
	else:
		camera.environment = _camera.environment
		camera.fov = _camera.fov
		camera.make_current()


## How far out in space the film is, 1 to 0.
func deepen_sky(share: float) -> void:
	_stage.backdrop.deepen(share)


## A frame on the planet as it is turned now, in the world.
func in_world(at: Transform3D) -> Transform3D:
	return _pivot.transform * at


## Something that turns with the planet.
func add_to_planet(node: Node3D) -> void:
	_pivot.add_child(node)


## Something heavy hit the ground.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


## The camera flies to the planet in the sky; `left` tells when it is there.
func leave_for() -> void:
	if _leaving < 0.0:
		_leaving = 0.0


func is_leaving() -> bool:
	return _leaving >= 0.0


## True if a screen position is on the other planet in the sky.
func hits_neighbour(screen_pos: Vector2) -> bool:
	if _stage.neighbour == null:
		return false
	var to := _stage.neighbour.position - _camera.project_ray_origin(screen_pos)
	return to.cross(_camera.project_ray_normal(screen_pos)).length() < RADIUS * 1.15


## Starts `from` far out and comes down to the settlement.
func fly_in(from := ZOOM_MAX) -> void:
	_zoom = from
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
				_handed = hand != null and _touches.size() < 2 and hand.press(point_at(mb.position))
				if _handed:
					_dragging = false
					_focus_time = -1.0
					_spin = Vector3.ZERO
					_idle = 0.0
					return
			elif _handed:
				_let_go(true)
				return
			if mb.pressed:
				_press_pos = mb.position
				_press_moved = 0.0
				_focus_time = -1.0  # a finger takes over from any camera move
				_spin = Vector3.ZERO
			else:
				if began_here and _press_moved < TAP_SLOP and not _pinched:
					var tile := tile_at(mb.position)
					if tile != -1:
						tap_at = point_at(mb.position)
						marks.ripple(tile)
						tile_tapped.emit(tile)
					else:
						sky_tapped.emit(mb.position)
				if _touches.is_empty():
					_pinched = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_goal = clampf(_zoom_goal * 0.92, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_goal = clampf(_zoom_goal * 1.08, ZOOM_MIN, ZOOM_MAX)
	elif event is InputEventMouseMotion and _handed:
		_idle = 0.0
		hand.drag(point_at((event as InputEventMouseMotion).position))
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
			_let_go(false)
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


func _let_go(kept: bool) -> void:
	if _handed:
		_handed = false
		hand.release(kept)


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


## Camera distance from the middle of the planet, in planet radii; `gliding`
## takes its time.
func zoom_to(distance: float, gliding := false) -> void:
	_zoom_goal = clampf(distance, ZOOM_MIN, ZOOM_MAX)
	if not gliding:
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
	return (_pivot.basis * planet.centers[tile]).dot(eye.normalized())


## Turns the planet smoothly until `tile` faces the camera. With `beyond` it also
## rolls, so that this other tile lies further back.
func focus_tile(tile: int, beyond := -1) -> void:
	_focus_from = _pivot.basis.get_rotation_quaternion()
	_focus_to = Quaternion(_focus_from * planet.centers[tile], _to_camera()) * _focus_from
	if beyond != -1:
		var there := _focus_to * planet.centers[beyond] - _focus_to * planet.centers[tile]
		_focus_to = Quaternion(_to_camera(), Vector2(there.x, there.y).angle_to(Vector2.DOWN)) * _focus_to
	_focus_time = 0.0
	_spin = Vector3.ZERO
	_idle = 0.0


func _facing(tile: int) -> Quaternion:
	return Quaternion(planet.centers[tile], _to_camera())


## The tile under a screen position, or -1 if the ray misses the planet.
func tile_at(screen_pos: Vector2) -> int:
	var at := point_at(screen_pos)
	return nearest_tile(at) if at != Vector3.ZERO else -1


## The point of the planet under a screen position (unit vector), or ZERO.
func point_at(screen_pos: Vector2) -> Vector3:
	var hit := _sphere_hit(screen_pos)
	return (_pivot.basis.inverse() * hit).normalized() if hit != Vector3.ZERO else Vector3.ZERO


## Screen position of a tile, for tests and UI hints.
func tile_screen_pos(tile: int) -> Vector2:
	return _camera.unproject_position(_pivot.global_transform * on_tile(tile, 1.0, 0.0).origin)


func nearest_tile(local: Vector3) -> int:
	var d := local.normalized()
	# From the last answer downhill to the next one: whoever asks asks for
	# somebody close by again and again, and there are hundreds of tiles.
	var best := _nearest if _nearest < planet.tile_count() else 0
	var best_dot := planet.centers[best].dot(d)
	var from := -1
	while from != best:
		from = best
		for t in planet.neighbours[from]:
			var dot := planet.centers[t].dot(d)
			if dot > best_dot:
				best_dot = dot
				best = t
	_nearest = best
	return best


func _touch_spread() -> float:
	var pts := _touches.values()
	return (pts[0] as Vector2).distance_to(pts[1])


## Where on `tile` its marks lie.
func _spot_of(tile: int) -> Vector3:
	return planet.centers[tile]


## A frame standing on the ground of `tile`, up pointing outwards; `at` is
## where, ZERO: where its thing stands.
func on_tile(tile: int, size: float, spin: float, at := Vector3.ZERO) -> Transform3D:
	var up := at if at != Vector3.ZERO else _spot_of(tile)
	return Flora.stand(up, ground.height_at(up, tile), Flora.tangent(up).rotated(up, spin), size)
