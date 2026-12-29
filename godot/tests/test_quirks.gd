extends TestCase
## Glimmers now and then do something odd.


func test_odd_things_are_rare_and_every_kind_happens() -> void:
	var seen := {}
	var busy := 0
	var looks := 0
	for own in 12:
		for i in 6000:
			var q := Quirks.now(i * 0.5, own)
			looks += 1
			if not q.is_empty():
				busy += 1
				seen[q["kind"]] = true
				check(q["t"] >= 0.0 and q["t"] < 1.0, "time runs from 0 to 1")
	var share := float(busy) / looks
	check(share > 0.01 and share < 0.08, "only now and then (%.3f)" % share)
	check(seen.size() == Quirks.KINDS.size(), "all of them turn up (%d)" % seen.size())


func test_everybody_stands_upright_before_and_after() -> void:
	for kind: String in Quirks.KINDS:
		for t: float in [0.0, 1.0]:
			var pose: Transform3D = Quirks.act(kind, t, 3.0)["pose"]
			check(pose.is_equal_approx(Transform3D.IDENTITY), "%s ends where it began" % kind)
