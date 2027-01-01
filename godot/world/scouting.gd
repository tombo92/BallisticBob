class_name Scouting
extends Node3D
## The patrols out in the fog, each a warrior with a lantern (sim/patrols.gd).

const LANTERN := Color(1.0, 0.82, 0.45)
const SIZE := Settlement.FOLK * 1.2

var _view: PlanetView
var _crowd := Crowd.new()
var _folk: Folk
var _effects := Effects.new()
var _clock := 0.0
var _delta := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	add_child(_crowd)
	add_child(_effects)
	_folk = Folk.new(_crowd)
	_crowd.add_signs()


func show_state(delta: float, part: float, eye: Vector3) -> void:
	_clock += delta
	_delta = delta
	_folk.clock = _clock
	_folk.age = Upgrades.age(_view.eco)
	_crowd.begin()
	for p in _view.eco.patrols.out:
		_patrol(p, part, eye)
	_crowd.finish()
	_effects.update(delta)


func _patrol(p: Dictionary, part: float, eye: Vector3) -> void:
	var patrols := _view.eco.patrols
	var up := patrols.dir_of(p, part)
	var foot := up * _view.ground.height_at(up, _view.nearest_tile(up))
	var foe := _view.settlement.foe_at(p["foe"])
	var ahead := (patrols.dir_of(p, part + 0.5) - patrols.dir_of(p, part - 0.5)).slide(up)
	if foe != Vector3.ZERO:
		ahead = (foe - up).slide(up)
	if ahead.length_squared() < 1e-9:
		ahead = Flora.tangent(up)
	var job: String = Warfront.JOB[p["man"].get("kind", "guard")]
	var frame := Flora.stand(up, foot.length() + 0.002, ahead, SIZE)
	var step := 0.0
	var right := -1.5 + sin(_clock * 2.0) * 0.1  # holds the lantern up
	var left := Folk.HANG
	if foe != Vector3.ZERO:
		var k := fposmod(_clock / Warfront.BLOW + p["id"] * 0.3, 1.0)
		left = -2.9 + 2.2 * clampf(Garde.blow(k), 0.0, 1.0)
		if k >= Warfront.HIT and k - _delta / Warfront.BLOW < Warfront.HIT:
			_effects.burst("spark", foot.lerp(foe * foot.length(), 0.5) + up * 0.035, Warfront.STAR, 6, 0.02, 0.28, 0.3)
			Sfx.play("bite", 180)
	else:
		step = _clock * 12.0
		left = sin(step) * 0.6
	var hop := Vector3(0, absf(sin(step)) * 0.02, 0)
	_folk.put(frame * Transform3D(Basis.IDENTITY, hop), job, p["id"], left, right, step)
	var flicker := 0.9 + 0.1 * sin(_clock * 11.0 + p["id"])
	_crowd.halo(frame * Vector3(0.3, 0.62, 0.3), LANTERN, 0.035, 1.8 * flicker, eye)
	_crowd.halo(foot + up * 0.03, LANTERN, 0.2, 0.45 * flicker, eye)
