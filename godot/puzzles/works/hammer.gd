extends Masterpiece
## The hammer mill: a water wheel lifts the hammer over the anvil.

const ANVIL := Vector2(1277, 505)


func _init() -> void:
	super()
	folk = ["smith", "pumper"]
	origin = Vector2(650, 90)
	entry_at = [6, Pump.LEFT]
	rocks = [0, 7]
	fixed = {4: Pump.LEFT | Pump.RIGHT}
	outlets = [{"cell": 2, "side": Pump.RIGHT}]
	motor = Vector2(1010, 205)
	targets = [{"at": Vector2(1276.7, 314.2), "way": 1}]
	pegs = [Vector2(1108.6, 169.0), Vector2(1205.1, 210.5), Vector2(1132.3, 286.5), Vector2(1060.4, 423.4)]
	right = {6: Pump.UP | Pump.LEFT, 3: Pump.DOWN | Pump.RIGHT, 5: Pump.UP | Pump.LEFT, 2: Pump.DOWN | Pump.RIGHT,
		PEGS: 1.0, PEGS + 1: 1.5}
	lay_out([Pump.DOWN | Pump.RIGHT, Pump.UP | Pump.LEFT, Pump.LEFT | Pump.RIGHT, Pump.UP | Pump.LEFT,
			Pump.DOWN | Pump.RIGHT], [2.0, 1.0, 1.5])


func paint_back() -> void:
	var lake := slot_at(entry_at[0]) - Vector2(side, 0)
	_pipe(Pump.LEFT | Pump.RIGHT, lake, side)
	_stream(Pump.LEFT | Pump.RIGHT, lake)
	brush.text(Lang.t("Lake"), lake + Vector2(12, 72), 26)
	var mouth := slot_at(2) + Vector2(side * 0.5, 0)
	if _out.has(0):
		_jet(mouth, mouth + Vector2(26, 0))
		_jet(mouth + Vector2(26, 0), mouth + Vector2(26, 60))


func paint_work() -> void:
	var lift := 0.0
	if _work_of(0) == 1:
		lift = absf(sin(turned * 2.2)) * 60.0
	elif _work_of(0) == -1:
		lift = absf(sin(turned * 9.0)) * 9.0
	var head := ANVIL - Vector2(0, 42 + lift)
	brush.line([targets[0]["at"] + Vector2(0, 40), head], Color("4e2d1b"), 20)
	brush.line([targets[0]["at"] + Vector2(0, 40), head], Color("b07a48"), 12)
	brush.glow(ANVIL - Vector2(0, 6), 90.0 * gauge + 20.0, Color(1.0, 0.6, 0.2, 0.2 + 0.6 * gauge))
	brush.box(Rect2(ANVIL + Vector2(-58, 0), Vector2(116, 20)), 5, Color("59647c"), Color("2c3347"), 3)
	brush.box(Rect2(ANVIL + Vector2(-26, 16), Vector2(52, 14)), 3, Color("3c455b"))
	brush.box(Rect2(ANVIL + Vector2(-34, -12), Vector2(68, 13)), 4, Color("b9a79a").lerp(Color("ffb040"), gauge))
	brush.box(Rect2(head + Vector2(-32, -30), Vector2(64, 44)), 6, Color("8b97b3"), Color("2c3347"), 3)
	if _work_of(0) == 1 and lift < 8.0:
		burst(ANVIL, Color("ffd27a"), 2, 190.0)
