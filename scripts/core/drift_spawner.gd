class_name DriftSpawner
extends RefCounted
## Decides what arrives, from which edge, and when. Seeded, so a run can be replayed.

## First arrival comes this long after the start.
const FIRST_DELAY := 0.5

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()
var _look_rng := RandomNumberGenerator.new()
var _timer := FIRST_DELAY
var _first_done := false


func _init(tuning: Tuning, seed_value: int) -> void:
	_tuning = tuning
	_rng.seed = seed_value
	_look_rng.seed = seed_value


## Advances time and returns whatever arrives during it. `hungry` says there is
## no bug on the field: then the next arrival is one, so nobody waits for food.
func tick(dt: float, level: int, elapsed: float, hungry := false) -> Array[DrifterState]:
	var out: Array[DrifterState] = []
	_timer -= dt
	while _timer <= 0.0:
		out.append(_spawn(level, elapsed, hungry))
		hungry = false
		_timer += _interval(level)
	return out


func _interval(level: int) -> float:
	var t := _tuning.spawn_interval_base - _tuning.spawn_interval_step * (level - 1)
	return maxf(t, _tuning.spawn_interval_min)


func _speed_factor(level: int, elapsed: float) -> float:
	var f := 1.0 + _tuning.speedup_per_level * maxi(0, level - (_tuning.speedup_from_level - 1))
	if elapsed < _tuning.opening_time:
		f *= _tuning.opening_speed
	return f


func _spawn(level: int, elapsed: float, hungry := false) -> DrifterState:
	var d := DrifterState.new()
	var opening := elapsed < _tuning.opening_time
	if not _first_done:
		_first_done = true
		_make_bug(d, DrifterState.SMALL)
		_place_across_centre(d, _speed_factor(level, elapsed))
		return d
	var row := _tuning.kind_weights[clampi(level, 1, _tuning.kind_weights.size()) - 1]
	d.kind = _pick(row) as DrifterState.Kind
	if hungry:
		d.kind = DrifterState.Kind.BUG
	match d.kind:
		DrifterState.Kind.BUG:
			var size := _pick(_tuning.bug_size_weights)
			if opening:
				size = mini(size, DrifterState.MEDIUM)
			_make_bug(d, size)
			if not opening:
				d.look = _pick_bug_look()
		DrifterState.Kind.FEATURE:
			d.radius = _tuning.feature_radius
			d.vel = Vector2(_tuning.feature_speed, 0)
		DrifterState.Kind.CURSOR:
			d.radius = _tuning.cursor_radius
			d.vel = Vector2(_tuning.cursor_speed, 0)
			d.warn_left = _tuning.cursor_warning
		DrifterState.Kind.NOTIFICATION:
			d.radius = _tuning.notification_radius
			d.vel = Vector2(_tuning.notification_speed, 0)
	_place_at_edge(d, _speed_factor(level, elapsed))
	return d


func _make_bug(d: DrifterState, size: int) -> void:
	d.kind = DrifterState.Kind.BUG
	d.size = size
	d.radius = _tuning.bug_radius[size]
	d.value = _tuning.bug_value[size]
	d.vel = Vector2(_tuning.bug_speed[size], 0)


func _pick_bug_look() -> DrifterState.Look:
	var count := mini(_tuning.bug_look_weights.size(), 4)
	var total := 0
	for i in count:
		total += maxi(_tuning.bug_look_weights[i], 0)
	if total <= 0:
		return DrifterState.Look.BEETLE
	var roll := _look_rng.randi_range(1, total)
	for i in count:
		roll -= maxi(_tuning.bug_look_weights[i], 0)
		if roll <= 0:
			return i as DrifterState.Look
	return DrifterState.Look.BEETLE


## d.vel.x holds the base speed on entry; this sets position and direction.
func _place_at_edge(d: DrifterState, speed_factor: float) -> void:
	var f := _tuning.field
	var speed := d.vel.x * speed_factor
	var along := _rng.randf_range(0.1, 0.9)
	var margin := d.radius + 1.0
	var normal: Vector2
	match _pick(PackedInt32Array([int(f.size.y), int(f.size.y), int(f.size.x), int(f.size.x)])):
		0: # left edge
			d.pos = Vector2(f.position.x - margin, f.position.y + f.size.y * along)
			normal = Vector2.RIGHT
		1: # right edge
			d.pos = Vector2(f.end.x + margin, f.position.y + f.size.y * along)
			normal = Vector2.LEFT
		2: # top edge
			d.pos = Vector2(f.position.x + f.size.x * along, f.position.y - margin)
			normal = Vector2.DOWN
		_: # bottom edge
			d.pos = Vector2(f.position.x + f.size.x * along, f.end.y + margin)
			normal = Vector2.UP
	var jitter := deg_to_rad(_rng.randf_range(-_tuning.spawn_angle_jitter_deg, _tuning.spawn_angle_jitter_deg))
	d.vel = normal.rotated(jitter) * speed


## The very first bug flies straight over the duck's starting spot.
func _place_across_centre(d: DrifterState, speed_factor: float) -> void:
	var f := _tuning.field
	d.pos = Vector2(f.position.x - d.radius - 1.0, f.get_center().y)
	d.vel = Vector2.RIGHT * d.vel.x * speed_factor


## Index chosen with probability proportional to its weight.
func _pick(weights: PackedInt32Array) -> int:
	var total := 0
	for w in weights:
		total += w
	var roll := _rng.randi_range(1, total)
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0:
			return i
	return weights.size() - 1
