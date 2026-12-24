class_name Scores
extends RefCounted
## Loads and saves the score table while keeping the booth usable on I/O errors.

signal changed

var path := "user://scores.json"
var table: ScoreTable = ScoreTable.new()
## today_start() is read from the clock at most once a second; screens ask every frame.
## Scores since the last save that worked, to add again to a newer file.
var _unsaved: Array[Dictionary] = []
var _today := 0
var _today_until_msec := 0


## Reads the table. A .tmp that was saved after the file (the rename failed) wins
## over it. A file that is missing, empty, damaged or locked falls back to the
## newer of that copy and the save before it (.bak).
func load_table() -> void:
	table = ScoreTable.new()
	var text := _read(path)
	var copies := [path, path + ".tmp"]
	if not ScoreTable.is_table(text):
		if FileAccess.file_exists(path) and (text == LOCKED or not text.strip_edges().is_empty()):
			_set_aside()
		copies = [path + ".tmp", path + ".bak"]
	var kept := _newest(copies)
	if kept != null:
		table = kept


## The most recently saved table among these files, the first of equals, or null.
func _newest(files: Array) -> ScoreTable:
	var best: ScoreTable = null
	var from := ""
	for file: String in files:
		var text := _read(file)
		if not ScoreTable.is_table(text):
			continue
		var found := ScoreTable.from_json(text)
		if best == null or found.revision > best.revision:
			best = found
			from = file
	if best != null and from != path:
		push_warning("scores taken from %s" % from)
	return best


## Another copy of the game may have saved since this one read the file. The
## table object stays the same one: the screens hold on to it.
func _take_newer_from_disk() -> void:
	var disk := _newest([path, path + ".tmp"])
	if disk != null and disk.revision > table.revision:
		table.copy_from(disk)
		for row in _unsaved:
			table.submit(row["name"], row["score"], row["time"], today_start())


const LOCKED := "locked"


## The file's text, "" if there is none, or LOCKED if it cannot be opened.
func _read(file_path: String) -> String:
	if not FileAccess.file_exists(file_path):
		return ""
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_warning("score table not readable: %s" % file_path)
		return LOCKED
	var text := file.get_as_text()
	file.close()
	return text


## A damaged or locked file would be overwritten by the next name: move it
## aside first, so an operator can still recover the scores in it. If even that
## fails, this session saves under another name.
func _set_aside() -> void:
	var stamp := int(Time.get_unix_time_from_system())
	var aside := "%s.damaged-%d" % [path, stamp]
	var error := _rename(path, aside)
	push_warning("score table damaged, moved aside to %s (error %d)" % [aside, error])
	if error != OK:
		path = "%s-%d.json" % [path.trim_suffix(".json"), stamp]


func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


func submit(name: String, score: int) -> int:
	_take_newer_from_disk()
	var now := int(Time.get_unix_time_from_system())
	var place := table.submit(name, score, now, today_start())
	_unsaved.append({"name": name, "score": score, "time": now})
	_save()
	changed.emit()
	return place


func reset() -> void:
	_take_newer_from_disk()
	table.clear()
	_unsaved.clear()
	_save()
	changed.emit()


func today_start() -> int:
	var now := Time.get_ticks_msec()
	if now >= _today_until_msec:
		var bias_minutes := int(Time.get_time_zone_from_system().get("bias", 0))
		_today = ScoreTable.day_start(int(Time.get_unix_time_from_system()), bias_minutes)
		_today_until_msec = now + 1000
	return _today


## A nearly full disk can cut a write short and still report no error, so the
## copy is read back before it replaces anything.
func _save() -> void:
	table.revision += 1
	var json := table.to_json()
	var temp_path := path + ".tmp"
	if _write(temp_path, json) != OK or _read(temp_path) != json:
		push_warning("score table write failed: %s" % path)
		_remove_temp(temp_path)
		table.revision -= 1
		return
	_unsaved.clear()
	# Windows deletes the old file before moving the new one in, so the last
	# save is kept as .bak: at every moment one whole copy is on the disk. A
	# damaged file must not replace that copy.
	if FileAccess.file_exists(path):
		var old := _read(path)
		if old == LOCKED or ScoreTable.is_table(old):
			_rename(path, path + ".bak")
	var error := _rename(temp_path, path)
	if error != OK:
		push_warning("score table replace failed, kept as %s" % temp_path)


func _write(to: String, text: String) -> Error:
	var file := FileAccess.open(to, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	return error


func _remove_temp(temp_path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
