extends TestCase
## The sounds from files: every take is there, and no shot is heard twice in a row.


func test_every_take_loads() -> void:
	var sfx := Sfx.new()
	for sound: String in Sfx.TAKES:
		for i in Sfx.TAKES[sound]:
			var stream := sfx._stream("%s_%d" % [sound, i])
			check(stream is AudioStreamOggVorbis and stream.get_length() > 0.3, "%s, take %d" % [sound, i])
	sfx.free()


func test_no_take_twice_in_a_row() -> void:
	var sfx := Sfx.new()
	for sound: String in Sfx.TAKES:
		var last := ""
		for _i in 20:
			var take := sfx._take(sound)
			check(take != last or Sfx.TAKES[sound] == 1, "%s follows itself" % take)
			last = take
	check(sfx._take("tap") == "tap", "computed sounds have one take")
	sfx.free()


## A name that nobody makes would stop the game when it is played.
func test_every_sound_that_is_played_exists() -> void:
	var known := Sfx._recipes().keys() + Sfx.TAKES.keys()
	var call := RegEx.create_from_string("Sfx\\.play\\(\"(\\w+)\"")
	for folder in ["res://scenes", "res://world", "res://game"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for found in call.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					check(found.get_string(1) in known, "%s in %s" % [found.get_string(1), file])


## A sound that is computed in pieces between the pictures is the same length
## as one that is needed at once.
func test_sounds_are_computed_in_pieces() -> void:
	var sfx := Sfx.new()
	check(not sfx._work_on("title"), "a long one takes several pieces")
	var pieces := 1
	while not sfx._work_on("title"):
		pieces += 1
	check(pieces == ceili(1.4 * Sfx.RATE / Sfx.PIECE) - 1, "%d pieces" % pieces)
	check(absf(sfx._stream("title").get_length() - 1.4) < 0.01, "and lasts as long as its recipe says")
	sfx.free()
