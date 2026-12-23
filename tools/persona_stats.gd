extends SceneTree
## How runs go for visitors with human limits (scripts/dev/persona_bot.gd): who
## loses, who sees everything, whether quacking pays, how close the scores are.
## Numbers for tuning; it changes nothing. Seeded: the same command prints the same.
## Usage: godot --headless --path . -s tools/persona_stats.gd -- [--runs=300] [--cap=90]
##          [--set=<Tuning field>=<number> ...] [--csv=<file>] [manner ...]
## A manner may carry a change to compare with, e.g. skilled:quack=never.

const DT := 1.0 / 60.0
## Nothing eaten for this long counts as dull.
const DULL_AFTER := 4.0
## A known or unknown hazard this close to the duck's core is a squeeze (px).
const CLOSE := 25.0
## Players on one board, for how often the scores tie.
const BOARD := 10


func _init() -> void:
	var runs := 300
	var cap := 90.0
	var changes := {}
	var csv := ""
	var manners: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		elif arg.begins_with("--cap="):
			cap = float(arg.trim_prefix("--cap="))
		elif arg.begins_with("--set="):
			var pair := arg.trim_prefix("--set=").split("=")
			changes[pair[0]] = float(pair[1])
		elif arg.begins_with("--csv="):
			csv = arg.trim_prefix("--csv=")
		else:
			manners.append(arg)
	if manners.is_empty():
		for name: StringName in PersonaBot.MANNERS:
			manners.append(String(name))
	print("runs per row %d, cap %.0f s%s" % [runs, cap, "" if changes.is_empty() else ", with %s" % changes])
	print("| manner | seconds p50 (p10-p90) | score p50 (p10-p90) | level p50 | lives lost | ends: lives / clock / idle % | reach L2 / L3 / L4 / L5 % | L4 at s | butterflies, cursors, pushes | quacks, combos, bonus % | dull s | squeezed % | ties on a board of 10 % |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var out: FileAccess = FileAccess.open(csv, FileAccess.WRITE) if csv != "" else null
	if out != null:
		out.store_line("manner,seed,seconds,score,level,lives_lost,cause,l2,l3,l4,l5,butterflies,cursors,pushes,quacks,combos,bonus,dull,squeezed,on_screen")
	for name in manners:
		_row(name, runs, cap, changes, out)
	quit()


func _row(name: String, runs: int, cap: float, changes: Dictionary, out: FileAccess) -> void:
	var rows: Array[Dictionary] = []
	for i in runs:
		var r := _play(name, i + 1, cap, changes)
		rows.append(r)
		if out != null:
			out.store_line(",".join([name, i + 1, "%.1f" % r.seconds, r.score, r.level, r.lost, r.cause, "%.1f" % r.at[2], "%.1f" % r.at[3], "%.1f" % r.at[4], "%.1f" % r.at[5],
				r.butterflies, r.cursors, r.pushes, r.quacks, r.combos, r.bonus, "%.1f" % r.dull, "%.3f" % r.squeezed, "%.1f" % r.on_screen].map(func(v: Variant) -> String: return str(v))))
	var reach := func(level: int) -> int:
		return roundi(100.0 * rows.filter(func(r: Dictionary) -> bool: return r.level >= level).size() / runs)
	var ends := func(cause: StringName) -> int:
		return roundi(100.0 * rows.filter(func(r: Dictionary) -> bool: return r.cause == cause).size() / runs)
	var l4: Array = rows.filter(func(r: Dictionary) -> bool: return r.level >= 4).map(func(r: Dictionary) -> float: return r.at[4])
	l4.sort()
	print("| %s | %.0f (%.0f-%.0f) | %.0f (%.0f-%.0f) | %.0f | %.1f | %d / %d / %d | %d / %d / %d / %d | %s | %.1f, %.1f, %.1f | %.0f, %.1f, %.0f | %.0f | %.0f | %.0f |" % [name,
		_at(rows, "seconds", 0.5), _at(rows, "seconds", 0.1), _at(rows, "seconds", 0.9),
		_at(rows, "score", 0.5), _at(rows, "score", 0.1), _at(rows, "score", 0.9), _at(rows, "level", 0.5), _mean(rows, "lost"),
		ends.call(&"no_lives"), ends.call(&"workday_over"), ends.call(&"idle"),
		reach.call(2), reach.call(3), reach.call(4), reach.call(5), "%.0f" % l4[l4.size() / 2] if not l4.is_empty() else "-",
		_mean(rows, "butterflies"), _mean(rows, "cursors"), _mean(rows, "pushes"),
		_mean(rows, "quacks"), _mean(rows, "combos"), 100.0 * _mean(rows, "bonus") / maxf(_mean(rows, "score"), 1.0),
		_mean(rows, "dull"), 100.0 * _mean(rows, "squeezed"), _ties(rows)])


func _play(name: String, seed_value: int, cap: float, changes: Dictionary) -> Dictionary:
	var tuning: Tuning = load("res://data/tuning.tres").duplicate(true)
	tuning.run_time_cap = cap
	for field: String in changes:
		assert(field in tuning, "no such Tuning field: " + field)
		tuning.set(field, int(changes[field]) if typeof(tuning.get(field)) == TYPE_INT else changes[field])
	var parts := name.split(":")
	var twist := {}
	for change in parts.slice(1):
		var pair := change.split("=")
		twist[pair[0]] = StringName(pair[1]) if pair[0] == "quack" else (float(pair[1]) as Variant)
	var run := Run.new(tuning, seed_value)
	var bot := PersonaBot.new(StringName(parts[0]), seed_value, twist)
	bot.watch(run)
	var r := {seconds = 0.0, score = 0, level = 1, lost = 0, cause = &"", at = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		butterflies = 0, cursors = 0, pushes = 0, quacks = 0, combos = 0, bonus = 0, dull = 0.0, squeezed = 0.0, on_screen = 0.0}
	var last_meal := [0.0]
	run.finished.connect(func(_s: int, cause: StringName) -> void: r.cause = cause)
	run.level_up.connect(func(level: int) -> void:
		if level < 6:
			r.at[level] = run.elapsed)
	run.feature_eaten.connect(func(_d: DrifterState) -> void: r.butterflies += 1)
	run.life_lost.connect(func(cause: StringName) -> void:
		r.lost += 1
		if cause == &"cursor":
			r.cursors += 1)
	run.bounced.connect(func() -> void: r.pushes += 1)
	run.quacked.connect(func(_p: Vector2, _radius: float, _k: int) -> void: r.quacks += 1)
	run.combo.connect(func(n: int) -> void:
		r.combos += 1
		r.bonus += n)
	run.bug_eaten.connect(func(_d: DrifterState) -> void:
		r.dull += maxf(run.elapsed - last_meal[0] - DULL_AFTER, 0.0)
		last_meal[0] = run.elapsed)
	var steps := 0
	while not run.is_over:
		var input := bot.decide(run, DT)
		run.step(DT, input["move"], input["quack"])
		steps += 1
		r.on_screen += run.drifters.size()
		for d in run.drifters:
			if d.kind != DrifterState.Kind.BUG and d.warn_left <= 0.0 and run.duck_pos.distance_to(d.pos) < run.duck_hurt_radius() + d.radius + CLOSE:
				r.squeezed += 1.0
				break
	r.dull += maxf(run.elapsed - last_meal[0] - DULL_AFTER, 0.0)
	r.seconds = run.elapsed
	r.score = run.score
	r.level = run.level()
	r.squeezed /= steps
	r.on_screen /= steps
	return r


func _at(rows: Array[Dictionary], key: String, share: float) -> float:
	var values := rows.map(func(r: Dictionary) -> float: return float(r[key]))
	values.sort()
	return values[mini(int(values.size() * share), values.size() - 1)]


func _mean(rows: Array[Dictionary], key: String) -> float:
	var sum := 0.0
	for r in rows:
		sum += float(r[key])
	return sum / rows.size()


## Share of players whose score equals another's among the ten who played around them.
func _ties(rows: Array[Dictionary]) -> float:
	var tied := 0
	var players := 0
	for from in range(0, rows.size() - BOARD + 1, BOARD):
		var scores := rows.slice(from, from + BOARD).map(func(r: Dictionary) -> int: return r.score)
		for s: int in scores:
			players += 1
			if scores.count(s) > 1:
				tied += 1
	return 100.0 * tied / maxi(players, 1)
