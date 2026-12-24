extends GdUnitTestSuite
## Every game event makes its sound, and every sound file exists.

const DT := 1.0 / 60.0
const NAMES := [&"quack_small", &"quack_big", &"squeak", &"knock", &"eat", &"feature", &"hurt",
	&"build_passed", &"build_failed", &"workday_over", &"blip", &"confirm", &"warning",
	&"notification", &"charge", &"combo"]


func _arena_with_sound() -> Array:
	var sound: Sound = auto_free(Sound.new())
	add_child(sound)
	var arena: Arena = auto_free(load("res://scenes/game/arena.tscn").instantiate())
	add_child(arena)
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "quack": false}
	arena.sound = sound
	arena.start(Tuning.new(), 3)
	return [arena, sound]


func test_every_sound_file_exists() -> void:
	for n in NAMES:
		assert_bool(ResourceLoader.exists(Sound.SFX_DIR + String(n) + ".wav")).is_true()
	assert_bool(ResourceLoader.exists(Sound.MUSIC_PATH)).is_true()


func test_events_play_their_sounds() -> void:
	var pair := _arena_with_sound()
	var arena: Arena = pair[0]
	var sound: Sound = pair[1]
	var t := arena.run.tuning
	arena.run.quacked.emit(arena.run.duck_pos, t.quack_radius_min, 0)
	arena.run.quacked.emit(arena.run.duck_pos, t.quack_radius_max, 2)
	arena.run.bug_eaten.emit(DrifterState.new())
	arena.run.feature_eaten.emit(DrifterState.new())
	arena.run.life_lost.emit(&"cursor")
	arena.run.life_lost.emit(&"build_failed")
	arena.run.level_up.emit(2)
	arena.run.combo.emit(2)
	arena.run.bounced.emit()
	arena.run.finished.emit(10, &"workday_over")
	assert_array(sound.played).contains_exactly([&"quack_small", &"quack_big", &"knock", &"eat", &"feature",
		&"hurt", &"build_failed", &"build_passed", &"combo", &"notification", &"workday_over"])


func test_overheld_charge_squeaks_instead_of_quacking() -> void:
	var pair := _arena_with_sound()
	var arena: Arena = pair[0]
	var sound: Sound = pair[1]
	arena.set("_last_fill", 1.0)
	arena.run.quacked.emit(arena.run.duck_pos, arena.run.tuning.quack_radius_min, 0)
	assert_array(sound.played).contains_exactly([&"squeak"])


func test_eating_in_a_row_rises_in_pitch_and_resets() -> void:
	var pair := _arena_with_sound()
	var arena: Arena = pair[0]
	for i in 3:
		arena.run.bug_eaten.emit(DrifterState.new())
	assert_int(arena.get("_eat_streak")).is_equal(2)
	for i in 90:
		arena._physics_process(DT)
	arena.run.bug_eaten.emit(DrifterState.new())
	assert_int(arena.get("_eat_streak")).is_equal(0)


func test_attract_arena_is_silent() -> void:
	var arena: Arena = auto_free(load("res://scenes/game/arena.tscn").instantiate())
	add_child(arena)
	arena.start(Tuning.new(), 3)
	arena.run.quacked.emit(arena.run.duck_pos, 30.0, 1)
	assert_object(arena.sound).is_null()


func test_music_loop_points_fit_inside_the_track() -> void:
	var stream: AudioStream = load(Sound.MUSIC_PATH)
	assert_float(Sound.LOOP_START).is_greater(0.0)
	assert_float(Sound.LOOP_END).is_greater(Sound.LOOP_START)
	assert_float(stream.get_length()).is_greater(Sound.LOOP_END)


func test_a_big_combo_does_not_overload_the_speakers() -> void:
	var s: Sound = auto_free(Sound.new())
	add_child(s)
	var second: Sound = auto_free(Sound.new())
	add_child(second) # a second one must not stack another limiter
	var limiters := range(AudioServer.get_bus_effect_count(0)).filter(func(i: int) -> bool:
		return AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter)
	assert_int(limiters.size()).is_equal(1)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	s.music(true)
	for sfx: StringName in [&"quack_big", &"eat", &"eat", &"eat", &"combo", &"build_passed"]:
		s.play(sfx)
	await get_tree().create_timer(0.5).timeout
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	assert_float(peak).is_between(0.3, 1.0)


func _sound() -> Sound:
	var s: Sound = auto_free(Sound.new())
	add_child(s)
	return s


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func test_a_new_effect_takes_a_free_player_before_cutting_one() -> void:
	var s := _sound()
	s.play(&"build_failed")
	for i in Sound.POOL - 1:
		s.play(&"blip")
	await _wait(0.6) # the blips are over, the long sound is not
	s.play(&"blip")
	var long: AudioStreamPlayer = s.get("_players")[0]
	assert_str(long.stream.resource_path).ends_with("build_failed.wav")


func test_letting_go_stops_the_charge_sound() -> void:
	var pair := _arena_with_sound()
	var arena: Arena = pair[0]
	var sound: Sound = pair[1]
	var held := [true]
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "quack": held[0]}
	for i in 12:
		arena._physics_process(DT)
	var charge: AudioStreamPlayer = sound.get("_charge")
	assert_bool(charge.playing).is_true()
	held[0] = false
	arena._physics_process(DT)
	await _wait(0.3) # the fade is short; the file would run for another 0.5 s
	assert_bool(charge.playing).is_false()
