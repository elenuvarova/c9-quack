class_name HeroBot
extends DuckBot
## A showier player for the attract demo and video takes. DuckBot only taps, so its footage never
## shows a charged quack; HeroBot stands still and charges when several bugs
## are on their way, and lets go when the wave would catch the most of them.
## It plays the same rules through the same Run, so its takes are real runs.

## Start charging when this many airborne bugs are within this share of the
## full quack radius.
const CROWD := 2
const CROWD_REACH := 0.9
## Let go once the wave would knock this many bugs down.
const ENOUGH := 3
## Never hold past this charge, so the quack never fizzles into a squeak.
const MAX_FILL := 0.97

var _tap_release := false


func decide(run: Run, dt := 1.0 / 60.0) -> Dictionary:
	if run == null or run.is_over:
		return super.decide(run, dt)
	_clock += dt
	if _tap_release:
		_tap_release = false
		return {"move": Vector2.ZERO, "quack": false}
	var t := run.tuning
	if run.charge.is_charging():
		var radius := lerpf(t.quack_radius_min, t.quack_radius_max, run.charge.fill())
		var caught := _airborne_bugs_within(run, radius)
		var let_go := caught >= ENOUGH or run.charge.fill() >= MAX_FILL
		return {"move": Vector2.ZERO, "quack": not let_go}
	_rest = maxf(_rest - dt, 0.0)
	if _rest <= 0.0 and run.bump_left <= 0.0:
		if _airborne_bugs_within(run, t.quack_radius_max * CROWD_REACH) >= CROWD:
			_rest = QUACK_REST
			return {"move": Vector2.ZERO, "quack": true}
		if _bug_close(run):
			_rest = QUACK_REST
			_tap_release = true
			return {"move": _move(run), "quack": true}
	return {"move": _move(run), "quack": false}


func _airborne_bugs_within(run: Run, radius: float) -> int:
	var n := 0
	for d: DrifterState in run.drifters:
		if d.kind == DrifterState.Kind.BUG and d.is_airborne() and run.tuning.field.has_point(d.pos) \
				and run.duck_pos.distance_to(d.pos) <= radius + d.radius:
			n += 1
	return n
