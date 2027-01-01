class_name CloseUp
extends Camera3D
## Dives from the player's view down to one building site and back again. The
## house stands in the left third of the picture, so a machine can be put
## together beside it.

const TIME := 1.0
const WIDE := 76.0  ## degrees across, so the house stands there on every screen
const FROM := Vector3(2.3, 1.75, 4.7)  ## in the measure of the house
const AT := Vector3(2.3, 0.75, 0.0)
const TURNS: Array[float] = [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.5, -1.5]  ## other sides to look from
const CLEAR := 0.7  ## how high above the ground, in the measure of the house

var share := 0.0  ## of the way down

var _view: PlanetView
var _eye: Camera3D  ## of the player
var _goal := Transform3D.IDENTITY  ## on the planet
var _down := true
var _then := Callable()


func _init(view: PlanetView, b: Dictionary) -> void:
	_view = view
	_eye = view.get_viewport().get_camera_3d()
	_goal = _best_side(view.settlement.look_of(b)["home"], b["tile"])
	view.focus_tile(b["tile"])
	view.add_child(self)
	view.film_with(self)
	near = 0.005
	keep_aspect = Camera3D.KEEP_WIDTH
	_process(0.0)


## Where nothing stands between the camera and the house.
func _best_side(home: Transform3D, tile: int) -> Transform3D:
	var best := Transform3D.IDENTITY
	var least := INF
	for turn in TURNS:
		var seen := home * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		var from := seen * FROM
		var up := from.normalized()
		var floor_here := _view.ground.height_at(up, _view.nearest_tile(up)) + CLEAR * home.basis.get_scale().y
		from = up * maxf(from.length(), floor_here)
		var cost := absf(turn)
		for step: float in [0.0, 0.2, 0.4, 0.6]:
			for aim: Vector3 in [Vector3.ZERO, AT]:
				cost += _in_the_way(from.lerp(seen * aim, step).normalized(), tile) * (1.5 - step)
		if cost < least:
			least = cost
			best = Transform3D(Basis.IDENTITY, from).looking_at(seen * AT, home.basis.y.normalized())
	return best


func _in_the_way(dir: Vector3, tile: int) -> float:
	var eco := _view.eco
	var t := _view.nearest_tile(dir)
	if t == tile:
		return 0.0
	if eco.tile_use(t) == "building":
		return 2.0
	return 1.0 if eco.planet.terrain[t] in [Planet.Terrain.FOREST, Planet.Terrain.ROCK, Planet.Terrain.PEAK] else 0.0


## Back to the player's view, then `then`.
func leave(then: Callable) -> void:
	_down = false
	_then = then


func _process(delta: float) -> void:
	share = clampf(share + (delta if _down else -delta) / TIME, 0.0, 1.0)
	var k := smoothstep(0.0, 1.0, share)
	global_transform = _eye.global_transform.interpolate_with(_view.in_world(_goal), k)
	var size := get_viewport().get_visible_rect().size
	var across := rad_to_deg(2.0 * atan(tan(deg_to_rad(_eye.fov) / 2.0) * size.x / maxf(size.y, 1.0)))
	fov = lerpf(across, WIDE, k)
	if not _down and share <= 0.0:
		_view.film_with(null)
		queue_free()
		if _then.is_valid():
			_then.call()
		set_process(false)
