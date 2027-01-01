class_name GrowSigns
extends RefCounted
## What the side panel shows about a house growing: a line, the signs for price
## and gain, and the buttons that put a house or a ware first.


static func state_key(b: Dictionary, riddle := false) -> String:
	return "%d %s %d %s %s" % [b["state"], riddle, Upgrades.stage(b), Upgrades.is_ordered(b), Upgrades.is_growing(b)]


static func stage_text(b: Dictionary) -> String:
	if not Upgrades.grows(b):
		return Lang.t("Nothing to upgrade here")
	var at := Upgrades.stage(b)
	var text := Lang.t("Stage %d of 4") % at
	if at > 1:
		text += ". " + Lang.t(Upgrades.STAGES[at]["name"])
	if Upgrades.is_ordered(b):
		text += ". " + Lang.t("Ordered")
	if Upgrades.is_growing(b):
		text += ". " + Lang.t("Growing: resting until it is done")
	return text


## The signs under the stage: wares as "there / needed" once it is ordered.
static func fill(into: Container, level: Level, b: Dictionary) -> void:
	var ordered := Upgrades.is_ordered(b)
	var to: int = b["order"]["to"] if ordered else Upgrades.next(b)
	for old in into.get_children():
		into.remove_child(old)
		old.queue_free()
	if to == 0:
		return
	var price := Upgrades.cost(to)
	for w: int in price:
		var left := Orders.missing(b, w) if ordered else int(price[w])
		var tint := Palette.SHORT if level.eco.stored(w) < left else Palette.TEXT
		var text := str(price[w])
		if ordered:
			text = "%d/%d" % [price[w] - left, price[w]]
			tint = Palette.GOOD if left == 0 else tint
		_chip(into, Names.WARE_ICONS[w], text, tint)
	_chip(into, "clock", Names.clock(Upgrades.takes(to)))
	if Upgrades.lacks_power(level.eco, to):
		_chip(into, "power", "!", Palette.SHORT)
	if ordered:
		return
	var now := Upgrades.stage(b)
	var before: Dictionary = Upgrades.STAGES.get(now, {"work": 1.0, "hp": 1.0})
	if b["type"] not in ["outpost", "house"]:
		_chip(into, "hammer", "+%d%%" % roundi((Upgrades.STAGES[to]["work"] / before["work"] - 1.0) * 100.0), Palette.GOOD)
	_chip(into, "heart", "+%d%%" % roundi((Upgrades.STAGES[to]["hp"] / before["hp"] - 1.0) * 100.0), Palette.GOOD)
	if level.research != null and Puzzles.stage_lock(b, level.research) != "":
		var need: int = Practice.NEED.get(level.eco.next_age, 0)
		_chip(into, "lab", "%d/%d" % [mini(need, Practice.made(level.eco)), need] if need > 0 else "?", Palette.ACCENT)


## Why an age is still closed and what opens it.
static func age_text(eco: Economy) -> String:
	if eco.next_age == 0:
		return Lang.t("This planet has nothing for the next age. A later level brings it.")
	if Practice.hut(eco).is_empty():
		return Lang.t("A new age begins in the Researchers' Hut. Build one!")
	return Lang.t("The village still has to practise: %d of %d goods made") % [Practice.made(eco),
			Practice.NEED[eco.next_age]]


## What the researchers' hut is busy with.
static func hut_text(eco: Economy) -> String:
	if eco.next_age == 0:
		return Lang.t("Everything that can be learned here is known.")
	var age := Lang.t(Upgrades.STAGES[eco.next_age]["name"])
	if Practice.is_enough(eco):
		return Lang.t("%s: enough practice! The masterpiece can begin.") % age
	return Lang.t("%s: practice %d of %d. Every ware the village makes counts.") % [age, Practice.made(eco),
			Practice.NEED[eco.next_age]]


static func _chip(into: Container, icon: String, text: String, tint := Palette.TEXT) -> void:
	into.add_child(UiKit.pill(icon, text, tint, 16)["root"])


## Whose wares are fetched before all others.
static func first_button(eco: Economy, b: Dictionary, then: Callable) -> Button:
	var on: bool = b.get("first", false)
	var button := UiKit.action(Lang.t("Comes first") if on else Lang.t("Fetch first"), "star", func() -> void:
		Orders.put_first(eco, b)
		Sfx.play("tap")
		then.call(), on)
	button.name = "First"
	button.add_theme_font_size_override("font_size", 16)
	return button


## Carriers take the ware of this house before all others.
static func carry_button(eco: Economy, b: Dictionary, then: Callable) -> Button:
	var made: int = Economy.TYPES[b["type"]]["output"]
	var on := eco.first_ware == made
	var button := UiKit.action(Lang.t("Carried first") if on else Lang.t("Carry first"), Names.WARE_ICONS[made],
			func() -> void:
		eco.first_ware = -1 if on else made
		Sfx.play("tap")
		then.call(), on)
	button.name = "Carry"
	button.add_theme_font_size_override("font_size", 16)
	return button
