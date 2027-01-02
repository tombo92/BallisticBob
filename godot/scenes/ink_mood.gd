class_name InkMood
extends Button
## The mood of the Inkcaps as a small button beside the next step: green, amber
## or red. A tap leads to their Great Hall. It also tells when something changes.

signal news(text: String, icon: String, seconds: float)

var _ink: Inkfolk
var _mood := ""
var _robbed := 0
var _posts := 0
var _seen_raid := 0.0


func _init(ink: Inkfolk, lead: Callable) -> void:
	pressed.connect(lead)
	_ink = ink
	name = "InkMood"
	UiKit.style(self, false)
	custom_minimum_size = Vector2(96, 48)
	add_theme_font_size_override("font_size", 16 if UiKit.small else 18)
	_robbed = ink.robbed
	_posts = ink.posts().size()
	_seen_raid = ink.next_raid
	_show()


func _process(_delta: float) -> void:
	visible = not _ink.settled()
	var before := _mood
	if _ink.mood() != _mood:
		_show()
		if _mood == "angry":
			Sfx.play("no")
			news.emit(Lang.t("The Inkcaps are angry now: they will storm your posts"), "wave", 5.0)
		elif _mood == "calm":
			news.emit(Lang.t("The Inkcaps have calmed down: no more raids"), "heart", 4.0)
		elif _mood == "wary" and before == "calm":
			news.emit(Lang.t("The Inkcaps grow wary: watch your roads"), "wave", 4.0)
	if _ink.robbed > _robbed:
		_robbed = _ink.robbed
		news.emit(Lang.t("Robbed! A watch post by the road keeps them away"), "wave", 4.0)
	var posts := _ink.posts().size()
	if posts > _posts:
		news.emit(Lang.t("The Inkcaps hold a new post"), "tower", 4.0)
	elif posts < _posts:
		news.emit(Lang.t("The post is yours, with all its land"), "tower", 4.0)
	_posts = posts
	if _ink.next_raid > _seen_raid and _mood != "calm":
		Sfx.play("wave")
		news.emit(Lang.t("Inkcaps come out of the woods"), "wave", 3.0)
	_seen_raid = _ink.next_raid


func _show() -> void:
	_mood = _ink.mood()
	text = Lang.t("Inkcaps: %s") % Lang.t(InkPanel.MOODS[_mood])
	add_theme_color_override("font_color", InkPanel.TINTS[_mood])
	reset_size()
