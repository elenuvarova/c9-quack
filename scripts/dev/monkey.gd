class_name Monkey
extends Node
## Monkey test: MonkeyBot plays booth cycles through the real Main, opens the
## operator menu at any moment and changes settings, while every step is held
## against rules that must never break. Seeded, so a failure replays:
## tools/soak.sh --monkey [seeds] [cycles], or one seed with
## godot --headless --path . res://scenes/dev/monkey.tscn -- --seed=N --cycles=M

const DT := 1.0 / 60.0
const MAX_DRIFTERS := 60
const MAX_POPUPS := 60
## Steps between "beat" lines; tools/soak.sh reads their silence as a freeze.
const BEAT := 6000
## Which screens may follow which.
const NEXT := {
	BoothFlow.Screen.ATTRACT: [BoothFlow.Screen.PLAY],
	BoothFlow.Screen.PLAY: [BoothFlow.Screen.RESULT, BoothFlow.Screen.ATTRACT],
	BoothFlow.Screen.RESULT: [BoothFlow.Screen.NAME, BoothFlow.Screen.BOARD],
	BoothFlow.Screen.NAME: [BoothFlow.Screen.BOARD],
	BoothFlow.Screen.BOARD: [BoothFlow.Screen.ATTRACT],
}

signal finished

var seed_value := 1
var cycles := 50
var quit_when_done := true
var file_prefix := ""

var main: Main
var bot: MonkeyBot
var steps := 0
var cycles_done := 0
var problem := ""
## What the run covered, for the report: screens seen, menus opened, top level.
var seen := {"menus": 0, "level": 0, "names": 0, "idle": 0, "hitches": 0}

var _screen := BoothFlow.Screen.ATTRACT
## Game seconds on this screen, menu time left out.
var _on_screen := 0.0
var _run: Run
var _score := 0
var _lives := 0
var _frame_dt := DT
var _nodes_first := 0
var _mix := RandomNumberGenerator.new()


func _ready() -> void:
	if get_tree().current_scene == self:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--seed="):
				seed_value = int(a.get_slice("=", 1))
			elif a.begins_with("--cycles="):
				cycles = maxi(int(a.get_slice("=", 1)), 1)
	if file_prefix == "":
		file_prefix = "user://monkey_%d" % seed_value
	process_mode = Node.PROCESS_MODE_ALWAYS # the operator menu pauses the tree
	seed(seed_value) # Main picks run seeds with randi()
	_mix.seed = seed_value
	bot = MonkeyBot.new(seed_value)
	_remove_files()
	main = load("res://scenes/main.tscn").instantiate() as Main
	main.scores_path = file_prefix + "_scores.json"
	main.session_log_path = file_prefix + "_sessions.csv"
	main.booth_path = file_prefix + "_booth.cfg"
	add_child(main)
	main.set_process(false)
	main.input_source = _bot_input
	main.flow.screen_changed.connect(_on_screen_changed)
	main.flow.name_confirmed.connect(func(_n: String, _s: int) -> void: seen["names"] += 1)
	print("START monkey seed=%d cycles=%d" % [seed_value, cycles])


func _process(_delta: float) -> void:
	if main == null:
		return
	# A few seconds of play, then one engine frame, so freed nodes go and
	# every screen is drawn at all sorts of moments.
	for i in _mix.randi_range(20, 400):
		_step()
		if problem != "" or cycles_done >= cycles:
			_finish()
			return


func _step() -> void:
	steps += 1
	if steps % BEAT == 0:
		print("beat seed=%d step=%d cycle=%d screen=%s mood=%s" % [seed_value, steps, cycles_done, BoothFlow.Screen.keys()[main.flow.screen], MonkeyBot.Mood.keys()[bot.mood]])
	_meddle()
	# Now and then the computer hitches, or wakes from sleep minutes later.
	_frame_dt = DT
	if bot.chance(0.0002):
		_frame_dt = [0.1, 0.5, 3.0, 600.0][bot.pick(4)]
		seen["hitches"] += 1
	var before := _screen
	var in_menu := main.is_operator_menu_open()
	main._process(_frame_dt)
	if main.is_operator_menu_open():
		_check(get_tree().paused, "the menu is open but the game runs")
		return
	_check(not get_tree().paused, "the game is paused with no menu open")
	if is_instance_valid(main.arena):
		main.arena.set_physics_process(false)
		main.arena._physics_process(DT)
	# The arena steps by physics frames, so a hitch does not advance a run.
	# The frame that closes the menu belongs to the menu: the screens stood still.
	if _screen == before and not in_menu:
		_on_screen += DT if _screen == BoothFlow.Screen.PLAY else _frame_dt
	_check_run()
	_check_screen_time()


## Opens the operator menu at random and leaves it by itself after a while.
func _meddle() -> void:
	if main.is_operator_menu_open():
		if bot.chance(0.004):
			main.close_operator_menu()
	elif bot.chance(0.0003):
		main.open_operator_menu()
		seen["menus"] += 1


func _bot_input() -> Dictionary:
	var run := main.arena.run if is_instance_valid(main.arena) and main.flow.screen == BoothFlow.Screen.PLAY else null
	return bot.decide(run, _frame_dt)


func _on_screen_changed(next: BoothFlow.Screen) -> void:
	_check(next in NEXT[_screen], "screen %s went to %s" % [BoothFlow.Screen.keys()[_screen], BoothFlow.Screen.keys()[next]])
	if _screen == BoothFlow.Screen.PLAY and next == BoothFlow.Screen.ATTRACT:
		seen["idle"] += 1
	_screen = next
	_on_screen = 0.0
	if next == BoothFlow.Screen.ATTRACT:
		cycles_done += 1
		_check_table()


func _check_run() -> void:
	var run: Run = main.arena.run if is_instance_valid(main.arena) else null
	if run == null:
		return
	if run != _run:
		_run = run
		_score = 0
		_lives = run.lives
	var f := run.tuning.field
	_check(run.duck_pos.is_finite() and f.has_point(run.duck_pos), "duck outside the field at %s" % run.duck_pos)
	_check(run.lives >= 0 and run.lives <= _lives, "lives went from %d to %d" % [_lives, run.lives])
	_check(run.score >= _score, "score fell from %d to %d" % [_score, run.score])
	_check(run.drifters.size() < MAX_DRIFTERS, "%d things on the field" % run.drifters.size())
	_check(run.elapsed <= run.tuning.run_time_cap + 1.0 or run.is_over, "a run went on to %.1f s with a cap of %.0f" % [run.elapsed, run.tuning.run_time_cap])
	_check(run.gauge.points >= 0 and run.gauge.points < run.gauge.goal(), "build bar at %d of %d" % [run.gauge.points, run.gauge.goal()])
	_check(main.arena.popup_boxes().size() < MAX_POPUPS, "%d words on screen" % main.arena.popup_boxes().size())
	_score = run.score
	_lives = run.lives
	seen["level"] = maxi(seen["level"], run.level())


func _check_screen_time() -> void:
	var t := main.tuning
	var longest := {
		BoothFlow.Screen.PLAY: 151.0 + t.run_time_cap, # hit-stops stretch it; the cap may change mid-run
		BoothFlow.Screen.RESULT: t.result_time,
		BoothFlow.Screen.NAME: t.name_time_max,
		BoothFlow.Screen.BOARD: t.board_time,
	}
	if longest.has(_screen):
		_check(_on_screen <= longest[_screen] + _frame_dt + 0.1, "%s stayed up %.1f s" % [BoothFlow.Screen.keys()[_screen], _on_screen])


func _check_table() -> void:
	var rows := main.scores.table.top(1000)
	_check(rows.size() <= ScoreTable.MAX_ENTRIES, "%d scores kept" % rows.size())
	for i in rows.size():
		_check(String(rows[i]["name"]).length() == 3 and int(rows[i]["score"]) > 0, "bad row %s" % rows[i])
		_check(i == 0 or int(rows[i - 1]["score"]) >= int(rows[i]["score"]), "the board is out of order at %d" % i)
	_check(BoothConfig.RUN_CAPS.has(main.tuning.run_time_cap), "run length %s" % main.tuning.run_time_cap)


func _check(ok: bool, what: String) -> void:
	if not ok and problem == "":
		problem = what


func _finish() -> void:
	var line := "seed=%d cycles=%d steps=%d menus=%d hitches=%d idle=%d names=%d top_level=%d" % [
		seed_value, cycles_done, steps, seen["menus"], seen["hitches"], seen["idle"], seen["names"], seen["level"]]
	print("RESULT clean %s" % line if problem == "" else "RESULT broken %s: %s" % [line, problem])
	main.close_operator_menu()
	main.queue_free()
	main = null
	_remove_files()
	finished.emit()
	if quit_when_done:
		await get_tree().process_frame
		get_tree().quit(0 if problem == "" else 1)


func _remove_files() -> void:
	for suffix in ["_scores.json", "_scores.json.tmp", "_scores.json.bak", "_sessions.csv", "_booth.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_prefix + suffix))
