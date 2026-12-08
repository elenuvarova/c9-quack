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