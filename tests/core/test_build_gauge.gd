extends GdUnitTestSuite
## Build bar: fills with eaten bugs, levels up when full, costs a life when spoiled while empty.


func _gauge() -> BuildGauge:
	return BuildGauge.new(Tuning.new())


func test_starts_empty_at_level_one_with_goal_twelve() -> void:
	var g := _gauge()
	assert_int(g.points).is_equal(0)
	assert_int(g.level).is_equal(1)
	assert_int(g.goal()).is_equal(12)


func test_add_below_goal_only_fills() -> void:
	var g := _gauge()
	assert_int(g.add(11)).is_equal(BuildGauge.Outcome.NONE)
	assert_int(g.points).is_equal(11)


func test_reaching_goal_levels_up_and_empties() -> void:
	var g := _gauge()
	g.add(11)
	assert_int(g.add(1)).is_equal(BuildGauge.Outcome.LEVEL_UP)
	assert_int(g.level).is_equal(2)
	assert_int(g.points).is_equal(0)
	assert_int(g.goal()).is_equal(16)


func test_overflow_carries_into_next_level() -> void:
	var g := _gauge()
	g.add(10)
	assert_int(g.add(4)).is_equal(BuildGauge.Outcome.LEVEL_UP)
	assert_int(g.points).is_equal(2)


func test_spoil_on_empty_bar_costs_a_life() -> void:
	var g := _gauge()
	assert_int(g.spoil(3)).is_equal(BuildGauge.Outcome.LIFE_LOST)
	assert_int(g.points).is_equal(0)


func test_spoil_partly_filled_bar_drains_to_zero_without_life_loss() -> void:
	var g := _gauge()
	g.add(2)
	assert_int(g.spoil(3)).is_equal(BuildGauge.Outcome.NONE)
	assert_int(g.points).is_equal(0)


func test_spoil_never_lowers_level() -> void:
	var g := _gauge()
	g.add(12)
	g.spoil(3)
	assert_int(g.level).is_equal(2)


func test_fill_ratio() -> void:
	var g := _gauge()
	g.add(6)
	assert_float(g.fill()).is_equal_approx(0.5, 0.0001)
