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


func test_a_take_logs_where_the_charge_sound_stops() -> void:
	# The video's sound is mixed from this log, not recorded.
	var pair := _arena_with_sound()
	var arena: Arena = pair[0]
	var sound: Sound = pair[1]
	sound.log_events = true
	var held := [true]
	arena.input_source = func() -> Dictionary: return {"move": Vector2.ZERO, "quack": held[0]}
	for i in 12:
		arena._physics_process(DT)
	held[0] = false
	arena._physics_process(DT)
	var names := sound.event_log.map(func(e: Array) -> String: return e[1])
	assert_array(names).contains(["charge", Sound.CHARGE_STOP])
	assert_int(names.find(Sound.CHARGE_STOP)).is_greater(names.find("charge"))


## The samples of a sound file, -1 to 1 (all effects are 16-bit mono).
func _samples(sfx: String) -> PackedFloat32Array:
	var bytes := FileAccess.get_file_as_bytes(Sound.SFX_DIR + sfx + ".wav")
	var at := 12
	while bytes.slice(at, at + 4).get_string_from_ascii() != "data":
		at += 8 + bytes.decode_u32(at + 4)
	var out := PackedFloat32Array()
	for i in range(at + 8, at + 8 + bytes.decode_u32(at + 4), 2):
		out.append(bytes.decode_s16(i) / 32768.0)
	return out


## Milliseconds before a sound gets within 30 dB of its peak.
func _late_ms(sfx: String) -> float:
	var a := _samples(sfx)
	var peak := 0.0
	for v in a:
		peak = maxf(peak, absf(v))
	for i in a.size():
		if absf(a[i]) > peak * 0.0316:
			return i / 22.05
	return 1000.0


func test_sounds_of_a_press_start_at_once() -> void:
	for sfx: String in ["quack_small", "hurt", "squeak", "charge"]:
		assert_float(_late_ms(sfx)).override_failure_message(sfx + " starts late").is_less(8.0)


func test_charge_has_no_offset_and_build_failed_fades_out() -> void:
	var charge := _samples("charge")
	var sum := 0.0
	for v in charge:
		sum += v
	assert_float(absf(sum / charge.size())).is_less(0.005)
	assert_float(absf(_samples("build_failed")[-1])).is_less(0.005)


func test_the_imported_sounds_match_the_files() -> void:
	for n in NAMES:
		var stream: AudioStream = load(Sound.SFX_DIR + String(n) + ".wav")
		assert_float(stream.get_length()).is_equal_approx(_samples(String(n)).size() / 22050.0, 0.002)


## The loudest 125 ms, unweighted: enough to compare two bright effects.
func _loudness(sfx: String) -> float:
	var a := _samples(sfx)
	var n := 2756
	var sum := 0.0
	var best := 0.0
	for i in a.size():
		sum += a[i] * a[i]
		if i >= n:
			sum -= a[i - n] * a[i - n]
		best = maxf(best, sum / n)
	return linear_to_db(sqrt(best))


func test_the_combo_reward_is_heard_over_eating() -> void:
	assert_float(_loudness("combo")).is_greater(_loudness("eat"))


func test_the_music_file_ends_soon_after_the_loop() -> void:
	# The browser holds the whole track in memory, and the rest is almost never heard.
	var stream: AudioStream = load(Sound.MUSIC_PATH)
	assert_float(stream.get_length()).is_between(Sound.LOOP_END + 0.3, Sound.LOOP_END + 1.0)


func test_in_the_browser_the_menu_holds_the_music_without_pausing_it() -> void:
	var s := _sound()
	s.set("_web", true)
	var played := 0.0
	var since := Time.get_ticks_msec()
	s.music(true)
	await _wait(0.6)
	s.hushed = true
	played += (Time.get_ticks_msec() - since) / 1000.0
	var player: AudioStreamPlayer = s.get("_music")
	# Stopped, not paused: there a paused stream comes back at the wrong place.
	assert_bool(player.playing or player.stream_paused).is_false()
	await _wait(0.6)
	for i in 2:
		since = Time.get_ticks_msec()
		s.hushed = false
		assert_bool(s.music_playing()).is_true()
		assert_bool(player.stream_paused).is_false()
		await _wait(0.1)
		s.hushed = true
		played += (Time.get_ticks_msec() - since) / 1000.0
	# As far as it has played, without the time in the menu.
	assert_float(s.get("_held")).is_equal_approx(played, 0.1)
	s.music(false)
	s.hushed = false


func test_music_switched_on_inside_the_menu_waits_for_it_to_close() -> void:
	var s := _sound()
	s.music(true)
	s.hushed = true
	s.music_enabled = false
	s.music_enabled = true
	var player: AudioStreamPlayer = s.get("_music")
	assert_bool(player.playing or player.stream_paused).is_false()
	s.hushed = false
	assert_bool(s.music_playing()).is_true()
	s.music(false)


func test_the_loop_jumps_back_at_its_end() -> void:
	var s := _sound()
	s.music(true)
	s.call("_start", Sound.LOOP_END - 0.2)
	await _wait(0.6)
	assert_float((s.get("_music") as AudioStreamPlayer).get_playback_position()) \
		.is_between(Sound.LOOP_START, Sound.LOOP_START + 1.0)
	s.music(false)


func test_web_reads_the_music_position_a_second_late() -> void:
	assert_float(Sound.heard_position(70.0, 45.0, 26.0, false)).is_equal(70.0)
	assert_float(Sound.heard_position(70.0, 45.0, 26.0, true)).is_equal(71.0)
	# Just after a start the browser still says the start itself, or the last sound's place.
	assert_float(Sound.heard_position(45.0, 45.0, 0.5, true)).is_equal(45.5)
	assert_float(Sound.heard_position(123.7, 45.0, 0.0, true)).is_equal(45.0)


func test_runs_take_turns_between_two_starting_points() -> void:
	var s := _sound()
	var froms := []
	for i in 3:
		s.music(true)
		froms.append(s.get("_from"))
		s.music(false)
	assert_array(froms).contains_exactly([0.0, Sound.LOOP_START, 0.0])
