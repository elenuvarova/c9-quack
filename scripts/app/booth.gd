class_name Booth
extends Node
## Where the leaderboard lives (T11). With two or more monitors it gets its own
## borderless window on the screen after the game's: today's top ten, the
## all-time best and the score of the run in progress. With one monitor, on
## the web, or when a monitor is unplugged mid-day, the window closes and the
## board goes back inside the attract screen. Checks the screens once a second.

enum BoardMode { WINDOW, INLINE }

## Seconds between checks of the number of screens.
const POLL := 1.0
## Logical size of the board, the same as the game's.
const CANVAS := Vector2i(320, 180)

var flow: BoothFlow
var scores: Scores
## False in the editor, tests and the soak, so no window pops up while working;
## Main sets it for exported desktop builds and for --board-window.
var window_allowed := false
## --board-window: open the window even with one screen, as a small window,
## to check it on a laptop.
var force_window := false
var screen_count_source: Callable = DisplayServer.get_screen_count
var game_screen_source: Callable = DisplayServer.window_get_current_screen
## Score of the run being played, or -1. Main sets it every frame.
var live_score := -1
## Place of the name just entered, highlighted on the board.
var last_rank := 0

var mode := BoardMode.INLINE
var window: Window
var _board: Leaderboard
var _board_screen := -1
var _poll := 0.0


static func board_mode(screen_count: int, is_web: bool) -> BoardMode:
	return BoardMode.WINDOW if screen_count >= 2 and not is_web else BoardMode.INLINE


## The monitor after the game's, wrapping round.
static func board_screen(game_screen: int, screen_count: int) -> int:
	return (game_screen + 1) % maxi(screen_count, 1)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL
		refresh()
	if _board != null:
		_board.live_score = live_score
		_board.last_rank = last_rank
		_board.today_start = scores.today_start() if scores != null else 0
		_board.queue_redraw()


## Re-reads the screens and opens, moves or closes the window to match.
func refresh() -> void:
	var count: int = screen_count_source.call()
	var want := BoardMode.INLINE
	if window_allowed:
		want = BoardMode.WINDOW if force_window else board_mode(count, OS.has_feature("web"))
	var target := board_screen(game_screen_source.call(), count)
	if want != mode or (want == BoardMode.WINDOW and target != _board_screen):
		_close()
		if want == BoardMode.WINDOW:
			_open(target, count)
	mode = want
	if flow != null:
		flow.inline_board = mode == BoardMode.INLINE


func board_view() -> Leaderboard:
	return _board


func _open(screen: int, count: int) -> void:
	window = Window.new()
	window.title = "Quack leaderboard"
	window.borderless = true
	window.unfocusable = true # keyboard and gamepad stay with the game
	window.transient = false
	window.content_scale_size = CANVAS
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	window.close_requested.connect(func() -> void: pass) # only the game closes it
	if count >= 2:
		window.current_screen = screen
		window.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_OTHER_SCREEN
		window.size = DisplayServer.screen_get_size(screen) if DisplayServer.get_name() != "headless" else CANVAS
		window.mode = Window.MODE_FULLSCREEN
	else:
		# Forced on one screen: a small window beside the game, for checking.
		window.size = CANVAS * 2
		window.borderless = false
	_board = Leaderboard.new()
	_board.table = scores.table if scores != null else null
	_board.footer = Leaderboard.Footer.LIVE
	window.add_child(_board)
	add_child(window)
	_board_screen = screen


func _close() -> void:
	if is_instance_valid(window):
		window.queue_free()
	window = null
	_board = null
	_board_screen = -1
