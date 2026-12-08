class_name DemoPilot
extends RefCounted
## A dumb scripted player for recording frames with --write-movie: wanders in
## a slow figure eight and quacks on a timer. The real attract-mode bot comes later.

var _t := 0.0


func read() -> Dictionary:
	_t += 1.0 / 60.0
	var move := Vector2(cos(_t * 0.9), sin(_t * 1.8)).normalized()
	var phase := fmod(_t, 1.6)
	return {"move": move if phase < 1.0 else Vector2.ZERO, "quack": phase >= 1.0 and phase < 1.4}
