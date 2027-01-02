class_name Bouts
extends RefCounted
## Warriors on their way between ship and posts, and those who have stepped out
## to fight a Fizzer man against man. Drawn into the crowd of Warfront.

const FAN := 0.5  ## radians between two Fizzers at the same side of a house
const FIGHTS := 0.165  ## how far from the middle of the house a Fizzer stands that fights
const WAITS := 0.205  ## and one that waits its turn
const AHEAD := 0.053  ## how far in front of its Fizzer a warrior stands
const SIZE := Settlement.FOLK * 1.15
const RANK_LIGHT := [0.0, 0.03, 0.045]  ## size of the star over the head, by rank
const STAR := Color(1.0, 0.85, 0.4)
const STEEL := Color(0.75, 0.9, 1.0)  ## sparks from a shield, and the streak behind a sword
const BAR := 0.066  ## how high the strength hangs over a warrior
const CHEER := 1.6  ## seconds a promoted warrior is cheered

var raiders: Raiders  ## null where there are no Inkcaps
var _view: PlanetView
var _crowd: Crowd
var _folk: Folk
var _effects: Effects
var _fallen: Fallen
var _clock := 0.0
var _delta := 0.0
var _eye := Vector3.ZERO
var _screen := Basis.IDENTITY
var _mourned := -1  ## the last one who fell on the way and was shown
var _lost := -1  ## and the last at the walls
var _stood := {}  ## Fizzer id -> where the warrior who fights it was drawn last
var _raised := {}  ## post id -> the promotion seen last


func _init(view: PlanetView, crowd: Crowd, folk: Folk, effects: Effects, fallen: Fallen) -> void:
	_view = view
	_crowd = crowd
	_folk = folk
	_effects = effects
	_fallen = fallen


## After the player was away, see Warfront.
func catch_up() -> void:
	_mourned = -1
	_lost = -1
	_stood.clear()


## Call before anybody strikes in this picture.
func begin(clock: float, delta: float, eye: Vector3, screen: Basis) -> void:
	_clock = clock
	_delta = delta
	_eye = eye
	_screen = screen


func show(part: float) -> void:
	_mourn(_view.level.skirmish)
	var garrison := _view.eco.garrison
	if garrison == null:
		return
	_mourn_at_walls(garrison)
	_stood.clear()
	for w in garrison.walkers:
		_walker(garrison, w, part)
	for e in _view.level.combat.enemies:
		if e["phase"] == Combat.Phase.ATTACKING and e.get("duel", -1) >= 0 and e["target"] >= 0:
			_fighter(e)
	for b in _view.eco.buildings:
		if b.has("raised"):
			_promoted(b)


## Whoever fell on the way, warrior or worker.
func _mourn(skirmish: Skirmish) -> void:
	if _mourned == -1:
		_mourned = skirmish.slain  # not again what a kept run brings along
	for one in skirmish.casualties:
		if one["id"] <= _mourned:
			continue
		_mourned = one["id"]
		var kind: String = one.get("kind", "")
		if kind == "":
			continue  # out of a squad, which Warfront draws
		var up: Vector3 = one["dir"]
		var ahead := (one["from"] as Vector3 - up).slide(up)
		if ahead.length_squared() < 1e-9:
			ahead = Flora.tangent(up)
		var warrior := kind in Warfront.JOB
		_fallen.folk(Flora.stand(up, _ground(up).length() + 0.002, ahead, SIZE if warrior else Settlement.FOLK),
				Warfront.JOB.get(kind, kind), one["id"], "", _view.level.natives and not warrior)


func _mourn_at_walls(garrison: Garrison) -> void:
	if _lost == -1:
		_lost = garrison.slain
	for one in garrison.casualties:
		if one["id"] <= _lost:
			continue
		_lost = one["id"]
		if _stood.has(one["foe"]):
			_fallen.folk(_stood[one["foe"]], "guard", one["id"], "", false, true)


## Where the Fizzer number `place` of those who came to `house` over the same
## tile (its middle is `tile`) stands: side by side, and a step back while it waits.
static func stand_by(house: Vector3, tile: Vector3, place: int, fights: bool) -> Vector3:
	@warning_ignore("integer_division")
	var turn := ((place + 1) / 2) * (FAN if place % 2 == 1 else -FAN)
	var out := (tile - house).slide(house).normalized().rotated(house, turn)
	return (house + out * (FIGHTS if fights else WAITS)).normalized()


func _ground(up: Vector3) -> Vector3:
	return up * _view.ground.height_at(up, _view.nearest_tile(up))


## Where Fizzer or Inkcap `id` is drawn, or ZERO.
func foe_at(id: int) -> Vector3:
	var at := _view.settlement.foe_at(id)
	return raiders.foe_at(id) if at == Vector3.ZERO and raiders != null else at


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
	var man: Dictionary = w["man"]
	_star(up, man["rank"])
	health(_ground(up), man["hp"] / (Garrison.HP * Garrison.RANKS[man["rank"]]))
	var foe := foe_at(w.get("foe", -1))
	if foe != Vector3.ZERO:
		strike(up, foe, "guard", w["foe"])
		return
	var step := _clock * (17.0 if w["helps"] else 12.0) + own * 2.0
	var bob := absf(cos(step)) * 0.02
	var frame := Flora.stand(up, _ground(up).length() + 0.002, ahead, SIZE)
	_folk.put(frame * Transform3D(Basis(Vector3.BACK, sin(step) * 0.05), Vector3(0, bob, 0)), "guard", own,
			-sin(step) * 0.6, sin(step) * 0.6, step)


## The strength left to a warrior who stands at `foot`.
func health(foot: Vector3, share: float) -> void:
	_crowd.health(foot + foot.normalized() * BAR, share, _screen, Palette.HEALTHY)


## The warrior who has taken on Fizzer `e`, between it and the house.
func _fighter(e: Dictionary) -> void:
	var foe := foe_at(e["id"])
	if foe == Vector3.ZERO:
		return
	var house := _view.eco.sites.spot(_view.eco.buildings[e["target"]]["tile"])
	var up := (foe + (house - foe).slide(foe).normalized() * AHEAD).normalized()
	_star(up, e["duel"])
	var frame := strike(up, foe, "guard", e["id"])
	health(frame.origin, e.get("rival", 1.0))
	_stood[e["id"]] = frame


## A warrior at `up` and his foe at `foe` exchange blows in fight number `id`.
## Returns where he stands.
func strike(up: Vector3, foe: Vector3, job: String, id: int, big := 1.0) -> Transform3D:
	var ground := _ground(up)
	var frame := Flora.stand(up, ground.length() + 0.002, (foe - up).slide(up), SIZE)
	var now := Moves.turn(_clock, id)
	var held: Array = Garde.ARMS.get(job, [])
	var ways: Array = Moves.WARRIOR if "blade" in held else Moves.SLAM
	_folk.act(frame, job, id, Moves.fight(now, id, true, ways, "block" if "shield" in held else "stagger"))
	if now["ours"] and "blade" in held:
		var move := Moves.pick(ways, now["n"], id)
		if move != "bash":
			var tip := func(p: PackedFloat32Array) -> Vector3: return Folk.tip(frame, p)
			Moves.trail(_crowd, now, move, tip, STEEL, 0.02, _eye)
	if Moves.lands(now, _delta):
		_contact(frame, foe, up, now["ours"], "shield" in held, big)
	return frame


## Sparks where the blade bites, or off the shield that caught the blow.
func _contact(frame: Transform3D, foe: Vector3, up: Vector3, ours: bool, shield: bool, big: float) -> void:
	if ours:
		var contact := _ground(foe.slerp(up, 0.4)) + up * 0.033 * big
		_effects.flash(contact, Warfront.STAR, 0.13 * big, 0.16)
		_effects.burst("spark", contact, Warfront.STAR, 7, 0.02, 0.3, 0.3)
		_effects.burst("chip", contact, Paint.RAUSCHER, 4, 0.007, 0.22, 0.6)
		_effects.dust(_ground(foe), Settlement.DUST, 3, 0.014, 0.08)
		Sfx.play("bite", 180)
		return
	var caught := frame * Vector3(-0.03, 0.24, 0.3)
	_effects.burst("spark", caught, STEEL if shield else Palette.HURT, 6, 0.018, 0.24, 0.3)
	_effects.flash(caught, STEEL if shield else Palette.HURT, 0.09, 0.14)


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
