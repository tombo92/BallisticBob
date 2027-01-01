class_name Endless
extends RefCounted
## The open world: no goal, only a village that may grow in peace for a while.
## Then a wave lands every few minutes, each worse than the one before, until
## Bob's ship falls. The number of the last wave that landed is the score.
##
## Only the wave after the one that has landed is listed in Combat.waves, so the
## whole state of it is what Combat keeps anyway.

const FIRST := 3  ## Fizzers in the first wave
const MORE := 2  ## and so many more in each one after it
const MOST := 36  ## more at once neither the landing place nor a phone can hold
const ARMOUR_FROM := 3  ## the first wave with armoured ones
const ARMOUR_STEP := 0.06  ## their share grows by this with every wave
const ARMOUR_MOST := 0.6
const MIGHT_FROM := 6  ## from the wave after this one they also stand and hit harder
const MIGHT := 1.12  ## by this factor with every wave, so nobody holds out for ever
const CARELESS := 5  ## the first waves that run into the best guarded side instead of the weakest
const SPREAD := 3  ## tiles round the landing place they come down on

var calm := 0.0  ## seconds on the clock until the first wave
var every := 0.0  ## and between two waves
var record := 0  ## the best wave of the runs before this one

var _combat: Combat


func _init(combat: Combat, data: Dictionary) -> void:
	_combat = combat
	_combat.scouting = true
	_combat.careless = CARELESS
	calm = float(data["calm"])
	every = float(data["every"])
	tick()


## Call before Combat.tick().
func tick() -> void:
	while _combat.waves.size() <= _combat.next_wave:
		var n := _combat.waves.size() + 1
		var at: float = calm * Economy.PACE if n == 1 else _combat.waves[-1]["at"] + every * Economy.PACE
		_combat.waves.append(wave(n).merged({"at": at}))


## What wave `n` brings, counted from 1.
static func wave(n: int) -> Dictionary:
	var count := mini(FIRST + MORE * (n - 1), MOST)
	var share := clampf(ARMOUR_STEP * (n - ARMOUR_FROM + 1), 0.0, ARMOUR_MOST)
	return {"count": count, "heavy": ceili(count * share), "might": pow(MIGHT, maxi(0, n - MIGHT_FROM)),
		"spread": SPREAD}


## One line on how it goes.
func summary() -> String:
	if reached() == 0:
		return Lang.t("Build in peace: no wave has landed yet")
	return Lang.t("Waves beaten: %d of %d") % [_combat.waves_beaten(), reached()]


## The wave that landed last, 0 while it is still quiet.
func reached() -> int:
	return _combat.next_wave
