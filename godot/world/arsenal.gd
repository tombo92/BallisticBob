class_name Arsenal
extends RefCounted
## What the war looks like from home: cannons that aim at the planet in the
## sky and fire, ships that are put together on the shipyard and take off.

const RISE := 3.4  ## seconds a ship can be seen flying away
const KICK := 0.35  ## seconds the barrel jumps back

var _view: PlanetView
var _all: Settlement
var _war: Conquest
var _newest := -1  ## the last shell whose flash was shown
var _fired := {}  ## cannon id -> seconds since its last shot


func _init(view: PlanetView, settlement: Settlement) -> void:
	_view = view
	_all = settlement
	_war = view.level.conquest
	_all.crowd.add_kind("shell", Creatures.mesh("shell"), Materials.shaded("solid"), true, false)


func show_parts(b: Dictionary, at: Transform3D, clock: float) -> void:
	if b["type"] == "cannon":
		_cannon(b, at, clock)
	else:
		_yard(b, at, clock)


func _aim(at: Transform3D) -> Vector3:
	var to := at.affine_inverse() * _view.foe_place()
	to.y = maxf(to.y, Vector2(to.x, to.z).length() * 0.35)  # never into the ground
	return to.normalized()


func _cannon(b: Dictionary, at: Transform3D, clock: float) -> void:
	var since: float = _fired.get(b["id"], 99.0)
	var kick := 0.2 * maxf(0.0, 1.0 - since / KICK)
	var ahead := _aim(at)
	if _war.target == -1:
		ahead = ahead.rotated(Vector3.UP, sin(clock * 0.6 + b["id"]) * 0.25)
	var turn := Basis.looking_at(-ahead, Vector3.UP if absf(ahead.y) < 0.98 else Vector3.BACK)
	_all.crowd.put("barrel", at * Transform3D(turn, Vector3(0, 0.62, 0) - ahead * kick))
	if since < 1.2 and randf() < 0.3:
		_all.effects.smoke(at * (Vector3(0, 0.62, 0) + ahead * 0.7), Settlement.SMOKE, 0.014)


## Ready ships wait on the pads; the next one grows out of the planks.
func _yard(b: Dictionary, at: Transform3D, clock: float) -> void:
	var ready: int = b.get("ships", 0)
	for i in ready:
		var hum := Vector3(0, absf(sin(clock * 2.0 + i)) * 0.012, 0)
		_all.crowd.put("lander", at * Transform3D(Basis.IDENTITY, Houses.PADS[i] + hum))
	if ready >= Houses.PADS.size():
		return
	var done: float = (b["produced"] % Conquest.SHIP_PLANKS + b["timer"] / Conquest.PLANK_TIME) / Conquest.SHIP_PLANKS
	if done > 0.02:
		var pad: Vector3 = Houses.PADS[ready]
		_all.crowd.put("lander", at * Transform3D(Basis.from_scale(Vector3(1.0, done, 1.0)), pad))
		if b["timer"] > 0.0 and randf() < 0.08:
			_all.effects.burst("spark", at * (pad + Vector3(0.1, done, 0.1)), Color(1.0, 0.8, 0.4), 2, 0.012, 0.13, 0.35)


## Shells and ships on the first part of their way.
func show_flights(delta: float, part: float) -> void:
	for id in _fired:
		_fired[id] += delta
	var goal := _view.foe_place()
	for shell in _war.shells:
		if shell["from"] == -1:
			continue
		var home: Transform3D = _all.looks[shell["from"]]["home"]
		var ahead := home.basis.orthonormalized() * _aim(home)
		var muzzle := home * Vector3(0, 0.62, 0) + ahead * 0.075
		if shell["id"] > _newest:
			_flash(shell, muzzle, ahead)
		var k := clampf((shell["age"] + part * Economy.TICK) / Conquest.SHELL_TIME, 0.0, 1.0)
		var near := muzzle + ahead * k * 2.4
		var at := near.lerp(muzzle.lerp(goal, k), k)
		_all.crowd.put("shell", Transform3D(Basis.from_scale(Vector3.ONE * 0.11), at))
		_all.crowd.halo(at, Color(1.0, 0.6, 0.25), 0.09, 0.9, at * 3.0)
		_all.effects.add("spark", at, Vector3.ZERO, Color(1.0, 0.6, 0.25), 0.05, 0.012, 0.45)
	for ship in _war.ships:
		var age: float = ship["age"] + part * Economy.TICK
		if age > RISE:
			continue
		var home: Transform3D = _all.looks[ship["from"]]["home"]
		_lift_off(home * Houses.PADS[ship["id"] % 2], goal, maxf(age, 0.0), age > 0.0)


func _flash(shell: Dictionary, muzzle: Vector3, ahead: Vector3) -> void:
	_newest = shell["id"]
	_fired[shell["from"]] = 0.0
	Sfx.play("cannon", 120)
	_view.shake(0.004)
	_all.effects.flash(muzzle, Color(1.0, 0.8, 0.4), 0.26, 0.22)
	for i in 6:
		var speed := ahead * randf_range(0.05, 0.16)
		_all.effects.add("puff", muzzle, speed, Settlement.SMOKE, 0.015, 0.05, randf_range(0.5, 1.0))


func _lift_off(pad: Vector3, goal: Vector3, age: float, burning: bool) -> void:
	var up := pad.normalized()
	var k := age / RISE
	var high := pad + up * k * k * 1.1
	var at := high.lerp(high.lerp(goal, 0.55), smoothstep(0.35, 1.0, k))
	var ahead := up.slerp((goal - pad).normalized(), smoothstep(0.3, 0.8, k))
	var frame := ship_frame(at, ahead, Settlement.U * (1.0 - 0.3 * k))
	_all.crowd.put("lander", frame)
	if not burning:
		return
	_all.crowd.put("flame", frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	_all.crowd.halo(frame * Vector3(0, -0.2, 0), Color(1.0, 0.6, 0.25), 0.16, 0.9, at * 3.0)
	if age < 1.6 and randf() < 0.6:
		_all.effects.dust(pad, Settlement.DUST, 2, 0.022, 0.11)


## A ship at `at` with its nose towards `ahead`.
static func ship_frame(at: Vector3, ahead: Vector3, size: float) -> Transform3D:
	var side := ahead.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	return Transform3D(Basis(side, ahead, side.cross(ahead)) * Basis.from_scale(Vector3.ONE * size), at)
