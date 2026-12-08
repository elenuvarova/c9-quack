extends GdUnitTestSuite
## Arrow-key selection for the three-letter leaderboard name.


func test_up_advances_the_current_letter() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")


func test_down_wraps_a_to_z() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.DOWN, false)
	assert_str(picker.name()).is_equal("ZAA")


func test_right_changes_the_active_cell() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.RIGHT, false)
	assert_int(picker.slot).is_equal(1)
	picker.tick(0.016, Vector2.ZERO, false)
	picker.tick(0.016, Vector2.RIGHT, false)
	assert_int(picker.slot).is_equal(2)


func test_button_confirms_after_moving_to_the_third_cell() -> void:
	var picker := NamePicker.new()
	for i in 2:
		picker.tick(0.016, Vector2.RIGHT, false)
		picker.tick(0.016, Vector2.ZERO, false)
	assert_int(picker.slot).is_equal(2)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_true()
