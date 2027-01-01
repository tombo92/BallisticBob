class_name Winter
extends Node3D
## The cold of a frozen moon: snow that melts round every fire, steam over the
## hot springs and the Glimmers who sit in the ice until it is warm.

const SHOWN := 3  ## so many of a group are seen
const SHIVER := 46.0
const STEAM := Color(0.93, 0.97, 1.0, 0.6)
const GLOW := Color(1.0, 0.56, 0.2)

var snow: Snow
var _view: PlanetView
var _crowd := Crowd.new()
var _folk: Folk
var _clock := 0.0
var _springs := PackedInt32Array()
var _freed := {}  ## tile -> seconds since the ice broke


func _init(view: PlanetView) -> void:
	_view = view
	snow = Snow.new(view.eco)
	add_child(_crowd)
	_folk = Folk.new(_crowd)
	_crowd.add_signs()
	_crowd.add_kind("ice_block", Warmth.block_mesh(), Materials.shaded("solid"))
	for t in view.planet.tile_count():
		if view.planet.terrain[t] == Planet.Terrain.SPRING:
			_springs.append(t)


func show_state(delta: float, eye: Vector3, turn: Basis) -> void:
	_clock += delta
	_folk.clock = _clock
	snow.show_state(delta, turn)
	_crowd.begin()
	for s in _view.eco.frost.sleepers:
		if not s["freed"] and not _view.knows(s["tile"]):
			_crowd.halo(_foot(s["tile"]) * 1.2, Warmth.ICE, 0.09, 0.45 + 0.25 * sin(_clock * 0.9 + s["tile"]), eye)
		elif not s["freed"]:
			_sleep(s, eye)
		elif not _freed.has(s["tile"]):
			_freed[s["tile"]] = true
			if _view.eco.time > 1.0:
				_break_free(s["tile"])
	for camp: Dictionary in _view.eco.frost.army.camps if _view.eco.frost.army != null else []:
		if not _view.knows(camp["tile"]):
			continue
		if not camp["razed"]:
			_breathe(camp, eye)
		elif camp.has("post") and _view.eco.buildings[camp["post"]]["state"] == Economy.State.ACTIVE:
			_turned(camp["tile"], delta, eye)
	for t in _springs:
		if randf() < delta * 2.2:
			_view.settlement.effects.smoke(_foot(t), STEAM, 0.02)
	for b in _view.eco.buildings:
		if b["state"] == Economy.State.ACTIVE and Frost.REACH.has(b["type"]):
			_warm(b, delta, eye)
	_crowd.finish()


func _foot(tile: int) -> Vector3:
	var up := _view.planet.centers[tile]
	return up * _view.ground.height_at(up, tile)


func _sleep(s: Dictionary, eye: Vector3) -> void:
	var up := _view.planet.centers[s["tile"]]
	var foot := _foot(s["tile"])
	var side := Flora.tangent(up)
	for i in mini(SHOWN, s["count"]):
		var out := side.rotated(up, i * TAU / SHOWN + s["tile"])
		var spot := (up + out * 0.05).normalized()
		var at := Flora.stand(spot, foot.length(), out, Settlement.U)
		_crowd.put("ice_block", at)
		var shake := Basis(Vector3.UP, sin(_clock * SHIVER + i) * 0.03)
		var pose := at * Transform3D(shake.scaled(Vector3.ONE * 0.72), Vector3(0, 0.02, 0.06))
		_folk.put(pose, "gardener", s["tile"] + i, -0.5, -0.5)
	var beat := 0.6 + 0.3 * sin(_clock * 2.0 + s["tile"])
	_crowd.halo(foot + up * 0.07, Warmth.ICE, 0.05, beat, eye)


## Cold that circles in towards a tower and up into its eye.
func _breathe(camp: Dictionary, eye: Vector3) -> void:
	var up := _view.planet.centers[camp["tile"]]
	var foot := _foot(camp["tile"])
	var side := Flora.tangent(up)
	var size := 1.5 if camp.get("last", false) else 1.0
	for i in 9:
		var k := fposmod(_clock * 0.16 + i / 9.0, 1.0)
		var out := side.rotated(up, i * 2.4 + k * 5.0) * lerpf(0.3, 0.02, k)
		var high := 0.02 + k * k * 0.22
		_crowd.halo(foot + (out + up * high) * size, Warmth.ICE, 0.03 * size, sin(k * PI) * 0.8, eye)
	_crowd.halo(foot + up * 0.23 * size, Warmth.ICE, 0.12 * size, 0.7 + 0.2 * sin(_clock * 1.7 + camp["id"]), eye)


## A tower that has been turned round glows warm.
func _turned(tile: int, delta: float, eye: Vector3) -> void:
	var up := _view.planet.centers[tile]
	var foot := _foot(tile)
	for i in 4:
		var k := fposmod(_clock * 0.25 + i / 4.0, 1.0)
		var out := Flora.tangent(up).rotated(up, i * 1.9 + k) * lerpf(0.05, 0.24, k)
		_crowd.halo(foot + out + up * 0.03, GLOW, 0.05, (1.0 - k) * 0.8, eye)
	if randf() < delta * 2.0:
		_view.settlement.effects.smoke(foot + up * 0.2, STEAM, 0.02)


func _break_free(tile: int) -> void:
	var top := _foot(tile) * 1.03
	_view.settlement.effects.burst("chip", top, Warmth.ICE, 26, 0.012, 0.3)
	_view.settlement.effects.flash(top, Color(0.85, 0.95, 1.0), 0.25, 0.5)
	_view.settlement.cheer = 2.2


func _warm(b: Dictionary, delta: float, eye: Vector3) -> void:
	var at: Transform3D = _view.settlement.look_of(b)["home"]
	if b["type"] == "heatwell":
		if randf() < delta * 5.0:
			_view.settlement.effects.smoke(at * Warmth.VENT, STEAM, 0.022)
		return
	if b["timer"] <= 0.0:
		return
	var flicker := 0.8 + 0.2 * sin(_clock * 9.0 + b["id"]) * sin(_clock * 5.3)
	_crowd.halo(at * Warmth.FIRE, GLOW, 0.045, 1.5 * flicker, eye)
	_crowd.halo(at * (Warmth.FIRE + Vector3(0, 0.0, 0.1)), Color(1.0, 0.86, 0.45), 0.02, 1.6, eye)
	if randf() < delta * 2.0:
		_view.settlement.effects.smoke(at * Warmth.FLUE, Settlement.SMOKE, 0.016)
