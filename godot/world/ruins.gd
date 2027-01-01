class_name Ruins
extends Node3D
## The ruins of the first village, see Finds: rubble and a broken beam, with a
## light over it that calls until somebody has been there. In thick fog only a
## glimmer of it gets through.

const CALL := Color(1.0, 0.86, 0.45)

var _view: PlanetView
var _crowd := Crowd.new()
var _clock := 0.0


func _init(view: PlanetView) -> void:
	_view = view
	add_child(_crowd)
	_crowd.add_kind("rubble", Houses.part_mesh("rubble"), Materials.shaded("solid"), true)
	_crowd.add_signs()


func show_state(delta: float, eye: Vector3) -> void:
	_clock += delta
	_crowd.begin()
	for i in _view.level.finds.spots.size():
		var spot: Dictionary = _view.level.finds.spots[i]
		var up: Vector3 = _view.planet.centers[spot["tile"]]
		var foot: Vector3 = up * _view.ground.height_at(up, spot["tile"])
		if not _view.knows(spot["tile"]):
			_crowd.halo(foot * 1.2, CALL, 0.08, 0.4 + 0.3 * sin(_clock * 1.1 + i * 2.0), eye)
			continue
		_crowd.put("rubble", Flora.stand(up, foot.length(), Flora.tangent(up).rotated(up, i * 2.0), 0.17))
		if not spot["found"]:
			var beat := fmod(_clock * 0.7 + i * 0.3, 1.0)
			_crowd.halo(foot + up * (0.12 + 0.02 * sin(_clock * 3.0 + i)), CALL, 0.05, 1.5, eye)
			_crowd.halo(foot + up * (0.12 + beat * 0.2), CALL, 0.03, 1.0 - beat, eye)
	_crowd.finish()
