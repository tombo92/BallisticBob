extends TestCase
## Easter eggs: found by tapping the same thing again and again.


func test_a_secret_needs_taps_in_a_row_and_comes_once() -> void:
	var s := Secrets.new()
	for i in 2:
		check(not s.tap("moon", i * 100), "not yet")
	check(s.tap("moon", 200), "the third tap finds it")
	check(not s.tap("moon", 300), "only once")
	check(s.line("moon").ends_with("1 of 3."), "and it is counted")


func test_a_pause_or_something_else_starts_over() -> void:
	var s := Secrets.new()
	s.tap("moon", 0)
	s.tap("moon", 100)
	check(not s.tap("moon", 100 + Secrets.WITHIN + 1), "too late")
	s.tap("glimmer", 9000)
	s.tap("moon", 9100)
	check(not s.tap("moon", 9200), "a tap elsewhere broke the row")
