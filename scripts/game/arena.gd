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
const DUCK_TEXTURE_PATH := "res://assets/sprites/sketch/duck.png"
const DUCK_SPRITE_RADIUS_SCALE := 2.6

var run: Run
## Returns {"move": Vector2, "quack": bool}. Defaults to the keyboard and gamepad.
var input_source: Callable = Controls.read

var _duck_texture: Texture2D
var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _code_rows: Array[Rect2] = []
var _time := 0.0
## Which way the duck looks: 1 right, -1 left. Drawing state only.
var _facing := 1.0

@onready var _hud: Hud = $Hud


func _ready() -> void:
	_duck_texture = _load_duck_texture(DUCK_TEXTURE_PATH)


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


func _load_duck_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _duck_sketch_size(radius: float, charge_fill: float) -> Vector2:
	var side := radius * DUCK_SPRITE_RADIUS_SCALE * (1.0 + 0.3 * clampf(charge_fill, 0.0, 1.0))
	return Vector2.ONE * side


func _physics_process(delta: float) -> void:
	_time += delta
	_age(_rings, delta, RING_TIME)
	_age(_popups, delta, POPUP_TIME)
	if run != null and not run.is_over:
		var input: Dictionary = input_source.call()
		var move: Vector2 = input["move"]
		if absf(move.x) > 0.2:
			_facing = signf(move.x)
		run.step(delta, move, input["quack"])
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
	_draw_shadow(at + Vector2(0, r * 0.75), r)
	if _duck_texture != null:
		var size := _duck_sketch_size(run.duck_radius(), run.charge.fill())
		draw_set_transform(at, 0.0, Vector2(_facing, 1.0))
		draw_texture_rect(_duck_texture, Rect2(-size * 0.5, size), false)
		draw_set_transform(Vector2.ZERO)
		return
	# Side view, like a bath duck: tail, body in a hoodie, head with glasses, beak.
	var f := _facing
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(f * x * r, y * r)
	var tail := PackedVector2Array([p.call(-0.55, 0.0), p.call(-1.05, -0.3), p.call(-0.85, 0.35)])
	draw_colored_polygon(tail, Palette.DUCK)
	tail.append(tail[0])
	draw_polyline(tail, Palette.INK, 1.0)
	_outlined_ellipse(p.call(-0.1, 0.4), Vector2(0.85, 0.5) * r, Palette.HOODIE)
	draw_line(p.call(-0.6, 0.6), p.call(0.4, 0.6), Palette.HOODIE_SHADE, 1.0) # pocket
	_outlined_circle(p.call(0.1, -0.3), r * 0.62, Palette.HOODIE) # hood: a rim behind the head
	_outlined_circle(p.call(0.25, -0.35), r * 0.58, Palette.DUCK)
	draw_line(p.call(0.3, 0.2), p.call(0.3, 0.6), Palette.WHITE, 1.0) # hoodie string
	var beak := PackedVector2Array([p.call(0.65, -0.42), p.call(1.25, -0.3), p.call(1.2, -0.08), p.call(0.65, -0.08)])
	draw_colored_polygon(beak, Palette.BEAK)
	beak.append(beak[0])
	draw_polyline(beak, Palette.INK, 1.0)
	# Glasses: one square lens, a deadpan half-closed eye inside, the arm going back.
	var lens := Vector2(maxf(4.0, r * 0.5), maxf(4.0, r * 0.45))
	var centre: Vector2 = p.call(0.35, -0.5)
	var glass := Rect2(centre - lens / 2.0, lens).abs()
	draw_rect(glass, Palette.WHITE)
	draw_rect(glass, Palette.INK, false, 1.0)
	draw_line(Vector2(glass.position.x + 1.0, centre.y + 0.5), Vector2(glass.end.x - 1.0, centre.y + 0.5), Palette.INK, 1.0)
	var back_edge := glass.position.x if f > 0.0 else glass.end.x
	draw_line(Vector2(back_edge, glass.position.y + 1.0), p.call(-0.1, -0.55), Palette.INK, 1.0)


func _outlined_ellipse(at: Vector2, radii: Vector2, fill: Color) -> void:
	draw_set_transform(at, 0.0, radii / radii.x)
	draw_circle(Vector2.ZERO, radii.x + 1.0, Palette.INK)
	draw_circle(Vector2.ZERO, radii.x, fill)
	draw_set_transform(Vector2.ZERO)


func _draw_drifter(d: DrifterState) -> void:
	match d.kind:
		DrifterState.Kind.BUG:
			_draw_bug(d)
		DrifterState.Kind.FEATURE:
			_draw_winged(d, Palette.FEATURE, Palette.WHITE)
		DrifterState.Kind.CURSOR:
			_draw_cursor(d)
		DrifterState.Kind.NOTIFICATION:
			_draw_notification(d)


func _draw_bug(d: DrifterState) -> void:
	var r := maxf(3.0, d.radius)
	if d.is_knocked_down():
		_draw_bug_legs(d.pos, r)
		match d.look:
			DrifterState.Look.BEETLE:
				_draw_beetle_belly(d.pos, r)
			DrifterState.Look.SQUIGGLE:
				_draw_squiggle(d.pos, r, true)
			DrifterState.Look.NULL_TAG:
				_draw_bug_text(d.pos, "NULL", clampi(roundi(r * 1.25), 5, 11), true)
			DrifterState.Look.SEMICOLON:
				_draw_bug_text(d.pos, ";", clampi(roundi(r * 1.7), 7, 14), true)
		return
	var at := d.pos - Vector2(0, FLY_HEIGHT)
	_draw_bug_wings(at, r)
	match d.look:
		DrifterState.Look.BEETLE:
			_draw_beetle(at, r)
		DrifterState.Look.SQUIGGLE:
			_draw_squiggle(at, r)
		DrifterState.Look.NULL_TAG:
			_draw_bug_text(at, "NULL", clampi(roundi(r * 1.25), 5, 11))
		DrifterState.Look.SEMICOLON:
			_draw_bug_text(at, ";", clampi(roundi(r * 1.7), 7, 14))


func _draw_bug_wings(at: Vector2, r: float) -> void:
	var buzz := 0.7 + 0.3 * absf(sin(_time * 20.0 + at.x))
	for side in [-1.0, 1.0]:
		draw_circle(at + Vector2(side * r * 0.9, r * 0.1), r * 0.6 * buzz, Palette.BUG_WING)


func _draw_bug_legs(at: Vector2, r: float) -> void:
	var kick := sin(_time * 18.0) * 1.2
	for i in 3:
		var y := at.y + (i - 1) * r * 0.45
		for side in [-1.0, 1.0]:
			var sway: float = kick if (i % 2 == 0) == (side > 0.0) else -kick
			draw_line(Vector2(at.x + side * r * 0.5, y), Vector2(at.x + side * (r * 1.1 + sway), y - r * 0.4), Palette.INK, 1.0)


func _draw_beetle_belly(at: Vector2, r: float) -> void:
	_outlined_ellipse(at, Vector2(r * 0.7, r * 0.9), Palette.BUG_BELLY)
	draw_line(at + Vector2(0, -r * 0.6), at + Vector2(0, r * 0.6), Palette.BUG_SHADE, 1.0)


## The bug is drawn as a beetle seen from above: shell, head, antennae.
func _draw_beetle(at: Vector2, r: float) -> void:
	draw_line(at + Vector2(-r * 0.25, -r * 1.0), at + Vector2(-r * 0.55, -r * 1.45), Palette.INK, 1.0)
	draw_line(at + Vector2(r * 0.25, -r * 1.0), at + Vector2(r * 0.55, -r * 1.45), Palette.INK, 1.0)
	_outlined_circle(at + Vector2(0, -r * 0.75), r * 0.35, Palette.INK)
	_outlined_ellipse(at + Vector2(0, r * 0.1), Vector2(r * 0.7, r * 0.85), Palette.BUG)
	draw_line(at + Vector2(0, -r * 0.65), at + Vector2(0, r * 0.9), Palette.INK, 1.0)
	draw_circle(at + Vector2(-r * 0.3, r * 0.1), maxf(0.8, r * 0.15), Palette.BUG_SHADE)
	draw_circle(at + Vector2(r * 0.3, r * 0.35), maxf(0.8, r * 0.15), Palette.BUG_SHADE)


func _draw_squiggle(at: Vector2, r: float, inverted := false) -> void:
	if inverted:
		draw_set_transform(at, PI, Vector2.ONE)
		at = Vector2.ZERO
	var points := PackedVector2Array([
		at + Vector2(-1.4 * r, 0),
		at + Vector2(-0.7 * r, -0.55 * r),
		at + Vector2(0, 0.45 * r),
		at + Vector2(0.7 * r, -0.55 * r),
		at + Vector2(1.4 * r, 0),
	])
	draw_polyline(points, Palette.INK, maxf(2.0, r * 0.5))
	draw_polyline(points, Palette.DANGER, maxf(1.0, r * 0.25))
	if inverted:
		draw_set_transform(Vector2.ZERO)


func _draw_bug_text(at: Vector2, text: String, font_size: int, inverted := false) -> void:
	if inverted:
		draw_set_transform(at, PI, Vector2.ONE)
		at = Vector2.ZERO
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := at + Vector2(-width * 0.5, font_size * 0.35)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, Palette.INK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.DANGER)
	if inverted:
		draw_set_transform(Vector2.ZERO)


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
	var box := _notification_box(d)
	draw_rect(box.grow(1.0), Palette.INK)
	draw_rect(box, Palette.WHITE)
	draw_string(ThemeDB.fallback_font, box.position + Vector2(3, 10), "Got a min?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.INK)


func _notification_box(d: DrifterState) -> Rect2:
	var size := Vector2(48.0, 14.0)
	var inset := size * 0.5 + Vector2.ONE
	var field := run.tuning.field
	var centre := Vector2(
		clampf(d.pos.x, field.position.x + inset.x, field.end.x - inset.x),
		clampf(d.pos.y, field.position.y + inset.y, field.end.y - inset.y),
	)
	return Rect2(centre - size * 0.5, size)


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
