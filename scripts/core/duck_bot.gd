class_name DuckBot
extends RefCounted
## A calm player for the attract screen, demo recordings and the soak test.
## It walks towards bugs, quacks only when one flies close, walks over
## knocked bugs to eat them and steps away from cursors and features.
## Without a run (menus) it taps the button about once a second.

## Quack when an airborne bug is this close (px), a little inside a tap.
const QUACK_REACH := 18.0
## Seconds between quacks, so it never mashes the button.
const QUACK_REST := 2.5
## Hazards closer than this (px) push the duck away.
const HAZARD_REACH := 30.0
## Menus: one tap per this many seconds, held for TAP_HOLD.
const MENU_TAP := 1.0
const TAP_HOLD := 0.1

var _rest := 0.0
var _clock := 0.0
var _wander := Vector2.RIGHT


func decide(run: Run, dt := 1.0 / 60.0) -> Dictionary:
	_clock += dt
	if run == null or run.is_over:
		return {"move": Vector2.ZERO, "quack": fmod(_clock, MENU_TAP) < TAP_HOLD}
	_rest = maxf(_rest - dt, 0.0)
	var quack := false
	if _rest <= 0.0 and not run.charge.is_charging() and _bug_close(run):
		quack = true
		_rest = QUACK_REST
	return {"move": _move(run), "quack": quack}


func _bug_close(run: Run) -> bool:
	for d: DrifterState in run.drifters:
		if d.kind == DrifterState.Kind.BUG and d.is_airborne() and run.duck_pos.distance_to(d.pos) <= QUACK_REACH + d.radius:
			return true
	return false


func _move(run: Run) -> Vector2:
	var target := _target(run)
	var pull := Vector2.ZERO
	if target != null:
		pull = (target.pos - run.duck_pos).normalized()
	else:
		# Nothing to chase: drift in slow loops so the run never goes idle.
		_wander = _wander.rotated(0.6 * (1.0 / 60.0))
		pull = (_wander * 0.6 + (run.tuning.field.get_center() - run.duck_pos) / 160.0).normalized()
	var push := Vector2.ZERO
	for d: DrifterState in run.drifters:
		if _is_hazard(d):
			var away := run.duck_pos - d.pos
			var dist := away.length()
			if dist < HAZARD_REACH + d.radius:
				push += away.normalized() * (HAZARD_REACH + d.radius - dist) / HAZARD_REACH * 3.0
	var move := pull + push
	return move.normalized() if move.length() > 0.05 else Vector2.ZERO


## Knocked bugs first (they are food now), else the nearest flying bug.
func _target(run: Run) -> DrifterState:
	var best: DrifterState = null
	var best_score := INF
	for d: DrifterState in run.drifters:
		if d.kind != DrifterState.Kind.BUG or not run.tuning.field.has_point(d.pos):
			continue
		var score := run.duck_pos.distance_to(d.pos) * (0.5 if d.is_knocked_down() else 1.0)
		if score < best_score:
			best_score = score
			best = d
	return best


func _is_hazard(d: DrifterState) -> bool:
	match d.kind:
		DrifterState.Kind.CURSOR:
			return d.warn_left <= 0.0
		DrifterState.Kind.FEATURE:
			return d.is_knocked_down()
		DrifterState.Kind.NOTIFICATION:
			return true
	return false
