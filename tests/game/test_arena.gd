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


func test_missing_sprites_are_skipped_so_shapes_are_drawn() -> void:
	var sprites := Style.load_sprites({&"ghost": "res://assets/sprites/missing.png", &"duck_idle": Style.SPRITES[&"duck_idle"]})
	assert_bool(sprites.has(&"ghost")).is_false()
	assert_bool(sprites.has(&"duck_idle")).is_true()


func test_arena_draws_every_kind_without_sprites() -> void:
	var arena := _arena()
	arena.set("_sprites", {})
	arena.set("_duck_texture", null)
	for kind in DrifterState.Kind.values():
		for look in DrifterState.Look.values():
			var d := DrifterState.new()
			d.kind = kind
			d.look = look
			d.pos = Vector2(60 + 30 * look, 40 + 25 * kind)
			arena.run.drifters.append(d)
	arena.queue_redraw()
	await get_tree().process_frame
	assert_object(arena.run).is_not_null()


func test_quack_throws_glyphs_and_a_knockdown_freezes_a_moment() -> void:
	var arena := _arena(Vector2.RIGHT)
	arena.run.quacked.emit(arena.run.duck_pos, 40.0, 2)
	assert_int(arena.glyph_count()).is_greater(0)
	var before := arena.run.duck_pos
	arena._physics_process(DT)
	assert_vector(arena.run.duck_pos).is_equal(before)
	for i in 10:
		arena._physics_process(DT)
	assert_float(arena.run.duck_pos.x).is_greater(before.x)
	for i in 60:
		arena._physics_process(DT)
	assert_int(arena.glyph_count()).is_equal(0)


func test_hud_stays_still_while_the_field_shakes() -> void:
	var arena := _arena()
	arena.run.quacked.emit(arena.run.duck_pos, 64.0, 4)
	arena._physics_process(DT)
	var hud: Node2D = arena.get_node("Hud")
	assert_vector(arena.position + hud.position).is_equal(Vector2.ZERO)


func test_duck_sketch_size_tracks_collision_radius_and_charge() -> void:
	var arena := _arena()
	assert_bool(arena.has_method("_duck_sketch_size")).is_true()
	if not arena.has_method("_duck_sketch_size"):
		return
	var idle: Vector2 = arena.call("_duck_sketch_size", 7.0, 0.0)
	var charging: Vector2 = arena.call("_duck_sketch_size", 7.0, 1.0)
	assert_vector(idle).is_equal_approx(Vector2(25.2, 25.2), Vector2(0.001, 0.001))
	assert_vector(charging).is_equal_approx(Vector2(32.76, 32.76), Vector2(0.001, 0.001))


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


func test_one_shot_poses_hurt_beats_quack_beats_eating() -> void:
	var arena := _arena()
	assert_str(String(arena.call("_one_shot_pose")[0])).is_equal("")
	arena.run.bug_eaten.emit(DrifterState.new())
	assert_str(String(arena.call("_one_shot_pose")[0])).is_equal("duck_eat")
	arena.run.quacked.emit(arena.run.duck_pos, 30.0, 0)
	assert_str(String(arena.call("_one_shot_pose")[0])).is_equal("duck_quack")
	arena.run.life_lost.emit(&"cursor")
	assert_str(String(arena.call("_one_shot_pose")[0])).is_equal("duck_hurt")
	for i in 60:
		arena._physics_process(DT)
	assert_str(String(arena.call("_one_shot_pose")[0])).is_equal("")


func test_a_quack_that_hits_nothing_does_not_shake() -> void:
	var arena := _arena()
	arena.run.quacked.emit(arena.run.duck_pos, 30.0, 0)
	for i in 3:
		arena._physics_process(DT)
	assert_vector(arena.position).is_equal(Vector2.ZERO)


func test_a_quack_that_knocks_bugs_shakes() -> void:
	var arena := _arena()
	arena.run.quacked.emit(arena.run.duck_pos, 30.0, 3)
	var moved := false
	for i in 10:
		arena._physics_process(DT)
		moved = moved or arena.position != Vector2.ZERO
	assert_bool(moved).is_true()
