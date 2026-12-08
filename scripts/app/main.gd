class_name Main
extends Node2D
## Composition root for booth screens, game runs and local persistence.

var session_log_path := "user://sessions.csv"
var tuning: Tuning = preload("res://data/tuning.tres")
var scores_path := "user://scores.json"
## Returns {"move": Vector2, "quack": bool}. --demo swaps in an autopilot.
var input_source: Callable = Controls.read
var _pilot: DemoPilot

var scores: Scores
var flow: BoothFlow
var arena: Arena
var _last_run: Run
var _view: Node2D
var _current_input := {"move": Vector2.ZERO, "quack": false}
var _sound: Sound
var _last_name := ""
var _quack_blocked := false
var _lives_lost: Array[StringName] = []

@onready var _arena_slot: Node2D = $ArenaSlot
@onready var _view_slot: Node2D = $ViewSlot


func _ready() -> void:
	if "--screens-preview" in OS.get_cmdline_user_args():
		# Developer preview of the booth screens; see scripts/dev/screens_preview.gd.
		get_tree().change_scene_to_file.call_deferred("res://scenes/dev/screens_preview.tscn")
		return
	Controls.ensure()
	_sound = Sound.new()
	add_child(_sound)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	tuning = tuning.duplicate(true) as Tuning
	scores = Scores.new()
	scores.path = scores_path
	scores.load_table()
	scores.changed.connect(_on_scores_changed)
	flow = BoothFlow.new(tuning, scores.table)
	flow.screen_changed.connect(_on_screen_changed)
	flow.name_confirmed.connect(_on_name_confirmed)
	if "--demo" in OS.get_cmdline_user_args():
		use_demo_pilot()
	_show_screen(flow.screen)


func use_demo_pilot() -> void:
	_pilot = DemoPilot.new()
	input_source = _pilot.read


func _process(delta: float) -> void:
	var input: Dictionary = input_source.call()
	var was_screen := flow.screen
	flow.tick(delta, input)
	if was_screen != flow.screen and flow.screen == BoothFlow.Screen.PLAY and bool(input.get("quack", false)):
		_quack_blocked = true
	_current_input = input.duplicate(true)
	if _quack_blocked:
		_current_input["quack"] = false
		if not bool(input.get("quack", false)):
			_quack_blocked = false
	if flow.screen == BoothFlow.Screen.NAME and flow.picker != null:
		var now := flow.picker.name() + str(flow.picker.slot)
		if now != _last_name:
			_sound.play(&"blip")
			_last_name = now
	if is_instance_valid(_view):
		_view.queue_redraw()


func _on_run_finished(score: int, cause: StringName) -> void:
	if flow.screen != BoothFlow.Screen.PLAY or not is_instance_valid(arena):
		return
	var run := arena.run
	var row := SessionLog.format_row(int(Time.get_unix_time_from_system()), run.elapsed if run else 0.0, score, run.level() if run else 1, cause, _lives_lost)
	SessionLog.append(session_log_path, row)
	_last_run = run
	flow.run_finished(score, cause, scores.today_start())


func _on_screen_changed(next: BoothFlow.Screen) -> void:
	_show_screen(next)


func _show_screen(next: BoothFlow.Screen) -> void:
	_clear_view()
	# Music only while playing: an attract screen that plays music all day wears a booth down.
	_sound.music(next == BoothFlow.Screen.PLAY)
	match next:
		BoothFlow.Screen.ATTRACT:
			_last_run = null
			_replace_arena()
			var attract := Attract.new()
			attract.flow = flow
			_set_view(attract)
		BoothFlow.Screen.PLAY:
			_last_run = null
			_lives_lost.clear()
			_sound.play(&"confirm")
			_replace_arena(true)
			arena.run.life_lost.connect(func(cause: StringName) -> void: _lives_lost.append(cause))
		BoothFlow.Screen.RESULT:
			_clear_arena()
			var logbook := ResultLogbook.new()
			logbook.eaten = _last_run.eaten.duplicate(true) if _last_run != null else []
			logbook.score = flow.last_score
			logbook.cause = flow.last_cause
			_set_view(logbook)
		BoothFlow.Screen.NAME:
			_clear_arena()
			var name_entry := NameEntry.new()
			name_entry.picker = flow.picker
			_last_name = flow.picker.name() + str(flow.picker.slot)
			_set_view(name_entry)
		BoothFlow.Screen.BOARD:
			_clear_arena()
			var board := Leaderboard.new()
			board.table = scores.table
			board.today_start = scores.today_start()
			board.last_rank = flow.last_rank
			_set_view(board)


func _replace_arena(with_sound := false) -> void:
	_clear_arena()
	arena = load("res://scenes/game/arena.tscn").instantiate() as Arena
	arena.input_source = _read_arena_input
	if with_sound:
		arena.sound = _sound
	_arena_slot.add_child(arena)
	arena.start(tuning, randi())
	arena.run_finished.connect(_on_run_finished)


func _clear_arena() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	arena = null


func _set_view(view: Node2D) -> void:
	_view = view
	_view_slot.add_child(view)


func _clear_view() -> void:
	if is_instance_valid(_view):
		_view.queue_free()
	_view = null


func _read_arena_input() -> Dictionary:
	return _current_input.duplicate(true)


func _on_name_confirmed(name: String, score: int) -> void:
	_sound.play(&"confirm")
	flow.last_rank = scores.submit(name, score)


func _on_scores_changed() -> void:
	if is_instance_valid(_view):
		_view.queue_redraw()
