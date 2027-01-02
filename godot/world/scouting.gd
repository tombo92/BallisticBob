class_name Scouting
extends Node3D
## The patrols out in the fog, each a warrior with a lantern (sim/patrols.gd).

const LANTERN := Color(1.0, 0.82, 0.45)
const SIZE := Settlement.FOLK * 1.2

var _view: PlanetView
var _crowd := Crowd.new()
var _folk: Folk
var _clock := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	add_child(_crowd)
	_folk = Folk.new(_crowd)
	_crowd.add_signs()


func show_state(delta: float, part: float, eye: Vector3, screen: Basis) -> void:
	_clock += delta
	_folk.clock = _clock
	_folk.age = Upgrades.age(_view.eco)
	_crowd.begin()
	for p in _view.eco.patrols.out:
		_patrol(p, part, eye, screen)
	_crowd.finish()


func _patrol(p: Dictionary, part: float, eye: Vector3, screen: Basis) -> void:
	var patrols := _view.eco.patrols
	var up := patrols.dir_of(p, part)
	var foot := up * _view.ground.height_at(up, _view.nearest_tile(up))
	var foe := _view.warfront.foe_at(p["foe"]) if _view.warfront != null else Vector3.ZERO
	var ahead := (patrols.dir_of(p, part + 0.5) - patrols.dir_of(p, part - 0.5)).slide(up)
	if foe != Vector3.ZERO:
		ahead = (foe - up).slide(up)
	if ahead.length_squared() < 1e-9:
		ahead = Flora.tangent(up)
	var job: String = Warfront.JOB[p["man"].get("kind", "guard")]
	var frame := Flora.stand(up, foot.length() + 0.002, ahead, SIZE)
	if foe == Vector3.ZERO:  # who fights is drawn by Warfront
		var step := _clock * 12.0
		var hop := Vector3(0, absf(sin(step)) * 0.02, 0)
		var lantern := -1.5 + sin(_clock * 2.0) * 0.1
		_folk.put(frame * Transform3D(Basis.IDENTITY, hop), job, p["id"], sin(step) * 0.6, lantern, step)
	_crowd.health(foot + up * 0.1, Warfront.strength(p["man"]), screen, Palette.HEALTHY)
	var flicker := 0.9 + 0.1 * sin(_clock * 11.0 + p["id"])
	_crowd.halo(frame * Vector3(0.3, 0.62, 0.3), LANTERN, 0.035, 1.8 * flicker, eye)
	_crowd.halo(foot + up * 0.03, LANTERN, 0.2, 0.45 * flicker, eye)
