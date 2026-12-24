extends SceneTree
## Finds video takes without opening a window: HeroBot plays many seeded runs
## through the real Arena (same code path as the game, hit-stop included) and
## every notable moment is printed with the physics frame it happened on.
## Record one afterwards with tools/record_take.sh <seed> <first frame> <frames>.
##
## Usage: godot --headless --path . -s res://tools/find_takes.gd -- [seeds=200] [first=1]
## Output: one line per event, `seed frame event detail`, then a summary per seed.
## In the last seconds of a day every change of the score is an event too, so a
## booth take can be chosen by when it passes another run (tools/pick_takes.py).

const DT := 1.0 / 60.0
const SCORE_FROM := 60 * 80

var run_aborted := false
var _done := false


## Nodes added in _initialize do not get _ready yet, so the work runs on the first frame.
func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	_run_all()
	return true


func _run_all() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 200
	var first := int(args[1]) if args.size() > 1 else 1
	var tuning: Tuning = (load("res://data/tuning.tres") as Tuning).duplicate(true)
	print("seed\tframe\tevent\tdetail")
	var summary: Array[String] = []
	for s in range(first, first + count):
		summary.append(_play(s, tuning))
		if run_aborted:
			quit(1)
			return
	print("\nseed\tscore\tlevel\tframes\tcause\tcombos\tfeatures\tpops\tbig_quacks")
	for line in summary:
		print(line)
	quit()


func _play(seed_value: int, tuning: Tuning) -> String:
	var arena: Arena = load("res://scenes/game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.start(tuning, seed_value)
	var bot := HeroBot.new()
	arena.input_source = func() -> Dictionary: return bot.decide(arena.run)
	var run := arena.run
	if run == null:
		run_aborted = true
		push_error("arena did not start")
		return ""
	var frame := [0]
	var stats := {"combos": 0, "features": 0, "pops": 0, "big": 0, "cause": ""}
	var log := func(event: String, detail: String) -> void:
		print("%d\t%d\t%s\t%s" % [seed_value, frame[0], event, detail])
	run.combo.connect(func(n: int) -> void:
		stats["combos"] += 1
		log.call("combo", str(n)))
	run.feature_eaten.connect(func(_d: DrifterState) -> void:
		stats["features"] += 1
		log.call("feature", ""))
	run.life_lost.connect(func(cause: StringName) -> void:
		if cause == &"cursor":
			stats["pops"] += 1
		log.call("life_lost", cause))
	run.level_up.connect(func(level: int) -> void: log.call("level_up", str(level)))
	run.bounced.connect(func() -> void: log.call("bounced", ""))
	run.quacked.connect(func(_p: Vector2, radius: float, knocked: int) -> void:
		if radius >= tuning.quack_radius_max * 0.75:
			stats["big"] += 1
			log.call("big_quack", "r=%d knocked=%d" % [roundi(radius), knocked]))
	run.finished.connect(func(score: int, cause: StringName) -> void:
		stats["cause"] = cause
		log.call("finished", "%s score=%d" % [cause, score]))
	var seen := -1
	while not run.is_over and frame[0] < 60 * 200:
		arena._physics_process(DT)
		if frame[0] >= SCORE_FROM and run.score != seen:
			seen = run.score
			log.call("score", str(seen))
		frame[0] += 1
	var line := "%d\t%d\t%d\t%d\t%s\t%d\t%d\t%d\t%d" % [seed_value, run.score, run.level(), frame[0], stats["cause"], stats["combos"], stats["features"], stats["pops"], stats["big"]]
	arena.free()
	return line
