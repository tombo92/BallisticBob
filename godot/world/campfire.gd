class_name Campfire
extends Node3D
## Bob's fire beside the ship. It glows all the time; at a feast it flares up
## and Glimmers dance round it.

const DANCE := 12.0  ## seconds of village time a feast is seen
const DANCERS := 5
const LIFT := 0.032  ## the crater floor is drawn above what height_at says

var _view: PlanetView
var _crowd := Crowd.new()
var _folk: Folk
var _clock := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	add_child(_crowd)
	_folk = Folk.new(_crowd)
	_crowd.add_signs()
	_crowd.add_kind("ring", Homestead.mesh("fire_ring"), Materials.shaded("solid"))


## The tile beside the ship on which the fire burns: the first free one.
static func tile_by(eco: Economy) -> int:
	var near := eco.planet.neighbours[eco.capsule()["tile"]]
	for n in near:
		if eco.tile_use(n) == "":
			return n
	return near[0]


func show_state(delta: float, eye: Vector3) -> void:
	_clock += delta
	_folk.clock = _clock
	var people := _view.eco.people
	var middle: Vector3 = _view.planet.centers[_view.eco.capsule()["tile"]]
	var up: Vector3 = middle.slerp(_view.planet.centers[tile_by(_view.eco)], 0.95).normalized()
	var foot: Vector3 = up * (_view.ground.height_at(up, _view.nearest_tile(up)) + LIFT)
	var feast := people.rest_until > 0.0 and _view.eco.time < people.rest_until - people.rest + DANCE
	_crowd.begin()
	var size := 1.9 if feast else 1.0
	var ring := Flora.stand(up, foot.length() - LIFT * 0.3, Flora.tangent(up), Settlement.U)
	_crowd.put("ring", ring)
	if randf() < delta * 2.5:
		_view.settlement.effects.smoke(foot + up * 0.06, Color(0.9, 0.88, 0.92, 0.5), 0.012 * size)
	for i in 5:
		var rise := fmod(_clock * 1.3 + i * 0.2, 1.0)
		var sway := Flora.tangent(up).rotated(up, i * TAU / 5.0) * 0.006 * size
		var color := Color(1.0, 0.45, 0.2).lerp(Color(1.0, 0.88, 0.45), rise)
		_crowd.halo(foot + sway + up * (0.015 + rise * 0.05 * size), color, 0.014 * size * (1.0 - rise * 0.6), 1.8, eye)
	if feast:
		for i in DANCERS:
			var around := Flora.tangent(up).rotated(up, i * TAU / DANCERS + _clock * 0.9)
			var spot: Vector3 = (up + around * 0.085).normalized()
			var hop := absf(sin(_clock * 6.0 + i)) * 0.018
			var at: float = _view.ground.height_at(spot, _view.nearest_tile(spot))
			var frame := Flora.stand(spot, at + hop + LIFT, around.cross(spot).normalized(), Settlement.FOLK * 1.1)
			var wave := sin(_clock * 6.0 + i) * 1.2
			_folk.put(frame, "gardener", i, -1.4 + wave, -1.4 - wave)
	_crowd.finish()
