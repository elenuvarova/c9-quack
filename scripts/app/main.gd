class_name Main
extends Node2D
## Grey-box loop for the first playtests: title → play → score → play again.
## The full booth flow (attract, logbook, name entry, leaderboard) comes later.

enum Screen { TITLE, PLAY, SCORE }

## The score screen ignores the button this long, so a panicked press does not skip it.
const SCORE_LOCK := 1.0

var screen := Screen.TITLE
var last_score := 0
var last_cause := &""
var session_log_path := "user://sessions.csv"
var tuning: Tuning = preload("res://data/tuning.tres")
## Returns {"move": Vector2, "quack": bool}. --demo swaps in an autopilot.
var input_source: Callable = Controls.read
var _pilot: DemoPilot

var _screen_time := 0.0
var _was_pressed := true # a button held at launch must be released first
var _lives_lost: Array[StringName] = []

@onready var arena: Arena = $Arena
@onready var _overlay: Node2D = $Overlay


func _ready() -> void:
	Controls.ensure()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if "--demo" in OS.get_cmdline_user_args():
		use_demo_pilot()
	arena.input_source = func() -> Dictionary: return input_source.call()
	arena.run_finished.connect(_on_run_finished)
	_overlay.draw.connect(_draw_overlay)
	_show(Screen.TITLE)


func use_demo_pilot() -> void:
	_pilot = DemoPilot.new()
	input_source = _pilot.read
	_was_pressed = false


func _process(delta: float) -> void:
	_screen_time += delta
	var pressed: bool = input_source.call()["quack"]
	var just_pressed := pressed and not _was_pressed
	_was_pressed = pressed
	match screen:
		Screen.TITLE:
			if just_pressed:
				_start_run()
		Screen.SCORE:
			if just_pressed and _screen_time >= SCORE_LOCK:
				_start_run()
	_overlay.queue_redraw()


func _start_run() -> void:
	_lives_lost.clear()
	arena.start(tuning, randi())
	arena.run.life_lost.connect(func(cause: StringName) -> void: _lives_lost.append(cause))
	_show(Screen.PLAY)


func _on_run_finished(score: int, cause: StringName) -> void:
	last_score = score
	last_cause = cause
	var run := arena.run
	var row := SessionLog.format_row(int(Time.get_unix_time_from_system()), run.elapsed if run else 0.0, score, run.level() if run else 1, cause, _lives_lost)
	SessionLog.append(session_log_path, row)
	_show(Screen.SCORE)


func _show(next: Screen) -> void:
	screen = next
	_screen_time = 0.0


func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	match screen:
		Screen.TITLE:
			_overlay.draw_rect(Rect2(0, 0, 320, 180), Palette.DUCK)
			_overlay.draw_string(font, Vector2(0, 80), "QUACK", HORIZONTAL_ALIGNMENT_CENTER, 320, 32, Palette.INK)
			_overlay.draw_string(font, Vector2(0, 104), "arrows: walk    button: quack (hold = bigger)", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Palette.INK)
			if fmod(_screen_time, 1.0) < 0.6:
				_overlay.draw_string(font, Vector2(0, 140), "PRESS ● TO START", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Palette.INK)
		Screen.SCORE:
			_overlay.draw_rect(Rect2(60, 50, 200, 80), Palette.INK)
			_overlay.draw_rect(Rect2(62, 52, 196, 76), Palette.PAPER)
			_overlay.draw_string(font, Vector2(0, 70), _cause_text(last_cause), HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Palette.INK)
			_overlay.draw_string(font, Vector2(0, 98), "%d BUGS FIXED" % last_score, HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Palette.INK)
			if _screen_time >= SCORE_LOCK and fmod(_screen_time, 1.0) < 0.6:
				_overlay.draw_string(font, Vector2(0, 120), "PRESS ● TO PLAY AGAIN", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Palette.INK)


static func _cause_text(cause: StringName) -> String:
	match cause:
		&"workday_over":
			return "18:00. WORKDAY OVER."
		&"idle":
			return "THE DUCK WENT HOME."
		_:
			return "BUILD BROKEN. GAME OVER."
