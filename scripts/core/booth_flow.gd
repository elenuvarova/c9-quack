class_name BoothFlow
extends RefCounted
## Screen order and timing, kept independent from the scene tree.

enum Screen { ATTRACT, PLAY, RESULT, NAME, BOARD }
## What the attract screen shows: the title over the bot's run, the bot's run
## on its own (so a queue sees a real quack), or the leaderboard.
enum AttractPhase { TITLE, DEMO, BOARD }

signal screen_changed(screen: Screen)
signal name_confirmed(name: String, score: int)

const _EPS := 0.0001

var screen: Screen = Screen.ATTRACT
var screen_time := 0.0
var last_score := 0
var last_cause := &""
var last_rank := 0
var picker: NamePicker
## The attract screen shows the leaderboard by itself; false while the board
## has its own window on a second monitor.
var inline_board := true

var _tuning: Tuning
var _table: ScoreTable
var _today_start := 0
var _idle_time := 0.0
var _was_pressed := true


func _init(tuning: Tuning, table: ScoreTable) -> void:
	_tuning = tuning
	_table = table
	picker = NamePicker.new()


func tick(dt: float, input: Dictionary) -> void:
	var delta := maxf(dt, 0.0)
	screen_time += delta
	var move: Vector2 = input.get("move", Vector2.ZERO)
	var pressed := bool(input.get("quack", false))
	var just_pressed := pressed and not _was_pressed
	_was_pressed = pressed
	match screen:
		Screen.ATTRACT:
			if just_pressed:
				_show(Screen.PLAY)
		Screen.RESULT:
			if screen_time + _EPS >= _tuning.result_time:
				_finish_result()
			elif just_pressed and screen_time + _EPS >= _tuning.result_lock:
				_finish_result()
		Screen.NAME:
			if move.length_squared() > 0.0 or just_pressed:
				_idle_time = 0.0
			else:
				_idle_time += delta
			if picker.tick(delta, move, just_pressed):
				_finish_name()
			elif _idle_time + _EPS >= _tuning.screen_idle_limit:
				_finish_name()
		Screen.BOARD:
			if just_pressed or screen_time + _EPS >= _tuning.board_time:
				to_attract()


## Attract cycles title (attract_title_time), demo (attract_demo_time), then
## the leaderboard (attract_board_time). A board with nothing today is never
## shown (scores.json keeps earlier days), nor one that has its own window:
## then the cycle is title and demo only.
func attract_phase(today_start := 0) -> AttractPhase:
	var title := _tuning.attract_title_time
	var demo := _tuning.attract_demo_time
	var with_board := inline_board and _table.any_since(today_start)
	var cycle := title + demo + (_tuning.attract_board_time if with_board else 0.0)
	var t := fmod(screen_time + _EPS, maxf(cycle, _EPS))
	if t < title:
		return AttractPhase.TITLE
	if t < title + demo:
		return AttractPhase.DEMO
	return AttractPhase.BOARD


## True while the attract screen shows the leaderboard instead of the title.
func attract_board_visible(today_start := 0) -> bool:
	return screen == Screen.ATTRACT and attract_phase(today_start) == AttractPhase.BOARD


## True once the result screen takes the button (it ignores it for result_lock
## seconds, so a press meant for the game does not skip the score).
func result_takes_press() -> bool:
	return screen == Screen.RESULT and screen_time + _EPS >= _tuning.result_lock


## Whole seconds before a quiet name screen saves the letters shown; 0 elsewhere.
func name_seconds_left() -> int:
	if screen != Screen.NAME:
		return 0
	return maxi(ceili(_tuning.screen_idle_limit - _idle_time - _EPS), 0)


func run_finished(score: int, cause: StringName, today_start: int) -> void:
	last_score = score
	last_cause = cause
	last_rank = 0
	_today_start = today_start
	if cause == &"idle":
		to_attract()
	else:
		_show(Screen.RESULT)


## Treat the button as held until it is let go, so a press used up elsewhere
## (closing the operator menu) does not also start a run or skip a screen.
func swallow_press() -> void:
	_was_pressed = true


## Starts a run straight away (video takes; the booth starts runs with the button).
func start_play() -> void:
	_show(Screen.PLAY)


func to_attract() -> void:
	_show(Screen.ATTRACT)


func _finish_result() -> void:
	if _table.qualifies(last_score, 10, _today_start):
		_show(Screen.NAME)
	else:
		_show(Screen.BOARD)


func _finish_name() -> void:
	name_confirmed.emit(picker.name(), last_score)
	_show(Screen.BOARD)


func _show(next: Screen) -> void:
	screen = next
	screen_time = 0.0
	_idle_time = 0.0
	if next == Screen.NAME:
		picker = NamePicker.new()
	screen_changed.emit(screen)