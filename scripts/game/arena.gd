class_name Arena
extends Node2D
## Plays one Run: feeds it input every physics frame and draws it with plain
## shapes (grey box). Knows nothing about menus or scores.

signal run_finished(score: int, cause: StringName)

## How long the quack ring and pop-up words stay on screen (s).
const RING_TIME := 0.25
const POPUP_TIME := 0.9
## Airborne things float this many px above their shadow.
const FLY_HEIGHT := 5.0

var run: Run
## Returns {"move": Vector2, "quack": bool}. Defaults to the keyboard and gamepad.
var input_source: Callable = Controls.read

var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _code_rows: Array[Rect2] = []
var _time := 0.0

@onready var _hud: Hud = $Hud


func start(tuning: Tuning, seed_value: int) -> void:
	run = Run.new(tuning, seed_value)
	run.quacked.connect(_on_quacked)
	run.bug_eaten.connect(func(d: DrifterState) -> void: _popup(d.pos, "+%d" % d.value))
	run.feature_eaten.connect(func(d: DrifterState) -> void: _popup(d.pos, "THAT WAS A FEATURE"))
	run.combo.connect(func(n: int) -> void: _popup(run.duck_pos + Vector2(0, -24), "TRIPLE FIX" if n == 3 else "%dx FIX" % n))
	run.level_up.connect(func(_l: int) -> void: _popup(run.duck_pos + Vector2(0, -32), "BUILD PASSED"))
	run.life_lost.connect(_on_life_lost)
	run.finished.connect(func(score: int, cause: StringName) -> void: run_finished.emit(score, cause))
	_rings.clear()
	_popups.clear()
	_build_code_rows(seed_value)
	_hud.run = run
	queue_redraw()


func ring_count() -> int:
	return _rings.size()


func _physics_process(delta: float) -> void:
	_time += delta
	_age(_rings, delta, RING_TIME)
	_age(_popups, delta, POPUP_TIME)
	if run != null and not run.is_over:
		var input: Dictionary = input_source.call()
		run.step(delta, input["move"], input["quack"])
	queue_redraw()
	_hud.queue_redraw()


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for item in list.duplicate():
		item["age"] += delta
		if item["age"] >= life:
			list.erase(item)


func _on_quacked(pos: Vector2, radius: float, _knocked: int) -> void:
	_rings.append({"pos": pos, "radius": radius, "age": 0.0})


func _on_life_lost(cause: StringName) -> void:
	_popup(run.duck_pos + Vector2(0, -24), "BUILD FAILED" if cause == &"build_failed" else "POP!")


func _popup(pos: Vector2, text: String) -> void:
	_popups.append({"pos": pos, "text": text, "age": 0.0})


func _build_code_rows(seed_value: int) -> void:
	_code_rows.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var f := run.tuning.field
	var y := f.position.y + 6.0
	while y < f.end.y - 4.0:
		var x := 8.0 + 8.0 * rng.randi_range(0, 3)
		for word in rng.randi_range(1, 4):
			var w := 6.0 + 4.0 * rng.randi_range(1, 6)
			if x + w > f.end.x - 8.0:
				break
			_code_rows.append(Rect2(x, y, w, 3))
			x += w + 4.0
		y += 8.0


# --- drawing -----------------------------------------------------------------

func _draw() -> void:
	if run == null:
		return
	var f := run.tuning.field
	draw_rect(f, Palette.PAPER)
	for r in _code_rows:
		draw_rect(r, Palette.CODE)
	var ordered := run.drifters.duplicate()
	ordered.sort_custom(func(a: DrifterState, b: DrifterState) -> bool: return a.pos.y < b.pos.y)
	for d: DrifterState in ordered:
		if d.is_airborne():
			_draw_shadow(d.pos, d.radius)
	_draw_duck()
	for d: DrifterState in ordered:
		_draw_drifter(d)
	for ring in _rings:
		_draw_ring(ring)
	for p in _popups:
		_draw_popup(p)


func _draw_shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Palette.SHADOW)
	draw_set_transform(Vector2.ZERO)


func _outlined_circle(at: Vector2, radius: float, fill: Color) -> void:
	draw_circle(at, radius + 1.0, Palette.INK)
	draw_circle(at, radius, fill)


func _draw_duck() -> void:
	var r := run.duck_radius() * (1.0 + 0.3 * run.charge.fill())
	var at := run.duck_pos
	if run.grace_left > 0.0 and fmod(_time, 0.4) < 0.2: # under 3 flashes a second
		return
	_draw_shadow(at + Vector2(0, r * 0.6), r)
	_outlined_circle(at, r, Palette.DUCK)
	draw_circle(at + Vector2(0, r * 0.35), r * 0.55, Palette.DUCK_SHADE)
	draw_circle(at + Vector2(0, r * 0.1), r * 0.5, Palette.DUCK)
	var hoodie := PackedVector2Array([
		at + Vector2(-r * 0.7, r * 0.22),
		at + Vector2(-r * 0.46, r * 0.04),
		at + Vector2(-r * 0.23, r * 0.27),
		at + Vector2(r * 0.23, r * 0.27),
		at + Vector2(r * 0.46, r * 0.04),
		at + Vector2(r * 0.7, r * 0.22),
		at + Vector2(r * 0.58, r * 0.88),
		at + Vector2(-r * 0.58, r * 0.88)
	])
	draw_colored_polygon(hoodie, Palette.HOODIE)
	var hoodie_outline := hoodie.duplicate()
	hoodie_outline.append(hoodie_outline[0])
	draw_polyline(hoodie_outline, Palette.INK, 1.0)
	draw_line(at + Vector2(-r * 0.17, r * 0.33), at + Vector2(-r * 0.1, r * 0.64), Palette.WHITE, 1.0)
	draw_line(at + Vector2(r * 0.17, r * 0.33), at + Vector2(r * 0.1, r * 0.64), Palette.WHITE, 1.0)
	# Deadpan eyes: half-closed lids are flat lines.
	var eye := maxf(1.0, r * 0.18)
	draw_line(at + Vector2(-r * 0.55, -r * 0.3), at + Vector2(-r * 0.15, -r * 0.3), Palette.INK, eye)
	draw_line(at + Vector2(r * 0.15, -r * 0.3), at + Vector2(r * 0.55, -r * 0.3), Palette.INK, eye)
	var glasses_y := at.y - r * 0.5
	var lens_size := Vector2(maxf(2.5, r * 0.5), maxf(2.0, r * 0.36))
	var left_lens := Rect2(at.x - r * 0.64, glasses_y, lens_size.x, lens_size.y)
	var right_lens := Rect2(at.x + r * 0.14, glasses_y, lens_size.x, lens_size.y)
	draw_rect(left_lens, Color(Palette.WHITE, 0.55))
	draw_rect(right_lens, Color(Palette.WHITE, 0.55))
	draw_rect(left_lens, Palette.INK, false, 1.0)
	draw_rect(right_lens, Palette.INK, false, 1.0)
	draw_line(Vector2(left_lens.end.x, at.y - r * 0.3), Vector2(right_lens.position.x, at.y - r * 0.3), Palette.INK, 1.0)
	draw_line(Vector2(left_lens.position.x, at.y - r * 0.3), Vector2(at.x - r * 0.88, at.y - r * 0.22), Palette.INK, 1.0)
	draw_line(Vector2(right_lens.end.x, at.y - r * 0.3), Vector2(at.x + r * 0.88, at.y - r * 0.22), Palette.INK, 1.0)
	draw_line(at + Vector2(-r * 0.55, -r * 0.3), at + Vector2(-r * 0.15, -r * 0.3), Palette.INK, eye)
	draw_line(at + Vector2(r * 0.15, -r * 0.3), at + Vector2(r * 0.55, -r * 0.3), Palette.INK, eye)
	draw_circle(at + Vector2(0, r * 0.05), r * 0.3, Palette.BEAK)


func _draw_drifter(d: DrifterState) -> void:
	match d.kind:
		DrifterState.Kind.MOTH:
			_draw_winged(d, Palette.MOTH, Palette.MOTH_SHADE)
		DrifterState.Kind.FEATURE:
			_draw_winged(d, Palette.FEATURE, Palette.WHITE)
		DrifterState.Kind.CURSOR:
			_draw_cursor(d)
		DrifterState.Kind.NOTIFICATION:
			_draw_notification(d)


func _draw_winged(d: DrifterState, wing: Color, body: Color) -> void:
	var r := d.radius
	if d.is_knocked_down():
		# On its back, legs kicking.
		var kick := sin(_time * 18.0) * 1.5
		_outlined_circle(d.pos, r * 0.8, wing)
		draw_circle(d.pos, r * 0.4, body)
		for side in [-1.0, 1.0]:
			draw_line(d.pos + Vector2(side * r * 0.3, -r * 0.3), d.pos + Vector2(side * (r * 0.6 + kick), -r - 1.0), Palette.INK, 1.0)
		return
	var at := d.pos - Vector2(0, FLY_HEIGHT)
	var flap := 0.6 + 0.4 * absf(sin(_time * 14.0 + d.pos.x))
	for side in [-1.0, 1.0]:
		_outlined_circle(at + Vector2(side * r * 0.6, 0), r * 0.7 * flap, wing)
	draw_circle(at, maxf(1.5, r * 0.35), body)


func _draw_cursor(d: DrifterState) -> void:
	if d.warn_left > 0.0:
		_draw_edge_warning(d.pos)
		return
	var s := d.radius * 1.6
	var tip := d.pos - Vector2(s * 0.4, s * 0.5)
	var pts := PackedVector2Array([tip, tip + Vector2(0, s), tip + Vector2(s * 0.3, s * 0.75), tip + Vector2(s * 0.7, s * 0.7)])
	draw_colored_polygon(pts, Palette.WHITE)
	pts.append(tip)
	draw_polyline(pts, Palette.INK, 1.0)


func _draw_edge_warning(outside: Vector2) -> void:
	var f := run.tuning.field.grow(-5.0)
	var at := Vector2(clampf(outside.x, f.position.x, f.end.x), clampf(outside.y, f.position.y, f.end.y))
	if fmod(_time, 0.4) < 0.25:
		draw_circle(at, 4.0, Palette.DANGER)
		draw_string(ThemeDB.fallback_font, at + Vector2(-1.5, 3.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.WHITE)


func _draw_notification(d: DrifterState) -> void:
	var box := Rect2(d.pos - Vector2(24, 7), Vector2(48, 14))
	draw_rect(box.grow(1.0), Palette.INK)
	draw_rect(box, Palette.WHITE)
	draw_string(ThemeDB.fallback_font, box.position + Vector2(3, 10), "Got a min?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.INK)


func _draw_ring(ring: Dictionary) -> void:
	var t: float = ring["age"] / RING_TIME
	var r: float = lerpf(ring["radius"] * 0.5, ring["radius"], sqrt(t))
	draw_arc(ring["pos"], r, 0.0, TAU, 48, Palette.WHITE, 3.0 * (1.0 - t) + 1.0)


func _draw_popup(p: Dictionary) -> void:
	var t: float = p["age"] / POPUP_TIME
	var at: Vector2 = p["pos"] + Vector2(0, -12.0 * t)
	var text: String = p["text"]
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var x := clampf(at.x - w / 2.0, 2.0, run.tuning.field.end.x - w - 2.0)
	draw_string_outline(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Palette.WHITE)
	draw_string(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.INK)
