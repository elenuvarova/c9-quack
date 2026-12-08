extends GdUnitTestSuite
## What the leaderboard shows under the table.


func test_window_footer_shows_the_live_score_or_invites_the_next_player() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 14))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, 0))).is_equal("score")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.LIVE, -1))).is_equal("prompt")


func test_attract_footer_is_the_start_prompt_and_the_board_screen_has_none() -> void:
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.PROMPT, -1))).is_equal("prompt")
	assert_str(String(Leaderboard.footer_kind(Leaderboard.Footer.NONE, 14))).is_equal("")
