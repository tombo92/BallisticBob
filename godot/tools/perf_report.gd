extends SceneTree
## Dev helper: how long one simulation tick takes, per level, as a Markdown
## table. Builds a small settlement and runs it without drawing.
## Numbers depend on the machine: compare runs from the same one.
##   godot --headless --path godot -s tools/perf_report.gd

const SECONDS := 300.0
const BUILDINGS := ["woodcutter", "quarry", "sawmill", "outpost", "wall"]


func _init() -> void:
	print("### Simulation tick, %d s of play per level" % int(SECONDS))
	print("")
	print("| Level | Ticks | µs per tick | Slowest tick (µs) | Share of real time |")
	print("| --- | ---: | ---: | ---: | ---: |")
	var n := 1
	while FileAccess.file_exists(Level.path_for(n)):
		_measure(n)
		n += 1
	quit()


func _measure(n: int) -> void:
	var lv := Level.load_level(n)
	var home: int = lv.eco.capsule()["tile"]
	for type: String in BUILDINGS:
		DemoLevel.place_near(lv.eco, type, home)
	var total := 0
	var slowest := 0
	var ticks := 0
	while ticks < roundi(SECONDS / Economy.TICK) and lv.result == "":
		var t0 := Time.get_ticks_usec()
		lv.tick()
		var used := Time.get_ticks_usec() - t0
		total += used
		slowest = maxi(slowest, used)
		ticks += 1
	var mean := float(total) / maxi(1, ticks)
	print("| %d | %d | %.1f | %d | %.2f %% |"
			% [n, ticks, mean, slowest, 100.0 * mean / (Economy.TICK * 1e6)])
