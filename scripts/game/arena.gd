class_name Arena
extends Node2D
## Plays one Run: feeds it input every physics frame and draws it in the pixel
## look (Style), falling back to plain shapes for any sprite that is missing.
## Knows nothing about menus or scores.

signal run_finished(score: int, cause: StringName)

## How long the quack ring and pop-up words stay on screen (s).
const RING_TIME := 0.25
## A bright ring and its word come at most this often (s): mashing the button
## quacks 3.3 times a second, and more than 3 flashes a second can harm people
## with photosensitive epilepsy (WCAG 2.3.1). Quacks in between are drawn faint.
const BRIGHT_EVERY := 0.36
const FAINT := 0.2
const POPUP_TIME := 0.9
## Why a life was lost stays up longer: it is the one line that must be read.
const LOST_WORD_TIME := 1.8
## The duck's sprite frame and the part of it the standing duck fills (texels).
const DUCK_FRAME := 66.0
const DUCK_BODY := Vector2(46, 58)
## Airborne things float this many px above their shadow.
const FLY_HEIGHT := 5.0
## Walk animation speed (frames per second).
const WALK_FPS := 12.0
## Symbols that fly out of a quack.
const GLYPHS := ["{", "}", ";", "<", ">", "(", ")", "/"]
const GLYPH_TIME := 0.5
## How long the open-beak pose stays after a quack (s).
const QUACK_POSE_TIME := 0.32
## How long the gulp and the hurt flinch play (s).
const EAT_POSE_TIME := 0.4
const HURT_POSE_TIME := 0.6
## Bug leg animation speed (frames per second).
const BUG_FPS := 10.0
## A short freeze when a quack knocks something down (s).
const HIT_STOP := 0.06
## Left gutter of the editor, with line numbers.
const GUTTER_W := 16.0
const LINE_H := 8.0

var run: Run
## Returns {"move": Vector2, "quack": bool}. Defaults to the keyboard and gamepad.
var input_source: Callable = Controls.read

var _sprites: Dictionary = {}
var _duck_texture: Texture2D
var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _glyphs: Array[Dictionary] = []
## Background code: {"rect": Rect2, "color": Color}.
var _code_rows: Array[Dictionary] = []
var _time := 0.0
var _last_bright := -INF
## Which way the duck looks: 1 right, -1 left. Drawing state only.
var _facing := 1.0
var _moving := false
var _quack_pose_left := 0.0
var _eat_pose_left := 0.0
var _hurt_pose_left := 0.0
var _trauma := 0.0
var _hit_stop_left := 0.0
var _rng := RandomNumberGenerator.new()
## Optional: set by Main for real play; null on attract and in tests (silent).
var sound: Sound
## Off in the operator menu for players who find screen shake uncomfortable.
var shake_enabled := true
var _last_fill := 0.0
var _eat_streak := 0
var _eat_streak_left := 0.0
var _warned := {}

@onready var _hud: Hud = $Hud


func _ready() -> void:
	_sprites = Style.load_sprites()
	_duck_texture = _sprites.get(&"duck_idle")


func start(tuning: Tuning, seed_value: int) -> void:
	run = Run.new(tuning, seed_value)
	run.quacked.connect(_on_quacked)
	run.bug_eaten.connect(func(d: DrifterState) -> void:
		_popup(Vector2(d.pos.x, above_duck(run, 2.0).y), "+%d" % d.value)
		_eat_pose_left = EAT_POSE_TIME
		_eat_streak = _eat_streak + 1 if _eat_streak_left > 0.0 else 0
		_eat_streak_left = 1.0
		_sfx(&"eat", 1.0 + 0.07 * mini(_eat_streak, 8)))
	run.feature_eaten.connect(func(d: DrifterState) -> void:
		# Heard before the bar drops, so its points are what there is to lose.
		var cost := mini(run.gauge.points, tuning.feature_penalty)
		if cost > 0:
			_popup(above_duck(run, 12.0), "BUILD -%d" % cost)
		_popup(above_duck(run, 12.0), "THAT WAS A FEATURE")
		_eat_pose_left = EAT_POSE_TIME
		_sfx(&"feature"))
	run.combo.connect(func(n: int) -> void:
		_popup(above_duck(run, 12.0), {2: "DOUBLE FIX", 3: "TRIPLE FIX"}.get(n, "%dx FIX" % n))
		_sfx(&"combo"))
	run.level_up.connect(func(_l: int) -> void: _sfx(&"build_passed"))
	run.bounced.connect(func() -> void: _sfx(&"notification"))
	run.finished.connect(func(_s: int, cause: StringName) -> void:
		if cause == &"workday_over":
			_sfx(&"workday_over"))
	run.level_up.connect(func(_l: int) -> void:
		_lift_new_words()
		_popup(above_duck(run, 22.0), "BUILD PASSED"))
	run.life_lost.connect(_on_life_lost)
	run.finished.connect(func(score: int, cause: StringName) -> void: run_finished.emit(score, cause))
	_rings.clear()
	_popups.clear()
	_glyphs.clear()
	_trauma = 0.0
	_hit_stop_left = 0.0
	_quack_pose_left = 0.0
	_eat_pose_left = 0.0
	_last_fill = 0.0
	_hud.lost_left = 0.0
	_eat_streak = 0
	_warned.clear()
	_hurt_pose_left = 0.0
	_rng.seed = seed_value
	_build_code_rows(seed_value)
	_hud.run = run
	queue_redraw()


func ring_count() -> int:
	return _rings.size()


func _physics_process(delta: float) -> void:
	_time += delta
	_age(_rings, delta, RING_TIME)
	_age(_popups, delta, POPUP_TIME)
	_hud.lost_left = maxf(0.0, _hud.lost_left - delta)
	_age(_glyphs, delta, GLYPH_TIME)
	for g in _glyphs:
		g["pos"] += g["vel"] * delta
		g["vel"] *= 0.9
	_quack_pose_left = maxf(0.0, _quack_pose_left - delta)
	_eat_pose_left = maxf(0.0, _eat_pose_left - delta)
	_hurt_pose_left = maxf(0.0, _hurt_pose_left - delta)
	_trauma = Juice.decay(_trauma, delta)
	# Shake the play field; keep the HUD still.
	position = Juice.shake(_trauma, _time) if shake_enabled else Vector2.ZERO
	_hud.position = -position
	if _hit_stop_left > 0.0:
		_hit_stop_left -= delta
	elif run != null and not run.is_over:
		var input: Dictionary = input_source.call()
		var move: Vector2 = input["move"]
		if absf(move.x) > 0.2:
			_facing = signf(move.x)
		_moving = move.length() > 0.2
		run.step(delta, move, input["quack"])
		_sound_watch(delta)
	queue_redraw()
	_hud.queue_redraw()


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for item in list.duplicate():
		item["age"] += delta
		if item["age"] >= item.get("life", life):
			list.erase(item)


func _on_quacked(pos: Vector2, radius: float, knocked: int) -> void:
	var t := run.tuning
	# Held too long: the smallest wave, from a full charge. A tap is as small.
	var squeak := radius <= t.quack_radius_min + 0.01 and _last_fill >= 1.0
	if squeak:
		_popup(above_duck(run, 2.0), "squeak..")
		_sfx(&"squeak")
	elif radius >= (t.quack_radius_min + t.quack_radius_max) * 0.5:
		_sfx(&"quack_big")
	else:
		_sfx(&"quack_small", _rng.randf_range(0.95, 1.08))
	if knocked > 0:
		_sfx(&"knock", _rng.randf_range(0.9, 1.1))
	var bright := _time - _last_bright >= BRIGHT_EVERY
	if bright:
		_last_bright = _time
	_rings.append({"pos": pos, "radius": radius, "age": 0.0, "glow": 1.0 if bright else FAINT, "squeak": squeak})
	_quack_pose_left = QUACK_POSE_TIME
	# Only a hit shakes: a quack into empty air is just a quack.
	if knocked > 0:
		_trauma = minf(1.0, _trauma + 0.3 + 0.15 * knocked)
		_hit_stop_left = HIT_STOP
	var count := 6 + mini(knocked, 4) * 2
	for i in count:
		var angle := TAU * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(count)
		var speed := _rng.randf_range(90.0, 160.0) * clampf(radius / 40.0, 0.6, 1.4)
		_glyphs.append({
			"pos": pos, "vel": Vector2.from_angle(angle) * speed, "age": 0.0,
			"ch": GLYPHS[_rng.randi() % GLYPHS.size()],
			"color": Color(Style.SYNTAX[i % Style.SYNTAX.size()], 1.0),
		})


func _sfx(name: StringName, pitch := 1.0) -> void:
	if sound != null:
		sound.play(name, pitch)


## Sounds that come from state rather than signals: the charge starting and a
## cursor warning appearing at the edge.
func _sound_watch(delta: float) -> void:
	var fill := run.charge.fill()
	if fill > 0.0 and _last_fill <= 0.0:
		_sfx(&"charge")
	elif fill <= 0.0 and _last_fill > 0.0 and sound != null:
		sound.stop_charge()
	_last_fill = fill
	_eat_streak_left = maxf(0.0, _eat_streak_left - delta)
	for d: DrifterState in run.drifters:
		if d.kind == DrifterState.Kind.CURSOR and d.warn_left > 0.0 and not _warned.has(d.get_instance_id()):
			_warned[d.get_instance_id()] = true
			_sfx(&"warning")


func glyph_count() -> int:
	return _glyphs.size()


func _on_life_lost(cause: StringName) -> void:
	_sfx(&"build_failed" if cause == &"build_failed" else &"hurt")
	_hurt_pose_left = HURT_POSE_TIME
	_hud.lost_left = Hud.LOST_TIME
	# The duck is still where it was hit; the words also keep clear of the
	# middle, where it reappears.
	var why := "BUILD FAILED" if cause == &"build_failed" else "CURSOR!"
	var respawn: Array[Rect2] = [duck_box(run.tuning.field.get_center())]
	_popup(above_duck(run, 12.0), why + " -1 LIFE", LOST_WORD_TIME, respawn)


## A point `gap` units above the top of the duck's sprite, whatever its size,
## so score words float over its head instead of across its body.
static func above_duck(r: Run, gap: float) -> Vector2:
	return r.duck_pos + Vector2(0, -r.duck_radius() * 1.8 - gap)


## Height of one popup line (monogram at 16) plus a little air.
const POPUP_LINE := 13.0
## How far a popup floats up over its life.
const POPUP_RISE := 14.0


## Height of the letters themselves, outline included: what must miss the duck.
const POPUP_INK := 10.0
## Centre of the highest line a word may float on, below the field's top edge.
const POPUP_TOP := 11.6
const POPUP_MARGIN := 2.0


## Adds a floating word, kept on the field and off the duck (and `avoid`).
## It takes the free line nearest `pos`, upwards first; under the top edge
## that is below the duck's feet. Words are stacked where they are drawn. All
## rise for POPUP_TIME, easing out, so an older word is always further along
## and an order set now holds until they fade.
func _popup(pos: Vector2, text: String, life := POPUP_TIME, avoid: Array[Rect2] = []) -> void:
	var f := run.tuning.field
	var top := f.position.y + POPUP_TOP
	var w := Style.BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var x := clampf(pos.x, f.position.x + w * 0.5 + POPUP_MARGIN, f.end.x - w * 0.5 - POPUP_MARGIN)
	var start := clampf(pos.y, top, f.end.y - POPUP_LINE)
	var ducks: Array[Rect2] = [duck_box()]
	ducks.append_array(avoid)
	var near := _popups.filter(func(p: Dictionary) -> bool: return absf(p["pos"].x - x) < (w + float(p["w"])) * 0.5)
	var lines: Array[float] = []
	var line := start
	while line > top:
		lines.append(line)
		line -= 1.0
	lines.append(top)
	line = start + 1.0
	while line <= f.end.y - POPUP_LINE:
		lines.append(line)
		line += 1.0
	var y := start
	var to := maxf(start - POPUP_RISE, top)
	for candidate in lines:
		var end := maxf(candidate - POPUP_RISE, top)
		# A word under the duck stops rising at its feet.
		for d in ducks:
			if candidate - POPUP_INK * 0.5 >= d.end.y and x + w * 0.5 > d.position.x and x - w * 0.5 < d.end.x:
				end = maxf(end, d.end.y + POPUP_INK * 0.5)
		var swept := Rect2(x - w * 0.5, end - POPUP_INK * 0.5, w, candidate - end + POPUP_INK)
		if ducks.any(func(d: Rect2) -> bool: return d.intersects(swept)):
			continue
		if near.all(func(p: Dictionary) -> bool: return _keeps_clear(p, candidate, end)):
			y = candidate
			to = end
			break
	_popups.append({"pos": Vector2(x, y), "to": to, "text": text, "age": 0.0, "life": life, "w": w})


## The duck grows after the words of the same step were placed: place them again.
func _lift_new_words() -> void:
	var fresh := _popups.filter(func(p: Dictionary) -> bool: return p["age"] == 0.0)
	for p: Dictionary in fresh:
		_popups.erase(p)
	for p: Dictionary in fresh:
		_popup(Vector2(p["pos"].x, above_duck(run, 2.0).y), p["text"], p["life"])


## Whether a new word rising from `y` to `to` stays a line away from `p`.
func _keeps_clear(p: Dictionary, y: float, to: float) -> bool:
	var above: bool = _popup_y(p) <= y - POPUP_LINE and p["to"] <= to - POPUP_LINE
	var below: bool = _popup_y(p) >= y + POPUP_LINE and p["to"] >= to + POPUP_LINE and to <= y - POPUP_RISE
	return above or below


func _popup_y(p: Dictionary) -> float:
	return lerpf(p["pos"].y, p["to"], Juice.ease_out(float(p["age"]) / POPUP_TIME))


## The words floating on screen now and where (Main.qa_state).
func qa_popups() -> Array:
	var out := []
	for p in _popups:
		out.append({text = p["text"], x = p["pos"].x, y = _popup_y(p), w = p["w"], alpha = _popup_alpha(p)})
	return out


## Where each live popup's word is drawn now, as boxes in field units (tests).
func popup_boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in _popups:
		var w: float = p["w"]
		out.append(Rect2(p["pos"].x - w * 0.5, _popup_y(p) - POPUP_LINE * 0.5, w, POPUP_LINE))
	return out


func _build_code_rows(seed_value: int) -> void:
	_code_rows.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var f := run.tuning.field
	var y := f.position.y + 4.0
	var indent := 0
	while y < f.end.y - 4.0:
		# Rough code shape: blocks open and close, some lines stay empty.
		indent = clampi(indent + rng.randi_range(-1, 1), 0, 3)
		if rng.randf() < 0.15:
			y += LINE_H
			continue
		var x := f.position.x + GUTTER_W + 6.0 + 8.0 * indent
		for word in rng.randi_range(2, 7):
			var w := 6.0 + 4.0 * rng.randi_range(1, 6)
			if x + w > f.end.x - 8.0:
				break
			var color: Color = Style.SYNTAX[rng.randi() % Style.SYNTAX.size()]
			_code_rows.append({"rect": Rect2(x, y, w, 2.5), "color": color})
			x += w + 4.0
		y += LINE_H


# --- drawing -----------------------------------------------------------------

func _draw() -> void:
	if run == null:
		return
	_draw_editor()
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
	for g in _glyphs:
		_draw_glyph(g)
	for p in _popups:
		_draw_popup(p)


## The play field is a dark code editor: a gutter with line numbers, the line
## the duck stands on highlighted, and muted syntax-coloured code.
func _draw_editor() -> void:
	var f := run.tuning.field
	# Bleed past the field so screen shake never shows an edge.
	draw_rect(f.grow(8.0), Style.BG)
	draw_rect(Rect2(f.position - Vector2(8, 0), Vector2(GUTTER_W + 8.0, f.size.y + 8.0)), Style.GUTTER)
	var duck_line := floori((run.duck_pos.y - f.position.y) / LINE_H)
	draw_rect(Rect2(f.position.x + GUTTER_W, f.position.y + duck_line * LINE_H + 1.0, f.size.x - GUTTER_W, LINE_H), Style.CURRENT_LINE)
	var line := 0
	var y := f.position.y + 4.0
	while y < f.end.y - 4.0:
		var color := Style.TEXT if line == duck_line else Style.LINE_NO
		draw_string(Style.BODY, Vector2(f.position.x + 1.0, y + 3.5), str(line + 1), HORIZONTAL_ALIGNMENT_RIGHT, GUTTER_W - 3.0, 8, color)
		line += 1
		y += LINE_H
	for row in _code_rows:
		draw_rect(row["rect"], row["color"])


func _draw_glyph(g: Dictionary) -> void:
	var t: float = g["age"] / GLYPH_TIME
	var c: Color = g["color"]
	c.a = 1.0 - t
	draw_string(Style.BODY, g["pos"], g["ch"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


func _draw_shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Style.SHADOW)
	draw_set_transform(Vector2.ZERO)


## Which one-shot animation the duck plays now and how far along it is:
## [sprite key or &"", progress 0..1]. Hurt beats quack beats eating.
func _one_shot_pose() -> Array:
	for p in [[&"duck_hurt", _hurt_pose_left, HURT_POSE_TIME], [&"duck_quack", _quack_pose_left, QUACK_POSE_TIME], [&"duck_eat", _eat_pose_left, EAT_POSE_TIME]]:
		if p[1] > 0.0 and _sprites.has(p[0]):
			return [p[0], 1.0 - p[1] / p[2]]
	return [&"", 0.0]


## Quack charge as an arc filling around the duck's feet: how loud the next
## quack will be, readable at a glance.
func _draw_charge(at: Vector2, radius: float) -> void:
	var fill := run.charge.fill()
	if fill <= 0.0:
		return
	var r := radius + 4.0
	var start := -PI * 0.5
	draw_arc(at, r, 0.0, TAU, 48, Color(Style.INK, 0.6), 3.0)
	draw_arc(at, r, start, start + TAU * fill, 48, Style.QUACK if fill < 1.0 else Style.WHITE, 2.0)


## Screen pixels per game unit (×6 at 1080p); 1 when there is no real window.
func _screen_scale() -> float:
	return maxf(1.0, get_viewport().get_final_transform().get_scale().x)


## Draws one frame of a pixel sprite strip centred on `at`. `texel` is units per
## sprite pixel; the corner is snapped to the screen grid. Flips mirror around
## the centre.
func _draw_sprite(texture: Texture2D, at: Vector2, frame: int, texel: float, flip_x := 1.0, flip_y := 1.0) -> void:
	var frames := Style.frame_count(texture)
	var fh := texture.get_size().y
	var fw := texture.get_size().x / frames
	var size := Vector2(fw, fh) * texel
	var corner := Style.snap(at - size * 0.5, _screen_scale())
	draw_set_transform(corner + size * 0.5, 0.0, Vector2(flip_x, flip_y))
	draw_texture_rect_region(texture, Rect2(-size * 0.5, size), Rect2(fw * (frame % frames), 0, fw, fh))
	draw_set_transform(Vector2.ZERO)


func _outlined_circle(at: Vector2, radius: float, fill: Color) -> void:
	draw_circle(at, radius + 1.0, Palette.INK)
	draw_circle(at, radius, fill)


## Where a duck sprite `size_y` units tall is drawn for a duck at `at`: centred
## on the hitbox, so touching looks like touching; near the top and bottom edges
## nudged in to stay fully visible.
func _duck_centre(at: Vector2, size_y: float) -> Vector2:
	var f := run.tuning.field
	return Vector2(at.x, minf(maxf(at.y, f.position.y + size_y * 0.44), f.end.y - size_y * 0.42))


## The ground the drawn duck covers, now or standing at `at`.
func duck_box(at := run.duck_pos) -> Rect2:
	var texel := Style.duck_texel(run.duck_size + 1)
	return Rect2(_duck_centre(at, DUCK_FRAME * texel) - DUCK_BODY * texel * 0.5, DUCK_BODY * texel)


func _draw_duck() -> void:
	var r := run.duck_radius() * (1.0 + 0.3 * run.charge.fill())
	var at := run.duck_pos
	if run.grace_left > 0.0 and fmod(_time, 0.4) < 0.2: # under 3 flashes a second
		return
	if _duck_texture != null:
		# Grows with each build level: a screen pixel per sprite pixel at 1080p.
		var texel := Style.duck_texel(run.duck_size + 1)
		# Shadow under the feet, which sit about 0.4 of the frame below the centre.
		_draw_shadow(at + Vector2(0, _duck_texture.get_size().y * texel * 0.38), r * 0.8)
		_draw_charge(at, run.duck_radius())
		var texture := _duck_texture
		var frame := 0
		# One-shot poses win over walking: hurt, then quack, then a gulp.
		var pose := _one_shot_pose()
		if pose[0] != &"":
			texture = _sprites[pose[0]]
			frame = mini(int(pose[1] * Style.frame_count(texture)), Style.frame_count(texture) - 1)
		elif _moving and _sprites.has(&"duck_walk"):
			texture = _sprites[&"duck_walk"]
			frame = int(_time * WALK_FPS)
		_draw_sprite(texture, _duck_centre(at, texture.get_size().y * texel), frame, texel, _facing)
		return
	_draw_shadow(at + Vector2(0, r * 0.75), r)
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
			_draw_feature(d)
		DrifterState.Kind.CURSOR:
			_draw_cursor(d)
		DrifterState.Kind.NOTIFICATION:
			_draw_notification(d)


const _LOOK_SPRITES := {
	DrifterState.Look.NULL_TAG: &"null",
	DrifterState.Look.BEETLE: &"beetle",
	DrifterState.Look.SQUIGGLE: &"squiggle",
	DrifterState.Look.SEMICOLON: &"semicolon",
}


## Leg-animation frame for a drifter, offset by position so a swarm does not
## step in unison.
func _bug_frame(d: DrifterState) -> int:
	return int(_time * BUG_FPS + absf(d.pos.x + d.pos.y) * 0.1)


## How a bug's sprite is mirrored: it faces the way it flies and lies on its
## back when knocked down. The NULL tag carries a word, so it is never
## mirrored; knocked down it is turned half way round instead.
static func bug_flip(d: DrifterState) -> Vector2:
	var down := -1.0 if d.is_knocked_down() else 1.0
	if d.look == DrifterState.Look.NULL_TAG:
		return Vector2(down, down)
	return Vector2(-1.0 if d.vel.x < 0.0 else 1.0, down)


func _draw_bug(d: DrifterState) -> void:
	var r := maxf(3.0, d.radius)
	var key := StringName("%s_%s" % [_LOOK_SPRITES.get(d.look, ""), Style.size_key(r)])
	if _sprites.has(key):
		var texture: Texture2D = _sprites[key]
		var texel := Style.texel_for(1.0)
		var flip := bug_flip(d)
		if d.is_knocked_down():
			# On its back, wriggling one sprite pixel side to side.
			var wriggle := texel if fmod(_time * 8.0 + d.pos.x, 2.0) < 1.0 else -texel
			_draw_sprite(texture, d.pos + Vector2(wriggle, 0), 0, texel, flip.x, flip.y)
		else:
			# Hops a sprite pixel or two as it flies, on the pixel grid.
			var bob := roundf(sin(_time * 6.0 + d.pos.x * 0.3) * 2.0) * texel
			_draw_sprite(texture, d.pos - Vector2(0, FLY_HEIGHT + bob), _bug_frame(d), texel, flip.x, flip.y)
		return
	if d.is_knocked_down():
		_draw_bug_legs(d.pos, r)
		match d.look:
			DrifterState.Look.BEETLE:
				_draw_beetle_belly(d.pos, r)
			DrifterState.Look.SQUIGGLE:
				_draw_squiggle(d.pos, r, true)
			DrifterState.Look.NULL_TAG:
				_draw_bug_text(d.pos, "NULL", (8 if r > 6.5 else 4), true)
			DrifterState.Look.SEMICOLON:
				_draw_bug_text(d.pos, ";", (16 if r > 6.5 else 8), true)
		return
	var at := d.pos - Vector2(0, FLY_HEIGHT)
	_draw_bug_wings(at, r)
	match d.look:
		DrifterState.Look.BEETLE:
			_draw_beetle(at, r)
		DrifterState.Look.SQUIGGLE:
			_draw_squiggle(at, r)
		DrifterState.Look.NULL_TAG:
			_draw_bug_text(at, "NULL", (8 if r > 6.5 else 4))
		DrifterState.Look.SEMICOLON:
			_draw_bug_text(at, ";", (16 if r > 6.5 else 8))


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
	var font := Style.DISPLAY
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := at + Vector2(-width * 0.5, font_size * 0.35)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, Palette.INK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.DANGER)
	if inverted:
		draw_set_transform(Vector2.ZERO)


func _draw_feature(d: DrifterState) -> void:
	if not _sprites.has(&"feature"):
		_draw_winged(d, Palette.FEATURE, Palette.WHITE)
		return
	var texel := Style.texel_for(1.0)
	if d.is_knocked_down():
		_draw_sprite(_sprites[&"feature"], d.pos, 0, texel, 1.0, -1.0)
	else:
		_draw_sprite(_sprites[&"feature"], d.pos - Vector2(0, FLY_HEIGHT), int(_time * 14.0), texel)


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
	if _sprites.has(&"cursor"):
		var texel := Style.texel_for(1.0)
		var twitch := texel if fmod(_time * 6.0, 2.0) < 1.0 else 0.0
		_draw_sprite(_sprites[&"cursor"], d.pos + Vector2(twitch, 0), _bug_frame(d), texel)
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
		# The "!" as two blocks: the font's glyph sits off-centre in its cell.
		draw_rect(Rect2(at + Vector2(-1.0, -3.0), Vector2(2.0, 3.5)), Palette.WHITE)
		draw_rect(Rect2(at + Vector2(-1.0, 1.5), Vector2(2.0, 1.5)), Palette.WHITE)


## The "Got a min?" notification sits where it really is: its body on the
## drifter's position (the same spot that bumps the duck), sliding in from the
## edge rather than waiting there pinned, the words centred in the body.
const NOTIFICATION_TEXT := "Got a min?"
const NOTIFICATION_BODY := Vector2(44, 12)
## From the body's centre to the sprite's centre: the body is the upper part
## of the 50×25 sprite, its tail and legs hang below.
const NOTIFICATION_SPRITE_OFFSET := Vector2(0, 2)


func _draw_notification(d: DrifterState) -> void:
	var body := notification_body(d.pos)
	if _sprites.has(&"bubble"):
		var texel := Style.texel_for(1.0)
		_draw_sprite(_sprites[&"bubble"], body.get_center() + NOTIFICATION_SPRITE_OFFSET, 0, texel)
	else:
		draw_rect(body.grow(1.0), Palette.INK)
		draw_rect(body, Palette.WHITE)
	draw_notification_text(self, body, _screen_scale())


## The pale body of the bubble sprite (88×24 of its 100×50 pixels, at half a
## unit per pixel), centred on `at`.
static func notification_body(at: Vector2) -> Rect2:
	return Rect2(at - NOTIFICATION_BODY * 0.5, NOTIFICATION_BODY)


## "Got a min?" centred in the bubble's body, on the screen's pixel grid.
static func draw_notification_text(ci: CanvasItem, body: Rect2, screen_scale: float) -> void:
	var w := Style.BODY.get_string_size(NOTIFICATION_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(body.get_center().x - w * 0.5, body.get_center().y + 2.5)
	ci.draw_string(Style.BODY, Style.snap(at, screen_scale), NOTIFICATION_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Style.INK)


func _draw_ring(ring: Dictionary) -> void:
	var t: float = ring["age"] / RING_TIME
	var r: float = lerpf(ring["radius"] * 0.45, ring["radius"], Juice.ease_out(t))
	var width := 4.0 * (1.0 - t) + 1.0
	var pos: Vector2 = ring["pos"]
	var glow: float = ring["glow"]
	draw_arc(pos, r, 0.0, TAU, 64, Color(Style.INK, glow), width + 2.0)
	draw_arc(pos, r, 0.0, TAU, 64, Color(Style.QUACK, glow), width)
	draw_arc(pos, r * 0.8, 0.0, TAU, 64, Color(Style.QUACK, 0.35 * (1.0 - t) * glow), width * 0.6)
	var word := quack_word_box(ring)
	if word.has_area():
		_draw_word(QUACK_WORD, word.get_center(), 8, Style.QUACK, _quack_word_scale(ring), (1.0 - t * t) * glow)


const QUACK_WORD := "QUACK!"


## The word pops in, larger for a wider wave.
func _quack_word_scale(ring: Dictionary) -> float:
	return Juice.pop(minf(1.0, ring["age"] / RING_TIME * 2.5)) * (1.0 + 0.4 * clampf(ring["radius"] / 64.0, 0.0, 1.0))


## Where a ring's "QUACK!" is drawn: above the duck, or below it under the top
## edge. Empty when the wave says nothing (a squeak has its own word) or when
## it would land on a floating word, which says more.
func quack_word_box(ring: Dictionary) -> Rect2:
	var s := _quack_word_scale(ring)
	if ring["squeak"] or s <= 0.0:
		return Rect2()
	var f := run.tuning.field
	var size := Vector2(Style.DISPLAY.get_string_size(QUACK_WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 11.0) * s
	var pos: Vector2 = ring["pos"]
	var x := clampf(pos.x, f.position.x + size.x * 0.5 + 2.0, f.end.x - size.x * 0.5 - 2.0)
	var y := maxf(pos.y - run.duck_radius() * 2.2 - 6.0, f.position.y + size.y * 0.5 + 2.0)
	var duck := duck_box()
	var box := Rect2(Vector2(x, y) - size * 0.5, size)
	if box.intersects(duck):
		box.position.y = duck.end.y + 1.0
	if box.intersects(duck) or box.end.y > f.end.y or popup_boxes().any(func(b: Rect2) -> bool: return b.intersects(box)):
		return Rect2()
	return box


## Outlined word centred on `at`, scaled by `s`. Pixel fonts stay crisp at
## their own sizes (Press Start 2P: multiples of 4; monogram: multiples of 8).
func _draw_word(text: String, at: Vector2, size: int, color: Color, s := 1.0, alpha := 1.0, font: Font = Style.DISPLAY) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var f := run.tuning.field
	var c := Vector2(
		clampf(at.x, f.position.x + w * 0.5 * s + 2.0, f.end.x - w * 0.5 * s - 2.0),
		clampf(at.y, f.position.y + size * s * 0.6 + 2.0, f.end.y - 2.0),
	)
	draw_set_transform(c, 0.0, Vector2.ONE * maxf(0.01, s))
	var base := Vector2(-w * 0.5, size * 0.35)
	var ink := Color(Style.INK, alpha)
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, ink)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, alpha))
	draw_set_transform(Vector2.ZERO)


func _draw_popup(p: Dictionary) -> void:
	var at := Vector2(p["pos"].x, _popup_y(p))
	var text: String = p["text"]
	var bad := text.ends_with("-1 LIFE") or text == "THAT WAS A FEATURE" or text.begins_with("BUILD -")
	var color := Style.DANGER if bad else (Style.GOOD if text.begins_with("+") else Style.WHITE)
	if text == "squeak..":
		color = Style.MUTED
	_draw_word(text, at, 16, color, popup_scale(p["age"]), _popup_alpha(p), Style.BODY)


func _popup_alpha(p: Dictionary) -> float:
	var alpha := 1.0 - pow(p["age"] / float(p["life"]), 4.0)
	var w: float = p["w"]
	# The duck walked under the word: let the duck show through. Why a life was
	# lost stays readable: nothing can hurt the duck for that moment.
	if not p["text"].ends_with("-1 LIFE") and duck_box().intersects(Rect2(p["pos"].x - w * 0.5, _popup_y(p) - POPUP_INK * 0.5, w, POPUP_INK)):
		alpha *= 0.35
	return alpha


## A word grows in and stops at its own size: stacked words are only a line
## apart, so an overshoot would run them into each other.
static func popup_scale(age: float) -> float:
	return minf(1.0, Juice.pop(minf(1.0, age / POPUP_TIME * 4.0)))
