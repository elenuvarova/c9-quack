extends GdUnitTestSuite
## Pure state-machine tests for the booth screens.

const DT := 1.0 / 60.0


func _flow() -> BoothFlow:
	return BoothFlow.new(Tuning.new(), ScoreTable.new())


func _flow_input(pressed := false, move := Vector2.ZERO) -> Dictionary:
	return {"move": move, "quack": pressed}


func _start(flow: BoothFlow) -> void:
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	flow.tick(DT, _flow_input())


func test_starts_on_attract_and_button_starts_play() -> void:
	var flow := _flow()
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_start(flow)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_button_held_on_entry_does_not_start_play() -> void:
	var flow := _flow()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_idle_run_returns_directly_to_attract() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"idle", 100)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_other_run_end_shows_result_then_board_when_not_qualifying() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"no_lives", 100)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_result_button_is_locked_then_skips_to_name_for_a_qualifying_score() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(0.5, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(DT, _flow_input())
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)


func test_name_confirmation_emits_and_moves_to_board() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append([name, score]))
	flow.tick(0.6, _flow_input()) # a new screen takes the button once it has rested
	for i in 3: # the button walks the three letters, then saves
		flow.tick(DT, _flow_input())
		flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_array(confirmed).is_equal([["AAA", 50]])


func test_result_and_board_auto_advance_after_six_seconds() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(0, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_name_timeout_saves_the_letters_on_screen() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	var confirmed := []
	flow.name_confirmed.connect(func(name: String, score: int) -> void: confirmed.append([name, score]))
	flow.tick(15.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_array(confirmed).is_equal([["AAA", 50]])


func test_name_screen_counts_down_to_the_automatic_save() -> void:
	var flow := _flow()
	assert_int(flow.name_seconds_left()).is_equal(0)
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.name_seconds_left()).is_equal(15)
	flow.tick(10.5, _flow_input())
	assert_int(flow.name_seconds_left()).is_equal(5)
	# Any arrow starts the count again.
	flow.tick(DT, _flow_input(false, Vector2.UP))
	assert_int(flow.name_seconds_left()).is_equal(15)

func _flow_with_score() -> BoothFlow:
	var table := ScoreTable.new()
	table.submit("ELE", 31, 100)
	return BoothFlow.new(Tuning.new(), table)


func _attract_at(flow: BoothFlow, seconds: float) -> bool:
	flow.screen_time = 0.0
	flow.tick(seconds, _flow_input())
	return flow.attract_board_visible()


func _phase_at(flow: BoothFlow, seconds: float) -> BoothFlow.AttractPhase:
	flow.screen_time = 0.0
	flow.tick(seconds, _flow_input())
	return flow.attract_phase()


func test_attract_cycles_title_seven_demo_eight_board_five() -> void:
	var flow := _flow_with_score()
	assert_int(_phase_at(flow, 0.0)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 6.9)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 7.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 14.9)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.BOARD)
	assert_int(_phase_at(flow, 19.9)).is_equal(BoothFlow.AttractPhase.BOARD)
	assert_int(_phase_at(flow, 20.1)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 27.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_bool(_attract_at(flow, 15.1)).is_true()
	assert_bool(_attract_at(flow, 7.1)).is_false()


func test_attract_never_shows_an_empty_board() -> void:
	var flow := _flow()
	assert_bool(_attract_at(flow, 15.1)).is_false()
	# Without a board the cycle is title and demo only.
	assert_int(_phase_at(flow, 7.1)).is_equal(BoothFlow.AttractPhase.DEMO)
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.TITLE)
	assert_int(_phase_at(flow, 22.1)).is_equal(BoothFlow.AttractPhase.DEMO)


func test_attract_board_is_off_when_the_board_has_its_own_window() -> void:
	var flow := _flow_with_score()
	flow.inline_board = false
	assert_bool(_attract_at(flow, 15.1)).is_false()
	assert_int(_phase_at(flow, 15.1)).is_equal(BoothFlow.AttractPhase.TITLE)


func test_attract_board_is_only_for_attract() -> void:
	var flow := _flow_with_score()
	_start(flow)
	flow.tick(7.1, _flow_input())
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(flow.attract_board_visible()).is_false()


func test_button_starts_play_while_the_attract_board_is_showing() -> void:
	var flow := _flow_with_score()
	flow.tick(16.0, _flow_input())
	assert_bool(flow.attract_board_visible()).is_true()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_attract_board_waits_for_todays_first_score() -> void:
	# scores.json keeps yesterday's rows; a new booth day must not show an empty board.
	var flow := _flow_with_score() # one row at unix time 100
	flow.tick(16.0, _flow_input())
	assert_bool(flow.attract_board_visible(1000)).is_false()
	assert_bool(flow.attract_board_visible(50)).is_true()


func test_result_takes_the_button_only_after_its_lock() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	assert_bool(flow.result_takes_press()).is_false()
	flow.tick(1.05, _flow_input())
	assert_bool(flow.result_takes_press()).is_true()


## Mashes the button for `seconds`: a press every 0.2 s, held 0.1 s.
func _mash(flow: BoothFlow, seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.001:
		flow.tick(0.1, _flow_input(true))
		flow.tick(0.1, _flow_input())
		t += 0.2


func _to_result(flow: BoothFlow, score := 50) -> void:
	_start(flow)
	flow.run_finished(score, &"no_lives", 100)


func test_mashing_does_not_skip_the_result_before_its_time() -> void:
	var flow := _flow()
	_to_result(flow)
	_mash(flow, 5.8)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	assert_bool(flow.result_takes_press()).is_false()


func test_mashing_does_not_walk_the_name_letters() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(6.1, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	_mash(flow, 4.0)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	assert_int(flow.picker.slot).is_equal(0)


func test_mashing_presses_do_not_restart_the_name_countdown() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(6.1, _flow_input())
	_mash(flow, 4.0)
	assert_int(flow.name_seconds_left()).is_equal(11)


func test_mashing_does_not_leave_the_board_or_start_a_run() -> void:
	var flow := _flow()
	_to_result(flow, 0)
	flow.tick(6.1, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	_mash(flow, 5.8)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	_mash(flow, 0.4) # board times out to attract
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_mash(flow, 3.0)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_a_rested_button_works_on_every_screen() -> void:
	var flow := _flow()
	_to_result(flow)
	_mash(flow, 2.0)
	flow.tick(0.6, _flow_input())
	assert_bool(flow.result_takes_press()).is_true()
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.picker.slot).is_equal(1)
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	flow.tick(0.6, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_a_held_button_is_not_rest() -> void:
	var flow := _flow()
	_to_result(flow)
	flow.tick(DT, _flow_input(true))
	flow.tick(2.0, _flow_input(true))
	assert_bool(flow.result_takes_press()).is_false()
	flow.tick(DT, _flow_input())
	flow.tick(DT, _flow_input(true))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)


func test_a_stuck_stick_does_not_hold_the_name_screen() -> void:
	# A stick jammed in one direction, or a child leaning on an arrow, is not a player.
	for stuck: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2(0.2, 0.0)]:
		var flow := _flow()
		_start(flow)
		flow.run_finished(50, &"no_lives", 100)
		flow.tick(6.1, _flow_input())
		assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
		for i in int(16.0 / DT):
			flow.tick(DT, _flow_input(false, stuck))
		assert_int(flow.screen).override_failure_message("held by %s" % stuck).is_not_equal(BoothFlow.Screen.NAME)


func test_a_trembling_stick_does_not_hold_the_name_screen() -> void:
	# A worn stick never rests: it reports slightly different values every frame.
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	for i in int(16.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2(0.0, 0.9 + 0.05 * sin(i))))
	assert_int(flow.screen).is_not_equal(BoothFlow.Screen.NAME)


func test_choosing_letters_keeps_the_name_screen_open() -> void:
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	for i in int(40.0 / DT): # one arrow press a second for 40 s
		flow.tick(DT, _flow_input(false, Vector2.UP if i % 60 < 10 else Vector2.ZERO))
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)


func test_a_ten_minute_hitch_leaves_every_screen_in_order() -> void:
	# The laptop slept on a screen: it moves on by one screen, not into a run.
	for start: BoothFlow.Screen in [BoothFlow.Screen.RESULT, BoothFlow.Screen.NAME, BoothFlow.Screen.BOARD]:
		var flow := _flow()
		_start(flow)
		flow.run_finished(50, &"no_lives", 100)
		while flow.screen != start:
			flow.tick(6.1 if flow.screen == BoothFlow.Screen.RESULT else 15.1, _flow_input())
		flow.tick(600.0, _flow_input())
		assert_int(flow.screen).is_equal({
			BoothFlow.Screen.RESULT: BoothFlow.Screen.NAME,
			BoothFlow.Screen.NAME: BoothFlow.Screen.BOARD,
			BoothFlow.Screen.BOARD: BoothFlow.Screen.ATTRACT,
		}[start])


func test_a_flickering_stick_is_stopped_by_the_time_limit() -> void:
	# It changes direction all the time, so only name_time_max can end the screen.
	var flow := _flow()
	_start(flow)
	flow.run_finished(50, &"no_lives", 100)
	flow.tick(6.1, _flow_input())
	for i in int(61.0 / DT):
		flow.tick(DT, _flow_input(false, Vector2.LEFT if i % 20 < 10 else Vector2.RIGHT))
	assert_int(flow.screen).is_not_equal(BoothFlow.Screen.NAME)
