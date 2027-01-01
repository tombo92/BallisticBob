class_name UnitPanel
extends Control
## What the player learns about whoever was tapped: a Glimmer, a squad of
## warriors or a Fizzer, and about a place in the fog. Squads and patrols can be called back
## from here, and a patrol sent into the fog.

signal message(text: String, icon: String)

var level: Level
var unit := {}  ## {"kind": "fizzer"|"squad"|"patrol"|"carrier"|"builder"|"fog", "id"}

var _card: PanelContainer
var _text: Label
var _back: Button


func _init(lv: Level) -> void:
	level = lv
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


## The unit at `point` (unit vector on the planet), or {}. Whoever moves is
## small, so a finger may miss by a little.
static func find(lv: Level, point: Vector3) -> Dictionary:
	if point == Vector3.ZERO:
		return {}
	for e in lv.combat.enemies:
		if (lv.eco.sight == null or lv.eco.sight.knows(e["tile"])) and lv.combat.enemy_dir(e).distance_to(point) < 0.07:
			return {"kind": "fizzer", "id": e["id"]}
	if lv.army != null:
		for squad in lv.army.squads:
			if lv.army.squad_dir(squad).distance_to(point) < 0.08:
				return {"kind": "squad", "id": squad["id"]}
	if lv.eco.patrols != null:
		for p in lv.eco.patrols.out:
			if lv.eco.patrols.dir_of(p).distance_to(point) < 0.08:
				return {"kind": "patrol", "id": p["id"]}
	return _worker(lv.eco, point)


static func _worker(eco: Economy, point: Vector3) -> Dictionary:
	for p in eco.porters:
		if not Porters.is_home(eco, p) and _along(eco.planet, p["route"], p["pos"]).distance_to(point) < 0.04:
			return {"kind": "carrier", "id": p["id"]}
	for w in eco.builders:
		if _along(eco.planet, w["route"], w["pos"]).distance_to(point) < 0.04:
			return {"kind": "builder", "id": w["building"]}
	return {}


static func _along(planet: Planet, path: PackedInt32Array, pos: float) -> Vector3:
	var i := clampi(int(pos), 0, maxi(path.size() - 2, 0))
	var next := mini(i + 1, path.size() - 1)
	return planet.centers[path[i]].slerp(planet.centers[path[next]], clampf(pos - i, 0.0, 1.0)).normalized()


func open(who: Dictionary) -> void:
	unit = who
	if is_instance_valid(_card):
		_card.queue_free()
	_card = UiKit.card()
	_card.custom_minimum_size.x = SidePanel.WIDTH
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_right = -SidePanel.MARGIN
	_card.offset_bottom = -SidePanel.MARGIN
	var box := UiKit.column(8)
	_card.add_child(box)
	var kind: String = who["kind"]
	var titles := {"fizzer": Lang.t("Inkcap") if _inkcap() else Lang.t("Fizzer"), "squad": Lang.t("Squad"),
		"carrier": Lang.t("Carrier"), "builder": Lang.t("Builder"),
		"patrol": Lang.t("Patrol"), "fog": Lang.t("Unknown land")}
	var signs := {"fizzer": "wave", "patrol": "shield", "fog": "map"}
	UiKit.heading(box, signs.get(kind, "glimmer"), titles[kind], close)
	_text = UiKit.paragraph("", SidePanel.INNER, 17, Palette.TEXT)
	box.add_child(_text)
	_back = null
	if kind == "squad":
		_back = UiKit.action(Lang.t("Call them back"), "capsule", _recall)
	elif kind == "patrol":
		_back = UiKit.action(Lang.t("Call him back"), "capsule", _recall)
	elif kind == "fog":
		_back = UiKit.action(Lang.t("Send a patrol"), "shield", _send_patrol, true)
	if _back != null:
		box.add_child(_back)
	add_child(_card)
	visible = true
	_refresh()
	UiKit.arrive(_card, 0, 0.96)


func close() -> void:
	visible = false
	unit = {}


func taken() -> float:
	return SidePanel.WIDTH + SidePanel.MARGIN if visible else 0.0


func card_top() -> float:
	return _card.position.y if visible else INF


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var text := about()
	if text == "":
		close()
	elif text != _text.text:
		_text.text = text
		_card.reset_size()
	if visible and unit["kind"] == "fog":
		_back.disabled = level.eco.patrols.problem() != ""
	elif visible and unit["kind"] == "patrol":
		_back.visible = not _patrol_of(unit["id"])["home"]


## "" once the unit is gone.
func about() -> String:
	var tell: Dictionary[String, Callable] = {"fizzer": _fizzer, "squad": _squad, "carrier": _carrier,
		"patrol": _patrol, "fog": _fog}
	if tell.has(unit["kind"]):
		return tell[unit["kind"]].call()
	if level.eco.builders.any(func(w: Dictionary) -> bool: return w["building"] == unit["id"]):
		var type: String = level.eco.buildings[unit["id"]]["type"]
		return Lang.t("A Glimmer on the way to build: %s") % Lang.t(Names.BUILDINGS[type])
	return ""


func _inkcap() -> bool:
	return unit["kind"] == "fizzer" and level.combat.enemies.any(func(e: Dictionary) -> bool:
		return e["id"] == unit["id"] and e.has("ink"))


func _fizzer() -> String:
	for e in level.combat.enemies:
		if e["id"] == unit["id"]:
			if e.has("ink"):
				var deed := Lang.t("It storms your watch posts. A post that falls is theirs.")
				if e.has("loot"):
					deed = Lang.t("It runs home with: %s") % Lang.t(Names.WARES[e["loot"]])
				elif Inkfolk.strays(e):
					deed = Lang.t("It looks for wares on roads that no watch post sees.")
				return deed + "\n" + Lang.t("Strength left: %d") % ceili(e["hp"])
			var text := Lang.t("Sent by Baron Entropy. It heads for your watch posts and the ship.")
			if e.has("raid"):
				text = Lang.t("A raider from a camp. It wants to take one of your watch posts.")
			if e.get("heavy", false):
				text += " " + Lang.t("This one wears armour: shots without metal barely dent it.")
			return text + "\n" + Lang.t("Strength left: %d") % ceili(e["hp"])
	return ""


func _squad() -> String:
	for squad in level.army.squads:
		if squad["id"] != unit["id"]:
			continue
		var parts := PackedStringArray()
		for kind: String in Army.KINDS + ["guard"]:
			var n: int = squad["units"].filter(func(u: Dictionary) -> bool: return u["kind"] == kind).size()
			if n > 0:
				parts.append("%s %d" % [Lang.t(Names.KINDS[kind]), n])
		var doing: String = Lang.t("On the way to a Fizzer camp.")
		if level.army.camps[squad["camp"]].has("cold"):
			doing = Lang.t("On the way to a cold tower.")
		elif level.eco.ink != null:
			doing = Lang.t("On the way to the Inkcaps.")
		if squad.get("home", false):
			doing = Lang.t("They are going home.")
		return ", ".join(parts) + "\n" + doing + "\n" \
				+ Lang.t("Swordfighters beat throwers, archers beat hoppers. Shields stop arrows.")
	return ""


func _patrol_of(id: int) -> Dictionary:
	for p in level.eco.patrols.out:
		if p["id"] == id:
			return p
	return {}


func _patrol() -> String:
	var p := _patrol_of(unit["id"])
	if p.is_empty():
		return ""
	if p["foe"] != -1:
		return Lang.t("He has met Fizzers and fights for his life.")
	return Lang.t("He has seen enough and is going home.") if p["home"] \
			else Lang.t("He looks round in the fog. When he finds a camp, he comes home at once to tell.")


func _fog() -> String:
	if level.eco.sight.knows(unit["id"]):
		return ""  # the fog has lifted
	var text := Lang.t("Nobody knows what lies here. A watch post close by shows more, or a warrior goes and looks.")
	var why := level.eco.patrols.problem()
	return text if why == "" else text + "\n" + Names.problem(why)


func _carrier() -> String:
	var who := level.eco.porters.filter(func(p: Dictionary) -> bool: return p["id"] == unit["id"])
	if who.is_empty() or Porters.is_home(level.eco, who[0]):
		return ""
	var ware: int = who[0]["ware"]
	var text := Lang.t("A Glimmer who brings goods all the way to where they are needed.")
	if ware != -1 and level.eco.wares.has(ware):
		text += "\n" + Lang.t("Carrying: %s") % Lang.t(Names.WARES[level.eco.wares[ware]["type"]])
	return text


func _recall() -> void:
	Sfx.play("tap")
	if unit["kind"] == "patrol":
		level.eco.patrols.recall(unit["id"])
		message.emit(Lang.t("The patrol turns back"), "capsule")
		return
	level.army.recall(unit["id"])
	message.emit(Lang.t("The squad turns back"), "capsule")


func _send_patrol() -> void:
	var why := level.eco.patrols.send(unit["id"])
	Sfx.play("no" if why != "" else "title")
	message.emit(Lang.t("A warrior walks into the fog") if why == "" else Names.problem(why), "shield")
	if why == "":
		close()
