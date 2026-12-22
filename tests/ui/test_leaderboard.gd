extends GdUnitTestSuite
## What the leaderboard shows under the table.


func test_window_footer_shows_the_live_score_or_invites_the_next_player() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 14))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 0))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, -1))).is_equal("prompt")


func test_attract_footer_is_the_start_prompt_and_the_board_screen_has_none() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.PROMPT, -1))).is_equal("prompt")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.NONE, 14))).is_equal("")


func test_leader_dots_stop_short_of_the_score() -> void:
	var dots := Leaderboard.leader_dots(122.0, 240.0)
	assert_float(dots[0]).is_equal(122.0)
	assert_bool(dots[-1] <= 239.0).is_true()
	assert_array(Leaderboard.leader_dots(122.0, 120.0)).is_empty()


func test_leader_dots_end_for_any_width() -> void:
	assert_int(Leaderboard.leader_dots(0.0, 320.0).size()).is_equal(80)
	assert_array(Leaderboard.leader_dots(50.0, 50.0)).is_empty()
	assert_array(Leaderboard.leader_dots(90.0, 10.0)).is_empty()
