extends GdUnitTestSuite
## DuckBot plays like a calm person: it quacks only when bugs fly close,
## walks over knocked bugs to eat them, and steps away from cursors.

const DT := 1.0 / 60.0


func _run() -> Run:
	var run := Run.new(Tuning.new(), 1)
	run.spawning = false
	return run


func _drifter(run: Run, kind: DrifterState.Kind, offset: Vector2, knocked := false) -> DrifterState:
	var d := DrifterState.new()
	d.kind = kind
	d.pos = run.duck_pos + offset
	if knocked:
		d.knock_down(2.5)
	run.drifters.append(d)
	return d


func test_no_quack_with_nothing_near() -> void:
	var bot := DuckBot.new()
	var run := _run()
	_drifter(run, DrifterState.Kind.BUG, Vector2(120, 0))
	for i in 300:
		assert_bool(bot.decide(run, DT)["quack"]).is_false()


func test_still_walks_when_the_field_is_empty() -> void:
	# Standing still for 20 s would end the run as idle.
	var bot := DuckBot.new()
	var run := _run()
	var moving := 0
	for i in 600:
		if bot.decide(run, DT)["move"] != Vector2.ZERO:
			moving += 1
	assert_int(moving).is_greater(300)


func test_taps_quack_when_a_bug_flies_close() -> void:
	var bot := DuckBot.new()
	var run := _run()
	_drifter(run, DrifterState.Kind.BUG, Vector2(12, 0))
	assert_bool(bot.decide(run, DT)["quack"]).is_true()
	assert_bool(bot.decide(run, DT)["quack"]).is_false()


func test_waits_before_quacking_again() -> void:
	var bot := DuckBot.new()
	var run := _run()
	_drifter(run, DrifterState.Kind.BUG, Vector2(12, 0))
	var quacks := 0
	for i in 60: # one second, a bug always close
		if bot.decide(run, DT)["quack"]:
			quacks += 1
	assert_int(quacks).is_less_equal(2)


func test_walks_to_a_knocked_bug() -> void:
	var bot := DuckBot.new()
	var run := _run()
	_drifter(run, DrifterState.Kind.BUG, Vector2(40, 0), true)
	var move: Vector2 = bot.decide(run, DT)["move"]
	assert_float(move.x).is_greater(0.5)


func test_steps_away_from_a_close_cursor() -> void:
	var bot := DuckBot.new()
	var run := _run()
	_drifter(run, DrifterState.Kind.BUG, Vector2(40, 0), true)
	_drifter(run, DrifterState.Kind.CURSOR, Vector2(14, 0))
	var move: Vector2 = bot.decide(run, DT)["move"]
	assert_float(move.x).is_less(0.0)


func test_taps_through_menus_without_a_run() -> void:
	var bot := DuckBot.new()
	var presses := 0
	var was := false
	for i in 300: # five seconds on a menu
		var now: bool = bot.decide(null, DT)["quack"]
		if now and not was:
			presses += 1
		was = now
	assert_int(presses).is_between(3, 6)


func test_a_whole_run_scores_and_quacks_calmly() -> void:
	var bot := DuckBot.new()
	var run := Run.new(Tuning.new(), 7)
	var quacks := [0]
	run.quacked.connect(func(_p: Vector2, _r: float, _k: int) -> void: quacks[0] += 1)
	while not run.is_over:
		var input: Dictionary = bot.decide(run, DT)
		run.step(DT, input["move"], input["quack"])
	assert_int(run.score).is_greater(10)
	# The old timer pilot quacked every 1.6 s whatever happened.
	assert_float(quacks[0] / run.elapsed).is_less(0.4)
