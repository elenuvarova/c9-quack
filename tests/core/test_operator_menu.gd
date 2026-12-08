extends GdUnitTestSuite
## Operator menu: arrows choose and change, held arrows step once, reset needs
## a second press, close closes.


func _menu() -> OperatorMenu:
	return OperatorMenu.new(BoothConfig.new(), 2)


func test_down_moves_and_wraps_around() -> void:
	var m := _menu()
	m.tick(Vector2.UP, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.CLOSE)
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.VOLUME)


func test_holding_an_arrow_steps_once() -> void:
	var m := _menu()
	for i in 10:
		m.tick(Vector2.DOWN, false)
	assert_int(m.selected).is_equal(OperatorMenu.Item.MUSIC)


func test_left_and_right_change_the_selected_setting() -> void:
	var m := _menu()
	assert_str(String(m.tick(Vector2.LEFT, false))).is_equal("changed")
	assert_float(m.config.volume).is_equal_approx(0.7, 0.0001)
	m.selected = OperatorMenu.Item.HOLD
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.RIGHT, false)
	assert_bool(m.config.toggle_hold).is_true()


func test_reset_needs_a_second_press_and_moving_away_disarms() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.RESET
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("")
	assert_bool(m.reset_armed).is_true()
	m.tick(Vector2.ZERO, false)
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("reset")
	m.tick(Vector2.ZERO, false)
	m.tick(Vector2.ZERO, true)
	m.tick(Vector2.DOWN, false)
	assert_bool(m.reset_armed).is_false()


func test_close_item_closes() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.CLOSE
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("close")


func test_every_item_has_a_row() -> void:
	assert_int(_menu().rows().size()).is_equal(OperatorMenu.Item.size())


func test_fullscreen_item_toggles_and_shows_its_state() -> void:
	var m := _menu()
	m.selected = OperatorMenu.Item.FULLSCREEN
	assert_str(m.rows()[OperatorMenu.Item.FULLSCREEN][0]).is_equal("Fullscreen")
	assert_str(m.rows()[OperatorMenu.Item.FULLSCREEN][1]).is_equal("on")
	assert_str(String(m.tick(Vector2.RIGHT, false))).is_equal("changed")
	assert_bool(m.config.fullscreen).is_false()
	m.tick(Vector2.ZERO, false)
	assert_str(String(m.tick(Vector2.ZERO, true))).is_equal("changed")
	assert_bool(m.config.fullscreen).is_true()
