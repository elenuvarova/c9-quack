extends GdUnitTestSuite
## Pixel grid rules: sprites grow in whole screen pixels and pick the right size.


func test_normal_texel_is_three_screen_pixels_at_1080p() -> void:
	assert_float(Style.texel_for(1.0) * 6.0).is_equal_approx(3.0, 0.0001)


func test_duck_grows_one_screen_pixel_per_level_at_1080p() -> void:
	var steps := []
	for level in [1, 2, 3, 4]:
		steps.append(roundi(Style.duck_texel(level) * 6.0))
	assert_array(steps).is_equal([2, 3, 4, 5])


func test_duck_stops_growing_after_the_fourth_size() -> void:
	assert_float(Style.duck_texel(7)).is_equal(Style.duck_texel(4))


## The duck sprite is 46 sprite pixels wide at its widest (beak to tail). Its
## hitbox should cover most of that body at every size, and not much more, or
## the player sees a touch that does not count (or a hit that never touched).
func test_duck_hitbox_matches_the_drawn_body_at_every_size() -> void:
	var tuning: Tuning = load("res://data/tuning.tres")
	for size in tuning.duck_radius.size():
		var half_width := 23.0 * Style.duck_texel(size + 1)
		var r := tuning.duck_radius[size]
		assert_float(r).is_between(half_width * 0.85, half_width * 1.05)


func test_texel_never_drops_below_one_screen_pixel() -> void:
	assert_float(Style.texel_for(0.0) * 6.0).is_equal_approx(1.0, 0.0001)


func test_bug_radius_picks_sprite_size() -> void:
	assert_str(Style.size_key(4.0)).is_equal("s")
	assert_str(Style.size_key(6.0)).is_equal("m")
	assert_str(Style.size_key(8.0)).is_equal("l")


func test_snap_lands_on_screen_pixels() -> void:
	var p := Style.snap(Vector2(10.07, 3.41), 6.0) * 6.0
	assert_float(p.x).is_equal_approx(roundf(p.x), 0.0001)
	assert_float(p.y).is_equal_approx(roundf(p.y), 0.0001)


func test_duck_strips_have_eight_frames() -> void:
	var sprites := Style.load_sprites()
	for key in [&"duck_walk", &"duck_quack", &"duck_eat", &"duck_hurt"]:
		assert_bool(sprites.has(key)).is_true()
		assert_int(Style.frame_count(sprites[key])).is_equal(8)
	assert_int(Style.frame_count(sprites[&"duck_idle"])).is_equal(1)


func test_every_bug_look_has_three_sizes_and_hazards_have_sprites() -> void:
	var sprites := Style.load_sprites()
	for look in ["beetle", "squiggle", "semicolon", "null"]:
		for size in ["s", "m", "l"]:
			assert_bool(sprites.has(StringName("%s_%s" % [look, size]))).is_true()
	for key in [&"feature", &"cursor", &"bubble", &"life"]:
		assert_bool(sprites.has(key)).is_true()


func test_wide_bubble_is_one_frame() -> void:
	var sprites := Style.load_sprites()
	assert_int(Style.frame_count(sprites[&"bubble"])).is_equal(1)


## A sprite stands for a hitbox, so it must cover the same ground in game units
## in every window: rounding to whole screen pixels drew the level-1 duck a
## quarter too small at 1280x720 and the title icons on top of each other on
## phones. The size takes no window scale at all; this pins the sizes in units.
func test_sprite_sizes_are_fixed_in_game_units() -> void:
	assert_float(Style.texel_for(1.0)).is_equal_approx(0.5, 0.0001)
	for level in [1, 2, 3, 4]:
		assert_float(Style.duck_texel(level)).is_equal_approx((1.0 + level) / 6.0, 0.0001)
