extends Node2D
## Developer preview: cycles through the booth screens with sample data so
## they can be recorded in a headless browser. Not used by the game.
## Run with the scene path as an argument: res://scenes/dev/screens_preview.tscn

const SHOW_FOR := 4.0

var _views: Array[Callable] = []
var _index := -1
var _left := 0.0
var _view: Node2D
var _arena: Arena
var _bot := DuckBot.new()


func _ready() -> void:
	Controls.ensure()
	var table := ScoreTable.new()
	var now := int(Time.get_unix_time_from_system())
	for row in [["ELE", 31], ["BOB", 27], ["QAK", 24], ["JBR", 19], ["C9X", 17], ["ANN", 12], ["DUK", 9], ["ZED", 6], ["MOO", 4], ["CAT", 2]]:
		table.submit(row[0], row[1], now)
	var eaten: Array[Dictionary] = []
	for i in 26:
		eaten.append({"look": [DrifterState.Look.BEETLE, DrifterState.Look.SQUIGGLE, DrifterState.Look.NULL_TAG, DrifterState.Look.SEMICOLON][i % 4], "size": i % 3})
	_views = [
		func() -> Node2D:
			_start_arena()
			return Attract.new(),
		func() -> Node2D:
			# Attract in its leaderboard slot: 16 s into the 20 s cycle.
			_start_arena()
			var scores := Scores.new()
			scores.table = table
			var v := Attract.new()
			v.scores = scores
			v.flow = BoothFlow.new(Tuning.new(), table)
			v.flow.screen_time = 16.0
			return v,
		func() -> Node2D:
			var v := ResultLogbook.new()
			v.eaten = eaten
			v.score = 26
			v.cause = &"workday_over"
			return v,
		func() -> Node2D:
			var v := NameEntry.new()
			v.picker = NamePicker.new()
			v.picker.slot = 1
			return v,
		func() -> Node2D:
			var v := Leaderboard.new()
			v.table = table
			v.last_rank = 3
			return v,
		func() -> Node2D:
			# The second-monitor board while someone is playing.
			var v := Leaderboard.new()
			v.table = table
			v.footer = Leaderboard.Footer.LIVE
			v.live_score = 14
			return v,
		func() -> Node2D:
			var v := OperatorMenuView.new()
			v.menu = OperatorMenu.new(BoothConfig.new(), 2)
			v.menu.selected = OperatorMenu.Item.RUN_CAP
			return v,
	]
	_next()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_next()
	if is_instance_valid(_view):
		_view.queue_redraw()


func _next() -> void:
	_index = (_index + 1) % _views.size()
	_left = SHOW_FOR
	if is_instance_valid(_view):
		_view.queue_free()
	if is_instance_valid(_arena) and _index > 1:
		_arena.queue_free()
	_view = _views[_index].call()
	_view.z_index = 10
	add_child(_view)


func _start_arena() -> void:
	if is_instance_valid(_arena):
		return
	_arena = load("res://scenes/game/arena.tscn").instantiate() as Arena
	_arena.input_source = func() -> Dictionary: return _bot.decide(_arena.run)
	add_child(_arena)
	_arena.start(Tuning.new(), 7)
