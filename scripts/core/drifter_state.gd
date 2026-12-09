class_name DrifterState
extends RefCounted
## One thing crossing the screen in a straight line: a bug, a butterfly
## (feature), a mouse cursor or a "Got a minute?" notification.

enum Kind { BUG, FEATURE, CURSOR, NOTIFICATION }
enum Look { BEETLE, SQUIGGLE, NULL_TAG, SEMICOLON }

const SMALL := 0
const MEDIUM := 1
const LARGE := 2

## Below this, a countdown counts as finished (float sums rarely land on 0).
const _EPS := 0.0001

var kind: Kind = Kind.BUG
var look: Look = Look.BEETLE
var size: int = SMALL
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var radius := 4.0
## Points for a bug.
var value := 1
## Seconds left lying knocked down.
var stun_left := 0.0
## Seconds left waiting at the edge before moving (cursor warning).
var warn_left := 0.0


## Bugs and features fly; a quack knocks bugs down for a while. Cursors and
## notifications are on the ground all the time.
func is_airborne() -> bool:
	return (kind == Kind.BUG or kind == Kind.FEATURE) and stun_left <= 0.0


func is_knocked_down() -> bool:
	return stun_left > 0.0


func knock_down(seconds: float) -> void:
	stun_left = seconds


func advance(dt: float) -> void:
	dt = _consume_warn(dt)
	dt = _consume_stun(dt)
	pos += vel * dt


func _consume_warn(dt: float) -> float:
	if warn_left <= 0.0:
		return dt
	warn_left -= dt
	if warn_left > _EPS:
		return 0.0
	var leftover := -warn_left
	warn_left = 0.0
	return maxf(leftover, 0.0)


func _consume_stun(dt: float) -> float:
	if stun_left <= 0.0:
		return dt
	stun_left -= dt
	if stun_left > _EPS:
		return 0.0
	var leftover := -stun_left
	stun_left = 0.0
	return maxf(leftover, 0.0)
