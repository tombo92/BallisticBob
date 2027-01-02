class_name NoveltyNews
extends Node
## Introduces what turns up in the middle of a chapter (game/novelties.gd), once
## nobody fights and no window is open. The card of a chapter tells its own, except on a phone.

var _ui: GameUI


func _init(ui: GameUI) -> void:
	_ui = ui


func _process(_delta: float) -> void:
	var chapter_told: bool = _ui.level.chapters.is_empty() or _ui._told_chapter == _ui.level.chapter
	if _ui.level.result == "" and _ui.road_from == -1 and chapter_told and _ui._free_to_talk() \
			and not _ui.cards.novelties().is_empty():
		_ui.view.paused = true
		Sfx.play("bonus")
		_ui.cards.show_novelties()
