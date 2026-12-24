extends GdUnitTestSuite
## The attract demo explains what the bot is doing, so a passer-by learns the
## quack from watching: hold, let go, grab the frozen bugs.


func test_demo_caption_follows_the_quack() -> void:
	assert_str(Attract.demo_caption(true, INF)).contains("hold")
	assert_str(Attract.demo_caption(false, 0.2)).contains("let go")
	assert_str(Attract.demo_caption(false, 1.5)).contains("COMBO")
	assert_str(Attract.demo_caption(false, 5.0)).contains("arrows")


## A phone has a stick on the glass, not arrow keys.
func test_the_words_name_the_controls_the_player_has() -> void:
	assert_str(Attract.walk_line(false)).is_equal("arrows: walk into bugs")
	assert_str(Attract.walk_line(true)).is_equal("stick: walk into bugs")
	assert_str(Attract.demo_caption(false, 5.0, true)).is_equal("stick walks, the button quacks")


## Holding and letting go is the main move: the title says it.
func test_the_title_teaches_hold_and_let_go() -> void:
	assert_str(Attract.button_line(false)).is_equal("hold the button, let go: QUACK!")
	assert_str(Attract.button_line(true)).is_equal("press, press again: QUACK!")


func test_the_demo_fits_a_booth_set_to_press_twice() -> void:
	assert_str(Attract.demo_caption(true, INF, false, true)).is_equal("press the button: the quack grows")
	assert_str(Attract.demo_caption(false, 0.2, false, true)).contains("press again")


func test_demo_caption_times_the_quack_by_the_run_clock() -> void:
	var a := Attract.new()
	var r := Run.new(Tuning.new(), 1)
	r.spawning = false
	a.track(r)
	r.step(1.0 / 60.0, Vector2.ZERO, true)
	a.track(r)
	assert_str(a.caption()).contains("hold")
	r.step(1.0 / 60.0, Vector2.ZERO, false)
	a.track(r)
	assert_str(a.caption()).contains("let go")
	for i in 120:
		r.step(1.0 / 60.0, Vector2.ZERO, false)
	a.track(r)
	assert_str(a.caption()).contains("COMBO")
	a.free()


func test_demo_strip_moves_out_of_the_ducks_way() -> void:
	var a := Attract.new()
	var r := Run.new(Tuning.new(), 1)
	r.spawning = false
	a.track(r)
	assert_bool(a.strip_on_top).is_false()
	r.duck_pos.y = 160
	a.track(r)
	assert_bool(a.strip_on_top).is_true()
	r.duck_pos.y = 100 # between the lines: stays where it is
	a.track(r)
	assert_bool(a.strip_on_top).is_true()
	r.duck_pos.y = 40
	a.track(r)
	assert_bool(a.strip_on_top).is_false()
	a.free()


func test_title_duck_and_word_are_centred_together() -> void:
	var word := 80.0
	var at := Attract.title_layout(word)
	var left := at.x - Attract.TITLE_DUCK_W * 0.5
	var right := at.y + word
	assert_float((left + right) * 0.5).is_equal_approx(ScreenKit.W * 0.5, 1.0)
	assert_float(at.y - (at.x + Attract.TITLE_DUCK_W * 0.5)).is_equal(Attract.TITLE_GAP)
