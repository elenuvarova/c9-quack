extends SceneTree
## Films many real runs at once for the video: a 6 × 6 wall of arenas, each its own seed at its own
## time of day, all stepped together. Every tile is 640×360, so the wall is a 3840×2160 frame and
## one tile blown up six times has the pixels of a full-screen game.
##
## Usage: godot --path . --fixed-fps 60 --disable-vsync -s res://tools/film_wall.gd -- <dir> <frames> <seed:frame> ...
##   The first seed:frame goes into the tile the camera starts on; the rest are filled with seeds from 1 up.

const SIDE := 6
const TILE := Vector2i(640, 360)
const START_TILE := 14

var _dir := ""
var _frames := 0
var _arenas: Array[Arena] = []
var _wall: SubViewport
var _frame := -2
var _jobs: Array[int] = []


func _process(_delta: float) -> bool:
	if _wall == null:
		_start()
		return false
	if _frame >= _frames:
		return false
	if _frame >= 0:
		for arena in _arenas:
			arena._physics_process(1.0 / 60.0)
			if arena.run.is_over:
				_again(arena)
	RenderingServer.force_draw(false)
	if _frame >= 0:
		var image := _wall.get_texture().get_image()
		var path := _dir.path_join("f%08d.png" % _frame)
		_jobs.append(WorkerThreadPool.add_task(func() -> void: image.save_png(path)))
		# A bounded queue: a 4K frame is 32 MB.
		if _jobs.size() >= 8:
			WorkerThreadPool.wait_for_task_completion(_jobs.pop_front())
	_frame += 1
	if _frame == _frames:
		for job in _jobs:
			WorkerThreadPool.wait_for_task_completion(job)
		quit()
	return false


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	_frames = int(args[1])
	DirAccess.make_dir_recursive_absolute(_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	_wall = SubViewport.new()
	_wall.size = TILE * SIDE
	_wall.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_wall.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_wall)
	var tuning: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	for i in SIDE * SIDE:
		var seed_ := i + 1
		var skip := 700 + (i * 1571) % 4300
		if i == START_TILE:
			var first := args[2].split(":")
			seed_ = int(first[0])
			skip = int(first[1])
		var holder := SubViewportContainer.new()
		holder.position = Vector2(i % SIDE, i / SIDE) * Vector2(TILE)
		holder.size = Vector2(TILE)
		_wall.add_child(holder)
		var view := SubViewport.new()
		view.size = TILE
		view.size_2d_override = Vector2i(320, 180)
		view.size_2d_override_stretch = true
		view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		holder.add_child(view)
		var arena: Arena = (load("res://scenes/game/arena.tscn") as PackedScene).instantiate()
		view.add_child(arena)
		arena.set_physics_process(false)
		arena.set_meta("tuning", tuning)
		_play(arena, seed_, skip)
		_arenas.append(arena)


func _play(arena: Arena, seed_: int, skip: int) -> void:
	arena.start(arena.get_meta("tuning"), seed_)
	arena.set_meta("seed", seed_)
	var bot := HeroBot.new()
	arena.input_source = func() -> Dictionary: return bot.decide(arena.run)
	for i in skip:
		if arena.run.is_over:
			_again(arena)
			return
		arena._physics_process(1.0 / 60.0)


func _again(arena: Arena) -> void:
	_play(arena, int(arena.get_meta("seed")) + 100, 0)
