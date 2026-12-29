class_name Report
extends RefCounted
## How the village has been doing in the last two minutes of its own time: what
## was made and used of every ware, and how long every workshop was busy.

const SPAN := 10.0  ## seconds that one slot holds
const SLOTS := 12

var _slots: Array[Dictionary] = []


func _init() -> void:
	_slots.append(_blank())


static func _blank() -> Dictionary:
	return {"seconds": 0.0, "made": {}, "used": {}, "busy": {}, "open": {}}


func pass_time(seconds: float) -> void:
	if _slots[-1]["seconds"] >= SPAN:
		_slots.append(_blank())
		if _slots.size() > SLOTS:
			_slots.remove_at(0)
	_slots[-1]["seconds"] += seconds


func made(ware: int) -> void:
	_add("made", ware, 1.0)


func used(ware: int) -> void:
	_add("used", ware, 1.0)


## A workshop had `seconds` in which it could have worked, and did if `busy`.
func worked(id: int, seconds: float, busy: bool) -> void:
	_add("open", id, seconds)
	if busy:
		_add("busy", id, seconds)


func _add(what: String, key: int, amount: float) -> void:
	var into: Dictionary = _slots[-1][what]
	into[key] = into.get(key, 0.0) + amount


func seconds() -> float:
	return _sum_of(func(slot: Dictionary) -> float: return slot["seconds"])


## Wares of this kind made (or used) per minute of the player's time.
func rate(ware: int, what := "made") -> float:
	var long := seconds() / Economy.PACE
	if long <= 0.0:
		return 0.0
	return _sum_of(func(slot: Dictionary) -> float: return slot[what].get(ware, 0.0)) * 60.0 / long


## The share of the time that these buildings spent working, or -1 if none of
## them is a workshop.
func busy_share(ids: Array) -> float:
	var open := 0.0
	var busy := 0.0
	for id: int in ids:
		open += _sum_of(func(slot: Dictionary) -> float: return slot["open"].get(id, 0.0))
		busy += _sum_of(func(slot: Dictionary) -> float: return slot["busy"].get(id, 0.0))
	return busy / open if open > 0.0 else -1.0


func _sum_of(of: Callable) -> float:
	var total := 0.0
	for slot in _slots:
		total += of.call(slot)
	return total
