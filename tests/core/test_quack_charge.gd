extends GdUnitTestSuite
## Quack charge: tap = small wave, hold up to 1 s = bigger wave, hold too long = sad squeak.


func _charge() -> QuackCharge:
	return QuackCharge.new(Tuning.new())


func test_tap_gives_smallest_wave() -> void:
	var q := _charge()
	assert_bool(q.press()).is_true()
	assert_float(q.release()).is_equal_approx(22.0, 0.001)


func test_half_second_hold_gives_middle_wave() -> void:
	var q := _charge()
	q.press()
	q.tick(0.5)
	assert_float(q.release()).is_equal_approx(43.0, 0.001)


func test_full_second_hold_gives_biggest_wave() -> void:
	var q := _charge()
	q.press()
	q.tick(1.0)
	assert_float(q.release()).is_equal_approx(64.0, 0.001)


func test_holding_past_full_keeps_biggest_wave_until_overhold() -> void:
	var q := _charge()
	q.press()
	assert_float(q.tick(1.0)).is_equal(0.0)
	assert_float(q.tick(0.55)).is_equal(0.0)
	assert_float(q.release()).is_equal_approx(64.0, 0.001)


func test_overhold_squeaks_small_and_resets() -> void:
	var q := _charge()
	q.press()
	q.tick(1.0)
	assert_float(q.tick(0.7)).is_equal_approx(22.0, 0.001)
	assert_bool(q.is_charging()).is_false()
	assert_float(q.release()).is_equal(0.0)


func test_cannot_press_again_during_cooldown() -> void:
	var q := _charge()
	q.press()
	q.release()
	q.tick(0.2)
	assert_bool(q.press()).is_false()
	q.tick(0.1)
	assert_bool(q.press()).is_true()


func test_squeak_also_starts_cooldown() -> void:
	var q := _charge()
	q.press()
	q.tick(1.7)
	assert_bool(q.press()).is_false()


func test_fill_reports_charge_progress() -> void:
	var q := _charge()
	assert_float(q.fill()).is_equal(0.0)
	q.press()
	q.tick(0.25)
	assert_float(q.fill()).is_equal_approx(0.25, 0.001)
	q.tick(2.0)
	assert_float(q.fill()).is_equal(0.0)


func test_cancel_drops_the_charge_without_a_wave() -> void:
	var q := _charge()
	q.press()
	q.tick(0.5)
	q.cancel()
	assert_bool(q.is_charging()).is_false()
	assert_float(q.release()).is_equal(0.0)
