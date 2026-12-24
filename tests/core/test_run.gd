extends GdUnitTestSuite
## One whole run of Quack, stepped by hand. Spawning is switched off so each
## test places exactly the drifters it needs.

const DT := 1.0 / 60.0


func _run() -> Run:
	var r := Run.new(Tuning.new(), 1)
	r.spawning = false
	return r


func _has_property(object: Object, property_name: String) -> bool:
	for property in object.get_property_list():
		if property["name"] == property_name:
			return true
	return false


func _add(r: Run, kind: DrifterState.Kind, at: Vector2, vel := Vector2.ZERO) -> DrifterState:
	var d := DrifterState.new()
	d.kind = kind
	d.pos = at
	d.vel = vel
	d.radius = 4.0 if kind == DrifterState.Kind.BUG else 6.0
	d.value = 1
	r.drifters.append(d)
	return d


func _wait(r: Run, seconds: float, move := Vector2.ZERO, held := false) -> void:
	for i in int(round(seconds / DT)):
		r.step(DT, move, held)


func _quack(r: Run) -> void:
	r.step(DT, Vector2.ZERO, true)
	r.step(DT, Vector2.ZERO, false)


func test_duck_starts_in_the_centre_with_three_lives() -> void:
	var r := _run()
	assert_vector(r.duck_pos).is_equal(Tuning.new().field.get_center())
	assert_int(r.lives).is_equal(3)
	assert_int(r.score).is_equal(0)


func test_duck_cannot_leave_the_field() -> void:
	var r := _run()
	_wait(r, 6.0, Vector2.LEFT)
	_wait(r, 6.0, Vector2.UP)
	var f := Tuning.new().field
	assert_float(r.duck_pos.x).is_equal_approx(f.position.x + r.duck_radius(), 0.01)
	assert_float(r.duck_pos.y).is_equal_approx(f.position.y + r.duck_radius() * Run.DUCK_TALL, 0.01)


func test_diagonal_is_not_faster_than_straight() -> void:
	var a := _run()
	var b := _run()
	_wait(a, 0.5, Vector2(1, 0))
	_wait(b, 0.5, Vector2(1, 1))
	var start := Tuning.new().field.get_center()
	assert_float((b.duck_pos - start).length()).is_equal_approx((a.duck_pos - start).length(), 0.01)


func test_duck_stands_still_while_charging() -> void:
	var r := _run()
	var start := r.duck_pos
	_wait(r, 0.5, Vector2.RIGHT, true)
	assert_vector(r.duck_pos).is_equal(start)


## ConSumo rule: food is eaten by touch, flying or not.
func test_walking_into_a_flying_bug_eats_it() -> void:
	var r := _run()
	var bug := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(30, 0))
	bug.value = 2
	_wait(r, 0.4, Vector2.RIGHT)
	assert_int(r.score).is_equal(2)
	assert_bool(r.drifters.has(bug)).is_false()


func test_a_flying_feature_touching_the_duck_drains_the_build() -> void:
	var r := _run()
	r.gauge.add(5)
	_add(r, DrifterState.Kind.FEATURE, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.gauge.points).is_equal(2)
	assert_int(r.lives).is_equal(3)


func test_the_quack_leaves_hazards_alone() -> void:
	var r := _run()
	var feature := _add(r, DrifterState.Kind.FEATURE, r.duck_pos + Vector2(20, 0), Vector2(10, 0))
	var cursor := _add(r, DrifterState.Kind.CURSOR, r.duck_pos + Vector2(-20, 0), Vector2(-10, 0))
	_quack(r)
	assert_bool(feature.is_knocked_down()).is_false()
	assert_vector(feature.vel).is_equal(Vector2(10, 0))
	assert_vector(cursor.vel).is_equal(Vector2(-10, 0))


func test_quack_knocks_a_bug_down_and_it_flies_on_later() -> void:
	var r := _run()
	var bug := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, 0), Vector2(20, 0))
	_quack(r)
	assert_float(bug.stun_left).is_greater(2.4)
	var lying_at := bug.pos
	_wait(r, 2.3)
	assert_vector(bug.pos).is_equal(lying_at)
	_wait(r, 0.5)
	assert_bool(bug.is_airborne()).is_true()
	assert_float(bug.vel.length()).is_equal_approx(20.0, 0.001)


func test_quack_misses_what_is_outside_the_wave() -> void:
	var r := _run()
	var bug := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(40, 0))
	_quack(r)
	assert_bool(bug.is_airborne()).is_true()


func test_quack_signal_reports_what_it_knocked() -> void:
	var r := _run()
	_add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, 0))
	_add(r, DrifterState.Kind.FEATURE, r.duck_pos + Vector2(-20, 0))
	var seen := []
	r.quacked.connect(func(pos: Vector2, radius: float, knocked: int) -> void: seen.append([radius, knocked]))
	_quack(r)
	assert_float(seen[0][0]).is_greater_equal(22.0)
	assert_int(seen[0][1]).is_equal(1) # the bug; the feature flies on


func test_walking_onto_a_knocked_bug_eats_it() -> void:
	var r := _run()
	var bug := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, 0))
	bug.value = 2
	_quack(r)
	_wait(r, 0.4, Vector2.RIGHT)
	assert_int(r.score).is_equal(2)
	assert_int(r.gauge.points).is_equal(2)
	assert_bool(r.drifters.has(bug)).is_false()


func test_stepping_on_a_feature_drains_the_build() -> void:
	var r := _run()
	r.gauge.add(5)
	_add(r, DrifterState.Kind.FEATURE, r.duck_pos + Vector2(30, 0))
	_wait(r, 0.4, Vector2.RIGHT)
	assert_int(r.gauge.points).is_equal(2)
	assert_int(r.lives).is_equal(3)


func test_feature_on_an_empty_build_costs_a_life() -> void:
	var r := _run()
	var causes := []
	r.life_lost.connect(func(cause: StringName) -> void: causes.append(cause))
	_add(r, DrifterState.Kind.FEATURE, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(2)
	assert_array(causes).is_equal([&"build_failed"])


func test_cursor_pops_the_duck_back_to_the_centre_with_grace() -> void:
	var r := _run()
	var centre := r.duck_pos
	_wait(r, 0.5, Vector2.RIGHT)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(2)
	assert_vector(r.duck_pos).is_equal(centre)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	_wait(r, 1.0)
	assert_int(r.lives).is_equal(2)


func test_cursor_waiting_at_the_edge_does_not_hurt() -> void:
	var r := _run()
	var c := _add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	c.warn_left = 0.6
	_wait(r, 0.3)
	assert_int(r.lives).is_equal(3)


func test_notification_bumps_the_duck_and_drops_the_charge() -> void:
	var r := _run()
	var bumps := []
	r.bounced.connect(func() -> void: bumps.append(true))
	r.step(DT, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_true()
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos + Vector2(8, 0))
	r.step(DT, Vector2.ZERO, true)
	assert_int(bumps.size()).is_equal(1)
	assert_bool(r.charge.is_charging()).is_false()
	# Pushed away from the notification, and the arrows do nothing for 0.5 s.
	var pushed_to := r.duck_pos
	_wait(r, 0.3, Vector2.RIGHT)
	assert_float(r.duck_pos.x).is_less(pushed_to.x)
	_wait(r, 0.3, Vector2.RIGHT)
	var free_at := r.duck_pos
	_wait(r, 0.2, Vector2.RIGHT)
	assert_float(r.duck_pos.x).is_greater(free_at.x)


func test_a_button_held_through_a_bump_charges_again_when_the_bump_ends() -> void:
	var r := _run()
	r.step(DT, Vector2.ZERO, true)
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos + Vector2(8, 0))
	r.step(DT, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_false()
	_wait(r, 0.3, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_false()
	_wait(r, 0.3, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_true()
	# Starts from nothing: the charge the bump knocked out is gone.
	assert_float(r.charge.fill()).is_less(0.2)


func test_a_press_during_a_bump_is_kept_until_the_bump_ends() -> void:
	var r := _run()
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos + Vector2(8, 0))
	r.step(DT, Vector2.ZERO, false)
	assert_float(r.bump_left).is_greater(0.0)
	_wait(r, 0.1)
	_wait(r, 0.2, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_false()
	_wait(r, 0.3, Vector2.ZERO, true)
	assert_bool(r.charge.is_charging()).is_true()


func test_a_press_let_go_during_the_bump_is_forgotten() -> void:
	var r := _run()
	var quacks := []
	r.quacked.connect(func(_p: Vector2, _r: float, _n: int) -> void: quacks.append(true))
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos + Vector2(8, 0))
	r.step(DT, Vector2.ZERO, false)
	_wait(r, 0.1, Vector2.ZERO, true)
	_wait(r, 0.6)
	assert_bool(r.charge.is_charging()).is_false()
	assert_int(quacks.size()).is_equal(0)


func test_full_build_levels_up_and_grows_the_duck() -> void:
	var r := _run()
	var levels := []
	r.level_up.connect(func(level: int) -> void: levels.append(level))
	var small := r.duck_radius()
	var bug := _add(r, DrifterState.Kind.BUG, r.duck_pos)
	bug.value = 12
	_quack(r)
	assert_array(levels).is_equal([2])
	assert_float(r.duck_radius()).is_greater(small)


## Bugs just inside the wave but out of the duck's reach, so the quack, not
## a touch, gets them first.
func _knock_group(r: Run, count: int) -> void:
	for i in count:
		_add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, i * 2 - 2))
	_quack(r)


## A bug waiting outside the field is not one the player can see: it neither
## falls nor counts, so eating every visible bug still pays.
func test_a_quack_does_not_reach_a_bug_outside_the_field() -> void:
	var r := _run()
	r.duck_pos = Vector2(r.duck_radius(), 96)
	var combos := []
	var knocked := []
	r.combo.connect(func(n: int) -> void: combos.append(n))
	r.quacked.connect(func(_p: Vector2, _r: float, n: int) -> void: knocked.append(n))
	var outside := _add(r, DrifterState.Kind.BUG, Vector2(-6, 96))
	_add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, 0))
	_add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(20, 0))
	_quack(r)
	assert_array(knocked).is_equal([2])
	assert_bool(outside.is_airborne()).is_true()
	_wait(r, 0.4, Vector2.RIGHT)
	assert_array(combos).is_equal([2])


func test_three_bugs_from_one_quack_make_a_combo() -> void:
	var r := _run()
	var combos := []
	r.combo.connect(func(n: int) -> void: combos.append(n))
	_knock_group(r, 3)
	_wait(r, 0.4, Vector2.RIGHT)
	assert_array(combos).is_equal([3])
	assert_int(r.score).is_equal(6)


func test_two_bugs_from_one_quack_make_a_combo() -> void:
	var r := _run()
	var combos := []
	r.combo.connect(func(n: int) -> void: combos.append(n))
	_knock_group(r, 2)
	_wait(r, 0.4, Vector2.RIGHT)
	assert_array(combos).is_equal([2])
	assert_int(r.score).is_equal(4)


func test_one_bug_is_not_a_combo() -> void:
	var r := _run()
	var combos := []
	r.combo.connect(func(n: int) -> void: combos.append(n))
	_knock_group(r, 1)
	_wait(r, 0.4, Vector2.RIGHT)
	assert_array(combos).is_empty()
	assert_int(r.score).is_equal(1)


func test_combo_breaks_if_one_bug_wakes_first() -> void:
	var r := _run()
	var combos := []
	r.combo.connect(func(n: int) -> void: combos.append(n))
	var first := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(18, 0))
	var below := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(0, 20))
	var above := _add(r, DrifterState.Kind.BUG, r.duck_pos + Vector2(0, -20))
	_quack(r)
	_wait(r, 0.4, Vector2.RIGHT) # eats the first
	assert_bool(r.drifters.has(first)).is_false()
	_wait(r, 2.4) # the other two wake up before the duck gets to them
	assert_bool(below.is_airborne() and above.is_airborne()).is_true()
	_wait(r, 0.4, Vector2.LEFT)
	_wait(r, 0.6, Vector2.UP)
	_wait(r, 1.0, Vector2.DOWN)
	assert_bool(r.drifters.has(below) or r.drifters.has(above)).is_false()
	assert_array(combos).is_empty()
	assert_int(r.score).is_equal(3)


func test_losing_the_last_life_ends_the_run_and_freezes_it() -> void:
	var r := _run()
	var finished := []
	r.finished.connect(func(score: int, cause: StringName) -> void: finished.append(cause))
	r.lives = 1
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_bool(r.is_over).is_true()
	assert_array(finished).is_equal([&"no_lives"])
	var pos := r.duck_pos
	var t := r.elapsed
	_wait(r, 1.0, Vector2.RIGHT)
	assert_vector(r.duck_pos).is_equal(pos)
	assert_float(r.elapsed).is_equal(t)
	assert_int(finished.size()).is_equal(1)


func test_workday_ends_at_two_and_a_half_minutes() -> void:
	var r := _run()
	var finished := []
	r.finished.connect(func(score: int, cause: StringName) -> void: finished.append(cause))
	for i in 151:
		_wait(r, 0.5, Vector2.LEFT)
		_wait(r, 0.5, Vector2.RIGHT)
	assert_array(finished).is_equal([&"workday_over"])


func test_walking_away_ends_the_run_after_twenty_seconds() -> void:
	var r := _run()
	var finished := []
	r.finished.connect(func(score: int, cause: StringName) -> void: finished.append(cause))
	_wait(r, 19.5)
	assert_bool(r.is_over).is_false()
	_wait(r, 0.6)
	assert_array(finished).is_equal([&"idle"])


func test_drifters_are_cleaned_up_after_they_leave() -> void:
	var t := Tuning.new()
	t.idle_limit = 1.0e9
	t.run_time_cap = 1.0e9
	var r := Run.new(t, 5)
	for i in 10000:
		r.step(DT, Vector2.ZERO, false)
	assert_int(r.drifters.size()).is_less(60)
	assert_bool(r.is_over).is_false()


func test_spawning_brings_drifters_in() -> void:
	var r := Run.new(Tuning.new(), 5)
	_wait(r, 3.0, Vector2.RIGHT)
	assert_int(r.drifters.size()).is_greater(0)


func test_run_records_eaten_bug_looks_and_sizes_in_order() -> void:
	var r := _run()
	assert_bool(_has_property(r, "eaten")).is_true()
	if not _has_property(r, "eaten"):
		return
	var first := _add(r, DrifterState.Kind.BUG, r.duck_pos)
	var second := _add(r, DrifterState.Kind.BUG, r.duck_pos)
	assert_bool(_has_property(first, "look")).is_true()
	if not _has_property(first, "look"):
		return
	first.set("look", 2)
	first.size = DrifterState.MEDIUM
	second.set("look", 3)
	second.size = DrifterState.LARGE
	r._eat_bug(first)
	r._eat_bug(second)
	var eaten: Array = r.get("eaten")
	assert_array(eaten).is_equal([
		{"look": 2, "size": DrifterState.MEDIUM},
		{"look": 3, "size": DrifterState.LARGE},
	])


## Food is caught by the whole drawn duck: a knocked bug at the edge of the
## body is eaten on the frame it is touched, without walking further.
func test_knocked_bug_at_the_edge_of_the_body_is_eaten_at_once() -> void:
	var r := _run()
	var at := r.duck_pos + Vector2(r.duck_radius() + 4.0 * r.tuning.food_hit_scale - 0.5, 0)
	var bug := _add(r, DrifterState.Kind.BUG, at)
	bug.knock_down(2.0)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.score).is_equal(1)


## Hazards must reach the smaller core: a cursor grazing the drawn edge
## does not cost a life.
func test_cursor_grazing_the_edge_of_the_body_does_not_hurt() -> void:
	var r := _run()
	# Overlaps the drawn duck (closer than both radii) but misses the core.
	var gap := r.duck_hurt_radius() + 6.0 * r.tuning.hazard_hit_scale + 0.5
	assert_float(gap).is_less(r.duck_radius() + 6.0)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos + Vector2(gap, 0))
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(r.tuning.lives)
	assert_bool(r.duck_hurt_radius() < r.duck_radius()).is_true()


func test_a_very_high_level_still_plays() -> void:
	# Level 40: speed and arrivals are far past what a person reaches.
	var run := Run.new(Tuning.new(), 7)
	run.gauge.level = 40
	run.duck_size = 3
	for i in 60 * 60:
		run.step(1.0 / 60.0, Vector2.RIGHT.rotated(i * 0.05), i % 40 < 20)
		if run.is_over:
			break
		assert_int(run.drifters.size()).is_less(60)
	assert_bool(run.duck_pos.is_finite()).is_true()


func test_a_shorter_cap_set_mid_run_ends_it_at_once() -> void:
	# The operator shortens the run length while someone is past it.
	var t := Tuning.new()
	t.run_time_cap = 150.0
	var run := Run.new(t, 1)
	run.spawning = false
	run.elapsed = 100.0
	var causes := []
	run.finished.connect(func(_s: int, c: StringName) -> void: causes.append(c))
	t.run_time_cap = 60.0
	run.step(1.0 / 60.0, Vector2.RIGHT, false)
	assert_array(causes).is_equal([&"workday_over"])


func test_the_run_ends_on_the_cap_not_later() -> void:
	var r := _run()
	_wait(r, r.tuning.run_time_cap - 0.1, Vector2.RIGHT)
	assert_bool(r.is_over).is_false()
	_wait(r, 0.2, Vector2.RIGHT)
	assert_bool(r.is_over).is_true()


func test_moving_now_and_then_is_not_walking_away() -> void:
	var r := _run()
	for i in 3:
		_wait(r, r.tuning.idle_limit - 1.0)
		_wait(r, 0.1, Vector2.RIGHT)
	assert_bool(r.is_over).is_false()


func test_a_feature_does_nothing_during_grace() -> void:
	var r := _run()
	r.grace_left = 1.0
	_add(r, DrifterState.Kind.FEATURE, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(r.tuning.lives)
	assert_int(r.drifters.size()).is_equal(1)


func test_holding_the_button_is_not_walking_away() -> void:
	var r := _run()
	_wait(r, r.tuning.idle_limit + 5.0, Vector2.ZERO, true)
	assert_bool(r.is_over).is_false()


func test_grace_lasts_as_long_as_it_says() -> void:
	var r := _run()
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	_wait(r, r.tuning.respawn_grace - 0.1)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(r.tuning.lives - 1)
	_wait(r, 0.2)
	assert_int(r.lives).is_equal(r.tuning.lives - 2)


func test_only_what_is_past_the_margin_is_removed() -> void:
	var r := _run()
	var f := r.tuning.field
	var near := _add(r, DrifterState.Kind.BUG, Vector2(f.position.x - r.tuning.despawn_margin + 1.0, 96))
	var far := _add(r, DrifterState.Kind.BUG, Vector2(f.position.x - r.tuning.despawn_margin - 1.0, 96))
	r.step(DT, Vector2.ZERO, false)
	assert_bool(r.drifters.has(near)).is_true()
	assert_bool(r.drifters.has(far)).is_false()


func test_a_notification_never_costs_a_life_or_build() -> void:
	var r := _run()
	r.lives = 1
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos)
	_wait(r, 1.0)
	assert_int(r.lives).is_equal(1)
	assert_bool(r.is_over).is_false()


func test_a_life_lost_forgets_a_press_waiting_for_the_bump_to_end() -> void:
	var r := _run()
	_add(r, DrifterState.Kind.NOTIFICATION, r.duck_pos + Vector2(8, 0))
	r.step(DT, Vector2.ZERO, false)
	_wait(r, 0.1, Vector2.ZERO, true)
	r.drifters.clear() # or it would push again at the respawn spot
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	_wait(r, 1.0, Vector2.ZERO, true)
	assert_int(r.lives).is_equal(r.tuning.lives - 1)
	assert_float(r.bump_left).is_equal(0.0)
	assert_bool(r.charge.is_charging()).is_false()


func _events(r: Run) -> Array:
	var seen := []
	r.bug_eaten.connect(func(_d: DrifterState) -> void: seen.append("bug"))
	r.level_up.connect(func(_l: int) -> void: seen.append("level"))
	r.life_lost.connect(func(_c: StringName) -> void: seen.append("life"))
	r.charge_lost.connect(func() -> void: seen.append("charge"))
	r.finished.connect(func(_s: int, cause: StringName) -> void: seen.append(String(cause)))
	return seen


func test_events_come_in_the_order_the_screens_expect() -> void:
	var r := _run()
	var seen := _events(r)
	_add(r, DrifterState.Kind.BUG, r.duck_pos).value = 12
	r.step(DT, Vector2.ZERO, false)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_array(seen).is_equal(["bug", "level", "life", "charge"])


func test_the_last_life_lost_as_the_day_ends_counts_as_the_life() -> void:
	var r := _run()
	var seen := _events(r)
	r.lives = 1
	r.elapsed = r.tuning.run_time_cap - DT * 0.5
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_array(seen).is_equal(["life", "no_lives"])


## Growing must not be what hurts: the new rim of a bigger duck does nothing for
## a moment, the body the player already had still does.
func test_growing_into_a_hazard_leaves_a_moment_to_step_away() -> void:
	var r := _run()
	r.gauge.add(11)
	var reach_before := r.duck_hurt_radius() + 6.0 * r.tuning.hazard_hit_scale
	_add(r, DrifterState.Kind.BUG, r.duck_pos)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos + Vector2(reach_before + 1.0, 0))
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.level()).is_equal(2)
	assert_int(r.lives).is_equal(r.tuning.lives)
	_wait(r, 0.2)
	assert_int(r.lives).is_equal(r.tuning.lives)
	_wait(r, 0.2)
	assert_int(r.lives).is_equal(r.tuning.lives - 1)


func test_growing_does_not_protect_the_body_the_duck_already_had() -> void:
	var r := _run()
	r.gauge.add(11)
	_add(r, DrifterState.Kind.BUG, r.duck_pos)
	_add(r, DrifterState.Kind.CURSOR, r.duck_pos)
	r.step(DT, Vector2.ZERO, false)
	assert_int(r.lives).is_equal(r.tuning.lives - 1)


## A good player used to clear the screen and then wait: in one run in twenty
## nothing to eat came for five seconds or more (eleven at worst).
func test_with_no_bug_on_the_field_the_next_arrival_is_a_bug() -> void:
	for seed_value in 5:
		var r := Run.new(Tuning.new(), seed_value + 1)
		r.gauge.level = 5
		for i in 1800:
			r.duck_pos = Vector2(-500, -500) # out of everybody's way
			r.lives = 3
			var empty := r.drifters.all(func(d: DrifterState) -> bool:
				return d.kind != DrifterState.Kind.BUG or not r.tuning.field.has_point(d.pos))
			var before := r.drifters.duplicate()
			r.step(DT, Vector2.ZERO, i % 2 == 0)
			for d in r.drifters:
				if empty and not before.has(d):
					assert_int(d.kind).is_equal(DrifterState.Kind.BUG)
			# Eaten the moment it is on the field, as by a very good player.
			for d: DrifterState in r.drifters.duplicate():
				if d.kind == DrifterState.Kind.BUG and r.tuning.field.has_point(d.pos):
					r.drifters.erase(d)
