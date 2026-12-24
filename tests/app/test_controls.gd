extends GdUnitTestSuite
## Arrows, WASD and a gamepad move; space, enter, Z and pad A quack.


func before_test() -> void:
	Controls.ensure()


func test_all_actions_exist() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"quack"]:
		assert_bool(InputMap.has_action(action)).override_failure_message(str(action)).is_true()


func _has_key(action: StringName, key: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == key:
			return true
	return false


func test_arrows_and_wasd_move() -> void:
	assert_bool(_has_key(&"move_left", KEY_LEFT)).is_true()
	assert_bool(_has_key(&"move_left", KEY_A)).is_true()
	assert_bool(_has_key(&"move_up", KEY_UP)).is_true()
	assert_bool(_has_key(&"move_up", KEY_W)).is_true()


func test_quack_keys() -> void:
	for key in [KEY_SPACE, KEY_ENTER, KEY_Z]:
		assert_bool(_has_key(&"quack", key)).override_failure_message(str(key)).is_true()


func test_gamepad_a_quacks() -> void:
	var found := false
	for e in InputMap.action_get_events(&"quack"):
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
			found = true
	assert_bool(found).is_true()


func test_ensure_twice_does_not_duplicate_events() -> void:
	var before := InputMap.action_get_events(&"quack").size()
	Controls.ensure()
	assert_int(InputMap.action_get_events(&"quack").size()).is_equal(before)


func _pad_button(device: int, button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = pressed
	return e


func test_any_gamepad_quacks_not_only_the_first() -> void:
	# A second pad, or an arcade encoder behind a "phantom" device 0, must still play.
	for device in [0, 1, 3]:
		assert_bool(InputMap.event_is_action(_pad_button(device, JOY_BUTTON_A, true), &"quack")) \
			.override_failure_message("device %d" % device).is_true()


func test_any_gamepad_moves() -> void:
	for device in [0, 1, 3]:
		var stick := InputEventJoypadMotion.new()
		stick.device = device
		stick.axis = JOY_AXIS_LEFT_X
		stick.axis_value = -1.0
		assert_bool(InputMap.event_is_action(stick, &"move_left")).override_failure_message("stick %d" % device).is_true()
		assert_bool(InputMap.event_is_action(_pad_button(device, JOY_BUTTON_DPAD_UP, true), &"move_up")) \
			.override_failure_message("d-pad %d" % device).is_true()


func test_every_face_and_shoulder_button_quacks() -> void:
	# Whichever input the big booth button is wired to.
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START]:
		assert_bool(InputMap.event_is_action(_pad_button(0, button, true), &"quack")) \
			.override_failure_message("button %d" % button).is_true()


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _space(pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SPACE
	e.keycode = KEY_SPACE
	e.pressed = pressed
	return e


func test_a_pad_with_a_button_held_down_does_not_block_the_others() -> void:
	# A second gamepad lies face down on the table all day.
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, true))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(Controls.read(1000)["quack"]).is_true()
	assert_bool(Controls.read(1000 + Controls.STUCK_MSEC)["quack"]).is_false()
	_send(_space(true))
	assert_bool(Controls.read(20000)["quack"]).is_true()
	_send(_space(false))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(Controls.read(20100)["quack"]).is_false()
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.read(20200)
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, true)) # picked up again
	assert_bool(Controls.read(20300)["quack"]).is_true()
	_send(_pad_button(1, JOY_BUTTON_LEFT_SHOULDER, false))
	Controls.read(20400)


func test_losing_focus_keeps_what_a_gamepad_holds() -> void:
	_send(_pad_button(0, JOY_BUTTON_DPAD_RIGHT, true))
	Controls.release_keys()
	assert_float(Controls.read()["move"].x).is_greater(0.5)
	_send(_pad_button(0, JOY_BUTTON_DPAD_RIGHT, false))


## A cheap arcade encoder has no mapping: its big button can be any number.
func test_every_button_but_the_d_pad_quacks() -> void:
	for button in 32:
		var dpad: bool = button >= JOY_BUTTON_DPAD_UP and button <= JOY_BUTTON_DPAD_RIGHT
		assert_bool(InputMap.event_is_action(_pad_button(0, button, true), &"quack")) \
			.override_failure_message("button %d" % button).is_equal(not dpad)


func test_a_raw_encoder_button_reaches_the_game() -> void:
	_send(_pad_button(0, 8 as JoyButton, true))
	await get_tree().process_frame
	assert_bool(Controls.read(50000)["quack"]).is_true()
	_send(_pad_button(0, 8 as JoyButton, false))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(Controls.read(50100)["quack"]).is_false()
