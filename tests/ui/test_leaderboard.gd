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


## Someone below ten strangers still finds their score; a ranked player has
## the lit row, and the title's board belongs to nobody.
func test_only_an_unranked_player_gets_a_row_of_their_own() -> void:
	assert_bool(Leaderboard.shows_own_row(0, 34)).is_true()
	assert_bool(Leaderboard.shows_own_row(7, 34)).is_false()
	assert_bool(Leaderboard.shows_own_row(0, -1)).is_false()
