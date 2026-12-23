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


func test_the_notification_is_drawn_where_it_bumps() -> void:
	# Its body is centred on the drifter itself, so what you see is what shoves the duck;
	# it slides in from the edge instead of waiting there, pinned.
	for at in [Vector2(160, 90), Vector2(-30, 40), Vector2(300, 175)]:
		assert_vector(Arena.notification_body(at).get_center()).is_equal(at)


func test_got_a_min_fits_inside_the_bubble_body() -> void:
	var w := Style.BODY.get_string_size(Arena.NOTIFICATION_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	assert_float(w).is_less_equal(Arena.NOTIFICATION_BODY.x - 6.0)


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


func test_score_words_clear_the_duck_at_every_size() -> void:
	var r := Run.new(Tuning.new(), 1)
	r.duck_pos = Vector2(160, 100)
	var small := Arena.above_duck(r, 2.0)
	r.duck_size = 3
	var big := Arena.above_duck(r, 2.0)
	assert_float(small.y).is_less(r.duck_pos.y - 12.0)
	assert_float(big.y).is_less(small.y)


## Words that pop up together stack upwards instead of printing over each
## other (TRIPLE FIX and BUILD PASSED on one bite, a feature that fails the build).
func test_words_popping_together_never_overlap() -> void:
	var arena := _arena()
	var r := arena.run
	r.combo.emit(3)
	r.level_up.emit(2)
	var f := DrifterState.new()
	f.kind = DrifterState.Kind.FEATURE
	f.pos = r.duck_pos
	r.feature_eaten.emit(f)
	r.life_lost.emit(&"build_failed")
	for frame in 40:
		var boxes := arena.popup_boxes()
		assert_int(boxes.size()).is_equal(4)
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				assert_bool(boxes[i].grow(-0.01).intersects(boxes[j].grow(-0.01))).override_failure_message("%s overlaps %s at frame %d" % [boxes[i], boxes[j], frame]).is_false()
		arena._physics_process(DT)


## Stacking must finish wherever the words are. Near or above the top edge,
## `py - POPUP_LINE` rounds, so "still within a line" stayed true for a word
## already moved there and the loop never ended: the game froze (a soak found
## it). Sweep heights and ages there; the words must end up a line apart.
func test_stacking_a_word_near_the_top_edge_always_finishes() -> void:
	var arena := _arena()
	for i in 60:
		for j in 50:
			arena._popups.clear()
			arena._popup(Vector2(100, -20.0 + i * 0.5), "+1")
			arena._popups[0]["age"] = j * Arena.POPUP_TIME / 50.0
			var first := arena._popup_y(arena._popups[0])
			arena._popup(Vector2(100, first), "+2")
			var boxes := arena.popup_boxes()
			assert_int(boxes.size()).is_equal(2)
			assert_float(absf(boxes[0].position.y - boxes[1].position.y)).override_failure_message("word at %f" % first).is_greater_equal(Arena.POPUP_LINE - 0.001)


## Near an edge words are drawn pushed back onto the field. They must be stacked
## where they are drawn: "THAT WAS A FEATURE" and "BUILD FAILED" used to land on
## one line there, just when a player needs to read why a life was lost.
func test_words_never_overlap_or_leave_the_field_wherever_the_duck_is() -> void:
	for at: Vector2 in [Vector2(160, 34.5), Vector2(160, 45), Vector2(160, 60), Vector2(18, 34.5), Vector2(302, 34.5), Vector2(302, 70), Vector2(302, 157)]:
		for wait in [0, 1, 6, 20]:
			var arena := _arena()
			var r := arena.run
			r.spawning = false
			r.duck_size = 3
			r.duck_pos = at
			var f := DrifterState.new()
			f.kind = DrifterState.Kind.FEATURE
			f.pos = at
			var words := [func() -> void: r.combo.emit(3), func() -> void: r.level_up.emit(4),
				func() -> void: r.feature_eaten.emit(f), func() -> void: r.life_lost.emit(&"build_failed")]
			for frame in 100:
				if not words.is_empty() and (wait == 0 or frame % wait == 0):
					words.pop_front().call()
				if wait > 0 or words.is_empty():
					var boxes := arena.popup_boxes()
					for i in boxes.size():
						var where := "duck at %s, a word every %d frames, frame %d: %s" % [at, wait, frame, boxes]
						assert_bool(r.tuning.field.encloses(boxes[i])).override_failure_message("off the field: " + where).is_true()
						for j in range(i + 1, boxes.size()):
							assert_bool(boxes[i].grow(-0.01).intersects(boxes[j].grow(-0.01))).override_failure_message("overlap: " + where).is_false()
				if wait > 0 or words.is_empty():
					arena._physics_process(DT)


## Bad news floats over the duck's head too, not across its body.
func test_feature_and_build_failed_words_clear_the_duck() -> void:
	var arena := _arena()
	var r := arena.run
	var f := DrifterState.new()
	f.kind = DrifterState.Kind.FEATURE
	f.pos = r.duck_pos + Vector2(6, 4)
	r.feature_eaten.emit(f)
	r.life_lost.emit(&"build_failed")
	for box in arena.popup_boxes():
		assert_float(box.end.y).is_less(r.duck_pos.y - r.duck_radius())


func test_mashing_never_gives_more_than_three_bright_rings_a_second() -> void:
	var arena := _arena()
	var bright := 0
	for i in 60 * 5: # a quack every 0.28 s, as fast as the cooldown lets
		arena.call("_physics_process", 1.0 / 60.0)
		if i % 17 == 0:
			arena.call("_on_quacked", Vector2(100, 90), 20.0, 0)
			var rings: Array = arena.get("_rings")
			bright += int(rings[-1]["glow"] == 1.0)
	assert_int(bright).is_between(5, 15)


func _words(arena: Arena) -> Array:
	return arena.qa_popups().map(func(w: Dictionary) -> String: return w["text"])


func test_a_combo_says_how_many() -> void:
	for pair: Array in [[2, "DOUBLE FIX"], [3, "TRIPLE FIX"], [4, "4x FIX"]]:
		var arena := _arena()
		arena.run.combo.emit(pair[0])
		assert_array(_words(arena)).contains_exactly([pair[1]])


## The mistake and its price: the bar drops, and by how much.
func test_a_feature_says_what_it_cost_the_build() -> void:
	for pair: Array in [[8, ["BUILD -3", "THAT WAS A FEATURE"]], [2, ["BUILD -2", "THAT WAS A FEATURE"]], [0, ["THAT WAS A FEATURE"]]]:
		var arena := _arena()
		arena.run.gauge.points = pair[0]
		arena.run.feature_eaten.emit(DrifterState.new())
		assert_array(_words(arena)).contains_exactly(pair[1])
