extends Masterpiece
## The blast furnace: one wheel blows the bellows and crushes the ore, and the
## same water cools the trough.

const TUB := Vector2(1000, 352)
const FIRE := Vector2(1322, 290)


func _init() -> void:
	super()
	folk = ["smith", "miner"]
	origin = Vector2(650, 90)
	entry_at = [6, Pump.LEFT]
	rocks = [0, 5]
	fixed = {1: Pump.DOWN | Pump.RIGHT, 2: Pump.LEFT | Pump.RIGHT, 8: Pump.LEFT | Pump.RIGHT}
	outlets = [{"cell": 2, "side": Pump.RIGHT}, {"cell": 8, "side": Pump.RIGHT}]
	motor = Vector2(1010, 205)
	targets = [{"at": Vector2(1287.2, 167.2), "way": 1}, {"at": Vector2(1262.0, 431.8), "way": 1}]
	pegs = [Vector2(1117.4, 270.9), Vector2(1219.8, 247.7), Vector2(1189.7, 351.3), Vector2(1142.5, 141.3),
		Vector2(1035.2, 465.4)]
	right = {6: Pump.UP | Pump.RIGHT | Pump.LEFT, 3: Pump.DOWN | Pump.RIGHT, 4: Pump.UP | Pump.LEFT,
		7: Pump.LEFT | Pump.RIGHT, PEGS: 1.5, PEGS + 1: 1.0, PEGS + 2: 1.0}
	lay_out([Pump.DOWN | Pump.RIGHT, Pump.LEFT | Pump.RIGHT, Pump.UP | Pump.RIGHT | Pump.LEFT, Pump.UP | Pump.LEFT],
			[1.0, 2.0, 1.5, 1.0])


func paint_back() -> void:
	var lake := slot_at(entry_at[0]) - Vector2(side, 0)
	_pipe(Pump.LEFT | Pump.RIGHT, lake, side)
	_stream(Pump.LEFT | Pump.RIGHT, lake)
	brush.text(Lang.t("Lake"), lake + Vector2(12, 72), 26)
	var mouth := slot_at(2) + Vector2(side * 0.5, 0)
	if _out.has(0):
		_jet(mouth, mouth + Vector2(26, 0))
		_jet(mouth + Vector2(26, 0), mouth + Vector2(26, 60))
	brush.box(Rect2(TUB - Vector2(40, 44), Vector2(80, 84)), 12, Color("e9edf6"))
	brush.box(Rect2(TUB - Vector2(26, 32), Vector2(52, 60)), 8, Color("3aa7f2") if _out.has(1) else Color("26365c"))
	brush.text(Lang.t("Trough"), TUB + Vector2(0, 58), 24)
	# The furnace between its two helpers.
	brush.glow(FIRE, 60.0 + 120.0 * gauge, Color(1.0, 0.55, 0.2, 0.25 + 0.6 * gauge))
	brush.box(Rect2(FIRE - Vector2(34, 48), Vector2(68, 96)), 16, Color("b5634a"), Color("5a2c22"), 4)
	brush.circle(FIRE + Vector2(0, 10), 22, Color("2b1510").lerp(Color("ffb040"), gauge), Color("5a2c22"), 4)


func paint_work() -> void:
	# The bellows breathe beside their wheel, the crusher pounds below its own.
	var breath := 0.5 + 0.5 * sin(turned * 3.0) if _work_of(0) != 0 else 0.2
	var tall := 9.0 + 9.0 * breath
	for i in 3:
		var wide := 62.0 - i * 9.0
		brush.box(Rect2(1196.0 - wide / 2.0, 78.0 + i * tall, wide, tall + 3.0), 5, Color("c07a48"), Color("4e2d1b"), 3)
	brush.line([Vector2(1162, 76), Vector2(1230, 76)], Color("6a4127"), 9)
	brush.line([Vector2(1228, 78), targets[0]["at"] + Vector2(-20, -18)], Color("6a4127"), 9)
	brush.text(Lang.t("Bellows"), targets[0]["at"] + Vector2(2, -76), 22)
	if _work_of(0) != 0:
		for x: float in [1334.0, 1346.0]:
			var ends := [Vector2(x, 196), Vector2(x, 246)]
			if _work_of(0) < 0:
				ends.reverse()
			brush.flow(ends[0], ends[1], Color(1, 1, 1, 0.8), 4, 20, 70)
	var ore := Vector2(1168, 506)
	var pound := absf(sin(turned * 2.6)) * 22.0 if _work_of(1) != 0 else 0.0
	brush.line([targets[1]["at"] + Vector2(-30, 20), ore - Vector2(-20, 34 + pound)], Color("6a4127"), 12)
	brush.box(Rect2(ore - Vector2(6, 44 + pound), Vector2(50, 26)), 5, Color("8b97b3"), Color("2c3347"), 3)
	brush.spr("ore", ore + Vector2(18, 4), 46.0 - 10.0 * gauge)
	brush.text(Lang.t("Crusher"), targets[1]["at"] + Vector2(0, 82), 22)
	if _work_of(0) == 1 and randf() < 0.4:
		burst(FIRE, Color("ffb050"), 1, 90.0)
