extends GdUnitTestSuite
## The main node composes the booth flow, arenas, session log and score storage.

const DT := 1.0 / 60.0
# Named after the process, so two test runs sharing user:// do not collide.
var SESSIONS_PATH := "user://test_main_sessions_%d.csv" % OS.get_process_id()
var SCORES_PATH := "user://test_main_scores_%d.json" % OS.get_process_id()
var BOOTH_PATH := "user://test_main_booth_%d.cfg" % OS.get_process_id()

var _quack := false
var _move := Vector2.ZERO


func _main(initial_pressed := false) -> Main:
	var m: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	m.session_log_path = SESSIONS_PATH
	m.booth_path = BOOTH_PATH
	m.scores_path = SCORES_PATH # never the booth's real table
	_quack = initial_pressed
	_move = Vector2.ZERO
	m.input_source = func() -> Dictionary: return {"move": _move, "quack": _quack}
	add_child(m)
	m._process(DT)
	return m


func _flow(m: Main) -> BoothFlow:
	return m.get("flow") as BoothFlow


func _node_count(root: Node) -> int:
	var count := 1
	for child in root.get_children():
		count += _node_count(child)
	return count


func _tap(m: Main) -> void:
	_quack = true
	m._process(DT)
	_quack = false
	m._process(DT)


func after_test() -> void:
	get_tree().paused = false
	for path in [SESSIONS_PATH, SCORES_PATH, SCORES_PATH + ".tmp", SCORES_PATH + ".bak", BOOTH_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_main_starts_on_attract() -> void:
	var flow := _flow(_main())
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)


func test_button_held_at_launch_does_not_start() -> void:
	var m := _main(true)
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	_quack = false
	m._process(DT)
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)


func test_button_starts_a_fresh_play_arena() -> void:
	var m := _main()
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_duck_bot_starts_and_plays() -> void:
	var m := _main()
	m.use_duck_bot()
	for i in 180:
		m._process(DT)
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_attract_arena_is_played_by_the_bot() -> void:
	var m := _main()
	var start := m.arena.run.duck_pos
	for i in 120:
		m._process(DT)
		m.arena._physics_process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_vector(m.arena.run.duck_pos).is_not_equal(start)


func test_attract_view_gets_the_scores_for_its_inline_board() -> void:
	var m := _main()
	var view := m.get("_view") as Attract
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_object(view.get("scores")).is_same(m.scores)


func test_attract_demo_is_played_by_the_hero_bot_and_shown_to_the_view() -> void:
	var m := _main()
	assert_bool(m.get("_attract_bot") is HeroBot).is_true()
	var view := m.get("_view") as Attract
	assert_object(view.run_source.call()).is_same(m.arena.run)


func test_name_entry_view_gets_the_flow_for_its_countdown() -> void:
	var m := _main()
	_flow(m).run_finished(50, &"no_lives", 100)
	_flow(m).tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.NAME)
	var view := m.get("_view") as NameEntry
	assert_object(view).is_not_null()
	assert_object(view.flow).is_same(_flow(m))


func test_dev_runs_keep_the_board_inline_and_feed_it_the_live_score() -> void:
	var m := _main()
	assert_bool(m.board.window_allowed).is_false()
	m.board.refresh()
	assert_object(m.board.window).is_null()
	assert_bool(_flow(m).inline_board).is_true()
	assert_int(m.board.live_score).is_equal(-1)
	_tap(m)
	m.arena.run.score = 7
	m._process(DT)
	assert_int(m.board.live_score).is_equal(7)


func test_board_highlights_the_new_name_only_on_name_and_board_screens() -> void:
	var m := _main()
	var flow := _flow(m)
	flow.last_rank = 3
	m._process(DT)
	assert_int(m.board.last_rank).is_equal(0)
	flow.screen = BoothFlow.Screen.BOARD
	m._process(DT)
	assert_int(m.board.last_rank).is_equal(3)


func test_attract_arena_starts_over_when_its_run_ends() -> void:
	var m := _main()
	var first := m.arena
	first.run_finished.emit(5, &"no_lives")
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_object(m.arena).is_not_same(first)


func test_full_booth_cycle_saves_name_and_returns_to_attract() -> void:
	var m := _main()
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	var nodes_before := _node_count(m)
	var screens := []
	flow.screen_changed.connect(func(screen: BoothFlow.Screen) -> void: screens.append(screen))
	_tap(m)
	m.arena.run_finished.emit(50, &"no_lives")
	assert_int(flow.screen).is_equal(BoothFlow.Screen.RESULT)
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	flow.tick(0.6, {"move": Vector2.ZERO, "quack": false}) # the button rests first
	for i in 3: # the button walks the three letters, then saves
		flow.tick(DT, {"move": Vector2.ZERO, "quack": false})
		flow.tick(DT, {"move": Vector2.ZERO, "quack": true})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_bool(FileAccess.file_exists(SCORES_PATH)).is_true()
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	await get_tree().process_frame
	assert_int(_node_count(m)).is_equal(nodes_before)
	assert_array(screens).is_equal([
		BoothFlow.Screen.PLAY,
		BoothFlow.Screen.RESULT,
		BoothFlow.Screen.NAME,
		BoothFlow.Screen.BOARD,
		BoothFlow.Screen.ATTRACT,
	])
	assert_bool(FileAccess.file_exists(SESSIONS_PATH)).is_true()


func test_non_qualifying_score_skips_name_entry() -> void:
	var m := _main()
	var scores: Scores = m.get("scores")
	var flow := _flow(m)
	assert_bool(scores != null and flow != null).is_true()
	if scores == null or flow == null:
		return
	var today := scores.today_start()
	for i in 10:
		scores.table.submit("ABC", 100 + i, today + i)
	_tap(m)
	m.arena.run_finished.emit(1, &"no_lives")
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)


func test_idle_run_returns_to_attract_without_result_or_score() -> void:
	var m := _main()
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	_tap(m)
	m.arena.run_finished.emit(0, &"idle")
	assert_int(flow.screen).is_equal(BoothFlow.Screen.ATTRACT)
	assert_bool(FileAccess.file_exists(SESSIONS_PATH)).is_true()


func test_returning_to_attract_replaces_the_old_run() -> void:
	var m := _main()
	var flow := _flow(m)
	assert_bool(flow != null).is_true()
	if flow == null:
		return
	_tap(m)
	var first := m.arena.run
	m.arena.run_finished.emit(0, &"no_lives")
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	await get_tree().process_frame
	flow.tick(0.6, {"move": Vector2.ZERO, "quack": false}) # the button rests first
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_object(m.arena.run).is_not_same(first)


func test_operator_menu_pauses_the_game_and_saves_changes() -> void:
	var m := _main()
	m.open_operator_menu()
	assert_bool(m.is_operator_menu_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	# Move to "Run length" (4 steps down) and shorten it.
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.RUN_CAP
	m.input_source = func() -> Dictionary: return {"move": Vector2.LEFT, "quack": false}
	m._process(DT)
	assert_float(m.tuning.run_time_cap).is_equal(60.0)
	assert_float(BoothConfig.load_from(BOOTH_PATH).run_cap).is_equal(60.0)
	m.close_operator_menu()
	assert_bool(get_tree().paused).is_false()


func test_toggle_hold_turns_two_taps_into_a_hold_during_play() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m) # starts play
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	_tap(m)
	assert_bool(m.call("_read_arena_input")["quack"]).is_true()
	_tap(m)
	assert_bool(m.call("_read_arena_input")["quack"]).is_false()


func _play_frames(m: Main, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		m._process(DT)
		m.arena._physics_process(DT)


func test_toggle_hold_needs_one_tap_to_charge_again_after_a_squeak() -> void:
	var m := _main()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	_tap(m) # starts play
	_tap(m) # latch: charging
	_play_frames(m, 0.1)
	assert_bool(m.arena.run.charge.is_charging()).is_true()
	_play_frames(m, 1.7) # held past full: the quack fizzles into a squeak
	assert_bool(m.arena.run.charge.is_charging()).is_false()
	_tap(m)
	_play_frames(m, 0.1)
	assert_bool(m.arena.run.charge.is_charging()).is_true()


func test_closing_the_operator_menu_with_the_button_does_not_start_a_run() -> void:
	var m := _main()
	m.open_operator_menu()
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.CLOSE
	_quack = true
	m._process(DT)
	assert_bool(m.is_operator_menu_open()).is_false()
	m._process(DT)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.ATTRACT)
	_quack = false
	m._process(DT)
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)


func test_resetting_scores_redraws_the_board_window_too() -> void:
	var m := _main()
	var before := m.board.redraws
	m.board.set("_board", auto_free(Leaderboard.new()))
	m.scores.reset()
	assert_int(m.board.redraws).is_greater(before)
	m.board.set("_board", null)


func test_a_tap_shorter_than_a_frame_still_quacks() -> void:
	# Down and up before the arena's next physics step: on a 120 Hz screen
	# every other frame has none, so the press must wait for it.
	var m := _main()
	_tap(m) # starts play
	_play_frames(m, 0.1)
	var quacks := []
	m.arena.run.quacked.connect(func(_p: Vector2, _r: float, _k: int) -> void: quacks.append(1))
	_quack = true
	m._process(DT)
	_quack = false
	m._process(DT)
	m._process(DT)
	_play_frames(m, 0.1)
	assert_int(quacks.size()).is_equal(1)


func test_a_tap_is_delivered_once_not_repeated() -> void:
	var m := _main()
	_tap(m)
	_play_frames(m, 0.1)
	_tap(m)
	assert_bool(m.call("_read_arena_input")["quack"]).is_true()
	assert_bool(m.call("_read_arena_input")["quack"]).is_false()


func test_the_press_that_starts_a_run_does_not_reach_the_duck() -> void:
	var m := _main()
	_tap(m)
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(m.call("_read_arena_input")["quack"]).is_false()


func test_losing_focus_lets_go_of_every_action() -> void:
	var m := _main()
	for action: StringName in Controls.KEYS:
		Input.action_press(action)
	m._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for action: StringName in Controls.KEYS:
		assert_bool(Input.is_action_pressed(action)).override_failure_message(action).is_false()
		Input.action_release(action)


func test_the_operator_menu_holds_the_music() -> void:
	var m := _main()
	var sound: Sound = m.get("_sound")
	_tap(m)
	m.open_operator_menu()
	assert_bool((sound.get("_music") as AudioStreamPlayer).stream_paused).is_true()
	m.close_operator_menu()
	assert_bool((sound.get("_music") as AudioStreamPlayer).stream_paused).is_false()


func test_turning_the_music_on_in_the_menu_reaches_the_paused_run() -> void:
	# Switched off and on again without leaving the menu: the run gets its music back.
	var m := _main()
	var sound: Sound = m.get("_sound")
	_tap(m)
	m.open_operator_menu()
	m.booth.music = false
	m.call("_apply_booth")
	m.booth.music = true
	m.call("_apply_booth")
	m.close_operator_menu()
	assert_bool((sound.get("_music") as AudioStreamPlayer).playing).is_true()


func test_no_music_survives_a_change_in_the_operator_menu() -> void:
	var m := _main()
	m.set("_no_music", true)
	m.open_operator_menu()
	var menu: OperatorMenu = m.get("_menu")
	menu.selected = OperatorMenu.Item.RUN_CAP
	m.input_source = func() -> Dictionary: return {"move": Vector2.LEFT, "quack": false}
	m._process(DT)
	m.close_operator_menu()
	assert_bool((m.get("_sound") as Sound).music_enabled).is_false()


func test_an_exported_build_ignores_developer_flags() -> void:
	var args := PackedStringArray(["--demo", "--take=3:10", "--grab=/tmp/x", "--screens-preview", "--board-window", "--no-music", "--qa"])
	assert_array(Array(Main.usable_args(args, true))).is_equal(["--board-window", "--no-music", "--qa"])
	assert_array(Array(Main.usable_args(args, false))).is_equal(Array(args))


func test_the_demo_bot_and_takes_keep_away_from_the_real_scores() -> void:
	assert_bool(Main.uses_own_files(PackedStringArray(["--demo"]), -1)).is_true()
	assert_bool(Main.uses_own_files(PackedStringArray([]), 3)).is_true()
	assert_bool(Main.uses_own_files(PackedStringArray(["--board-window"]), -1)).is_false()


func test_an_operator_menu_left_open_closes_by_itself() -> void:
	# Someone held Esc and walked away: the booth must not stay paused all day.
	var m := _main()
	m.open_operator_menu()
	for i in 59:
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_true()
	m._process(2.1) # the first frame of the 59 only noted the input
	assert_bool(m.is_operator_menu_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_using_the_operator_menu_keeps_it_open() -> void:
	var m := _main()
	m.open_operator_menu()
	for i in 150:
		m.input_source = func() -> Dictionary: return {"move": Vector2.DOWN if i % 10 == 0 else Vector2.ZERO, "quack": false}
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_true()


func test_midnight_on_the_name_screen_saves_on_the_new_day() -> void:
	var m := _main()
	var flow := _flow(m)
	_tap(m)
	m.arena.run_finished.emit(50, &"no_lives")
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	# The day rolls over while the player picks letters.
	m.scores.set("_today", int(Time.get_unix_time_from_system()) - 5)
	m.scores.set("_today_until_msec", Time.get_ticks_msec() + 60000)
	flow.tick(15.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_int(flow.last_rank).is_equal(1)


func test_qa_state_is_plain_json_on_every_screen() -> void:
	var m := _main()
	assert_str(m.qa_state()["screen"]).is_equal("attract")
	_tap(m)
	var state: Dictionary = JSON.parse_string(JSON.stringify(m.qa_state()))
	assert_str(state["screen"]).is_equal("play")
	assert_int(int(state["lives"])).is_equal(3)
	m.open_operator_menu()
	assert_bool(m.qa_state()["menu"]).is_true()


func test_qa_state_shows_the_run_as_a_player_sees_it() -> void:
	var m := _main()
	_tap(m)
	var run := m.arena.run
	run.spawning = false
	run.drifters.clear()
	var bug := DrifterState.new()
	bug.pos = Vector2(100, 50)
	bug.vel = Vector2(-32, 0)
	bug.radius = 6.0
	bug.value = 2
	bug.stun_left = 1.5
	var cursor := DrifterState.new()
	cursor.kind = DrifterState.Kind.CURSOR
	cursor.pos = Vector2(-6, 90)
	cursor.warn_left = 0.4
	run.drifters.append_array([bug, cursor])
	run.gauge.points = 5
	run.grace_left = 1.2
	m.arena._popup(Vector2(160, 60), "BUILD PASSED")
	m.arena._popups[0]["age"] = Arena.POPUP_TIME * 0.5 # half way up
	var state: Dictionary = JSON.parse_string(JSON.stringify(m.qa_state()))
	assert_int(int(state["bar"])).is_equal(5)
	assert_int(int(state["goal"])).is_equal(12)
	assert_int(int(state["size"])).is_equal(0)
	assert_float(float(state["radius"])).is_equal_approx(7.5, 0.01)
	assert_float(float(state["grace"])).is_equal_approx(1.2, 0.01)
	assert_float(float(state["bump"])).is_equal(0.0)
	assert_bool(state["charging"]).is_false()
	var seen: Array = state["drifters"]
	assert_int(seen.size()).is_equal(2)
	assert_str(seen[0]["kind"]).is_equal("bug")
	assert_float(float(seen[0]["x"])).is_equal(100.0)
	assert_float(float(seen[0]["vx"])).is_equal(-32.0)
	assert_float(float(seen[0]["r"])).is_equal(6.0)
	assert_float(float(seen[0]["stun"])).is_equal_approx(1.5, 0.01)
	assert_int(int(seen[0]["value"])).is_equal(2)
	assert_str(seen[1]["kind"]).is_equal("cursor")
	assert_float(float(seen[1]["warn"])).is_equal_approx(0.4, 0.01)
	# A name for each, so a check can follow one bug from frame to frame; and its look.
	assert_str(seen[0]["id"]).is_not_equal(seen[1]["id"])
	assert_str(seen[0]["look"]).is_equal("beetle")
	var words: Array = state["popups"]
	assert_int(words.size()).is_equal(1)
	assert_str(words[0]["text"]).is_equal("BUILD PASSED")
	assert_float(float(words[0]["y"])).is_less(60.0)


func test_qa_state_tells_which_part_of_each_screen_is_showing() -> void:
	var m := _main()
	var flow := _flow(m)
	var state: Dictionary = JSON.parse_string(JSON.stringify(m.qa_state()))
	assert_str(state["phase"]).is_equal("title")
	assert_float(float(state["volume"])).is_equal_approx(0.8, 0.001)
	assert_bool(state["shake"]).is_true()
	assert_bool(state["toggle_hold"]).is_false()
	flow.screen_time = 8.0
	assert_str(m.qa_state()["phase"]).is_equal("demo")
	assert_float(float(m.qa_state()["screen_time"])).is_equal(8.0)
	_tap(m)
	assert_str(m.qa_state()["phase"]).is_equal("")
	flow.run_finished(7, &"workday_over", 0)
	assert_bool(m.qa_state()["takes_press"]).is_false()
	assert_int(int(m.qa_state()["eaten"])).is_equal(0)
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	state = JSON.parse_string(JSON.stringify(m.qa_state()))
	assert_str(state["screen"]).is_equal("name")
	assert_int(int(state["slot"])).is_equal(0)
	assert_int(int(state["name_left"])).is_equal(15)
	m.open_operator_menu()
	assert_bool(m.qa_state()["reset_armed"]).is_false()


func test_qa_state_counts_the_sounds_played() -> void:
	var m := _main()
	var before := int(m.qa_state()["sfx_n"])
	_tap(m)
	var state: Dictionary = JSON.parse_string(JSON.stringify(m.qa_state()))
	assert_int(int(state["sfx_n"])).is_equal(before + 1)
	assert_str((state["sfx"] as Array)[-1]).is_equal("confirm")
	assert_bool(state["music_on"]).is_true()
	m.open_operator_menu()
	assert_bool(m.qa_state()["music_on"]).is_false()


func test_yesterdays_scores_do_not_keep_a_player_off_todays_board() -> void:
	var m := _main()
	for i in 10:
		m.scores.table.submit("OLD", 900 + i, 1000 + i)
	_tap(m)
	m.arena.run_finished.emit(5, &"no_lives")
	_flow(m).tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.NAME)


func test_music_plays_only_during_a_run() -> void:
	var m := _main()
	var sound: Sound = m.get("_sound")
	assert_bool(sound.get("_want_music")).is_false()
	_tap(m)
	assert_bool(sound.get("_want_music")).is_true()
	m.arena.run_finished.emit(5, &"no_lives")
	assert_bool(sound.get("_want_music")).is_false()


func test_booth_settings_never_touch_the_shared_tuning() -> void:
	var m := _main()
	assert_object(m.tuning).is_not_same(load("res://data/tuning.tres"))


func test_a_flickering_stick_does_not_hold_the_operator_menu() -> void:
	var m := _main()
	m.open_operator_menu()
	for i in 185:
		m.input_source = func() -> Dictionary: return {"move": Vector2(0.49 if i % 2 else 0.51, 0.0), "quack": false}
		m._process(1.0)
	assert_bool(m.is_operator_menu_open()).is_false()


func test_a_direction_held_as_the_menu_opens_changes_nothing() -> void:
	var m := _main()
	m.input_source = func() -> Dictionary: return {"move": Vector2.LEFT, "quack": false}
	m._process(DT)
	var volume := m.booth.volume
	m.open_operator_menu()
	for i in 5:
		m._process(DT)
	assert_float(m.booth.volume).is_equal(volume)


func test_esc_held_after_closing_the_menu_does_not_open_it_again() -> void:
	var m := _main()
	m.open_operator_menu()
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	Input.flush_buffered_events()
	for i in 50:
		m._process(0.1)
	assert_bool(m.is_operator_menu_open()).is_false()
	esc = esc.duplicate()
	esc.pressed = false
	Input.parse_input_event(esc)
	Input.flush_buffered_events()


func test_qa_windows_is_plain_json_without_a_board_window() -> void:
	var m := _main()
	var state: Dictionary = JSON.parse_string(JSON.stringify(m.call("_qa_windows")))
	assert_array(state["board"]).is_empty()
	assert_int(int(state["board_screen"])).is_equal(-1)
	assert_int((state["window"] as Array).size()).is_equal(4)


func test_the_name_screen_and_the_board_know_the_place_and_the_score() -> void:
	var m := _main()
	var flow := _flow(m)
	for i in 10:
		m.scores.table.submit("ANN", 100 + i, int(Time.get_unix_time_from_system()))
	flow.run_finished(105, &"no_lives", m.scores.today_start())
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int((m.get("_view") as NameEntry).place).is_equal(6)
	flow.to_attract()
	flow.run_finished(34, &"no_lives", m.scores.today_start())
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(flow.screen).is_equal(BoothFlow.Screen.BOARD)
	assert_int((m.get("_view") as Leaderboard).own_score).is_equal(34)


## A run ends with `score` and its result times out: the name screen is up.
func _to_name_screen(m: Main, score := 50) -> void:
	_tap(m)
	m.arena.run_finished.emit(score, &"no_lives")
	_flow(m).tick(6.1, {"move": Vector2.ZERO, "quack": false})
	assert_int(_flow(m).screen).is_equal(BoothFlow.Screen.NAME)


func _saved() -> Array[Dictionary]:
	var scores := Scores.new()
	scores.path = SCORES_PATH
	scores.load_table()
	return scores.table.top(10)


func test_a_direction_held_from_the_run_does_not_change_the_letters() -> void:
	var m := _main()
	_tap(m)
	_move = Vector2.UP
	m._process(DT)
	m.arena.run_finished.emit(50, &"no_lives")
	for i in int(7.0 / DT): # the result times out with the stick still held
		m._process(DT)
	var flow := _flow(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.NAME)
	for i in 60:
		m._process(DT)
	assert_str(flow.picker.name()).is_equal("AAA")
	_move = Vector2.ZERO
	m._process(DT)
	_move = Vector2.UP
	m._process(DT)
	assert_str(flow.picker.name()).is_equal("BAA")


## A run with the button held until the duck is charging.
func _charging_run(m: Main, quacks: Array) -> void:
	_tap(m)
	m.arena.run.quacked.connect(func(_p: Vector2, _r: float, _k: int) -> void: quacks.append(1))
	_quack = true
	_play_frames(m, 0.3)
	assert_bool(m.arena.run.charge.is_charging()).is_true()


func test_closing_the_operator_menu_does_not_fire_the_charge() -> void:
	var m := _main()
	var quacks := []
	_charging_run(m, quacks)
	m.open_operator_menu()
	_quack = false # let go while the menu was open
	m._process(DT)
	m.close_operator_menu()
	m.arena._physics_process(DT) # a physics step may come before the next frame
	_play_frames(m, 0.3)
	assert_int(quacks.size()).is_equal(0)


func test_closing_the_menu_with_the_button_does_not_fire_the_charge() -> void:
	var m := _main()
	var quacks := []
	_charging_run(m, quacks)
	m.open_operator_menu()
	_quack = false
	m._process(DT)
	(m.get("_menu") as OperatorMenu).selected = OperatorMenu.Item.CLOSE
	_quack = true
	m._process(DT)
	assert_bool(m.is_operator_menu_open()).is_false()
	m.arena._physics_process(DT)
	_play_frames(m, 0.3)
	_quack = false
	_play_frames(m, 0.3)
	assert_int(quacks.size()).is_equal(0)


func test_after_the_menu_the_button_quacks_again() -> void:
	var m := _main()
	var quacks := []
	_charging_run(m, quacks)
	m.open_operator_menu()
	_quack = false
	m._process(DT)
	m.close_operator_menu()
	_play_frames(m, 0.3)
	_quack = true
	_play_frames(m, 0.3)
	_quack = false
	_play_frames(m, 0.3)
	assert_int(quacks.size()).is_equal(1)


func test_closing_the_game_on_the_name_screen_saves_the_letters_shown() -> void:
	var m := _main()
	_to_name_screen(m)
	_move = Vector2.UP
	m._process(DT)
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST) # asked twice, saved once
	var saved := _saved()
	assert_int(saved.size()).is_equal(1)
	assert_str(saved[0]["name"]).is_equal("BAA")
	assert_int(int(saved[0]["score"])).is_equal(50)


func test_closing_the_game_on_a_top_ten_result_saves_the_score() -> void:
	var m := _main()
	_tap(m)
	m.arena.run_finished.emit(50, &"no_lives")
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var saved := _saved()
	assert_int(saved.size()).is_equal(1)
	assert_str(saved[0]["name"]).is_equal("AAA")


func test_closing_the_game_elsewhere_saves_no_score() -> void:
	var m := _main()
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_tap(m)
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	m.arena.run_finished.emit(0, &"no_lives")
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_array(_saved()).is_empty()


## Each menu item really changes the running game, and the change is on disk.
func test_every_menu_item_changes_the_game_and_is_saved() -> void:
	var m := _main()
	_tap(m) # a run, so there is music and an arena to change
	var bus := AudioServer.get_bus_index(&"Master")
	var sound: Sound = m.get("_sound")
	m.open_operator_menu()
	var menu: OperatorMenu = m.get("_menu")
	menu.screen_count = 2
	var flip := func(item: OperatorMenu.Item, arrow: Vector2) -> BoothConfig:
		menu.selected = item
		_move = Vector2.ZERO
		m._process(DT)
		_move = arrow
		m._process(DT)
		_move = Vector2.ZERO
		return BoothConfig.load_from(BOOTH_PATH)
	assert_float(flip.call(OperatorMenu.Item.VOLUME, Vector2.LEFT).volume).is_equal_approx(0.7, 0.001)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(linear_to_db(0.7), 0.01)
	assert_bool(flip.call(OperatorMenu.Item.MUSIC, Vector2.RIGHT).music).is_false()
	assert_bool(sound.music_enabled).is_false()
	assert_bool(flip.call(OperatorMenu.Item.SHAKE, Vector2.RIGHT).shake).is_false()
	assert_bool(m.arena.shake_enabled).is_false()
	assert_bool(flip.call(OperatorMenu.Item.HOLD, Vector2.RIGHT).toggle_hold).is_true()
	assert_bool((m.get("_hold") as HoldToggle).enabled).is_true()
	assert_float(flip.call(OperatorMenu.Item.RUN_CAP, Vector2.RIGHT).run_cap).is_equal(120.0)
	assert_float(m.tuning.run_time_cap).is_equal(120.0)
	assert_int(flip.call(OperatorMenu.Item.SCREEN, Vector2.RIGHT).screen).is_equal(1)
	assert_bool(flip.call(OperatorMenu.Item.FULLSCREEN, Vector2.RIGHT).fullscreen).is_false()
	m.scores.submit("ANN", 9)
	menu.selected = OperatorMenu.Item.RESET
	for press in [true, false, true, false]:
		_quack = press
		m._process(DT)
	assert_array(_saved()).is_empty()
	menu.selected = OperatorMenu.Item.CLOSE
	_quack = true
	m._process(DT)
	assert_bool(m.is_operator_menu_open()).is_false()
	AudioServer.set_bus_volume_db(bus, 0.0)


func test_the_next_player_starts_clean() -> void:
	var m := _main()
	var flow := _flow(m)
	var sound: Sound = m.get("_sound")
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	# The first player: a latched button, a quack not yet read and a name.
	_tap(m)
	_tap(m)
	m.arena.run_finished.emit(50, &"no_lives")
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	m._process(DT)
	_move = Vector2.UP
	m._process(DT)
	assert_str(flow.picker.name()).is_equal("BAA")
	_move = Vector2.ZERO
	flow.to_attract()
	flow.tick(0.6, {"move": Vector2.ZERO, "quack": false})
	# The second player.
	_tap(m)
	assert_int(flow.screen).is_equal(BoothFlow.Screen.PLAY)
	assert_bool(m.call("_read_arena_input")["quack"]).is_false()
	_play_frames(m, 0.1)
	assert_bool(m.arena.run.charge.is_charging()).is_false()
	_tap(m) # one tap latches: nothing was left latched
	_play_frames(m, 0.1)
	assert_bool(m.arena.run.charge.is_charging()).is_true()
	m.arena.run_finished.emit(40, &"no_lives")
	flow.tick(6.1, {"move": Vector2.ZERO, "quack": false})
	var blips := sound.played.count(&"blip")
	m._process(DT)
	m._process(DT)
	assert_str(flow.picker.name()).is_equal("AAA")
	assert_int(flow.picker.slot).is_equal(0)
	assert_int(sound.played.count(&"blip")).is_equal(blips) # no blip for a name nobody changed


func test_a_new_day_starts_while_the_game_is_on() -> void:
	var m := _main()
	var real := m.scores.today_start()
	# Yesterday's answer, still cached, and its second is over.
	m.scores.set("_today", real - 86400)
	m.scores.set("_today_until_msec", Time.get_ticks_msec())
	assert_int(m.scores.today_start()).is_equal(real)


func test_the_title_follows_the_quack_button_setting() -> void:
	var m := _main()
	assert_bool((m.get("_view") as Attract).toggle_hold).is_false()
	m.booth.toggle_hold = true
	m.call("_apply_booth")
	assert_bool((m.get("_view") as Attract).toggle_hold).is_true()
	_flow(m).to_attract()
	assert_bool((m.get("_view") as Attract).toggle_hold).is_true()


func test_the_result_knows_what_took_the_last_life() -> void:
	var m := _main()
	_tap(m)
	m.arena.run.life_lost.emit(&"cursor")
	m.arena.run.life_lost.emit(&"build_failed")
	m.arena.run_finished.emit(5, &"no_lives")
	assert_str(String((m.get("_view") as ResultLogbook).last_loss)).is_equal("build_failed")


## The web page starts a run on a click or tap anywhere on the title. With the
## operator menu over it the same click would press a menu row.
func test_the_page_is_told_when_the_menu_covers_the_title() -> void:
	var m := _main()
	assert_str(m.page_screen()).is_equal("attract")
	m.open_operator_menu()
	assert_str(m.page_screen()).is_equal("menu")
	m.close_operator_menu()
	assert_str(m.page_screen()).is_equal("attract")
