extends GdUnitTestSuite
## The name screen's heading tells the truth about the place.


func test_only_the_best_of_the_day_is_a_new_high_score() -> void:
	assert_str(NameEntry.heading(1)).is_equal("NEW HIGH SCORE")
	assert_str(NameEntry.heading(2)).is_equal("#2 TODAY")
	assert_str(NameEntry.heading(10)).is_equal("#10 TODAY")
