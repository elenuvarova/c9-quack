class_name ScoreTable
extends RefCounted
## In-memory score records and ranking rules. File access lives in Scores.

const MAX_ENTRIES := 100
const SECONDS_PER_DAY := 24 * 60 * 60

var _entries: Array[Dictionary] = []


func submit(raw_name: String, score: int, unix_time: int) -> int:
	var entry := {"name": clean_name(raw_name), "score": score, "time": unix_time}
	return _insert_entry(entry)


func top(n: int, since_unix: int = 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if n <= 0:
		return result
	for entry in _entries:
		if int(entry["time"]) < since_unix:
			continue
		result.append(entry.duplicate(true))
		if result.size() >= n:
			break
	return result


## True if any score was set at or after `since_unix`. Copies nothing, so
## screens can ask every frame.
func any_since(since_unix: int) -> bool:
	for entry in _entries:
		if int(entry["time"]) >= since_unix:
			return true
	return false


func qualifies(score: int, n: int = 10, since_unix: int = 0) -> bool:
	if score <= 0 or n <= 0:
		return false
	var current := top(n, since_unix)
	if current.size() < n:
		return true
	return score > int(current[-1]["score"])


func clear() -> void:
	_entries.clear()


func to_json() -> String:
	return JSON.stringify({"version": 1, "entries": _entries})


static func from_json(text: String) -> ScoreTable:
	var table := ScoreTable.new()
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return table
	var records: Variant = parser.data.get("entries", null)
	if not records is Array:
		return table
	for record in records:
		if not record is Dictionary:
			continue
		var raw_name: Variant = record.get("name", null)
		var raw_score: Variant = record.get("score", null)
		var raw_time: Variant = record.get("time", null)
		if not raw_name is String or not _is_number(raw_score) or not _is_number(raw_time):
			continue
		table._insert_entry({
			"name": clean_name(raw_name),
			"score": int(raw_score),
			"time": int(raw_time),
		})
	return table


static func clean_name(raw: String) -> String:
	var cleaned := ""
	var normalized := raw.to_upper()
	for i in normalized.length():
		var code := normalized.unicode_at(i)
		if code >= 65 and code <= 90:
			cleaned += normalized.substr(i, 1)
			if cleaned.length() == 3:
				break
	while cleaned.length() < 3:
		cleaned += "A"
	return cleaned


static func day_start(unix_time: int, bias_minutes: int) -> int:
	var bias_seconds := bias_minutes * 60
	var local_time := unix_time + bias_seconds
	var local_midnight := floori(float(local_time) / SECONDS_PER_DAY) * SECONDS_PER_DAY
	return local_midnight - bias_seconds


func _insert_entry(entry: Dictionary) -> int:
	var index := _entries.size()
	for i in _entries.size():
		var existing: Dictionary = _entries[i]
		var higher_score := int(entry["score"]) > int(existing["score"])
		var earlier_tie := int(entry["score"]) == int(existing["score"]) and int(entry["time"]) < int(existing["time"])
		if higher_score or earlier_tie:
			index = i
			break
	_entries.insert(index, entry)
	if _entries.size() > MAX_ENTRIES:
		_entries.resize(MAX_ENTRIES)
	return index + 1 if index < MAX_ENTRIES else 0


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT