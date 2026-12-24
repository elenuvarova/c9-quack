extends GdUnitTestSuite
## Loads and saves the persistent score table without stopping the booth on I/O errors.

## Named after this process, so two runs sharing user:// do not meet.
var PATH := "user://test_scores_%d.json" % OS.get_process_id()
var TEMP_PATH := PATH + ".tmp"


func before_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)
	_remove(PATH + ".bak")
	_clean_aside()


func after_test() -> void:
	_remove(PATH)
	_remove(TEMP_PATH)
	_remove(PATH + ".bak")
	_clean_aside()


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
	scores.path = "user://missing-scores-directory-test/scores.json"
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

func test_today_start_is_read_once_a_second_not_every_frame() -> void:
	var scores := Scores.new()
	var real := scores.today_start()
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	assert_int(real).is_equal(ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias))
	# A stale cached value is kept until its second is up, then read again.
	scores.set("_today", 42)
	assert_int(scores.today_start()).is_equal(42)
	scores.set("_today_until_msec", 0)
	assert_int(scores.today_start()).is_equal(real)


func test_a_damaged_file_is_set_aside_before_the_next_name_overwrites_it() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string('{"version":1,"entries":[{"name":"ELE"')
	file.close()
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	assert_int(scores.table.top(10).size()).is_equal(0)
	scores.submit("NEW", 3)
	var aside := _set_aside()
	assert_int(aside.size()).is_equal(1)
	if aside.size() == 1:
		assert_str(FileAccess.get_file_as_string("user://" + aside[0])).is_equal('{"version":1,"entries":[{"name":"ELE"')


func test_a_file_whose_entries_are_unreadable_is_set_aside_too() -> void:
	# Valid JSON, but not a score table: a wrong file copied over it.
	for text in ['[1, 2, 3]', '{"entries": "none"}', '{"version":1}']:
		_clean_aside()
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var scores := Scores.new()
		scores.path = PATH
		scores.load_table()
		assert_int(_set_aside().size()).override_failure_message(text).is_equal(1)


func test_an_empty_or_healthy_file_is_not_set_aside() -> void:
	FileAccess.open(PATH, FileAccess.WRITE).close()
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	scores.submit("ABC", 5)
	scores.load_table()
	scores.reset()
	scores.load_table()
	assert_int(_set_aside().size()).is_equal(0)


func _set_aside() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(PATH.get_file() + ".damaged-"):
			out.append(f)
	return out


func _clean_aside() -> void:
	for f in _set_aside():
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))


func _saved(names: Array) -> Scores:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	for i in names.size():
		scores.submit(names[i], 10 + i)
	return scores


func _names() -> Array:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	return scores.table.top(10).map(func(r: Dictionary) -> String: return r["name"])


func test_a_save_cut_off_halfway_is_recovered() -> void:
	# Windows deletes the old file before it moves the new one in.
	_saved(["ABC", "DEF"])
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TEMP_PATH))
	assert_array(_names()).is_equal(["DEF", "ABC"])


func test_an_emptied_or_damaged_file_falls_back_to_the_save_before() -> void:
	for damage in ["", "{broken"]:
		_saved(["ABC", "DEF"])
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(damage)
		file.close()
		assert_array(_names()).override_failure_message("after %s" % damage).contains(["ABC"])
		before_test()


## Root (a Linux container) opens a file whatever its permissions say.
static func _root() -> bool:
	var out: Array = []
	return OS.get_name() != "Windows" and OS.execute("id", ["-u"], out) == 0 and str(out[0]).strip_edges() == "0"


func test_a_locked_file_is_not_overwritten(do_skip := _root(), skip_reason := "runs as root, which can read a locked file") -> void:
	if OS.get_name() == "Windows":
		return # no unix permissions there
	_saved(["ABC", "DEF"])
	FileAccess.set_unix_permissions(PATH, 0)
	assert_array(_names()).is_equal(["ABC"]) # the copy before it
	var aside := _set_aside()
	assert_int(aside.size()).is_equal(1)
	if aside.size() == 1:
		FileAccess.set_unix_permissions("user://" + aside[0], FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		assert_str(FileAccess.get_file_as_string("user://" + aside[0])).contains("DEF")


func test_a_reset_is_not_undone_by_the_copies() -> void:
	_saved(["ABC", "DEF"]).reset()
	assert_array(_names()).is_empty()


## A nearly full disk: the write is cut short and no error is reported.
class FullDisk:
	extends Scores
	var full := true

	func _write(to: String, text: String) -> Error:
		return super(to, text.left(text.length() / 2) if full else text)


func _full_disk() -> Scores:
	var scores := FullDisk.new()
	scores.path = PATH
	scores.load_table()
	return scores


func _put(to: String, text: String) -> void:
	var file := FileAccess.open(to, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_write_cut_short_keeps_the_old_file() -> void:
	_saved(["ABC", "DEF"])
	var good := FileAccess.get_file_as_string(PATH)
	var before := FileAccess.get_file_as_string(PATH + ".bak")
	var scores := _full_disk()
	scores.submit("NEW", 50)
	scores.submit("NEX", 51)
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(good)
	assert_str(FileAccess.get_file_as_string(PATH + ".bak")).is_equal(before)
	assert_bool(FileAccess.file_exists(TEMP_PATH)).is_false()
	# The booth still shows them until it closes.
	assert_int(scores.table.top(10).size()).is_equal(4)


func test_a_damaged_file_never_replaces_the_good_copy_before_it() -> void:
	var scores := _saved(["ABC", "DEF"])
	var before := FileAccess.get_file_as_string(PATH + ".bak")
	_put(PATH, '{"entries":[')
	scores.submit("NEW", 50)
	assert_str(FileAccess.get_file_as_string(PATH + ".bak")).is_equal(before)
	assert_array(_names()).is_equal(["NEW", "DEF", "ABC"])


## The rename failed: the old table is still in place and the new one is in .tmp.
func _left_in_temp(change: Callable) -> void:
	var scores := _saved(["ABC"])
	var old := FileAccess.get_file_as_string(PATH)
	change.call(scores)
	var new := FileAccess.get_file_as_string(PATH)
	_put(TEMP_PATH, new)
	_put(PATH, old)


func test_a_newer_table_left_in_temp_is_not_lost() -> void:
	_left_in_temp(func(s: Scores) -> void: s.submit("DEF", 99))
	assert_array(_names()).is_equal(["DEF", "ABC"])


func test_a_reset_left_in_temp_is_not_undone() -> void:
	_left_in_temp(func(s: Scores) -> void: s.reset())
	assert_array(_names()).is_empty()


func test_an_old_leftover_temp_does_not_win() -> void:
	var scores := _saved(["ABC"])
	var old := FileAccess.get_file_as_string(PATH)
	scores.submit("DEF", 99)
	_put(TEMP_PATH, old)
	assert_array(_names()).is_equal(["DEF", "ABC"])
	scores.reset()
	_put(TEMP_PATH, old)
	assert_array(_names()).is_empty()


func _opened() -> Scores:
	var scores := Scores.new()
	scores.path = PATH
	scores.load_table()
	return scores


func test_two_copies_of_the_game_keep_each_others_scores() -> void:
	var first := _opened()
	var second := _opened()
	var shown := second.table # the screens keep hold of this object
	first.submit("ABC", 10)
	assert_int(second.submit("DEF", 20)).is_equal(1)
	assert_int(first.submit("GHI", 15)).is_equal(2)
	assert_array(_names()).is_equal(["DEF", "GHI", "ABC"])
	assert_bool(is_same(second.table, shown)).is_true()


func test_a_reset_in_one_copy_is_not_undone_by_the_other() -> void:
	var first := _opened()
	first.submit("ABC", 10)
	var second := _opened()
	second.reset()
	first.submit("DEF", 20)
	assert_array(_names()).is_equal(["DEF"])


func test_a_copy_that_could_not_save_does_not_drop_the_others_scores() -> void:
	_saved(["ABC"])
	var full := _full_disk()
	var other := _opened()
	full.submit("AAA", 40) # not written
	other.submit("BBB", 41)
	full.set("full", false) # room again
	full.submit("CCC", 42)
	assert_array(_names()).is_equal(["CCC", "BBB", "AAA", "ABC"])
