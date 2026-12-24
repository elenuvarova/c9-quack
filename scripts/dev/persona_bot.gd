class_name PersonaBot
extends RefCounted
## A visitor with human limits, for tools/persona_stats.gd. DuckBot sees and
## acts within one frame, so its numbers say little about people. This one sees
## the screen `react` seconds late, changes its mind every `think` seconds,
## walks in the eight directions a keyboard has, overlooks some hazards, and
## learns what hurts by being hurt. The same manners play the real build in
## tools/web_player.cjs, which checks these numbers against the browser.
## The limits are guesses at people, not measurements of them.

## react, think: seconds. lead: aiming ahead of a moving bug (0 chases where it
## was). fear: px at which a known hazard pushes away. notice: share of hazards
## noticed. knows: hazards known from the start. treats: hazards that look like
## food until they hurt. reach: how far it goes for a bug (0 = anywhere).
## quack: never, tap, charge, mash.
const MANNERS := {
	&"novice": {react = 0.38, think = 0.42, lead = 0.0, fear = 22.0, notice = 0.8, knows = [], treats = [DrifterState.Kind.FEATURE], reach = 0.0, quack = &"never"},
	&"casual": {react = 0.26, think = 0.28, lead = 0.4, fear = 26.0, notice = 0.85, knows = [DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION], treats = [], reach = 0.0, quack = &"tap"},
	&"skilled": {react = 0.17, think = 0.14, lead = 0.9, fear = 30.0, notice = 1.0, knows = [DrifterState.Kind.FEATURE, DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION], treats = [], reach = 0.0, quack = &"charge"},
	&"cautious": {react = 0.42, think = 0.52, lead = 0.0, fear = 42.0, notice = 0.95, knows = [DrifterState.Kind.FEATURE, DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION], treats = [], reach = 95.0, quack = &"never"},
	&"masher": {random = true, react = 0.3, think = 0.55, lead = 0.0, fear = 0.0, notice = 0.0, knows = [], treats = [], reach = 0.0, quack = &"mash"},
	## Never learns: walks into everything that moves.
	&"glutton": {react = 0.2, think = 0.2, lead = 0.5, fear = 0.0, notice = 0.0, knows = [], treats = [DrifterState.Kind.FEATURE, DrifterState.Kind.CURSOR, DrifterState.Kind.NOTIFICATION], reach = 0.0, quack = &"never", stubborn = true},
	## Two ways to hold the booth without playing.
	&"corner_masher": {corner = true, react = 0.3, think = 0.5, lead = 0.0, fear = 0.0, notice = 0.0, knows = [], treats = [], reach = 0.0, quack = &"mash"},
	&"centre_masher": {still = true, react = 0.3, think = 0.5, lead = 0.0, fear = 0.0, notice = 0.0, knows = [], treats = [], reach = 0.0, quack = &"mash"},
}
const TAP := 0.09
const TAP_REST := 2.5
const CHARGE_REST := 2.2
const TAP_REACH := 18.0
## Charge when this many bugs are within this share of the full wave.
const CROWD := 2
const CROWD_REACH := 0.9
const ENOUGH := 3
const FULL_ENOUGH := 0.95
## Lets go of a charge when a hazard is this close.
const DANGER := 14.0

var manner: Dictionary
## Hazards it has learnt to avoid: DrifterState.Kind → true.
var known := {}

var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _think_at := 0.0
var _mind := Vector2.ZERO
var _tap_until := -1.0
var _rest_until := 0.0
var _was_charging := false
## When each thing on screen was first there, and whether it is overlooked.
var _since := {}
var _overlooked := {}


func _init(name: StringName, seed_value: int, changes := {}) -> void:
	manner = (MANNERS[name] as Dictionary).duplicate(true)
	manner.merge(changes, true)
	_rng.seed = seed_value
	for kind: int in manner["knows"]:
		known[kind] = true


## Hooks up what teaches it: being hurt or pushed.
func watch(run: Run) -> void:
	run.feature_eaten.connect(func(_d: DrifterState) -> void: known[DrifterState.Kind.FEATURE] = true)
	run.life_lost.connect(func(cause: StringName) -> void:
		if cause == &"cursor":
			known[DrifterState.Kind.CURSOR] = true)
	run.bounced.connect(func() -> void: known[DrifterState.Kind.NOTIFICATION] = true)


func decide(run: Run, dt := 1.0 / 60.0) -> Dictionary:
	_clock += dt
	var here := {}
	for d in run.drifters:
		var id := d.get_instance_id()
		here[id] = true
		if not _since.has(id):
			_since[id] = _clock
			_overlooked[id] = _rng.randf() > float(manner["notice"])
	for id: int in _since.keys():
		if not here.has(id):
			_since.erase(id)
			_overlooked.erase(id)
	if _clock >= _think_at:
		_think_at = _clock + float(manner["think"]) * _rng.randf_range(0.7, 1.3)
		_mind = _walk(run)
	return {"move": _mind, "quack": _button(run)}


func _walk(run: Run) -> Vector2:
	if manner.get("still", false):
		return Vector2.ZERO
	if manner.get("corner", false):
		return Vector2(-1, -1)
	if manner.get("random", false):
		return Vector2(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1))
	var lead: float = manner["lead"]
	var reach: float = manner["reach"]
	var pull := Vector2.ZERO
	var best := INF
	for d in run.drifters:
		if not _seen(d) or not _is_food(d):
			continue
		var lying := d.stun_left > 0.0
		var at := _where(d)
		if not lying and lead > 0.0:
			at += d.vel * (lead * float(manner["react"]) + run.duck_pos.distance_to(d.pos) / 90.0 * lead)
		if not run.tuning.field.grow(-4.0).has_point(at):
			continue
		var far := run.duck_pos.distance_to(at) * (0.5 if lying else 1.0)
		if reach > 0.0 and far > reach:
			continue
		if far < best:
			best = far
			pull = at - run.duck_pos
	pull = pull.normalized()
	var push := Vector2.ZERO
	var fear: float = manner["fear"]
	for d in run.drifters:
		if fear <= 0.0 or not known.has(d.kind) or d.warn_left > 0.0 or not _seen(d) or _overlooked[d.get_instance_id()]:
			continue
		var away := run.duck_pos - _where(d)
		var far := away.length()
		var limit := fear + d.radius + run.duck_radius()
		if far < limit and far > 0.0:
			push += away / far * (limit - far) / fear * 3.0
	return eight(pull + push)


## The nearest of the eight directions a keyboard can walk.
static func eight(v: Vector2) -> Vector2:
	if v.length() <= 0.05:
		return Vector2.ZERO
	var a := snappedf(v.angle(), PI / 4.0)
	return Vector2(roundf(cos(a)), roundf(sin(a)))


func _button(run: Run) -> bool:
	match manner["quack"]:
		&"mash":
			return fmod(_clock, 0.14) < 0.07
		&"tap":
			if _clock < _tap_until:
				return true
			if _clock > _rest_until and _bugs_within(run, TAP_REACH) > 0:
				_tap_until = _clock + TAP
				_rest_until = _clock + TAP_REST
				return true
		&"charge":
			if run.charge.is_charging():
				var t := run.tuning
				var fill := run.charge.fill()
				var radius := lerpf(t.quack_radius_min, t.quack_radius_max, fill)
				if _bugs_within(run, radius) >= ENOUGH or fill >= FULL_ENOUGH or _danger(run):
					_rest_until = _clock + CHARGE_REST
					return false
				return true
			if _clock > _rest_until and run.bump_left <= 0.0:
				return _bugs_within(run, run.tuning.quack_radius_max * CROWD_REACH) >= CROWD
	return false


func _danger(run: Run) -> bool:
	for d in run.drifters:
		if known.has(d.kind) and d.kind != DrifterState.Kind.NOTIFICATION and d.kind != DrifterState.Kind.BUG \
				and d.warn_left <= 0.0 and run.duck_pos.distance_to(d.pos) < run.duck_radius() + d.radius + DANGER:
			return true
	return false


func _bugs_within(run: Run, radius: float) -> int:
	var n := 0
	for d in run.drifters:
		if d.kind == DrifterState.Kind.BUG and d.is_airborne() and _seen(d) and run.tuning.field.has_point(d.pos) \
				and run.duck_pos.distance_to(d.pos) <= radius + d.radius:
			n += 1
	return n


func _is_food(d: DrifterState) -> bool:
	if d.kind == DrifterState.Kind.BUG:
		return true
	return d.kind in manner["treats"] and (manner.get("stubborn", false) or not known.has(d.kind))


## On screen long enough to have been taken in.
func _seen(d: DrifterState) -> bool:
	return _clock - float(_since.get(d.get_instance_id(), _clock)) >= float(manner["react"])


## Where it was `react` seconds ago. Things fly straight, so that is exact,
## except for a bug that fell or woke in between.
func _where(d: DrifterState) -> Vector2:
	return d.pos if d.stun_left > 0.0 or d.warn_left > 0.0 else d.pos - d.vel * float(manner["react"])
