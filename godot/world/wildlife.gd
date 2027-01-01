class_name Wildlife
extends RefCounted
## The animals of the mushroom woods (six-legged skitterlings, floating drifters,
## tall stilters) and the hunter who stalks them. They live only where
## mushrooms stand, and one that is hunted is gone: see sim/land.gd. This is
## only what is seen of it.

const SIZE := 1.5
const PIECES := ["skitter", "skitter_leg", "drifter", "drifter_arm", "stilter", "stilter_leg"]
## By Land.Game: where the spear hits, how big it is on the hunter's
## shoulders, and how fast it goes down once hit.
const HEART := [0.22, 0.75, 0.63]
const LOAD := [0.9, 0.95, 0.75]
const FALL := [30.0, 12.0, 18.0]
const HOVER := 0.48  ## how high a drifter floats
const SHADES := [Color(1.0, 1.0, 1.0), Color(1.0, 0.75, 0.55), Color(0.75, 0.85, 1.0)]
## Shares of one hunt: stalking out, the throw, the animal falls, the hunter
## walks up to it; the rest is the way home.
const OUT := 0.4
const THROW := 0.55
const HIT := 0.64
const PICK := 0.74
const DOOR := Vector3(0.62, 0.0, 0.8)


static func roam(village: Settlement) -> void:
	var eco := village._eco
	var hunted := {}  ## tiles whose animal a hunter is after: the hunt draws it
	for b in eco.buildings:
		if b["type"] == "hunter" and Settlement.is_working(b):
			hunted[Land.prey_of(eco, b)] = true
	for t in eco.planet.tile_count():
		if t % Land.GAME_EVERY != 0 or hunted.has(t) or not village._view.knows(t) or not Land.has_game(eco, t):
			continue
		var at := _where(village, t)
		var pose := village.home_at(at[0], at[1]) * Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)
		draw(village, pose, t, at[2])


## Where the animal of `tile` is now: [direction, heading, pace]. It grazes in
## a small round, stopping now and then.
static func _where(village: Settlement, tile: int) -> Array:
	var up: Vector3 = village._eco.planet.centers[tile]
	var side: Vector3 = Flora.tangent(up)
	var clock := village._clock + tile * 1.7
	var turn := clock * 0.35 + 0.3 * sin(clock * 0.9) + tile
	var at: Vector3 = (up + side.rotated(up, turn) * 0.045).normalized()
	var pace := clampf((0.35 + 0.27 * cos(clock * 0.9)) * 2.2, 0.0, 1.0)
	return [at, up.cross(side.rotated(up, turn)), pace]


## The animal of `tile` in `pose`, walking as fast as `pace` (0..1) and as far
## down as `fallen` (0..1), or `carried` on somebody's shoulders.
static func draw(village: Settlement, pose: Transform3D, tile: int, pace: float, fallen := 0.0,
		carried := false) -> void:
	# The kind takes turns from tile to tile, so the shade changes more slowly.
	var shade: Color = SHADES[(tile / Land.GAME_EVERY / Land.Game.size()) % SHADES.size()].darkened(0.15 * fallen)
	match Land.kind_of(tile):
		Land.Game.DRIFTER:
			_drifter(village, pose, shade, pace, tile, fallen)
		Land.Game.STILTER:
			_stilter(village, pose, shade, pace, tile, fallen, carried)
		_:
			var lying := Transform3D(Basis(Vector3.BACK, fallen * 1.9), Vector3(0, fallen * 0.12, 0))
			_skitterling(village, pose * lying, shade, pace, tile)


## Its six legs step three at a time.
static func _skitterling(village: Settlement, pose: Transform3D, shade: Color, pace: float, own: int) -> void:
	var step := village._clock * 13.0 + own
	var bob := absf(sin(step)) * 0.012 * pace
	var body := pose * Transform3D(Basis(Vector3.BACK, sin(step) * 0.05 * pace), Vector3(0, bob, 0))
	village.crowd.put("skitter", body, shade)
	for side in [-1.0, 1.0]:
		for i in 3:
			var odd: bool = (i % 2 == 0) == (side > 0.0)
			var phase: float = step + (0.0 if odd else PI)
			var swing: float = sin(phase) * 0.55 * pace
			var lift: float = maxf(0.0, cos(phase)) * 0.45 * pace
			var turn := Basis(Vector3.UP, (0.0 if side > 0.0 else PI) - swing * side) * Basis(Vector3.BACK, lift)
			var hip := Vector3(side * 0.08, 0.11, 0.09 - i * 0.09)
			village.crowd.put("skitter_leg", body * Transform3D(turn, hip), shade)


## It pumps itself along with its bell, the arms trail behind. Hit, it loses its
## gas and sinks to the ground.
static func _drifter(village: Settlement, pose: Transform3D, shade: Color, pace: float, own: int,
		fallen: float) -> void:
	var alive := 1.0 - fallen
	var beat := sin(village._clock * (1.6 + pace) + own) * alive
	var high := lerpf(HOVER + sin(village._clock * 0.8 + own * 2.0) * 0.05, 0.05, fallen)
	var tilt := Basis(Vector3.RIGHT, 0.22 * pace * alive)
	var wide := 1.0 + beat * 0.07 + fallen * 0.2
	var puff := Vector3(wide, 1.0 - beat * 0.1 - fallen * 0.55, wide)
	var body := pose * Transform3D(tilt, Vector3(0, high, 0))
	village.crowd.put("drifter", body * Transform3D(Basis.from_scale(puff), Vector3.ZERO), shade)
	for i in 5:
		var a := TAU * i / 5.0
		var sway := sin(village._clock * 2.1 + own + i * 1.3) * 0.16 * alive
		# On the ground the arms lie spread out flat.
		var hang := Basis(Vector3.UP, a) * Basis(Vector3.BACK, sway + 0.12 + fallen * 1.35)
		var root := Vector3(cos(a), 0, -sin(a)) * 0.07 + Vector3(0, -0.03 * alive, 0)
		village.crowd.put("drifter_arm", body * Transform3D(hang, root), shade)


## It strides slowly, one of its three legs at a time. Hit, its legs give
## way; carried, they hang down.
static func _stilter(village: Settlement, pose: Transform3D, shade: Color, pace: float, own: int,
		fallen: float, carried: bool) -> void:
	var step := village._clock * 5.0 + own
	var fold := 0.3 if carried else fallen * 1.25
	var sway := Basis(Vector3.BACK, sin(step) * 0.05 * pace + fallen * 0.5)
	var body := pose * Transform3D(sway, Vector3(0, absf(sin(step * 1.5)) * 0.012 * pace - fallen * 0.34, 0))
	village.crowd.put("stilter", body, shade)
	for i in 3:
		var a := TAU * i / 3.0
		var phase := step + a
		var swing := sin(phase) * 0.24 * pace
		var lift := maxf(0.0, cos(phase)) * 0.045 * pace
		var turn := Basis(Vector3.RIGHT, -swing) * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -fold)
		var hip := Vector3(sin(a) * 0.05, 0.4 + lift, cos(a) * 0.07)
		village.crowd.put("stilter_leg", body * Transform3D(turn, hip), shade)


static func hunt(village: Settlement, b: Dictionary, at: Transform3D, busy: bool) -> void:
	var eco := village._eco
	var tile := Land.prey_of(eco, b) if busy else -1
	if tile == -1:
		village._worker(at * village._spot(DOOR, PI), "hunter", b["id"], 0.0, 0.1, Folk.HANG)
		return
	var done: float = b["timer"] / Economy.TYPES["hunter"]["cycle"]
	var from: Vector3 = (at * DOOR).normalized()
	var prey := _where(village, tile)
	# Where it was when the spear left the hand: there it falls.
	var spot: Vector3 = prey[0]
	if done >= THROW:
		var up_of: Vector3 = eco.planet.centers[tile]
		spot = look_spot(village, b, up_of)
	else:
		village.looks[b["id"]]["prey_at"] = spot
	var stand := from.slerp(spot, 0.72)
	var up := from.slerp(stand, clampf(done / OUT, 0.0, 1.0))
	if done >= PICK:
		up = spot.slerp(from, clampf((done - PICK) / (1.0 - PICK), 0.0, 1.0))
	elif done >= HIT:
		up = stand.slerp(spot, (done - HIT) / (PICK - HIT))
	var walking := done < OUT or done >= HIT
	var there := village.home_at(up, from - spot if done >= PICK else spot - from)
	var step := village._clock * 9.0
	var waddle := Basis(Vector3.BACK, sin(step) * 0.2) if walking else Basis.IDENTITY
	var pose := there * Transform3D(waddle, Vector3(0, absf(sin(step)) * 0.04 if walking else 0.0, 0))
	var aim := clampf((done - OUT) / (THROW - OUT), 0.0, 1.0)
	var arms := -2.2 if done >= PICK else (-0.4 - aim * 2.0 if not walking and done < THROW else Folk.HANG)
	village._worker(pose, "hunter", b["id"], 0.0, 0.0 if walking else 0.2, arms)
	_prey(village, b, spot, prey, from, pose, tile, done)
	# The spear is drawn back, flies, and stays in until it is picked up.
	if done < THROW - 0.05:
		var hand := Transform3D(Basis(Vector3.RIGHT, 1.4), Vector3(0.14, 0.42, -0.12 - aim * 0.1))
		village.crowd.put("spear", pose * hand)
	elif done < PICK:
		var flight := clampf((done - THROW + 0.05) / (HIT - THROW + 0.05), 0.0, 1.0)
		var start := village.home_at(stand, spot - from) * Vector3(0.1, 0.45, 0.1)
		var high := lerpf(HEART[Land.kind_of(tile)], 0.18, _fallen(tile, done))
		var goal := village.home_at(spot, spot - from) * Vector3(0.0, high, 0.0)
		var tip := start.lerp(goal, flight) + spot * sin(flight * PI) * 0.03
		var way := (goal - start + spot * (0.5 - flight) * 0.06).normalized()
		var side := way.cross(spot).normalized()
		var basis := Basis(side, way, side.cross(way)) * Basis.from_scale(Vector3.ONE * Settlement.U)
		village.crowd.put("spear", Transform3D(basis, tip - way * 0.5 * Settlement.U))


## The spot the hunter of `b` threw at.
static func look_spot(village: Settlement, b: Dictionary, fallback: Vector3) -> Vector3:
	return village.looks[b["id"]].get("prey_at", fallback)


## How far the animal of `tile` is down, 0..1, when its hunt is `done`.
static func _fallen(tile: int, done: float) -> float:
	return clampf((done - HIT) * FALL[Land.kind_of(tile)], 0.0, 1.0)


## The animal of the hunt: grazing, then hit and down, then carried.
static func _prey(village: Settlement, b: Dictionary, spot: Vector3, prey: Array, from: Vector3,
		hunter: Transform3D, tile: int, done: float) -> void:
	if done >= PICK:
		var load_size: float = LOAD[Land.kind_of(tile)]
		# A long one lies across the shoulders.
		var turn := Basis(Vector3.UP, PI / 2.0 if Land.kind_of(tile) == Land.Game.STILTER else 0.0)
		var on_top := Transform3D(turn.scaled(Vector3.ONE * load_size), Vector3(0, 0.66, 0.02))
		draw(village, hunter * on_top, tile, 0.0, 1.0, true)
		return
	var size := Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)
	var heading: Vector3 = prey[1] if done < THROW else spot - from
	draw(village, village.home_at(spot, heading) * size, tile, prey[2] if done < THROW else 0.0, _fallen(tile, done))
	if done < HIT:
		return
	if village._struck(village.looks[b["id"]], 1.0 if done < HIT + 0.02 else 0.0, true):
		village.hear("fall")
		village.effects.dust(spot * village._view.ground.height_at(spot, village._view.nearest_tile(spot)),
				Settlement.DUST, 7, 0.018, 0.08)
