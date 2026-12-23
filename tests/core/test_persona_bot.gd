extends GdUnitTestSuite
## The bots with human limits behind tools/persona_stats.gd.

const DT := 1.0 / 60.0


func _run() -> Run:
	var run := Run.new(Tuning.new(), 1)
	run.spawning = false
	return run


func _add(run: Run, kind: DrifterState.Kind, pos: Vector2, vel := Vector2.ZERO) -> DrifterState:
	var d := DrifterState.new()
	d.kind = kind
	d.pos = pos
	d.vel = vel
	d.radius = 6.0
	run.drifters.append(d)
	return d


func _steps(bot: PersonaBot, run: Run, seconds: float) -> Dictionary:
	var out := {}
	for i in roundi(seconds / DT):
		out = bot.decide(run, DT)
	return out


func test_it_does_not_react_before_its_reaction_time() -> void:
	var run := _run()
	var bot := PersonaBot.new(&"novice", 1, {think = 0.0})
	_add(run, DrifterState.Kind.BUG, run.duck_pos + Vector2(60, 0))
	assert_vector(_steps(bot, run, 0.3)["move"]).is_equal(Vector2.ZERO)
	assert_vector(_steps(bot, run, 0.2)["move"]).is_equal(Vector2(1, 0))


func test_a_novice_walks_into_a_butterfly_once_and_then_keeps_away() -> void:
	var run := _run()
	var bot := PersonaBot.new(&"novice", 1, {think = 0.0, notice = 1.0})
	bot.watch(run)
	var butterfly := _add(run, DrifterState.Kind.FEATURE, run.duck_pos + Vector2(20, 0))
	assert_vector(_steps(bot, run, 0.5)["move"]).is_equal(Vector2(1, 0))
	run.feature_eaten.emit(butterfly)
	assert_vector(_steps(bot, run, 0.1)["move"]).is_equal(Vector2(-1, 0))


func test_it_walks_only_in_the_eight_directions_of_a_keyboard() -> void:
	assert_vector(PersonaBot.eight(Vector2(10, 3))).is_equal(Vector2(1, 0))
	assert_vector(PersonaBot.eight(Vector2(10, 7))).is_equal(Vector2(1, 1))
	assert_vector(PersonaBot.eight(Vector2(-1, -9))).is_equal(Vector2(0, -1))
	assert_vector(PersonaBot.eight(Vector2.ZERO)).is_equal(Vector2.ZERO)


func test_the_same_seed_plays_the_same_run() -> void:
	var results := []
	for i in 2:
		var run := Run.new(Tuning.new(), 7)
		var bot := PersonaBot.new(&"casual", 7)
		bot.watch(run)
		while not run.is_over:
			var input := bot.decide(run, DT)
			run.step(DT, input["move"], input["quack"])
		results.append([run.score, run.elapsed, run.lives])
	assert_array(results[0]).is_equal(results[1])


func test_every_manner_finishes_a_run() -> void:
	for name: StringName in PersonaBot.MANNERS:
		var tuning := Tuning.new()
		tuning.run_time_cap = 20.0
		var run := Run.new(tuning, 3)
		var bot := PersonaBot.new(name, 3)
		bot.watch(run)
		for i in roundi(21.0 / DT):
			var input := bot.decide(run, DT)
			run.step(DT, input["move"], input["quack"])
		assert_bool(run.is_over).override_failure_message("%s never finished" % name).is_true()
