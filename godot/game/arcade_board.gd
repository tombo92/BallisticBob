class_name ArcadeBoard
extends RefCounted
## The leaderboard of the arcade that serves the game: the last wave of a run in
## the open world. Only on the web, through page/board.js. Without it the game
## keeps the best wave for itself (Progress.best_wave).

const SAVED := [200, 201]
const GUEST := 401

static var _calls: Array[JavaScriptObject] = []  # must outlive their requests


static func _page() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("BobBoard") if OS.has_feature("web") else null


static func is_there() -> bool:
	return _page() != null


## `done` gets "saved", "guest" (nobody is logged in) or "failed".
static func send(wave: int, done: Callable) -> void:
	var page := _page()
	if page == null:
		done.call("failed")
		return
	page.send(wave, _keep(func(args: Array) -> void: done.call(meaning(int(args[0])))))


static func meaning(status: int) -> String:
	return "saved" if status in SAVED else "guest" if status == GUEST else "failed"


## `done` gets the best players as [{name, wave}], or null if they did not come.
static func top(done: Callable) -> void:
	var page := _page()
	if page == null:
		done.call(null)
		return
	page.top(_keep(func(args: Array) -> void: done.call(rows(str(args[0])))))


## What the arcade answered, read with care: it comes from outside.
static func rows(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Array:
		return null
	var out := []
	for row: Variant in json.data:
		if row is Dictionary and row.has("username") and (row.get("best_score") is float or row.get("best_score") is int):
			out.append({"name": str(row["username"]), "wave": int(row["best_score"])})
	return out


static func _keep(call: Callable) -> JavaScriptObject:
	var js := JavaScriptBridge.create_callback(call)
	_calls.append(js)
	return js
