class_name Pranks
extends RefCounted
## What bored Glimmers do together, in a ring round a free spot (see
## world/idlers.gd). They keep a straight face while they do it. For looks only
## and worked out from the seconds since it began.
##
## Measures are those of a figure: one is 0.45 high up to the cap. The ring
## lies in the plane x/z, a face of 0 looks along +z.

## Seconds each of them takes, from the seats and back to the seats.
const LASTS := {
	"tower": 12.0, "dominoes": 10.0, "ball": 13.0, "wave": 9.0, "hide": 13.0, "cart": 13.0, "planks": 15.0,
	"curling": 9.0,
}
const LEAST := {"tower": 3, "dominoes": 4, "ball": 3, "wave": 4, "hide": 3, "cart": 2, "planks": 2, "curling": 2}
const STAR := {"planks": "builder", "curling": "cleaner"}  ## who has to be there and comes first

const BORED := ["sit", "lie", "yawn", "kick", "nod", "gaze"]
const TURN := 11.0  ## seconds somebody spends on one way of being bored

const DUCK := -0.3  ## so deep only the cap shows: a mushroom like any other
const STOREY := 0.43  ## from one pair of soles to the next in a tower
const TOP := 4  ## most in a tower
const FALL := 8.2  ## when the tower comes down
const TIP := 2.6  ## when the first domino falls
const THROW := 0.85  ## seconds the puffball is in the air
const THROWS := 11
const LAPS := 3.0
const SPILL := 8.0  ## when the cart stops and its passenger does not
const PLANKS := 7
const SNEEZE := 10.6


## How somebody stands: {at, face, tilt, left, right, step}.
static func stand(at: Vector3, face: float, tilt := Transform3D.IDENTITY, left := Folk.HANG, right := Folk.HANG,
		step := 0.0) -> Dictionary:
	return {"at": at, "face": face, "tilt": tilt, "left": left, "right": right, "step": step}


## The place in the ring at angle `a`, looking at the middle.
static func seat(a: float, r: float) -> Dictionary:
	return stand(_on_ring(a, r), a + PI)


## Whoever sits at `seats[i]` in the prank `kind`, `s` seconds after it began.
static func act(kind: String, s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var out := seat(seats[i], r)
	match kind:
		"tower":
			out = _tower(s, i, seats, r, clock)
		"dominoes":
			out = _dominoes(s, i, seats, r, clock)
		"ball":
			out = _ball(s, i, seats, r)
		"wave":
			out = _wave(s, i, seats, r)
		"hide":
			out = _hide(s, i, seats, r, clock)
		"cart":
			out = _cart(s, i, seats, r, clock)
		"planks":
			out = _planks(s, i, seats, r, clock)
		"curling":
			out = _curling(s, i, seats, r, clock)
	return out


## The things they use: [kind of the crowd, at, turn of it].
static func props(kind: String, s: float, seats: Array, r: float) -> Array:
	var out := []
	match kind:
		"ball":
			if s > 0.6 and s < _burst_at():
				out.append(["puffball", ball_at(s, seats, r), Basis(Vector3(0.6, 0, 0.8), s * 3.0)])
		"cart":
			var size := _there(s, LASTS["cart"])
			if size > 0.0:
				var a := _lap(s, seats)
				var tip := 0.5 * smoothstep(SPILL - 0.1, SPILL + 0.1, s) * (1.0 - smoothstep(9.0, 9.5, s))
				var turn := Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.RIGHT, tip)
				out.append(["handcart", _cart_at(a, r), turn * Basis.from_scale(Vector3.ONE * size * 1.25)])
		"planks":
			for k in PLANKS:
				var since := s - _laid(k)
				if since > 0.0:
					out.append(["board", _plank_at(k, s), _plank_turn(k, s)
						* Basis.from_scale(Vector3.ONE * minf(1.0, since * 5.0) * _there(s, LASTS["planks"]))])
	return out


## What can be heard and seen flying: [second, what, where].
static func events(kind: String, seats: Array, r: float) -> Array:
	var out := []
	match kind:
		"tower":
			out = [[FALL + 0.55, "crash", Vector3.ZERO]]
		"dominoes":
			out = [[TIP + 0.28 * seats.size() + 0.4, "crash", Vector3.ZERO]]
		"ball":
			out = [[_burst_at(), "spores", ball_at(_burst_at(), seats, r)]]
		"cart":
			out = [[SPILL, "crash", _cart_at(_lap(SPILL, seats), r)]]
		"planks":
			out = [[SNEEZE, "sneeze", _on_ring(seats[1], r * 0.8) + Vector3(0, 0.33, 0)],
				[SNEEZE + 0.5, "crash", Vector3.ZERO]]
		"hide":
			out = [[9.0, "dust", _on_ring(seats[0], r + 0.4)]]
	return out


## Nothing to do and nobody to do it with. `s` runs from 0 to TURN.
static func bored(kind: String, s: float, clock: float) -> Dictionary:
	var held := smoothstep(0.0, 0.7, s) * (1.0 - smoothstep(TURN - 0.7, TURN, s))
	var breath := sin(clock * 1.9) * 0.03
	var out := stand(Vector3.ZERO, 0.0)
	match kind:
		"sit":
			out["at"].y = -0.11 * held
			out["tilt"] = _lean((-0.16 + breath) * held)
			out["left"] = Folk.HANG + 0.75 * held
			out["right"] = out["left"]
		"lie":
			# On the back, arms under the cap.
			out["tilt"] = _lean(-1.45 * held, 0.1 * held)
			out["left"] = -2.5 * held
			out["right"] = -2.5 * held
			out["step"] = sin(clock * 1.1) * 0.5 * held
		"yawn":
			var wide := smoothstep(2.0, 4.0, s) * (1.0 - smoothstep(5.5, 6.2, s))
			out["tilt"] = _lean(-0.35 * wide)
			out["left"] = -2.7 * wide + Folk.HANG
			out["right"] = -2.5 * wide + Folk.HANG
		"kick":
			# One foot goes at a pebble that is not there.
			out["tilt"] = _lean(0.14 * held)
			out["step"] = maxf(0.0, sin(clock * 3.2)) * 1.3 * held
		"nod":
			# Falls asleep on its feet, tips over, and is wide awake again.
			var k := fposmod(s, 3.6) / 3.6
			out["tilt"] = _lean((0.75 * smoothstep(0.1, 0.85, k) - 0.95 * smoothstep(0.86, 0.9, k)
				+ 0.2 * smoothstep(0.92, 1.0, k)) * held)
		"gaze":
			out["tilt"] = _lean(-0.3 * held)
			out["face"] = sin(clock * 0.7) * 0.9 * held
			out["right"] = Folk.HANG - 2.1 * held  # a hand over the eyes
	return out


## Just a mushroom. Nobody here.
static func duck(clock: float) -> Dictionary:
	return stand(Vector3(0, DUCK, 0), 0.0, _lean(sin(clock * 17.0) * 0.02))


static func ball_at(s: float, seats: Array, r: float) -> Vector3:
	var k := maxf(0.0, (s - 1.4) / THROW)
	var from := _on_ring(seats[_holder(floori(k), seats.size())], r * 0.94)
	var to := _on_ring(seats[_holder(floori(k) + 1, seats.size())], r * 0.94)
	var into := k - floorf(k)
	return from.lerp(to, into) + Vector3(0, 0.56 + sin(into * PI) * 0.8, 0)


static func _tower(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var high := mini(TOP, seats.size())
	var at := _on_ring(seats[i], r)
	if i >= high:
		# Looks up at them, and away when it is over.
		var up := smoothstep(2.0, 5.0, s) * (1.0 - smoothstep(FALL, FALL + 0.3, s))
		return stand(at, seats[i] + PI, _lean(-0.3 * up))
	var up_at := 1.6 + 1.1 * i
	var climb := clampf((s - up_at) / 0.7, 0.0, 1.0)
	var near := Vector3.ZERO if i == 0 else at.normalized() * 0.3
	if s < up_at:
		return _walk(at, near, s / 1.4, seats[i] + PI, clock)
	# The higher, the further it swings.
	var sway := sin(clock * 2.3) * smoothstep(3.0, FALL, s) * 0.13
	var top := Vector3(sway * i * i * 0.35, STOREY * i, 0)
	if s < FALL:
		var on := near.lerp(top, climb) + Vector3(0, sin(climb * PI) * 0.2, 0)
		var arms := -1.5 * climb if i == high - 1 else Folk.HANG
		return stand(on, 0.0, Transform3D(Basis(Vector3.BACK, -sway * i), Vector3.ZERO), arms, arms)
	var away := _on_ring(seats[i], 0.28 + 0.14 * i) if i > 0 else Vector3.ZERO
	return _tumble(s - FALL - 0.1 * (high - i), top, away, at, seats[i], clock, LASTS["tower"] - s)


## In the air, on the back, up again and home.
static func _tumble(s: float, from: Vector3, to: Vector3, home: Vector3, a: float, clock: float,
		left: float) -> Dictionary:
	var k := clampf(s / 0.5, 0.0, 1.0)
	if left < 1.1:
		return _walk(to, home, 1.0 - left / 1.1, a + PI, clock)
	var down := smoothstep(0.0, 1.0, k) * smoothstep(1.1, 1.6, left)
	var at := from.lerp(to, k)
	at.y = from.y * (1.0 - k * k)
	var arms := -2.6 * down
	return stand(at, a + PI, _lean(-1.5 * down, 0.1 * down), arms, arms)


static func _dominoes(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var n := seats.size()
	var at := _on_ring(seats[i], r)
	var row := Vector3((i - (n - 1) / 2.0) * 0.3, 0, 0)
	if s < 1.6:
		return _walk(at, row, s / 1.3, PI / 2.0, clock)
	var back := LASTS["dominoes"] - 1.4
	if s > back:
		return _walk(row, at, (s - back) / 1.2, seats[i] + PI, clock)
	# The first one nods off; the last one sees it coming and cannot help it.
	var k := clampf((s - TIP - 0.28 * i) / 0.45, 0.0, 1.0)
	var up := smoothstep(6.4 + 0.15 * i, 7.0 + 0.15 * i, s)
	var fallen := k * k * (1.0 - up)
	var arms := Folk.HANG - 1.5 * float(i == n - 1) * smoothstep(TIP, TIP + 0.5, s) * (1.0 - up)
	return stand(row, PI / 2.0, _lean(1.38 * fallen, 0.06 * fallen), arms, arms)


static func _holder(k: int, n: int) -> int:
	return k * (2 if n % 2 == 1 else 1) % n


static func _burst_at() -> float:
	return 1.4 + THROWS * THROW


static func _ball(s: float, i: int, seats: Array, r: float) -> Dictionary:
	var out := seat(seats[i], r)
	var n := seats.size()
	if s > _burst_at():
		if i == _holder(THROWS, n):  # right on the cap
			var sat := smoothstep(0.0, 0.25, s - _burst_at()) * (1.0 - smoothstep(0.9, 1.5, s - _burst_at()))
			out["tilt"] = _lean(-0.6 * sat)
			out["at"].y = -0.12 * sat
		return out
	var k := (s - 1.4) / THROW
	var next := maxi(0, roundi(k))
	if i == _holder(next, n) and s > 0.6:
		var hit := clampf(1.0 - absf(k - next) * 3.2, 0.0, 1.0)
		out["at"].y = 0.07 * hit
		out["left"] = -2.9 * hit
		out["right"] = -2.9 * hit
	return out


## Round and round, faster each time. One of them never gets it right.
static func _wave(s: float, i: int, seats: Array, r: float) -> Dictionary:
	var out := seat(seats[i], r)
	var run := clampf(s - 0.8, 0.0, 7.4)
	var round := run * 0.25 + run * run * 0.03
	var late := 0.5 if i == seats.size() - 1 else 0.0
	var k := fposmod(round - seats[i] / TAU - late, 1.0)
	var up := clampf(2.0 - absf(k - 0.2) / 0.1, 0.0, 1.0)
	up *= smoothstep(0.0, 0.3, run) * (1.0 - smoothstep(7.0, 7.4, run))
	out["at"].y = 0.22 * up
	out["left"] = lerpf(Folk.HANG, -3.0, up)
	out["right"] = out["left"]
	return out


## Hide and seek among mushrooms: pull in the robe, and who would know?
static func _hide(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var a: float = seats[i]
	var out := seat(a, r)
	var track: float = seats[0] + TAU * smoothstep(2.6, 8.8, s)  # where the one who seeks has got to
	if i == 0:
		if s < 2.0:  # counts, hands before the eyes
			out["face"] = a
			out["left"] = -2.3 * smoothstep(0.0, 0.4, s)
			out["right"] = out["left"]
		elif s < 9.0:
			var out_there := _on_ring(track, r + 0.4 * smoothstep(2.0, 2.6, s))
			var look: float = track + PI / 2.0 + sin(clock * 2.6) * 0.9
			return stand(out_there, look, _lean(0.2), Folk.HANG, -2.1, clock * 6.0)
		elif s < 11.6:
			var flat := smoothstep(9.0, 9.35, s) * (1.0 - smoothstep(10.8, 11.5, s))
			return stand(_on_ring(a, r + 0.4), a + PI, _lean(-1.5 * flat, 0.1 * flat), -2.6 * flat, -2.6 * flat)
		else:
			return _walk(_on_ring(a, r + 0.4), out["at"], (s - 11.6) / 1.1, a + PI, clock)
		return out
	var down := smoothstep(0.6, 1.6, s) * (1.0 - smoothstep(8.9, 9.1, s))
	# A look round as soon as he is past.
	var past := wrapf(track - a, 0.0, TAU)
	var peek := smoothstep(0.7, 1.0, past) * (1.0 - smoothstep(1.7, 2.0, past)) * float(s > 2.6 and s < 8.5)
	out["at"].y = DUCK * (down - 0.55 * peek)
	var glad := smoothstep(8.9, 9.1, s) * (1.0 - smoothstep(10.2, 10.8, s))
	out["at"].y += 0.1 * glad * absf(sin(clock * 7.0 + i))
	out["left"] = lerpf(Folk.HANG, -2.9, glad)
	out["right"] = out["left"]
	return out


static func _lap(s: float, seats: Array) -> float:
	var k := clampf((s - 2.0) / (SPILL - 2.0), 0.0, 1.0)
	return seats[0] + TAU * LAPS * k * k


static func _cart_at(a: float, r: float) -> Vector3:
	return _on_ring(a + 0.45 / (r + 0.45), r + 0.45)


## One pushes, one sits in the cart, the others have seen worse.
static func _cart(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var home := seat(seats[i], r)
	var a := _lap(s, seats)
	var behind := _on_ring(a, r + 0.45)
	if i > 1:
		var past := wrapf(a - seats[i] + PI, -PI, PI)
		home["face"] += clampf(past, -1.0, 1.0) * float(s > 2.0 and s < SPILL)
		return home
	if i == 0:
		if s < 2.0:
			return _walk(home["at"], behind, s / 1.4, seats[0] + PI / 2.0, clock)
		if s > 10.5:
			return _walk(behind, home["at"], (s - 10.5) / 1.4, home["face"], clock)
		var busy := float(s < SPILL)
		return stand(behind, a + PI / 2.0, _lean(0.3 * busy), Settlement.PUSH * busy, Settlement.PUSH * busy,
				(a - seats[0]) * 9.0)
	return _passenger(s, a, home, r, clock)


static func _passenger(s: float, a: float, home: Dictionary, r: float, clock: float) -> Dictionary:
	var tray := _cart_at(a, r) + Vector3(0, 0.13, 0)
	if s < 2.0:
		return _walk(home["at"], tray, s / 1.8, a + PI / 2.0, clock)
	if s < SPILL:
		return stand(tray, a + PI / 2.0, _lean(-0.2), -2.7, -2.7)
	var ahead := Vector3(sin(a + PI / 2.0), 0, cos(a + PI / 2.0))
	var lands := _cart_at(a, r) + ahead * 0.65
	if s > 10.5:
		return _walk(lands, home["at"], (s - 10.5) / 1.8, home["face"], clock)
	var fly := clampf((s - SPILL) / 0.5, 0.0, 1.0)
	var at := tray.lerp(lands, fly) + Vector3(0, sin(fly * PI) * 0.35, 0)
	var flat := fly * (1.0 - smoothstep(9.7, 10.4, s))
	return stand(at, a + PI / 2.0, _lean(1.45 * flat, 0.07 * flat), -2.9 * flat, -2.9 * flat)


static func _laid(k: int) -> float:
	return 1.9 + 1.05 * k


static func _plank_at(k: int, s: float) -> Vector3:
	var pile := Vector3(0, 0.04 + k * 0.085, 0)
	var fall := clampf((s - SNEEZE - 0.15 - 0.03 * (PLANKS - k)) / 0.4, 0.0, 1.0)
	var out := _on_ring(k * 2.4, 0.1 + 0.05 * k)
	return Vector3(out.x * fall, lerpf(pile.y, 0.03, fall * fall), out.z * fall)


static func _plank_turn(k: int, s: float) -> Basis:
	var fall := clampf((s - SNEEZE - 0.15 - 0.03 * (PLANKS - k)) / 0.4, 0.0, 1.0)
	var shaky := sin(s * 5.0) * 0.006 * k * float(s < SNEEZE)
	return Basis(Vector3.UP, k * PI / 2.0 + 0.1 * sin(k * 5.0) + fall * (k - 3)) * Basis(Vector3.BACK, shaky)


## A builder without a house builds all the same. Then somebody has to sneeze.
static func _planks(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var home := seat(seats[i], r)
	var work := _on_ring(seats[0], 0.36)
	if i == 0:
		if s < 1.7:
			return _walk(home["at"], work, s / 1.3, home["face"], clock)
		if s > 13.4:
			return _walk(work, home["at"], (s - 13.4) / 1.4, home["face"], clock)
		var k := clampf((s - 1.5) / 1.05, 0.0, PLANKS)
		var lays := absf(sin((k - floorf(k)) * PI)) * float(k < PLANKS)
		var sad := smoothstep(SNEEZE + 0.6, SNEEZE + 1.2, s) * (1.0 - smoothstep(12.9, 13.3, s))
		var arms := Folk.HANG - lays * (0.9 + 0.17 * k)
		return stand(work, home["face"], _lean(0.15 * lays + 0.45 * sad), arms, arms)
	if i == 1:
		# Steps nearer to have a look, draws breath for a long time ...
		var near := smoothstep(8.0, 9.0, s) * (1.0 - smoothstep(12.5, 13.5, s))
		var breath := smoothstep(9.0, SNEEZE - 0.05, s)
		var out := smoothstep(SNEEZE - 0.05, SNEEZE + 0.03, s)
		home["at"] *= 1.0 - 0.2 * near
		home["tilt"] = _lean(-0.45 * breath + 1.2 * out - 0.75 * smoothstep(SNEEZE + 0.3, SNEEZE + 1.0, s))
	return home


## One is the stone, the cleaner sweeps the way for it.
static func _curling(s: float, i: int, seats: Array, r: float, clock: float) -> Dictionary:
	var home := seat(seats[i], r)
	var k := clampf((s - 2.0) / 4.5, 0.0, 1.0)
	var x := lerpf(-1.25, 0.75, 1.0 - (1.0 - k) * (1.0 - k))
	if i > 1:
		home["face"] = atan2(x - home["at"].x, -home["at"].z) if s > 1.0 and s < 7.0 else home["face"]
		return home
	var start := Vector3(-1.25 + 0.42 * (1 - i), 0, 0)
	var goal := Vector3(0.75 + 0.42 * (1 - i), 0, 0)
	if s < 1.7:
		return _walk(home["at"], start, s / 1.5, PI / 2.0, clock)
	if s > 7.5:
		return _walk(goal, home["at"], (s - 7.5) / 1.4, home["face"], clock)
	if i == 0:
		var busy := float(k > 0.0 and k < 1.0)
		var sweep := sin(clock * 16.0) * busy
		return stand(Vector3(x + 0.42, 0, 0), -PI / 2.0 + sweep * 0.25, _lean(0.4 * busy), -0.9 * busy, -0.9 * busy,
				clock * 9.0 * busy)
	var flat := smoothstep(1.7, 2.1, s) * (1.0 - smoothstep(6.9, 7.4, s))
	var spin := (1.0 - (1.0 - k) * (1.0 - k)) * TAU * 2.0
	var turned := Transform3D(Basis(Vector3.RIGHT, 1.5 * flat), Vector3(0, 0.08 * flat, -0.22 * flat))
	return stand(Vector3(x, 0, 0), PI / 2.0 + spin, turned, -2.9 * flat, -2.9 * flat)


static func _on_ring(a: float, r: float) -> Vector3:
	return Vector3(sin(a) * r, 0, cos(a) * r)


## Tips over the toes (or the heels, if less than 0) and lies `lift` above the ground.
static func _lean(angle: float, lift := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, angle), Vector3(0, lift, 0))


## From `a` to `b` while `k` runs from 0 to 1, then it turns to `face`.
static func _walk(a: Vector3, b: Vector3, k: float, face: float, clock: float) -> Dictionary:
	k = clampf(k, 0.0, 1.0)
	if k >= 1.0 or a.is_equal_approx(b):
		return stand(b, face)
	var step := clock * 9.0
	var swing := sin(step) * 0.5
	return stand(a.lerp(b, k), atan2(b.x - a.x, b.z - a.z), _lean(0.08), -swing, swing, step)


## Grows at the start, shrinks at the end.
static func _there(s: float, long: float) -> float:
	return smoothstep(0.2, 0.8, s) * (1.0 - smoothstep(long - 0.9, long - 0.2, s))


static func mesh(name: String) -> ArrayMesh:
	var s := Sculpt.new()
	match name:
		"puffball":
			s.use(Paint.WOOD_PALE.lightened(0.35), 0.15).ball(Vector3.ZERO, Vector3.ONE * 0.085, Vector3.ZERO, 12)
			for i in 9:
				var y := 1.0 - 2.0 * (i + 0.5) / 9.0
				var out := Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
				s.use(Paint.WOOD).ball(out * 0.08, Vector3.ONE * 0.016, Vector3.ZERO, 5)
		"board":
			s.use(Paint.WOOD_PALE).box(Vector3.ZERO, Vector3(0.42, 0.075, 0.13), Vector3.ZERO, 0.012)
		"broom":
			# Held in the right hand: the stick runs down and ahead.
			s.use(Paint.WOOD).rod(Vector3(0, 0.16, 0), Vector3(0, -0.24, 0), 0.011, 0.011, 6)
			s.use(Paint.WOOD_PALE).rod(Vector3(0, -0.23, 0), Vector3(0, -0.34, 0), 0.025, 0.06, 8)
	return s.done()
