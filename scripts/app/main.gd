class_name Main
extends Node2D
## Composition root for booth screens, game runs and local persistence.

var session_log_path := "user://sessions.csv"
var tuning: Tuning = preload("res://data/tuning.tres")
var scores_path := "user://scores.json"
var booth_path := BoothConfig.PATH
## Seconds Esc must be held to open the operator menu.
const OPERATOR_HOLD := 2.0
## Seconds without a change of input before a forgotten operator menu closes:
## it pauses the game, and nobody may be there to notice.
const OPERATOR_IDLE := 60.0
## And seconds without a press of the button: a worn stick flickers for ever.
const OPERATOR_IDLE_MAX := 180.0
## Returns {"move": Vector2, "quack": bool}. --demo swaps in DuckBot.
var input_source: Callable = Controls.read
## Plays the player's part in --demo and the soak test.
var _player_bot: DuckBot
## Plays the run behind the attract screen; HeroBot charges big quacks, so the
## demo shows the game's main move, not just taps.
var _attract_bot: DuckBot = HeroBot.new()

var scores: Scores
var flow: BoothFlow
var arena: Arena
var _last_run: Run
var _view: Node2D
var _current_input := {"move": Vector2.ZERO, "quack": false}
var _sound: Sound
var _last_name := ""
## --no-music: the music stays off whatever the operator menu says.
var _no_music := false
var _quack_blocked := false
## A press the arena has not read yet. The arena reads input on physics steps,
## and a fast screen has frames without one: a quick tap must wait for it.
var _quack_unread := false
## Whether the quack button is physically down this frame.
var _button_down := false
var _lives_lost: Array[StringName] = []
## --qa: what the booth is doing, for checks from outside. In the browser it
## goes to window.__quack every frame (tools/web_play.cjs); the desktop builds
## add a line to user://qa.jsonl ten times a second (tools/hands/check.py).
var _qa := false
var _qa_file: FileAccess
var _qa_wait := 0.0
var _page_wait := 0.0
## Quacks in the player's current run, for qa_state().
var _quacks := 0
var booth: BoothConfig
## The leaderboard window on a second monitor (or the board inline on attract).
var board: Booth
var _hold := HoldToggle.new()
var _menu: OperatorMenu
var _menu_view: OperatorMenuView
var _esc_held := 0.0
var _menu_idle := 0.0
var _menu_input := []
var _menu_unpressed := 0.0
var _esc_was_down := false
## --take=<seed>:<frame>: the seed of the run to play and how many physics
## frames to play silently before the picture starts (see tools/record_take.sh).
var take_seed := -1
var take_skip := 0
## --grab=<dir>: the game saves every frame it draws as a PNG there, plus
## sounds.csv, with its window minimised. macOS skips drawing a window that is
## covered, so Godot's own movie writer only works on top of everything; this
## draws by hand and needs no visible window.
var grab_dir := ""
var _grab_frame := 0
var _grab_track: Array[String] = []
## This frame's delta, so the --demo bot keeps time on 120 Hz screens too.
var _frame_dt := 1.0 / 60.0

@onready var _arena_slot: Node2D = $ArenaSlot
@onready var _view_slot: Node2D = $ViewSlot


## Command-line flags an exported build listens to: the booth's own, and --qa
## for checks from outside. The developer ones (--demo, --take, --grab,
## --screens-preview) work only when the game runs from the project.
const BUILD_FLAGS := ["--board-window", "--no-music", "--qa"]


## `args` with the developer flags dropped when `exported`.
static func usable_args(args: PackedStringArray, exported: bool) -> PackedStringArray:
	if not exported:
		return args
	var out := PackedStringArray()
	for arg in args:
		if arg in BUILD_FLAGS:
			out.append(arg)
	return out


## A take or the --demo bot plays on its own files, never the booth's scores.
static func uses_own_files(args: PackedStringArray, seed_: int) -> bool:
	return seed_ >= 0 or "--demo" in args


func _ready() -> void:
	var args := usable_args(OS.get_cmdline_user_args(), OS.has_feature("template"))
	if "--screens-preview" in args:
		# Developer preview of the booth screens; see scripts/dev/screens_preview.gd.
		get_tree().change_scene_to_file.call_deferred("res://scenes/dev/screens_preview.tscn")
		set_process(false)
		return
	Controls.ensure()
	_qa = "--qa" in args
	_read_take_arg(args)
	if uses_own_files(args, take_seed):
		# A take or the demo bot must never touch the booth's real scores or run log.
		# Default settings and an empty table each time, so a take always plays the same.
		scores_path = "user://take_scores.json"
		session_log_path = "user://take_sessions.csv"
		booth_path = "user://take_booth.cfg"
		for path in [scores_path, scores_path + ".bak", scores_path + ".tmp", booth_path]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Main keeps running while the game is paused for the operator menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_arena_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_view_slot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_sound = Sound.new()
	add_child(_sound)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	tuning = tuning.duplicate(true) as Tuning
	scores = Scores.new()
	scores.path = scores_path
	scores.load_table()
	scores.changed.connect(_on_scores_changed)
	booth = BoothConfig.load_from(booth_path)
	# A visitor whose browser asks for less motion starts without screen shake;
	# a saved operator setting still wins.
	if OS.has_feature("web") and not FileAccess.file_exists(booth_path) \
			and bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches", true)):
		booth.shake = false
	flow = BoothFlow.new(tuning, scores.table)
	flow.screen_changed.connect(_on_screen_changed)
	flow.name_confirmed.connect(_on_name_confirmed)
	if "--demo" in args:
		use_duck_bot()
	board = Booth.new()
	board.flow = flow
	board.scores = scores
	board.force_window = "--board-window" in args
	# Like full screen: only exported desktop builds open the window, so the
	# editor, tests and the soak never pop one up.
	board.window_allowed = (OS.has_feature("template") or board.force_window) \
		and not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	board.screens_changed.connect(_apply_window)
	add_child(board)
	_no_music = "--no-music" in args
	_apply_booth()
	_show_screen(flow.screen)
	if take_seed >= 0:
		_start_take()
	if grab_dir != "":
		_start_grab()


func _read_take_arg(args: PackedStringArray) -> void:
	for arg in args:
		if arg.begins_with("--grab="):
			grab_dir = arg.trim_prefix("--grab=")
		if arg.begins_with("--take="):
			var parts := arg.trim_prefix("--take=").split(":")
			take_seed = int(parts[0])
			take_skip = int(parts[1]) if parts.size() > 1 else 0


## A video take: HeroBot plays the seeded run right away, fast-forwarded in
## silence to the first frame worth filming. Same frames as tools/find_takes.gd.
func _start_take() -> void:
	flow.start_play()
	var hero := HeroBot.new()
	var take_arena := arena
	take_arena.input_source = func() -> Dictionary: return hero.decide(take_arena.run)
	take_arena.sound = null
	for i in take_skip:
		take_arena._physics_process(1.0 / 60.0)
	take_arena.sound = _sound


func _start_grab() -> void:
	DirAccess.make_dir_recursive_absolute(grab_dir)
	_sound.log_events = true
	_sound.clock = func() -> int: return _grab_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	get_tree().root.size = Vector2i(1920, 1080)


## Draws the frame by hand and saves it; called at the end of each frame.
func _grab() -> void:
	RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	image.save_png(grab_dir.path_join("f%08d.png" % _grab_frame))
	# Where the duck is on this frame, in game units, so the video's camera can follow it.
	if is_instance_valid(arena) and arena.run != null:
		_grab_track.append("%d,%.2f,%.2f,%d" % [_grab_frame, arena.run.duck_pos.x, arena.run.duck_pos.y, arena.run.level()])
	_grab_frame += 1


func _save_grab_sounds() -> void:
	var file := FileAccess.open(grab_dir.path_join("sounds.csv"), FileAccess.WRITE)
	file.store_line("frame,name,pitch,volume_db")
	for e: Array in _sound.event_log:
		file.store_line("%d,%s,%.4f,%.2f" % e)
	file.close()
	var track := FileAccess.open(grab_dir.path_join("duck.csv"), FileAccess.WRITE)
	track.store_line("frame,x,y,level")
	for line in _grab_track:
		track.store_line(line)
	track.close()


func _notification(what: int) -> void:
	# Another window took the keyboard: the key-up will go there, not here.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Controls.release_keys()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and flow != null:
		flow.save_pending()
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if grab_dir != "" and _sound != null:
			_save_grab_sounds()


func use_duck_bot() -> void:
	_player_bot = DuckBot.new()
	input_source = func() -> Dictionary:
		var run := arena.run if is_instance_valid(arena) and flow.screen == BoothFlow.Screen.PLAY else null
		return _player_bot.decide(run, _frame_dt)


func _process(delta: float) -> void:
	_frame_dt = delta
	if _qa:
		_report_qa(delta)
	if grab_dir != "":
		_grab.call_deferred()
	var input: Dictionary = input_source.call()
	if _operator_tick(delta, input):
		return
	var was_screen := flow.screen
	flow.tick(delta, input)
	var down := bool(input.get("quack", false))
	_button_down = down
	if was_screen != flow.screen and flow.screen == BoothFlow.Screen.PLAY:
		_hold.reset(down)
		if down:
			_quack_blocked = true
	_current_input = input.duplicate(true)
	# Toggle-hold mode only changes what the duck sees, never the screen flow.
	_current_input["quack"] = _hold.filter(down)
	if _quack_blocked:
		_current_input["quack"] = false
		if not down:
			_quack_blocked = false
			_hold.reset(false)
	if _current_input["quack"]:
		_quack_unread = true
	if flow.screen == BoothFlow.Screen.NAME and flow.picker != null:
		var now := flow.picker.name() + str(flow.picker.slot)
		if now != _last_name:
			_sound.play(&"blip")
			_last_name = now
	_page_wait -= delta
	if _page_wait <= 0.0 and flow.screen == BoothFlow.Screen.ATTRACT:
		_talk_to_page()
	if is_instance_valid(_view):
		_view.queue_redraw()
	var playing := flow.screen == BoothFlow.Screen.PLAY and is_instance_valid(arena) and arena.run != null
	board.live_score = arena.run.score if playing else -1
	# Highlight the new name only while it is news, not beside the next player's score.
	var naming := flow.screen == BoothFlow.Screen.NAME or flow.screen == BoothFlow.Screen.BOARD
	board.last_rank = flow.last_rank if naming else 0


## The web page draws the touch controls (web/shell.src.html). It is told which
## screen is up, so a tap or click anywhere on the title starts a run, and says whether
## its controls are showing, so the title can name them.
func _talk_to_page() -> void:
	_page_wait = 0.5
	if OS.has_feature("web"):
		Controls.touch = bool(JavaScriptBridge.eval("window.quackScreen='%s';!!window.quackPad" % page_screen(), true))


## The screen's name for the page. The operator menu counts as one of its own, so
## a click on it is not taken for a click on the title underneath.
func page_screen() -> String:
	return "menu" if _menu != null else String(BoothFlow.Screen.keys()[flow.screen]).to_lower()


func _report_qa(delta: float) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__quack=" + JSON.stringify(qa_state()) + ";", true)
		return
	_qa_wait -= delta
	if _qa_wait > 0.0:
		return
	_qa_wait = 0.1
	if _qa_file == null:
		_qa_file = FileAccess.open("user://qa.jsonl", FileAccess.WRITE)
	if _qa_file != null:
		var s := qa_state()
		s.merge(_qa_windows())
		_qa_file.store_line(JSON.stringify(s))
		_qa_file.flush()


## Monitors, windows and gamepads as the system reports them.
func _qa_windows() -> Dictionary:
	var rect := func(at: Vector2i, size: Vector2i) -> Array: return [at.x, at.y, size.x, size.y]
	var screens := []
	for i in DisplayServer.get_screen_count():
		screens.append(rect.call(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)))
	var pads := []
	for pad in Input.get_connected_joypads():
		pads.append(Input.get_joy_name(pad))
	return {
		screens = screens, window = rect.call(DisplayServer.window_get_position(), DisplayServer.window_get_size()),
		window_screen = DisplayServer.window_get_current_screen(), window_mode = DisplayServer.window_get_mode(),
		focused = DisplayServer.window_is_focused(), pads = pads, live = board.live_score,
		board = rect.call(board.window.position, board.window.size) if is_instance_valid(board.window) else [],
		board_screen = board.window_screen_source.call(),
	}


## What the booth is doing, for checks from outside (tests, --qa).
func qa_state() -> Dictionary:
	var move: Vector2 = _current_input["move"]
	var s := {
		screen = String(BoothFlow.Screen.keys()[flow.screen]).to_lower(),
		menu = _menu != null, item = _menu.selected if _menu != null else -1,
		button = _button_down, move_x = move.x, move_y = move.y,
		name = flow.picker.name(), score = flow.last_score, cause = String(flow.last_cause),
		rank = flow.last_rank, today = scores.table.top(99, scores.today_start()).size(),
		run_cap = tuning.run_time_cap, music = booth.music, quacks = _quacks,
		fps = Engine.get_frames_per_second(), nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		objects = Performance.get_monitor(Performance.OBJECT_COUNT),
		# Which part of the screen is showing, and when it moves on by itself.
		phase = String(BoothFlow.AttractPhase.keys()[flow.attract_phase(scores.today_start())]).to_lower() \
			if flow.screen == BoothFlow.Screen.ATTRACT else "",
		screen_time = flow.screen_time, takes_press = flow.result_takes_press(),
		slot = flow.picker.slot, name_left = flow.name_seconds_left(),
		volume = booth.volume, shake = booth.shake, toggle_hold = booth.toggle_hold,
		reset_armed = _menu != null and _menu.reset_armed,
		sfx = _sound.played.slice(-8), sfx_n = _sound.played_count, music_on = _sound.music_playing(),
		eaten = _last_run.eaten.size() if _last_run != null else 0,
	}
	if is_instance_valid(arena) and arena.run != null:
		var run := arena.run
		s.merge({run_score = run.score, lives = run.lives, level = run.level(), elapsed = run.elapsed,
			x = run.duck_pos.x, y = run.duck_pos.y, charge = run.charge.fill(),
			# What a player sees, so a check from outside can play instead of walking blind.
			size = run.duck_size, radius = run.duck_radius(), bar = run.gauge.points, goal = run.gauge.goal(),
			grace = run.grace_left, bump = run.bump_left, charging = run.charge.is_charging(),
			drifters = run.drifters.map(_qa_drifter), popups = arena.qa_popups()})
	return s


static func _qa_drifter(d: DrifterState) -> Dictionary:
	# The id is text: it is too long a number for JSON.
	return {id = str(d.get_instance_id()), kind = String(DrifterState.Kind.keys()[d.kind]).to_lower(),
		look = String(DrifterState.Look.keys()[d.look]).to_lower(), x = d.pos.x, y = d.pos.y,
		vx = d.vel.x, vy = d.vel.y, r = d.radius, stun = d.stun_left, warn = d.warn_left, value = d.value}


## Hold Esc for two seconds to open the operator menu; while it is open the
## game is paused and input goes to the menu. Returns true while open.
func _operator_tick(delta: float, input: Dictionary) -> bool:
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE)
	var esc_pressed := esc and not _esc_was_down
	_esc_was_down = esc
	_esc_held = _esc_held + delta if esc else 0.0
	if _menu == null:
		if _esc_held >= OPERATOR_HOLD:
			open_operator_menu()
			_esc_held = -INF # do not reopen until Esc is released
		return false
	var move: Vector2 = input.get("move", Vector2.ZERO)
	var now := [roundi(move.x), roundi(move.y), bool(input.get("quack", false)), esc]
	_menu_idle = _menu_idle + delta if now == _menu_input else 0.0
	_menu_input = now
	_menu_unpressed = 0.0 if bool(input.get("quack", false)) else _menu_unpressed + delta
	if _menu_idle > OPERATOR_IDLE or _menu_unpressed > OPERATOR_IDLE_MAX:
		close_operator_menu()
		return true
	match _menu.tick(move, bool(input.get("quack", false))):
		&"changed":
			_sound.play(&"blip")
			_apply_booth()
			booth.save(booth_path)
		&"reset":
			_sound.play(&"build_failed")
			scores.reset()
		&"close":
			close_operator_menu()
	if esc_pressed:
		close_operator_menu()
		_esc_held = -INF # still held: do not open it again
	if is_instance_valid(_menu_view):
		_menu_view.queue_redraw()
	return true


func open_operator_menu() -> void:
	var screens := 1 if OS.has_feature("web") else DisplayServer.get_screen_count()
	_menu = OperatorMenu.new(booth, screens)
	_menu.ignore_held(_current_input["move"], _button_down)
	_menu_idle = 0.0
	_menu_unpressed = 0.0
	_menu_input = []
	if OS.has_feature("web"):
		_menu.hidden = [OperatorMenu.Item.SCREEN, OperatorMenu.Item.FULLSCREEN]
	_menu_view = OperatorMenuView.new()
	_menu_view.menu = _menu
	_menu_view.z_index = 20
	_menu_view.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_menu_view)
	get_tree().paused = true
	# Sound runs while paused (the menu blips), so the music is held by hand.
	_sound.hushed = true
	_talk_to_page()


func close_operator_menu() -> void:
	booth.save(booth_path)
	if is_instance_valid(_menu_view):
		_menu_view.queue_free()
	_menu = null
	_menu_view = null
	_talk_to_page()
	get_tree().paused = false
	_sound.hushed = false
	# The press that closed the menu must not reach the game as well.
	flow.swallow_press()
	_quack_blocked = true
	# A charge the menu interrupted would fire as a quack now: drop it, and
	# what the arena has not read yet with it.
	_current_input["quack"] = false
	_quack_unread = false
	if is_instance_valid(arena) and arena.run != null:
		arena.run.charge.cancel()


func is_operator_menu_open() -> bool:
	return _menu != null


## Puts the booth settings into effect.
func _apply_booth() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(bus, booth.volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(booth.volume, 0.001)))
	_sound.music_enabled = booth.music and not _no_music
	tuning.run_time_cap = booth.run_cap
	_hold.enabled = booth.toggle_hold
	if is_instance_valid(arena):
		arena.shake_enabled = booth.shake
	if is_instance_valid(_view) and _view is Attract:
		(_view as Attract).toggle_hold = booth.toggle_hold
	_apply_window()


## Monitor and full screen. Moving a full-screen window to another monitor
## is unreliable, so drop to a window, move it, then go full screen again.
func _apply_window() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var mode := BoothConfig.window_mode(booth.fullscreen, OS.has_feature("template"), false)
	var move := booth.screen < DisplayServer.get_screen_count() and DisplayServer.window_get_current_screen() != booth.screen
	if move:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(booth.screen)
	if mode >= 0 and DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func _on_run_finished(score: int, cause: StringName) -> void:
	if flow.screen == BoothFlow.Screen.ATTRACT:
		# The bot's run behind the title ended: start another one.
		_replace_arena()
		return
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
	_talk_to_page()
	# Music only while playing: an attract screen that plays music all day wears a booth down.
	_sound.music(next == BoothFlow.Screen.PLAY)
	match next:
		BoothFlow.Screen.ATTRACT:
			_last_run = null
			_replace_arena()
			var attract := Attract.new()
			attract.flow = flow
			attract.scores = scores
			attract.toggle_hold = booth.toggle_hold
			attract.run_source = func() -> Run: return arena.run if is_instance_valid(arena) else null
			_set_view(attract)
		BoothFlow.Screen.PLAY:
			_last_run = null
			_lives_lost.clear()
			_quacks = 0
			_quack_unread = false
			_sound.play(&"confirm")
			_replace_arena(true)
			arena.run.quacked.connect(func(_p: Vector2, _r: float, _k: int) -> void: _quacks += 1)
			arena.run.life_lost.connect(func(cause: StringName) -> void: _lives_lost.append(cause))
			# A squeak or a lost life ends the charge; a latched toggle-hold must let go
			# too, or the player's next tap would only unlatch it.
			arena.run.charge_lost.connect(func() -> void: _hold.reset(_button_down))
		BoothFlow.Screen.RESULT:
			_clear_arena()
			var logbook := ResultLogbook.new()
			if _last_run != null:
				logbook.eaten = _last_run.eaten.duplicate(true)
			logbook.score = flow.last_score
			logbook.cause = flow.last_cause
			if not _lives_lost.is_empty():
				logbook.last_loss = _lives_lost[-1]
			logbook.flow = flow
			_set_view(logbook)
		BoothFlow.Screen.NAME:
			_clear_arena()
			var name_entry := NameEntry.new()
			name_entry.picker = flow.picker
			name_entry.flow = flow
			name_entry.place = scores.table.place_of(flow.last_score, scores.today_start())
			_last_name = flow.picker.name() + str(flow.picker.slot)
			_set_view(name_entry)
		BoothFlow.Screen.BOARD:
			_clear_arena()
			var page := Leaderboard.new()
			page.table = scores.table
			page.today_start = scores.today_start()
			page.last_rank = flow.last_rank
			page.own_score = flow.last_score
			_set_view(page)


func _replace_arena(with_sound := false) -> void:
	_clear_arena()
	arena = load("res://scenes/game/arena.tscn").instantiate() as Arena
	if with_sound:
		arena.input_source = _read_arena_input
	else:
		var bot := _attract_bot
		var attract := arena
		arena.input_source = func() -> Dictionary: return bot.decide(attract.run)
	arena.shake_enabled = booth.shake
	if with_sound:
		arena.sound = _sound
	_arena_slot.add_child(arena)
	arena.start(tuning, take_seed if with_sound and take_seed >= 0 else randi())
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
	var out := _current_input.duplicate(true)
	if _quack_unread:
		out["quack"] = true
		_quack_unread = false
	return out


func _on_name_confirmed(name: String, score: int) -> void:
	_sound.play(&"confirm")
	flow.last_rank = scores.submit(name, score)


func _on_scores_changed() -> void:
	if is_instance_valid(_view):
		_view.queue_redraw()
	board.redraw()
