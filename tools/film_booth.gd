extends SceneTree
## Films the end of a run and the booth screens after it in one go, for the video: HeroBot plays
## the seeded take to 18:00, then a scripted hand presses through the build log, signs the commit
## and lands on the board. The second monitor's board is filmed beside it, frame for frame, with
## the same scores and the live score of the same run (into <grab dir>-board).
## <grab dir>/moments.csv says when each screen came up and how the score moved
## (frame, screen, score); the video's captions and camera are timed from it.
## The other names on the board carry scores of real seeded HeroBot runs, passed in --scores.
##
## Usage: godot --path . --resolution 1920x1080 --fixed-fps 60 --disable-vsync --quit-after <frames> \
##   -s res://tools/film_booth.gd -- --take=<seed>:<first frame> --no-music --grab=<dir> \
##   --name=ELE --scores=BOB:146,ANN:131

const LOG_TIME := 2.6
const TAP := 6

var _main: Main
var _board: Leaderboard
var _board_view: SubViewport
var _board_dir := ""
var _moments: FileAccess
var _last_moment := ""
var _name := "ELE"
var _frame := 0
var _tap := 0


func _process(_delta: float) -> bool:
	if _main == null:
		_start()
	else:
		_board.live_score = _main.board.live_score
		_board.last_rank = _main.board.last_rank
		_board.today_start = _main.scores.today_start()
		_board.table = _main.scores.table
		# The real second window drops its invitation while a press would not start a game.
		if _main.board.has_method("_inviting"):
			_board.set("inviting", _main.board.call("_inviting"))
		_note_moment()
		_board.queue_redraw()
	return false


func _start() -> void:
	var rows := ""
	var grab := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scores="):
			rows = arg.trim_prefix("--scores=")
		if arg.begins_with("--name="):
			_name = arg.trim_prefix("--name=")
		if arg.begins_with("--grab="):
			grab = arg.trim_prefix("--grab=")
	_board_dir = grab + "-board"
	DirAccess.make_dir_recursive_absolute(_board_dir)
	DirAccess.make_dir_recursive_absolute(grab)
	_moments = FileAccess.open(grab.path_join("moments.csv"), FileAccess.WRITE)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	var now := int(Time.get_unix_time_from_system())
	for row in rows.split(",", false):
		var parts := row.split(":")
		_main.scores.table.submit(parts[0], int(parts[1]), now, _main.scores.today_start())
	_main.input_source = _hand
	_board_view = SubViewport.new()
	_board_view.size = Vector2i(1920, 1080)
	_board_view.size_2d_override = Vector2i(320, 180)
	_board_view.size_2d_override_stretch = true
	_board_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_board_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_board_view)
	_board = Leaderboard.new()
	_board.footer = Leaderboard.Footer.LIVE
	_board_view.add_child(_board)
	RenderingServer.frame_post_draw.connect(_save_board)


## A line in moments.csv whenever the screen or the score changes.
func _note_moment() -> void:
	var screen: int = _main.flow.screen
	var score := _main.board.live_score if screen == BoothFlow.Screen.PLAY else _main.flow.last_score
	var moment := "%s,%d" % [BoothFlow.Screen.keys()[screen], score]
	if moment != _last_moment:
		_last_moment = moment
		_moments.store_line("%d,%s" % [_main._grab_frame, moment])
		_moments.flush()


## One picture per grabbed frame: Main draws by hand once a frame (Main._grab).
func _save_board() -> void:
	if _main._grab_frame != _frame:
		return
	_board_view.get_texture().get_image().save_png(_board_dir.path_join("f%08d.png" % _frame))
	_frame += 1


## The player's hand on the booth screens (the run itself is HeroBot's).
func _hand() -> Dictionary:
	var out := {"move": Vector2.ZERO, "quack": false}
	var flow := _main.flow
	match flow.screen:
		BoothFlow.Screen.RESULT:
			out["quack"] = flow.screen_time > LOG_TIME
		BoothFlow.Screen.NAME:
			if flow.screen_time < 0.6:
				return out
			_tap = (_tap + 1) % TAP
			if _tap >= TAP / 2:
				return out
			var have := NamePicker.ALPHABET.find(flow.picker.name()[flow.picker.slot])
			var want := NamePicker.ALPHABET.find(_name[flow.picker.slot])
			if have == want:
				out["quack"] = true
			else:
				var up := posmod(want - have, 26)
				out["move"] = Vector2(0, -1 if up <= 13 else 1)
	return out
