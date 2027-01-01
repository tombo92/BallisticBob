class_name Welcome
extends RefCounted
## The glimmers of the first planet: they hide until the capsule is down, come
## running to look at it, wave at Bob, and go back to their woods once there
## is work to do. Only for the eye, the simulation does not know them.

const COUNT := 7
const RUN := 2.2  ## seconds from hiding to their place
const JOBS := ["villager0", "carrier", "villager1", "builder", "villager2", "woodcutter", "mason"]

var _view: PlanetView
var _folk: Folk
var _there := 0.0  ## seconds they have been coming, counts down when they leave


func _init(view: PlanetView, folk: Folk) -> void:
	_view = view
	_folk = folk


func show_all(delta: float, clock: float, eye: Vector3, landed: bool) -> void:
	var busy := not _view.eco.roads.is_empty()
	var longest := RUN + COUNT * 0.22
	_there = clampf(_there + (-delta if busy or not landed else delta), 0.0, longest)
	if _there <= 0.0:
		return
	var home := _view.eco.capsule()
	var middle := _view.eco.planet.centers[home["tile"]]
	var door := (_view.eco.planet.centers[home["flag"]] - middle).normalized()
	for i in COUNT:
		var k := clampf((_there - i * 0.22) / RUN, 0.0, 1.0)
		if k <= 0.0:
			continue
		# A half circle around the door, open towards the player.
		var side := (i - (COUNT - 1) / 2.0) * 0.52
		var out := door.rotated(middle, side)
		var far := lerpf(0.46, 0.155 + 0.02 * (i % 2), 1.0 - (1.0 - k) * (1.0 - k))
		var up := (middle + out * far).normalized()
		var running := k < 1.0
		var ahead := -out if not busy else out
		if not running:
			ahead = middle - up if fposmod(clock * 0.3 + i * 0.37, 1.0) < 0.6 else eye - up
		var high := _view.ground.height_at(up, _view.nearest_tile(up))
		var size := Settlement.FOLK * smoothstep(0.0, 0.15, k)
		_pose(Flora.stand(up, high + 0.002, ahead, size), i, clock, running)


func _pose(frame: Transform3D, i: int, clock: float, running: bool) -> void:
	if running:
		var step := clock * 17.0 + i * 2.0
		var lean := Basis(Vector3.BACK, sin(step) * 0.1) * Basis(Vector3.RIGHT, 0.22)
		_folk.put(frame * Transform3D(lean, Vector3(0, absf(cos(step)) * 0.025, 0)), JOBS[i], i, -sin(step) * 0.8,
				sin(step) * 0.8, step)
		return
	var glad := fposmod(clock + i * 1.3, 4.0) < 1.5
	var jump := absf(sin(clock * 7.0 + i)) * 0.05 * float(glad)
	var wave := -2.8 + sin(clock * 13.0 + i) * 0.4 if glad else Folk.HANG
	var breath := 1.0 + sin(clock * 2.6 + i) * 0.03
	_folk.put(frame * Transform3D(Basis.from_scale(Vector3(1.0 / breath, breath, 1.0)), Vector3(0, jump, 0)),
		JOBS[i], i, Folk.HANG if i % 2 == 0 else wave, wave)
