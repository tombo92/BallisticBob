class_name Snapshot
extends RefCounted
## A running level as plain data, so it can be left and taken up again. Every
## script variable of the simulation objects is kept; what a level file builds
## anew (planets, the objects themselves) is not.

const VERSION := 1
## Level variables that the level file and the player's perks set.
const LEVEL_KEYS := ["allowed", "ideas", "chosen", "answer", "chapter", "losses", "result"]


static func path(number: int) -> String:
	return "user://run_%d.sav" % number


## Keeps the run of a long level, and forgets it once it is decided.
static func keep(level: Level) -> void:
	if level.chapters.is_empty() and level.endless == null:
		return
	if level.result != "":
		forget(level.number)
		return
	var file := FileAccess.open(path(level.number), FileAccess.WRITE)
	if file != null:
		file.store_buffer(take(level))


static func forget(number: int) -> void:
	if FileAccess.file_exists(path(number)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(number)))


## Takes up a kept run on a freshly loaded level. False if there is none.
static func resume(level: Level) -> bool:
	if not FileAccess.file_exists(path(level.number)):
		return false
	if restore(level, FileAccess.get_file_as_bytes(path(level.number))):
		return true
	forget(level.number)
	return false


## The chapter a kept run of level `number` stands in, or -1.
static func saved_chapter(number: int) -> int:
	var data := _saved(number)
	return -1 if data.is_empty() else data["level"]["chapter"]


## The last wave of a kept run in the open world, or -1.
static func saved_wave() -> int:
	var data := _saved(Level.OPEN)
	return -1 if data.is_empty() else data["combat"]["next_wave"]


## The kept run of level `number` if it can still be taken up, or {}.
static func _saved(number: int) -> Dictionary:
	if not FileAccess.file_exists(path(number)):
		return {}
	var data: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path(number)))
	if not (data is Dictionary) or data.get("version") != VERSION or data.get("file") != _stamp(number):
		return {}
	return data


static func take(level: Level) -> PackedByteArray:
	var data := {"version": VERSION, "number": level.number, "file": _stamp(level.number), "level": {}}
	for key in LEVEL_KEYS:
		data["level"][key] = level.get(key)
	var parts := _parts(level)
	for name: String in parts:
		data[name] = _read(parts[name])
	return var_to_bytes(data)


## Puts `bytes` onto a freshly loaded level. False and untouched if they are
## from another version of the game or of the level.
static func restore(level: Level, bytes: PackedByteArray) -> bool:
	var data: Variant = bytes_to_var(bytes)
	if not (data is Dictionary) or data.get("version") != VERSION or data.get("number") != level.number \
			or data.get("file") != _stamp(level.number):
		return false
	for key: String in data["level"]:
		_put(level, key, data["level"][key])
	var parts := _parts(level)
	for name: String in parts:
		# A run kept by an older version may lack a part: it starts fresh then.
		for key: String in data.get(name, {}):
			_put(parts[name], key, data[name][key])
	# What is only worked out from the rest is worked out again.
	for tile: int in level.eco.bridged:
		level.eco.planet.terrain[tile] = Planet.Terrain.FORD
	for tile: int in level.eco.sown:
		level.eco.planet.terrain[tile] = Planet.Terrain.FOREST
	if level.eco.frost != null:
		level.eco.frost.freeze()
	_free_carriers(level.eco)
	if level.army != null:
		_rename_warriors(level.army)
	level.eco._routes_dirty = true
	level.eco.sites.touch()
	level.eco.sites.changes += 1
	if level.conquest != null:
		level.combat.weaker = int(data["combat"]["weaker"])
	return true


## Runs kept while each road had a carrier of its own: what they carried lies at the
## ship, and all of them start anew from there.
static func _free_carriers(eco: Economy) -> void:
	if not eco.roads.any(func(r: Dictionary) -> bool: return r.has("carrier")):
		return
	eco.porters.clear()
	for r in eco.roads:
		r.erase("carrier")
	var home: int = eco.capsule()["flag"]
	for id: int in eco.wares:
		if eco.wares[id]["carried"]:
			eco.wares[id]["carried"] = false
			eco.wares[id]["flag"] = home
			(eco.flags[home] as Array).append(id)


## Warriors of a run kept before there were swords and bows, as they are called now.
static func _rename_warriors(army: Army) -> void:
	const NOW := {"raider": "sword", "ram": "sword", "catapult": "archer"}
	if not army.pool.has("raider"):
		return
	army.pool = {"sword": army.pool["raider"] + army.pool["ram"], "archer": army.pool["catapult"], "ram": 0, "catapult": 0}
	for post in army.posts:
		post["kind"] = NOW[post["kind"]]
	for squad in army.squads:
		for u: Dictionary in squad["units"]:
			u["kind"] = NOW.get(u["kind"], u["kind"])
	for b in army.eco.buildings:
		for key in ["drill", "training"]:
			if b.has(key):
				b[key] = NOW.get(b[key], b[key])


static func _stamp(number: int) -> int:
	return str((load(Level.path_for(number)) as JSON).data).hash()


static func _parts(level: Level) -> Dictionary:
	var out := {"eco": level.eco, "sites": level.eco.sites, "people": level.eco.people, "needs": level.needs,
		"combat": level.combat, "power": level.power}
	out["skirmish"] = level.skirmish
	if level.raids != null:
		out["raids"] = level.raids
	if level.conquest != null:
		out["conquest"] = level.conquest
	if level.endless != null:
		out["endless"] = level.endless
	if level.ship != null:
		out["ship"] = level.ship
	if level.army != null:
		out["army"] = level.army
		if level.army.captain != null:
			out["captain"] = level.army.captain
	if level.finds != null:
		out["finds"] = level.finds
	if level.eco.border != null:
		out["border"] = level.eco.border
	if level.eco.sight != null:
		out["sight"] = level.eco.sight
		out["patrols"] = level.eco.patrols
	if level.eco.garrison != null:
		out["garrison"] = level.eco.garrison
	if level.eco.ink != null:
		out["ink"] = level.eco.ink
	if level.eco.frost != null:
		out["frost"] = level.eco.frost
	if level.eco.blight != null:
		out["blight"] = level.eco.blight
	return out


static func _read(thing: Object) -> Dictionary:
	var out := {}
	for p in thing.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var value: Variant = thing.get(p["name"])
		if typeof(value) != TYPE_OBJECT:
			out[p["name"]] = value
	return out


## Lists are filled in place, so a typed one keeps its type.
static func _put(thing: Object, key: String, value: Variant) -> void:
	var now: Variant = thing.get(key)
	if now is Array:
		(now as Array).assign(value)
	else:
		thing.set(key, value)
