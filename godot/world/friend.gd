class_name Friend
extends RefCounted
## The Rauscher who changed sides (game/meetings.gd): hops round the capsule,
## all in sky blue with a flower on its head.

var _view: PlanetView
var _crowd: Crowd
var _folk: Folk
var _heart := 0.0


func _init(view: PlanetView, crowd: Crowd, folk: Folk) -> void:
	_view = view
	_crowd = crowd
	_folk = folk
	for name in ["friend", "friend_eye"]:
		crowd.add_kind(name, Creatures.mesh(name), Materials.shaded("solid"), true)


func draw(clock: float, delta: float, effects: Effects) -> void:
	var combat := _view.level.combat
	if not combat.friend:
		return
	var up := combat.friend_dir()
	var at := up * _view.ground.height_at(up, _view.nearest_tile(up))
	var home := _view.eco.planet.centers[_view.eco.capsule()["tile"]]
	var ahead := home.cross(up).normalized()
	var beat := clock * 6.0
	var hop := absf(sin(beat))
	var flat := 1.0 - 0.22 * pow(1.0 - hop, 3.0)
	var frame := Flora.stand(up, at.length() + 0.002, ahead, Settlement.U * 0.85)
	var pose := Transform3D(Basis(Vector3.BACK, sin(beat) * 0.12)
		* Basis.from_scale(Vector3(2.0 - flat, flat, 2.0 - flat)), Vector3(0, hop * 0.16, 0))
	_crowd.put("friend", frame * pose)
	_crowd.put("friend_eye", frame * pose * _folk.blink(clock, 0.25))
	_heart -= delta
	if _heart <= 0.0:
		_heart = 2.6
		effects.add("spark", frame * Vector3(0, 0.6, 0), up * 0.05, Color(1.0, 0.55, 0.7), 0.03, 0.05, 1.2)
