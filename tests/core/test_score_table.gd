extends GdUnitTestSuite
## Score ordering, name cleanup, persistence data and local-day filtering.


func test_higher_scores_come_first_and_earlier_ties_win() -> void:
	var table := ScoreTable.new()
	table.submit("LATE", 150, 200)
	table.submit("EAR", 150, 100)
	table.submit("LOW", 90, 50)
	var rows := table.top(3)
	assert_array(rows.map(func(row: Dictionary) -> String: return row["name"])).is_equal(["EAR", "LAT", "LOW"])
	assert_array(rows.map(func(row: Dictionary) -> int: return row["time"])).is_equal([100, 200, 50])


func test_names_are_exactly_three_ascii_letters() -> void:
	assert_str(ScoreTable.clean_name("ab1")).is_equal("ABA")
	assert_str(ScoreTable.clean_name("zqxmore")).is_equal("ZQX")
	assert_str(ScoreTable.clean_name("")).is_equal("AAA")


func test_empty_and_malformed_json_make_an_empty_table() -> void:
	for text in ["", "not json", "[]", "{\"entries\":\"wrong type\"}"]:
		var table: ScoreTable = ScoreTable.from_json(text)
		assert_array(table.top(ScoreTable.MAX_ENTRIES)).is_empty()


func test_table_is_trimmed_to_one_hundred_entries() -> void:
	var table := ScoreTable.new()
	for score in 101:
		table.submit("ABC", score, score)
	var rows := table.top(ScoreTable.MAX_ENTRIES + 1)
	assert_int(rows.size()).is_equal(ScoreTable.MAX_ENTRIES)
	assert_int(rows[0]["score"]).is_equal(100)
	assert_int(rows[-1]["score"]).is_equal(1)


func test_top_filters_by_timestamp() -> void:
	var table := ScoreTable.new()
	table.submit("OLD", 300, 100)
	table.submit("TOD", 200, 200)
	table.submit("NEW", 100, 300)
	var rows := table.top(10, 200)
	assert_array(rows.map(func(row: Dictionary) -> String: return row["name"])).is_equal(["TOD", "NEW"])


func test_qualifies_requires_positive_score_and_beats_tenth_place() -> void:
	var table := ScoreTable.new()
	assert_bool(table.qualifies(0)).is_false()
	assert_bool(table.qualifies(1)).is_true()
	for i in 10:
		table.submit("ABC", 100 - i * 10, 100 + i)
	assert_bool(table.qualifies(10)).is_false()
	assert_bool(table.qualifies(11)).is_true()


func test_day_start_respects_positive_and_negative_timezone_offsets() -> void:
	var jan_1_midnight := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var jan_2_midnight := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 2, "hour": 0, "minute": 0, "second": 0})
	var utc_time := Time.get_unix_time_from_datetime_dict({"year": 2024, "month": 1, "day": 2, "hour": 0, "minute": 30, "second": 0})
	assert_int(ScoreTable.day_start(utc_time, 60)).is_equal(jan_2_midnight - 3600)
	assert_int(ScoreTable.day_start(utc_time, -120)).is_equal(jan_1_midnight + 7200)


func test_json_round_trip_keeps_cleaned_entries() -> void:
	var table := ScoreTable.new()
	table.submit("ab1", 75, 1234)
	var restored: ScoreTable = ScoreTable.from_json(table.to_json())
	assert_array(restored.top(1)).is_equal([{"name": "ABA", "score": 75, "time": 1234}])

func test_any_since_says_whether_a_day_has_scores_without_copying() -> void:
	var table := ScoreTable.new()
	assert_bool(table.any_since(0)).is_false()
	table.submit("ELE", 31, 100)
	assert_bool(table.any_since(0)).is_true()
	assert_bool(table.any_since(100)).is_true()
	assert_bool(table.any_since(101)).is_false()


func test_a_full_table_drops_earlier_days_before_today() -> void:
	var table := ScoreTable.new()
	for i in ScoreTable.MAX_ENTRIES:
		table.submit("OLD", 500 + i, i)
	var place := table.submit("NEW", 1, 1000, 1000)
	assert_int(place).is_equal(1)
	assert_array(table.top(10, 1000).map(func(row: Dictionary) -> String: return row["name"])).is_equal(["NEW"])
	assert_int(table.top(ScoreTable.MAX_ENTRIES + 1).size()).is_equal(ScoreTable.MAX_ENTRIES)
	# The all-time best survives.
	assert_int(table.top(1)[0]["score"]).is_equal(500 + ScoreTable.MAX_ENTRIES - 1)


func test_place_counts_only_scores_since_the_given_time() -> void:
	var table := ScoreTable.new()
	table.submit("OLD", 900, 10)
	table.submit("ONE", 50, 1000, 1000)
	assert_int(table.submit("TWO", 40, 1001, 1000)).is_equal(2)
	assert_int(table.submit("TOP", 60, 1002, 1000)).is_equal(1)


func test_rude_names_never_reach_the_board_not_even_from_an_old_file() -> void:
	var table := ScoreTable.new()
	table.submit("FCK", 10, 100)
	assert_str(table.top(1)[0]["name"]).is_equal("QCK")
	var old := ScoreTable.from_json('{"version":1,"entries":[{"name":"FCK","score":9,"time":50}]}')
	assert_str(old.top(1)[0]["name"]).is_equal("QCK")


func test_an_eleventh_score_and_a_tie_with_tenth_do_not_ask_for_a_name() -> void:
	var table := ScoreTable.new()
	for i in 10:
		table.submit("ABC", 20 + i, 1000 + i)
	assert_bool(table.qualifies(19, 10, 0)).is_false()
	assert_bool(table.qualifies(20, 10, 0)).is_false()
	assert_bool(table.qualifies(21, 10, 0)).is_true()


func test_a_clock_set_back_keeps_later_entries_on_todays_board() -> void:
	# The laptop's clock was fixed mid-day: scores "from the future" still show.
	var table := ScoreTable.new()
	table.submit("NEW", 5, 5000, 4000)
	assert_int(table.submit("OLD", 9, 4100, 4000)).is_equal(1)
	assert_int(table.top(10, 4000).size()).is_equal(2)


func test_damaged_records_are_skipped_and_the_rest_kept() -> void:
	var table := ScoreTable.from_json('{"entries":[{"name":"ABC","score":5,"time":1},{"name":7,"score":5,"time":1},{"score":5},null,"x",{"name":"DEF","score":"9","time":1},{"name":"GHI","score":3,"time":2}]}')
	assert_array(table.top(10).map(func(r: Dictionary) -> String: return r["name"])).is_equal(["ABC", "GHI"])


func test_the_all_time_best_survives_a_day_that_fills_the_table() -> void:
	var table := ScoreTable.new()
	table.submit("TOP", 999, 1)
	for i in ScoreTable.MAX_ENTRIES + 5:
		table.submit("NEW", 10 + i, 1000 + i, 1000)
	assert_str(table.top(1)[0]["name"]).is_equal("TOP")


## The place a score would take today, before it has a name.
func test_place_of_counts_today_only_and_puts_a_tie_below() -> void:
	var table := ScoreTable.new()
	assert_int(table.place_of(5, 100)).is_equal(1)
	table.submit("OLD", 90, 50)
	table.submit("ANN", 30, 110)
	table.submit("BOB", 20, 120)
	assert_int(table.place_of(40, 100)).is_equal(1)
	assert_int(table.place_of(30, 100)).is_equal(2)
	assert_int(table.place_of(25, 100)).is_equal(2)
	assert_int(table.place_of(1, 100)).is_equal(3)


## The clock was a month ahead, then corrected.
func test_a_score_from_the_future_is_not_on_todays_board() -> void:
	var day := ScoreTable.SECONDS_PER_DAY
	var table := ScoreTable.new()
	for i in 10:
		table.submit("FUT", 100 + i, 40 * day + 10, 40 * day)
	assert_array(table.top(10, day)).is_empty()
	assert_bool(table.any_since(day)).is_false()
	assert_bool(table.qualifies(5, 10, day)).is_true()
	assert_int(table.place_of(5, day)).is_equal(1)
	assert_int(table.submit("NOW", 5, day + 10, day)).is_equal(1)
	# The all-time board still has them.
	assert_int(table.top(100).size()).is_equal(11)


func test_a_full_table_drops_future_scores_before_todays() -> void:
	var day := ScoreTable.SECONDS_PER_DAY
	var table := ScoreTable.new()
	for i in ScoreTable.MAX_ENTRIES:
		table.submit("FUT", 100 + i, 40 * day, day)
	table.submit("NOW", 5, day + 10, day)
	assert_int(table.top(10, day).size()).is_equal(1)
