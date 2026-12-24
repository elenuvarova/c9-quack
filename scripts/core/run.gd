class_name Run
extends RefCounted
## One whole run of Quack with no nodes: the scene feeds input to step() and
## draws what it finds here. Tests, the attract-mode bot and the soak test
## drive the same class.

signal quacked(pos: Vector2, radius: float, knocked: int)
signal bug_eaten(drifter: DrifterState)
signal feature_eaten(drifter: DrifterState)
signal combo(count: int)
signal level_up(level: int)
signal bounced
## The charge ended without the button being let go: it fizzled into a squeak
## or the duck lost a life. Toggle-hold mode lets go of its latch on this.
signal charge_lost
signal life_lost(cause: StringName)
signal finished(score: int, cause: StringName)

## Drawn duck height over width (57 / 46 sprite pixels), for the field edges.
const DUCK_TALL := 1.25
## Seconds after growing in which hazards still have to reach the smaller core,
## so that growing next to one is not what hurts.
const GROWTH_EASE := 0.3

var tuning: Tuning
var gauge: BuildGauge
var charge: QuackCharge
var drifters: Array[DrifterState] = []
var eaten: Array[Dictionary] = []
## False in tests that place every drifter by hand.
var spawning := true

var duck_pos := Vector2.ZERO
## 0..3, grows on level up.
var duck_size := 0
var lives := 0
var score := 0
var elapsed := 0.0
var is_over := false
## Seconds of safety left after losing a life.
var grace_left := 0.0
## Seconds left being pushed by a notification.
var bump_left := 0.0

var _grown_left := 0.0
var _bump_vel := Vector2.ZERO
var _was_held := false
## A press that came while a notification was pushing the duck (or was held
## when the push knocked the charge out). It starts charging once the push
## ends, if the button is still down, so the press is never silently lost.
var _press_pending := false
var _idle := 0.0
var _spawner: DriftSpawner
## Bugs knocked by one quack: {"bugs": Array[DrifterState], "eaten": int}.
var _groups: Array[Dictionary] = []


func _init(tuning_: Tuning, seed_value: int) -> void:
	tuning = tuning_
	gauge = BuildGauge.new(tuning)
	charge = QuackCharge.new(tuning)
	_spawner = DriftSpawner.new(tuning, seed_value)
	duck_pos = tuning.field.get_center()
	lives = tuning.lives


func duck_radius() -> float:
	return tuning.duck_radius[duck_size]


## The core hazards have to reach; food counts against the whole duck_radius().
func duck_hurt_radius() -> float:
	return tuning.duck_hurt_radius[duck_size]


func level() -> int:
	return gauge.level


func step(dt: float, move: Vector2, quack_held: bool) -> void:
	if is_over:
		return
	elapsed += dt
	grace_left = maxf(grace_left - dt, 0.0)
	_grown_left = maxf(_grown_left - dt, 0.0)
	_track_idle(dt, move, quack_held)
	_handle_quack(dt, quack_held)
	_move_duck(dt, move)
	if spawning:
		drifters.append_array(_spawner.tick(dt, gauge.level, elapsed, not _bug_on_field()))
	for d in drifters:
		d.advance(dt)
	_drop_woken_groups()
	_collide()
	_despawn()
	if is_over:
		return
	if elapsed >= tuning.run_time_cap:
		_finish(&"workday_over")
	elif _idle >= tuning.idle_limit:
		_finish(&"idle")


func _bug_on_field() -> bool:
	for d in drifters:
		if d.kind == DrifterState.Kind.BUG and tuning.field.has_point(d.pos):
			return true
	return false


func _track_idle(dt: float, move: Vector2, quack_held: bool) -> void:
	if move == Vector2.ZERO and not quack_held:
		_idle += dt
	else:
		_idle = 0.0


func _handle_quack(dt: float, held: bool) -> void:
	var radius := 0.0
	if not held:
		_press_pending = false
	elif not _was_held:
		_press_pending = true
	if held and _press_pending and bump_left <= 0.0 and not charge.is_charging():
		if charge.press():
			_press_pending = false
	elif not held and _was_held:
		radius = charge.release()
	_was_held = held
	var squeak := charge.tick(dt)
	if squeak > 0.0:
		radius = squeak
		charge_lost.emit()
	if radius > 0.0:
		_quack(radius)


func _quack(radius: float) -> void:
	var knocked := 0
	var bugs: Array[DrifterState] = []
	# Only bugs fall: they lie still and two or more eaten together make a combo.
	# Hazards ignore the quack, so it never makes a run last longer. A bug whose
	# middle is still outside the field is hardly on screen: it flies on, so a
	# player who eats every bug in sight gets the combo.
	for d in drifters:
		if d.kind == DrifterState.Kind.BUG and d.is_airborne() and tuning.field.has_point(d.pos) \
				and duck_pos.distance_to(d.pos) <= radius + d.radius:
			d.knock_down(tuning.stun_time)
			knocked += 1
			bugs.append(d)
	if bugs.size() >= tuning.combo_min:
		_groups.append({"bugs": bugs, "eaten": 0})
	quacked.emit(duck_pos, radius, knocked)


func _move_duck(dt: float, move: Vector2) -> void:
	var v := Vector2.ZERO
	if bump_left > 0.0:
		bump_left -= dt
		v = _bump_vel
	elif not charge.is_charging() and move != Vector2.ZERO:
		v = move.normalized() * tuning.duck_speed[duck_size]
	duck_pos += v * dt
	_clamp_duck()


func _clamp_duck() -> void:
	var f := tuning.field
	var r := duck_radius()
	duck_pos.x = clampf(duck_pos.x, f.position.x + r, f.end.x - r)
	# The duck is drawn taller than wide, so it keeps more room above and below.
	duck_pos.y = clampf(duck_pos.y, f.position.y + r * DUCK_TALL, f.end.y - r * DUCK_TALL)


func _touches(d: DrifterState, scale: float) -> bool:
	return duck_pos.distance_to(d.pos) <= duck_radius() + d.radius * scale


func _hurts(d: DrifterState) -> bool:
	var core: float = duck_hurt_radius()
	if _grown_left > 0.0:
		core = tuning.duck_hurt_radius[duck_size - 1]
	return duck_pos.distance_to(d.pos) <= core + d.radius * tuning.hazard_hit_scale


func _collide() -> void:
	for d in drifters.duplicate():
		if is_over:
			return
		match d.kind:
			DrifterState.Kind.BUG:
				if _touches(d, tuning.food_hit_scale):
					_eat_bug(d)
			DrifterState.Kind.FEATURE:
				if grace_left <= 0.0 and _hurts(d):
					_eat_feature(d)
			DrifterState.Kind.CURSOR:
				if d.warn_left <= 0.0 and grace_left <= 0.0 and _hurts(d):
					drifters.erase(d)
					_lose_life(&"cursor")
			DrifterState.Kind.NOTIFICATION:
				if bump_left <= 0.0 and _hurts(d):
					_bump_from(d)


func _eat_bug(d: DrifterState) -> void:
	drifters.erase(d)
	eaten.append({"look": d.look, "size": d.size})
	score += d.value
	bug_eaten.emit(d)
	_count_for_combo(d)
	if gauge.add(d.value) == BuildGauge.Outcome.LEVEL_UP:
		var size_before := duck_size
		duck_size = mini(gauge.level - 1, tuning.duck_radius.size() - 1)
		if duck_size > size_before:
			_grown_left = GROWTH_EASE
		_clamp_duck()
		level_up.emit(gauge.level)


func _eat_feature(d: DrifterState) -> void:
	drifters.erase(d)
	feature_eaten.emit(d)
	if gauge.spoil(tuning.feature_penalty) == BuildGauge.Outcome.LIFE_LOST:
		_lose_life(&"build_failed")


func _bump_from(d: DrifterState) -> void:
	var away := duck_pos - d.pos
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	_bump_vel = away.normalized() * tuning.bump_speed
	bump_left = tuning.bump_time
	if charge.is_charging():
		_press_pending = true
	charge.cancel()
	bounced.emit()


func _lose_life(cause: StringName) -> void:
	lives -= 1
	life_lost.emit(cause)
	if lives <= 0:
		_finish(&"no_lives")
		return
	duck_pos = tuning.field.get_center()
	grace_left = tuning.respawn_grace
	bump_left = 0.0
	_press_pending = false
	charge.cancel()
	charge_lost.emit()


func _count_for_combo(d: DrifterState) -> void:
	for g in _groups.duplicate():
		if g["bugs"].has(d):
			g["eaten"] += 1
			if g["eaten"] == g["bugs"].size():
				_groups.erase(g)
				score += g["eaten"]
				combo.emit(g["eaten"])


## A group whose uneaten bug woke up can no longer be a combo.
func _drop_woken_groups() -> void:
	for g in _groups.duplicate():
		for bug: DrifterState in g["bugs"]:
			if bug.is_airborne() and drifters.has(bug):
				_groups.erase(g)
				break


func _despawn() -> void:
	var keep := tuning.field.grow(tuning.despawn_margin)
	drifters = drifters.filter(func(d: DrifterState) -> bool: return keep.has_point(d.pos))


func _finish(cause: StringName) -> void:
	is_over = true
	charge.cancel()
	finished.emit(score, cause)
