class_name Juice
extends Object
## Pure motion helpers for game feel: screen shake, squash and stretch, pops.
## No nodes, so they are easy to test.

## Screen shake offset for a trauma level 0..1 at time t. Trauma is squared so
## small hits barely move the screen and big ones really do.
static func shake(trauma: float, t: float, max_offset := 3.0) -> Vector2:
	var k := clampf(trauma, 0.0, 1.0)
	k *= k
	return Vector2(sin(t * 47.0) + 0.5 * sin(t * 83.0), cos(t * 53.0) + 0.5 * cos(t * 71.0)) * (max_offset * k / 1.5)


## Trauma after `dt` seconds of decay.
static func decay(trauma: float, dt: float, per_second := 3.0) -> float:
	return maxf(0.0, trauma - per_second * dt)


## Walk bob: a gentle squash and stretch while moving. Area stays roughly equal.
static func walk_scale(moving: bool, t: float, amount := 0.07) -> Vector2:
	if not moving:
		return Vector2.ONE
	var s := sin(t * 18.0) * amount
	return Vector2(1.0 - s, 1.0 + s)


## Charge squash: the duck crouches as the quack charges, wider and lower.
static func charge_scale(fill: float) -> Vector2:
	var f := clampf(fill, 0.0, 1.0)
	return Vector2(1.0 + 0.12 * f, 1.0 - 0.12 * f)


## Pop-in scale for text and stickers: overshoots, then settles at 1.
static func pop(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	if x >= 1.0:
		return 1.0
	return 1.0 + 2.2 * pow(1.0 - x, 2.0) * sin(x * PI * 1.5) - pow(1.0 - x, 3.0)


## Ease out: fast start, soft end.
static func ease_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)
