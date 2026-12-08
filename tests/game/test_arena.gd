extends GdUnitTestSuite
## The arena feeds its input to the Run every physics frame and reports the end.

const DT := 1.0 / 60.0


func _arena(move := Vector2.ZERO, quack := false) -> Arena:
	var arena: Arena = auto_free(load("res://scenes/game/arena.tscn").instantiate())
	add_child(arena)
	arena.input_source = func() -> Dictionary: return {"move": move, "quack": quack}
	arena.start(Tuning.new(), 3)
	return arena


func test_arena_steps_the_run_with_its_input() -> void:
	var arena := _arena(Vector2.RIGHT)
	var start := arena.run.duck_pos
	for i in 20:
		arena._physics_process(DT)
	assert_float(arena.run.duck_pos.x).is_greater(start.x)


func test_arena_reports_the_end_once() -> void:
	var arena := _arena()
	var ends := []
	arena.run_finished.connect(func(score: int, cause: StringName) -> void: ends.append(cause))
	arena.run.lives = 1
	var c := DrifterState.new()
	c.kind = DrifterState.Kind.CURSOR
	c.pos = arena.run.duck_pos
	arena.run.drifters.append(c)
	for i in 5:
		arena._physics_process(DT)
	assert_array(ends).is_equal([&"no_lives"])


func test_quack_ring_appears_and_fades() -> void:
	var arena := _arena()
	arena.run.quacked.emit(Vector2(100, 100), 30.0, 0)
	assert_int(arena.ring_count()).is_equal(1)
	for i in 60:
		arena._physics_process(DT)
	assert_int(arena.ring_count()).is_equal(0)


func test_missing_duck_sketch_uses_the_shape_fallback() -> void:
	var arena := _arena()
	assert_bool(arena.has_method("_load_duck_texture")).is_true()
	if not arena.has_method("_load_duck_texture"):
		return
	assert_bool(arena.call("_load_duck_texture", "res://assets/sprites/sketch/missing.png") == null).is_true()
	assert_bool(arena.get("_duck_texture") == null).is_true()


func test_duck_sketch_size_tracks_collision_radius_and_charge() -> void:
	var arena := _arena()
	assert_bool(arena.has_method("_duck_sketch_size")).is_true()
	if not arena.has_method("_duck_sketch_size"):
		return
	var idle: Vector2 = arena.call("_duck_sketch_size", 7.0, 0.0)
	var charging: Vector2 = arena.call("_duck_sketch_size", 7.0, 1.0)
	assert_vector(idle).is_equal_approx(Vector2(18.2, 18.2), Vector2(0.001, 0.001))
	assert_vector(charging).is_equal_approx(Vector2(23.66, 23.66), Vector2(0.001, 0.001))


func test_notification_box_stays_inside_the_play_field() -> void:
	var arena := _arena()
	assert_bool(arena.has_method("_notification_box")).is_true()
	if not arena.has_method("_notification_box"):
		return
	var field := arena.run.tuning.field
	for at in [Vector2(-100, -100), Vector2(420, 260)]:
		var notification := DrifterState.new()
		notification.pos = at
		var box: Rect2 = arena.call("_notification_box", notification)
		assert_float(box.position.x).is_greater_equal(field.position.x)
		assert_float(box.position.y).is_greater_equal(field.position.y)
		assert_float(box.end.x).is_less_equal(field.end.x)
		assert_float(box.end.y).is_less_equal(field.end.y)
		var outline := box.grow(1.0)
		assert_float(outline.position.x).is_greater_equal(field.position.x)
		assert_float(outline.position.y).is_greater_equal(field.position.y)
		assert_float(outline.end.x).is_less_equal(field.end.x)
		assert_float(outline.end.y).is_less_equal(field.end.y)


func test_start_again_replaces_the_run() -> void:
	var arena := _arena()
	var first := arena.run
	arena.start(Tuning.new(), 4)
	assert_object(arena.run).is_not_same(first)


func test_workday_clock_runs_nine_to_six() -> void:
	assert_str(Hud.clock_text(0.0, 150.0)).is_equal("09:00")
	assert_str(Hud.clock_text(75.0, 150.0)).is_equal("13:30")
	assert_str(Hud.clock_text(150.0, 150.0)).is_equal("18:00")
