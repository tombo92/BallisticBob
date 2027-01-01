class_name Captain
extends RefCounted
## The captain with the banner. He goes along with one squad at a time, and
## through him the player has a say in the fight: storm (fast and hard, but
## without cover, and then they need to catch their breath) or hold (stand
## behind the shields, hit little and wait for help). Without an order they
## fight as ever. He does not fall with his squad, but it takes him a while to
## get home.
##
## Same rules as Economy: fixed tick, no randomness.

const STORM := 8.0  ## seconds
const BREATH := 22.0  ## seconds after a storm until the next one
const LIMP := 35.0  ## seconds until he is back after a lost fight
const FORCE := {"": 1.0, "storm": 1.7, "hold": 0.5}  ## how hard they hit
const HURT := {"": 1.0, "storm": 1.25, "hold": 0.4}  ## how hard they are hit
const PACE := {"": 1.0, "storm": 1.6, "hold": 0.0}
const REST := 0.12  ## hit points a second that come back while they hold far from the walls

var order := ""  ## "", "storm" or "hold"
var squad := -1  ## id of the squad he leads, or -1
var back_at := 0.0  ## when he is home again after a lost fight
var storms_at := 0.0  ## when they can storm again
var _eco: Economy
var _ends := 0.0


func _init(eco: Economy) -> void:
	_eco = eco


func is_home() -> bool:
	return squad == -1 and _eco.time >= back_at


func lead(id: int) -> void:
	squad = id
	order = ""


## His squad is beaten, or back home.
func leave(id: int, beaten: bool) -> void:
	if id != squad:
		return
	squad = -1
	order = ""
	if beaten:
		back_at = _eco.time + LIMP


## Seconds until they can storm again, 0 if they can now.
func breath() -> float:
	return maxf(0.0, storms_at - _eco.time)


## For the player; the same order again takes it back. False if it cannot be.
func command(what: String) -> bool:
	if squad == -1 or (what == "storm" and breath() > 0.0):
		return false
	if what == order:
		what = ""
	order = what
	if what == "storm":
		_ends = _eco.time + STORM
		storms_at = _ends + BREATH
	return true


## The order that squad `one` follows now.
func order_of(one: Dictionary) -> String:
	return order if one["id"] == squad else ""


func tick(squads: Array[Dictionary]) -> void:
	if order == "storm" and _eco.time >= _ends:
		order = ""
	if order != "hold":
		return
	for one in squads:
		if one["id"] == squad and not one["fighting"]:
			for u: Dictionary in one["units"]:
				var full: float = Army.HP if u["kind"] != "guard" else Garrison.HP * Garrison.RANKS[u["rank"]]
				u["hp"] = minf(full, u["hp"] + REST * Economy.TICK)


func state_hash() -> int:
	return str([order, squad, snappedf(back_at, 0.01), snappedf(storms_at, 0.01)]).hash()
