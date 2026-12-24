extends GdUnitTestSuite
## A short monkey run in the normal suite; tools/soak.sh --monkey plays more.


func after_test() -> void:
	get_tree().paused = false


func test_random_senseless_input_breaks_no_rule() -> void:
	for seed_value in [101, 102]:
		var monkey: Monkey = auto_free(Monkey.new())
		monkey.seed_value = seed_value
		monkey.cycles = 3
		monkey.file_prefix = "user://test_monkey_%d" % OS.get_process_id()
		monkey.quit_when_done = false
		add_child(monkey)
		await assert_signal(monkey).wait_until(60000).is_emitted("finished")
		assert_str(monkey.problem).override_failure_message("seed %d: %s" % [seed_value, monkey.problem]).is_empty()
		assert_int(monkey.cycles_done).is_equal(3)


func test_the_monkey_notices_a_broken_rule() -> void:
	var monkey: Monkey = auto_free(Monkey.new())
	monkey.cycles = 3
	monkey.file_prefix = "user://test_monkey_%d" % OS.get_process_id()
	monkey.quit_when_done = false
	add_child(monkey)
	monkey.main.arena.run.lives = 9
	monkey.call("_check_run")
	monkey.main.arena.run.lives = 10
	monkey.call("_check_run")
	assert_str(monkey.problem).is_equal("lives went from 9 to 10")
	monkey.call("_finish")


func test_the_same_seed_plays_the_same_input() -> void:
	var a := MonkeyBot.new(5)
	var b := MonkeyBot.new(5)
	for i in 2000:
		assert_dict(a.decide(null, 1.0 / 60.0)).is_equal(b.decide(null, 1.0 / 60.0))
