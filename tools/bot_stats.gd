extends SceneTree
## How long runs last and what they score, for five ways of playing. Numbers for
## tuning; it changes nothing. Seeded, so the same command prints the same table.
## Usage: godot --headless --path . -s tools/bot_stats.gd -- [runs per cell, default 150] [style ...]
## The styles are independent, so several can run at once.

const DT := 1.0 / 60.0
const STYLES := ["duck_bot", "hero_bot", "mash_corner", "mash_centre", "never_quack"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 150
	print("| player | cap s | median s | p10-p90 s | median score | p90 score | median level | ends: lives / clock / idle |")
	print("|---|---|---|---|---|---|---|---|")
	for style: String in (Array(args.slice(1)) if args.size() > 1 else STYLES):
		for cap: float in BoothConfig.RUN_CAPS:
			_cell(style, cap, runs)
	quit()


func _cell(style: String, cap: float, runs: int) -> void:
	var lengths: Array[float] = []
	var scores: Array[int] = []
	var levels: Array[int] = []
	var ends := {&"no_lives": 0, &"workday_over": 0, &"idle": 0}
	for seed_value in runs:
		var tuning: Tuning = load("res://data/tuning.tres").duplicate(true)
		tuning.run_time_cap = cap
		var run := Run.new(tuning, seed_value + 1)
		run.finished.connect(func(_s: int, cause: StringName) -> void: ends[cause] = ends.get(cause, 0) + 1)
		var duck := DuckBot.new()
		var hero := HeroBot.new()
		var t := 0.0
		while not run.is_over:
			t += DT
			var tap := fmod(t, 0.3) < 0.1
			var input := {"move": Vector2.ZERO, "quack": tap}
			match style:
				"duck_bot": input = duck.decide(run)
				"hero_bot": input = hero.decide(run)
				"mash_corner": input["move"] = Vector2(-1, -1)
				"never_quack": input = {"move": duck.decide(run)["move"], "quack": false}
			run.step(DT, input["move"], input["quack"])
		lengths.append(run.elapsed)
		scores.append(run.score)
		levels.append(run.level())
	lengths.sort()
	scores.sort()
	levels.sort()
	print("| %s | %d | %.0f | %.0f-%.0f | %d | %d | %d | %d / %d / %d |" % [style, cap, lengths[runs / 2], lengths[runs / 10], lengths[runs * 9 / 10],
		scores[runs / 2], scores[runs * 9 / 10], levels[runs / 2], ends[&"no_lives"], ends[&"workday_over"], ends[&"idle"]])
