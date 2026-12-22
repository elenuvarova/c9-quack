extends GdUnitTestSuite
## What drifts across the screen, from where, and when.

const LATE := 30.0 # seconds into a run, past the slow opening


func _spawn_many(level: int, count: int, seed_value := 7, elapsed := LATE) -> Array[DrifterState]:
	var t := Tuning.new()
	var s := DriftSpawner.new(t, seed_value)
	var out: Array[DrifterState] = []
	var guard := 0
	while out.size() < count and guard < count * 10:
		out.append_array(s.tick(t.spawn_interval_base, level, elapsed))
		guard += 1
	return out


func _kinds(list: Array[DrifterState]) -> Array:
	return list.map(func(d: DrifterState) -> int: return d.kind)


func _bug_look(d: DrifterState) -> int:
	for property in d.get_property_list():
		if property["name"] == "look":
			return int(d.get("look"))
	return -1


func _set_bug_look_weights(tuning: Tuning, weights: PackedInt32Array) -> bool:
	for property in tuning.get_property_list():
		if property["name"] == "bug_look_weights":
			tuning.set("bug_look_weights", weights)
			return true
	return false


func test_same_seed_same_sequence() -> void:
	var a := _spawn_many(4, 60, 42)
	var b := _spawn_many(4, 60, 42)
	assert_array(_kinds(a)).is_equal(_kinds(b))
	for i in a.size():
		assert_vector(a[i].pos).is_equal(b[i].pos)


func test_level_one_is_bugs_only() -> void:
	var kinds := _kinds(_spawn_many(1, 300))
	assert_array(kinds).contains_same([DrifterState.Kind.BUG])
	assert_array(kinds).not_contains([DrifterState.Kind.FEATURE, DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION])


func test_no_large_bugs_in_the_slow_opening() -> void:
	var list := _spawn_many(1, 200, 7, 2.0)
	for d in list:
		assert_int(d.size).is_less(DrifterState.LARGE)


func test_level_two_adds_features_but_no_cursors() -> void:
	var kinds := _kinds(_spawn_many(2, 500))
	assert_array(kinds).contains([DrifterState.Kind.FEATURE])
	assert_array(kinds).not_contains([DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION])


func test_level_three_adds_cursors() -> void:
	var kinds := _kinds(_spawn_many(3, 500))
	assert_array(kinds).contains([DrifterState.Kind.CURSOR])
	assert_array(kinds).not_contains([DrifterState.Kind.NOTIFICATION])


func test_level_four_adds_notifications() -> void:
	assert_array(_kinds(_spawn_many(4, 500))).contains([DrifterState.Kind.NOTIFICATION])


func test_spawns_start_outside_the_field_heading_in() -> void:
	var field := Tuning.new().field
	for d in _spawn_many(5, 300):
		assert_bool(field.has_point(d.pos)).override_failure_message("inside: %s" % d.pos).is_false()
		# The edge it starts beyond decides the inward normal.
		var normal := Vector2.ZERO
		if d.pos.x < field.position.x: normal = Vector2.RIGHT
		elif d.pos.x > field.end.x: normal = Vector2.LEFT
		elif d.pos.y < field.position.y: normal = Vector2.DOWN
		else: normal = Vector2.UP
		var angle := rad_to_deg(absf(d.vel.angle_to(normal)))
		assert_float(angle).override_failure_message("angle %.1f" % angle).is_less_equal(20.0)


func test_large_bugs_are_slower_than_small_ones() -> void:
	var smalls: Array[float] = []
	var larges: Array[float] = []
	for d in _spawn_many(1, 400):
		if d.size == DrifterState.SMALL: smalls.append(d.vel.length())
		if d.size == DrifterState.LARGE: larges.append(d.vel.length())
	assert_bool(smalls.is_empty() or larges.is_empty()).is_false()
	assert_float(larges.max()).is_less(smalls.min())


func test_slow_opening_is_slower_than_later() -> void:
	var early := _spawn_many(1, 50, 3, 1.0)
	var late := _spawn_many(1, 50, 3, LATE)
	var early_small := early.filter(func(d: DrifterState) -> bool: return d.size == DrifterState.SMALL)
	var late_small := late.filter(func(d: DrifterState) -> bool: return d.size == DrifterState.SMALL)
	assert_float(early_small[0].vel.length()).is_less(late_small[0].vel.length())


func test_level_five_and_up_speeds_up() -> void:
	var l4 := _spawn_many(4, 300, 9).filter(func(d: DrifterState) -> bool: return d.kind == DrifterState.Kind.BUG and d.size == DrifterState.SMALL)
	var l6 := _spawn_many(6, 300, 9).filter(func(d: DrifterState) -> bool: return d.kind == DrifterState.Kind.BUG and d.size == DrifterState.SMALL)
	assert_float(l6[0].vel.length() / l4[0].vel.length()).is_equal_approx(1.12, 0.001)


func test_first_bug_flies_over_the_centre() -> void:
	var t := Tuning.new()
	var s := DriftSpawner.new(t, 1)
	var first: Array[DrifterState] = []
	while first.is_empty():
		first = s.tick(0.1, 1, 0.0)
	var d := first[0]
	var centre := t.field.get_center()
	# Distance from the centre to the bug's straight path.
	var dist := absf(d.vel.normalized().cross(centre - d.pos))
	assert_float(dist).is_less(2.0)


func test_cursor_waits_at_the_edge_before_moving() -> void:
	var cursors := _spawn_many(3, 500).filter(func(d: DrifterState) -> bool: return d.kind == DrifterState.Kind.CURSOR)
	var c: DrifterState = cursors[0]
	assert_float(c.warn_left).is_equal_approx(0.6, 0.001)
	var start := c.pos
	c.advance(0.5)
	assert_vector(c.pos).is_equal(start)
	c.advance(0.2)
	assert_vector(c.pos).is_not_equal(start)


func test_stunned_drifter_lies_still_then_flies_on_at_old_speed() -> void:
	var d := DrifterState.new()
	d.kind = DrifterState.Kind.BUG
	d.pos = Vector2(100, 100)
	d.vel = Vector2(30, 0)
	d.knock_down(2.5)
	assert_bool(d.is_airborne()).is_false()
	d.advance(2.4)
	assert_vector(d.pos).is_equal(Vector2(100, 100))
	d.advance(0.1)
	assert_bool(d.is_airborne()).is_true()
	d.advance(1.0)
	assert_vector(d.pos).is_equal_approx(Vector2(130, 100), Vector2(0.01, 0.01))


func test_cursor_and_notification_are_never_airborne() -> void:
	for kind in [DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION]:
		var d := DrifterState.new()
		d.kind = kind
		assert_bool(d.is_airborne()).is_false()


func test_all_four_bug_looks_appear_in_five_hundred_spawns() -> void:
	var looks := {}
	for d in _spawn_many(1, 500):
		var look := _bug_look(d)
		if look >= 0:
			looks[look] = true
	assert_array(looks.keys()).contains_same([0, 1, 2, 3])


func test_first_bug_and_all_bugs_during_the_opening_are_beetles() -> void:
	var spawns := _spawn_many(1, 20, 7, 3.0)
	assert_int(_bug_look(spawns[0])).is_greater_equal(0)
	if _bug_look(spawns[0]) < 0:
		return
	for d in spawns:
		assert_int(_bug_look(d)).is_equal(0)


func test_zero_joke_weights_only_spawn_beetles() -> void:
	var t := Tuning.new()
	var has_weights := _set_bug_look_weights(t, PackedInt32Array([100, 0, 0, 0]))
	assert_bool(has_weights).is_true()
	if not has_weights:
		return
	var s := DriftSpawner.new(t, 7)
	var spawns: Array[DrifterState] = []
	var guard := 0
	while spawns.size() < 200 and guard < 2000:
		spawns.append_array(s.tick(t.spawn_interval_base, 1, LATE))
		guard += 1
	for d in spawns:
		assert_int(_bug_look(d)).is_equal(0)


func test_bug_looks_do_not_shift_the_seeded_spawn_sequence() -> void:
	var spawns := _spawn_many(1, 6, 7)
	var expected_sizes := [0, 0, 0, 2, 0, 1]
	var expected_positions := [
		Vector2(-5.0, 96.0),
		Vector2(325.0, 123.83020),
		Vector2(-5.0, 140.65779),
		Vector2(252.90382, 3.0),
		Vector2(229.74008, 7.0),
		Vector2(244.87099, 187.0),
	]
	for i in spawns.size():
		assert_int(spawns[i].size).is_equal(expected_sizes[i])
		assert_vector(spawns[i].pos).is_equal_approx(expected_positions[i], Vector2(0.001, 0.001))


func test_a_very_long_step_ends_and_stays_bounded() -> void:
	# Ten minutes in one step (the computer slept): the arrivals loop must end.
	var spawner := DriftSpawner.new(Tuning.new(), 1)
	assert_int(spawner.tick(600.0, 50, 600.0).size()).is_less(2000)


func test_the_arrival_interval_never_reaches_zero() -> void:
	# At zero the arrivals loop would never end.
	var spawner := DriftSpawner.new(Tuning.new(), 1)
	for level in [1, 5, 12, 30, 100, 100000]:
		assert_float(spawner.call("_interval", level)).is_greater_equal(0.35)
