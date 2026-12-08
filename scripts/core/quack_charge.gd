class_name QuackCharge
extends RefCounted
## The quack button. Holding charges a wider wave; holding too long fizzles
## into a small squeak. A short cooldown stops button mashing.

var _tuning: Tuning
var _charging := false
var _held := 0.0
var _cooldown := 0.0


func _init(tuning: Tuning) -> void:
	_tuning = tuning


func is_charging() -> bool:
	return _charging


## Charge progress 0..1 while charging, 0 otherwise.
func fill() -> float:
	if not _charging:
		return 0.0
	return clampf(_held / _tuning.quack_charge_time, 0.0, 1.0)


## Starts charging. False while cooling down or already charging.
func press() -> bool:
	if _charging or _cooldown > 0.0:
		return false
	_charging = true
	_held = 0.0
	return true


## Advances time. Returns the squeak radius on the frame an overheld charge
## fizzles, otherwise 0.
func tick(dt: float) -> float:
	_cooldown = maxf(_cooldown - dt, 0.0)
	if not _charging:
		return 0.0
	_held += dt
	if _held > _tuning.quack_charge_time + _tuning.quack_overhold:
		_finish()
		return _tuning.quack_radius_min
	return 0.0


## Releases the button. Returns the wave radius, or 0 if nothing was charging.
func release() -> float:
	if not _charging:
		return 0.0
	var radius := lerpf(_tuning.quack_radius_min, _tuning.quack_radius_max, fill())
	_finish()
	return radius


## Drops the charge with no wave and no cooldown (the duck got bumped).
func cancel() -> void:
	_charging = false
	_held = 0.0


func _finish() -> void:
	_charging = false
	_held = 0.0
	_cooldown = _tuning.quack_cooldown
