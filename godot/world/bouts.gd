class_name Bouts
extends RefCounted
## Warriors on their way between ship and posts, and those who have stepped out
## to fight a Fizzer man against man. Drawn into the crowd of Warfront.

const FAN := 0.5  ## radians between two Fizzers at the same side of a house
const FIGHTS := 0.165  ## how far from the middle of the house a Fizzer stands that fights
const WAITS := 0.205  ## and one that waits its turn
const AHEAD := 0.046  ## how far in front of its Fizzer a warrior stands
const SIZE := Settlement.FOLK * 1.15
const RANK_LIGHT := [0.0, 0.03, 0.045]  ## size of the star over the head, by rank
const STAR := Color(1.0, 0.85, 0.4)
const CHEER := 1.6  ## seconds a promoted warrior is cheered

var raiders: Raiders  ## null where there are no Inkcaps
var _view: PlanetView
var _crowd: Crowd
var _folk: Folk
var _effects: Effects
var _clock := 0.0
var _delta := 0.0
var _eye := Vector3.ZERO
var _mourned := -1  ## the last one who fell on the way and was shown
var _raised := {}  ## post id -> the promotion seen last


func _init(view: PlanetView, crowd: Crowd, folk: Folk, effects: Effects) -> void:
	_view = view
	_crowd = crowd
	_folk = folk
	_effects = effects


func show(part: float, delta: float, eye: Vector3) -> void:
	var garrison := _view.eco.garrison
	if garrison == null:
		return
	_clock += delta
	_delta = delta
	_eye = eye
	for w in garrison.walkers:
		_walker(garrison, w, part)
	for e in _view.level.combat.enemies:
		if e["phase"] == Combat.Phase.ATTACKING and e.get("duel", -1) >= 0 and e["target"] >= 0:
			_fighter(e)
	_mourn(_view.level.skirmish)
	for b in _view.eco.buildings:
		if b.has("raised"):
			_promoted(b)


## Whoever fell on the way goes up in a little cloud of light.
func _mourn(skirmish: Skirmish) -> void:
	if _mourned == -1:
		_mourned = skirmish.slain  # not again what a kept run brings along
	for one in skirmish.casualties:
		if one["id"] <= _mourned:
			continue
		_mourned = one["id"]
		var at: Vector3 = _ground(one["dir"]) + one["dir"] * 0.03
		_effects.dust(at, Settlement.DUST, 6, 0.02, 0.08)
		_effects.burst("spark", at, Color(0.8, 1.0, 0.9), 12, 0.022, 0.3, 1.1)
		Sfx.play("fall", 200)


## Where the Fizzer number `place` of those who came to `house` over the same
## tile (its middle is `tile`) stands: side by side, and a step back while it waits.
static func stand_by(house: Vector3, tile: Vector3, place: int, fights: bool) -> Vector3:
	@warning_ignore("integer_division")
	var turn := ((place + 1) / 2) * (FAN if place % 2 == 1 else -FAN)
	var out := (tile - house).slide(house).normalized().rotated(house, turn)
	return (house + out * (FIGHTS if fights else WAITS)).normalized()


func _ground(up: Vector3) -> Vector3:
	return up * _view.ground.height_at(up, _view.nearest_tile(up))


func _walker(garrison: Garrison, w: Dictionary, part: float) -> void:
	var up := garrison.walker_dir(w, part)
	var before := garrison.walker_dir(w, part - 0.5)
	var ahead := (up - before).slide(up)
	if ahead.length_squared() < 1e-9:
		ahead = Flora.tangent(up)
	# Who runs to help is quick on his feet, and nobody walks in another's shoes.
	var own: float = w["id"]
	var side := up.cross(ahead.normalized()) * (0.014 if w["id"] % 2 == 0 else -0.014)
	up = (up + side).normalized()
	var step := _clock * (17.0 if w["helps"] else 12.0) + own * 2.0
	var bob := absf(cos(step)) * 0.02
	var frame := Flora.stand(up, _ground(up).length() + 0.002, ahead, SIZE)
	_star(up, w["man"]["rank"])
	var foe := _view.settlement.foe_at(w.get("foe", -1))
	if foe != Vector3.ZERO:
		_strike(up, foe, w["id"])
		return
	_folk.put(frame * Transform3D(Basis(Vector3.BACK, sin(step) * 0.05), Vector3(0, bob, 0)), "guard", own,
			-sin(step) * 0.6, sin(step) * 0.6, step)


## The warrior who has taken on Fizzer `e`, between it and the house.
func _fighter(e: Dictionary) -> void:
	var foe := raiders.foe_at(e["id"]) if e.has("ink") else _view.settlement.foe_at(e["id"])
	if foe == Vector3.ZERO:
		return
	var house := _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"])
	var up := (foe + (house - foe).slide(foe).normalized() * AHEAD).normalized()
	_star(up, e["duel"])
	_strike(up, foe, e["id"])


## A warrior at `up` strikes at the Fizzer at `foe`, each with the beat of his own `id`.
func _strike(up: Vector3, foe: Vector3, id: int) -> void:
	var k := fposmod(_clock / Warfront.BLOW + id * 0.27, 1.0)
	var push := Garde.blow(k)
	var at := _ground(up)
	var frame := Flora.stand(up, at.length() + 0.002, (foe - up).slide(up), SIZE)
	var lean := Transform3D(Basis(Vector3.RIGHT, push * 0.5), Vector3(0, maxf(0.0, push) * 0.1, push * 0.3))
	var arm := -2.9 if push < 0.0 else lerpf(-2.9, -0.7, clampf(push / 0.55, 0.0, 1.0))
	_folk.put(frame * lean, "guard", id, -1.3, arm)
	if k < Warfront.HIT or k - _delta / Warfront.BLOW >= Warfront.HIT:
		return
	var contact := _ground(foe.slerp(up, 0.4)) + up * 0.035
	_effects.flash(contact, Warfront.STAR, 0.12, 0.16)
	_effects.burst("spark", contact, Warfront.STAR, 6, 0.02, 0.28, 0.3)
	Sfx.play("bite", 180)


func _star(up: Vector3, rank: int) -> void:
	if rank > 0:
		_crowd.halo(_ground(up) + up * 0.09, STAR, RANK_LIGHT[rank], 1.0, _eye)


## Sparks over a post whose warrior has just got his star.
func _promoted(b: Dictionary) -> void:
	if _raised.get(b["id"], -INF) == b["raised"]:
		return
	_raised[b["id"]] = b["raised"]
	if _view.eco.time - b["raised"] > CHEER:
		return
	var up := _view.eco.sites.spot(b["tile"])
	_effects.burst("spark", _ground(up) + up * 0.16, STAR, 14, 0.025, 0.3, 0.8)
	Sfx.play("forge", 400)
