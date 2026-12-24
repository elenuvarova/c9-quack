extends GdUnitTestSuite
## The result page: how the run ended, the score, and the bugs in the log.


## The score is points (a large bug is worth 4, a combo adds more), so it is not
## called bugs; the bugs counted are the stickers shown plus "+N more".
func test_bugs_and_score_are_told_apart() -> void:
	assert_str(ResultLogbook.tally_text(54, 114)).is_equal("54 BUGS FIXED - SCORE 114")
	assert_str(ResultLogbook.tally_text(1, 4)).is_equal("1 BUG FIXED - SCORE 4")
	assert_str(ResultLogbook.tally_text(0, 0)).is_equal("0 BUGS FIXED - SCORE 0")


func test_reaching_six_reads_as_a_win() -> void:
	assert_str(ResultLogbook.cause_text(&"workday_over")).is_equal("18:00. YOU SHIPPED IT")
	assert_that(ResultLogbook.cause_color(&"workday_over")).is_equal(Style.GOOD)
	assert_that(ResultLogbook.cause_color(&"no_lives")).is_equal(Style.DANGER)
	assert_that(ResultLogbook.cause_color(&"build_failed")).is_equal(Style.DANGER)
