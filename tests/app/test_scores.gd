extends GdUnitTestSuite
## Loads and saves the persistent score table without stopping the booth on I/O errors.

const PATH := "user://test_scores.json"
const TEMP_PATH := PATH + ".tmp"


func before_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)


func after_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)


func _remove(path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_submit_persists_and_a_new_instance_loads_the_table() -> void:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	assert_int(scores.submit("ab1", 75)).is_equal(1)
	assert_bool(FileAccess.file_exists(PATH)).is_true()
	assert_bool(FileAccess.file_exists(TEMP_PATH)).is_false()
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	var rows := restored.table.top(1)
	assert_int(rows.size()).is_equal(1)
	if rows.is_empty():
		return
	assert_dict(rows[0]).is_equal({"name": "ABA", "score": 75, "time": rows[0]["time"]})


func test_unwritable_path_keeps_the_table_in_memory() -> void:
	var scores := Scores.new()
	scores.path = "user://missing-scores-directory/scores.json"
	scores.load_table()
	scores.submit("ABC", 10)
	assert_array(scores.table.top(1).map(func(row: Dictionary) -> int: return row["score"])).is_equal([10])
	assert_bool(FileAccess.file_exists(scores.path)).is_false()


func test_reset_clears_and_saves_the_table() -> void:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("ABC", 10)
	scores.reset()
	assert_array(scores.table.top(10)).is_empty()
	var restored := Scores.new()
	restored.path = PATH
	restored.load_table()
	assert_array(restored.table.top(10)).is_empty()