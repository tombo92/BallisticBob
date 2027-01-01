class_name PostBox
extends VBoxContainer
## On a rock or in the mushroom woods: post a warrior there, or call it back.
## Woods hide it, a rock lets it see far; no tower is needed.


## Whether there is anything to do on tile `at`.
static func fits(level: Level, at: int) -> bool:
	var army := level.army
	if army == null:
		return false
	return not army.post_at(at).is_empty() or (army.is_cover(at) and army.at_home() > 0)


## `again` draws the panel anew after a change.
func _init(army: Army, at: int, width: float, again: Callable) -> void:
	add_theme_constant_override("separation", 6)
	var post := army.post_at(at)
	if not post.is_empty():
		add_child(UiKit.paragraph(Lang.t("%s lie in wait here.") % Lang.t(Names.KINDS[post["kind"]]), width))
		var back := UiKit.action(Lang.t("Call them back"), "home", func() -> void:
			army.call_back(at)
			again.call(), true)
		back.name = "CallBack"
		add_child(back)
		return
	var woods := army.eco.planet.terrain[at] == Planet.Terrain.FOREST
	add_child(UiKit.paragraph(Lang.t("In the woods they stay hidden and hit harder.") if woods
			else Lang.t("From up here they shoot three tiles far."), width))
	var row := UiKit.row(6)
	for kind: String in army.kinds:
		if army.pool[kind] == 0:
			continue
		var title := "%s %d" % [Lang.t(Names.KINDS[kind]), army.pool[kind]]
		var one := UiKit.button(title, false, int((width - 6 * (army.kinds.size() - 1)) / army.kinds.size()))
		one.name = "Post_" + kind
		one.add_theme_font_size_override("font_size", 14)
		one.pressed.connect(func() -> void:
			if army.station(kind, at) == "":
				Sfx.play("build")
				again.call())
		row.add_child(one)
	add_child(row)
