extends GdUnitTestSuite
## The numbers the game ships with are the ones docs/design.md promises.
## A change to the balance has to change both.


func _shipped() -> Tuning:
	return load("res://data/tuning.tres") as Tuning


func _check(promised: Dictionary) -> void:
	var tuning := _shipped()
	for field: String in promised:
		assert_that(tuning.get(field)).override_failure_message("%s is %s, docs/design.md says %s" % [field, tuning.get(field), promised[field]]) \
				.is_equal(promised[field])


func test_the_quack_and_the_combo() -> void:
	_check({quack_radius_min = 22.0, quack_radius_max = 64.0, quack_charge_time = 1.0, quack_overhold = 0.6,
		quack_cooldown = 0.25, stun_time = 2.5, combo_min = 2})


func test_the_build_bar_and_the_duck() -> void:
	_check({level_goal_base = 12, level_goal_step = 4, feature_penalty = 3, bug_value = PackedInt32Array([1, 2, 4]),
		duck_radius = PackedFloat32Array([7.5, 11.0, 14.5, 18.0]), duck_hurt_radius = PackedFloat32Array([7.0, 9.0, 12.0, 15.0]),
		lives = 3, respawn_grace = 1.5, bump_time = 0.5})


func test_what_arrives_when() -> void:
	_check({opening_time = 8.0, speedup_from_level = 5, speedup_per_level = 0.06,
		bug_look_weights = PackedInt32Array([55, 15, 15, 15])})
	assert_array(_shipped().kind_weights).is_equal([
		PackedInt32Array([100, 0, 0, 0]),
		PackedInt32Array([75, 25, 0, 0]),
		PackedInt32Array([60, 25, 15, 0]),
		PackedInt32Array([50, 25, 15, 10]),
		PackedInt32Array([40, 30, 18, 12]),
	])


func test_fairness_and_run_length() -> void:
	_check({field = Rect2(0, 12, 320, 168), cursor_warning = 0.6, hazard_hit_scale = 0.8, food_hit_scale = 1.2,
		run_time_cap = 90.0, idle_limit = 20.0})


func test_the_booth_screens() -> void:
	_check({attract_title_time = 7.0, attract_demo_time = 8.0, attract_board_time = 5.0, result_time = 6.0,
		board_time = 6.0, screen_idle_limit = 15.0, name_time_max = 60.0})
