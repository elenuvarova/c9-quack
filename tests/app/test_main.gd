extends GdUnitTestSuite
## Short loop: title → play → score → play again.

const DT := 1.0 / 60.0

var _quack := false


func _main() -> Main:
	var m: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	m.session_log_path = "user://test_main_sessions.csv"
	m.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "quack": _quack}
	add_child(m)
	_quack = false
	m._process(DT) # the button starts released (a button held at launch is ignored)
	return m


func _tap(m: Main) -> void:
	_quack = true
	m._process(DT)
	_quack = false
	m._process(DT)


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_main_sessions.csv"))


func test_button_held_at_launch_does_not_start() -> void:
	_quack = true
	var m: Main = auto_free(load("res://scenes/main.tscn").instantiate())
	m.session_log_path = "user://test_main_sessions.csv"
	m.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "quack": _quack}
	add_child(m)
	m._process(DT)
	assert_int(m.screen).is_equal(Main.Screen.TITLE)
	_quack = false


func test_starts_on_the_title() -> void:
	assert_int(_main().screen).is_equal(Main.Screen.TITLE)


func test_button_starts_a_run() -> void:
	var m := _main()
	_tap(m)
	assert_int(m.screen).is_equal(Main.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_demo_pilot_starts_and_plays() -> void:
	var m := _main()
	m.use_demo_pilot()
	for i in 180:
		m._process(DT)
	assert_int(m.screen).is_equal(Main.Screen.PLAY)
	assert_object(m.arena.run).is_not_null()


func test_end_of_run_shows_the_score_and_logs_it() -> void:
	var m := _main()
	_tap(m)
	m.arena.run_finished.emit(17, &"no_lives")
	assert_int(m.screen).is_equal(Main.Screen.SCORE)
	assert_int(m.last_score).is_equal(17)
	assert_bool(FileAccess.file_exists("user://test_main_sessions.csv")).is_true()


func test_score_screen_ignores_the_button_for_a_moment() -> void:
	var m := _main()
	_tap(m)
	m.arena.run_finished.emit(5, &"no_lives")
	_tap(m)
	assert_int(m.screen).is_equal(Main.Screen.SCORE)
	for i in 70:
		m._process(DT)
	_tap(m)
	assert_int(m.screen).is_equal(Main.Screen.PLAY)


func test_holding_the_button_through_the_end_does_not_restart() -> void:
	var m := _main()
	_tap(m)
	_quack = true
	m._process(DT)
	m.arena.run_finished.emit(5, &"no_lives")
	for i in 120:
		m._process(DT)
	assert_int(m.screen).is_equal(Main.Screen.SCORE)


func test_new_run_is_a_fresh_run() -> void:
	var m := _main()
	_tap(m)
	var first := m.arena.run
	m.arena.run_finished.emit(5, &"no_lives")
	for i in 70:
		m._process(DT)
	_tap(m)
	assert_object(m.arena.run).is_not_same(first)
