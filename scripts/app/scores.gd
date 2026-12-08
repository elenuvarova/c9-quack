class_name Scores
extends RefCounted
## Loads and saves the score table while keeping the booth usable on I/O errors.

signal changed

var path := "user://scores.json"
var table: ScoreTable = ScoreTable.new()


func load_table() -> void:
	table = ScoreTable.new()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("score table not readable: %s" % path)
		return
	var text := file.get_as_text()
	file.close()
	table = ScoreTable.from_json(text)


func submit(name: String, score: int) -> int:
	var place := table.submit(name, score, int(Time.get_unix_time_from_system()))
	_save()
	changed.emit()
	return place


func reset() -> void:
	table.clear()
	_save()
	changed.emit()


func today_start() -> int:
	var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
	return ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias_minutes)


func _save() -> void:
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("score table not writable: %s" % path)
		return
	file.store_string(table.to_json())
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_warning("score table write failed: %s" % path)
		_remove_temp(temp_path)
		return
	var error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp_path),
		ProjectSettings.globalize_path(path)
	)
	if error != OK:
		push_warning("score table replace failed: %s" % path)
		_remove_temp(temp_path)


func _remove_temp(temp_path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))