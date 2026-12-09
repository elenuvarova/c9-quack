extends GdUnitTestSuite
## HeroBot, the video-take player: charges into a crowd, and a seed always
## plays the same run, so a take found headless can be filmed later.

const DT := 1.0 / 60.0


func _bug(r: Run, at: Vector2) -> DrifterState:
	var d := DrifterState.new()
	d.kind = DrifterState.Kind.BUG
	d.pos = at
	r.drifters.append(d)
	return d


func test_a_crowd_of_bugs_gets_a_charged_quack_that_knocks_three() -> void:
	var r := Run.new(Tuning.new(), 1)
	r.spawning = false
	for offset in [Vector2(30, 0), Vector2(-34, 6), Vector2(0, 38)]:
		_bug(r, r.duck_pos + offset)
	var knocked := [0, 0.0]
	r.quacked.connect(func(_p: Vector2, radius: float, n: int) -> void:
		knocked[0] = n
		knocked[1] = radius)
	var bot := HeroBot.new()
	for i in 90:
		var input := bot.decide(r)
		r.step(DT, input["move"], input["quack"])
		if knocked[0] > 0:
			break
	assert_int(knocked[0]).is_equal(3)
	assert_float(knocked[1]).is_greater(r.tuning.quack_radius_min)


func test_the_same_seed_plays_the_same_run() -> void:
	var scores: Array[int] = []
	for attempt in 2:
		var r := Run.new(Tuning.new(), 42)
		var bot := HeroBot.new()
		for i in 60 * 40:
			var input := bot.decide(r)
			r.step(DT, input["move"], input["quack"])
		scores.append(r.score)
	assert_int(scores[0]).is_equal(scores[1])
	assert_int(scores[0]).is_greater(0)
