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


func test_button_moves_to_the_next_letter_before_it_saves() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_false()
	assert_int(picker.slot).is_equal(1)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_false()
	assert_int(picker.slot).is_equal(2)
	assert_bool(picker.tick(0.016, Vector2.ZERO, true)).is_true()
	assert_str(picker.name()).is_equal("BAA")


func test_held_arrow_repeats_after_a_pause() -> void:
	var picker := NamePicker.new()
	picker.tick(0.016, Vector2.UP, false) # B at once
	for i in 20: # 0.32 s more: still inside the pause
		picker.tick(0.016, Vector2.UP, false)
	assert_str(picker.name()).is_equal("BAA")
	for i in 30: # 0.48 s of repeats at 0.12 s
		picker.tick(0.016, Vector2.UP, false)
	# About four repeats; the exact count depends on float rounding at the edges.
	assert_int(NamePicker.ALPHABET.find(picker.name().substr(0, 1))).is_between(4, 6)
	assert_bool(picker.last_slot()).is_false()


func test_a_rude_name_is_saved_as_qck() -> void:
	for word in NamePicker.BLOCKED:
		assert_str(NamePicker.clean(word)).override_failure_message(word).is_equal("QCK")
	for word in ["AAA", "BOB", "DCK", "ELE", "QCK", "ZZZ"]:
		assert_str(NamePicker.clean(word)).is_equal(word)


func test_every_blocked_name_can_be_typed() -> void:
	# A blocked word that is not three A-Z letters would never match anything.
	for word: String in NamePicker.BLOCKED:
		assert_str(ScoreTable.clean_name(word)).is_equal("QCK")
		assert_int(word.length()).is_equal(3)


func test_a_long_hitch_does_not_make_a_held_arrow_race() -> void:
	# After a freeze of 10 s the letters must not catch up on every missed repeat.
	var p := NamePicker.new()
	p.tick(0.016, Vector2.UP, false)
	p.tick(10.0, Vector2.UP, false)
	var after := p.name()
	for i in 5: # 80 ms: less than one repeat
		p.tick(0.016, Vector2.UP, false)
	assert_str(p.name()).is_equal(after)
