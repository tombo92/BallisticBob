class_name Shipwright
extends RefCounted
## Bob's ship is rebuilt in steps: each one takes its material from the store
## all at once, then the glimmers work on it for a while. The player starts a
## step, the simulation finishes it.

const WORK := 12.0  ## seconds of work per step

var steps: Array = []  ## ware -> count, one entry per step
var done := 0
var progress := 0.0  ## of the step that is being worked on, 0..1
var working := false
var allowed := true  ## false until the village can live, so nobody spends its last planks here

var _eco: Economy


func _init(eco: Economy, costs: Array) -> void:
	_eco = eco
	steps = costs


func is_whole() -> bool:
	return done >= steps.size()


## What the next step costs, {} once the ship is whole.
func cost() -> Dictionary:
	return {} if is_whole() else steps[done]


## Why the next step cannot start, or "" if it can.
func problem() -> String:
	if is_whole():
		return "ship whole"
	if working:
		return "ship in work"
	if not allowed:
		return "ship later"
	return "" if short().is_empty() else "ship material"


## Wares the store has too little of for the next step.
func short() -> Array:
	var need := cost()
	return need.keys().filter(func(w: int) -> bool: return _eco.stored(w) < need[w])


func start() -> String:
	var why := problem()
	if why == "":
		var need := cost()
		for w in need:
			_eco.capsule()["stock"][w] -= need[w]
		working = true
	return why


func tick() -> void:
	if not working:
		return
	progress += Economy.TICK * _eco.build_speed * _eco.vigor / WORK
	if progress >= 1.0 - 1e-6:
		progress = 0.0
		working = false
		done += 1
