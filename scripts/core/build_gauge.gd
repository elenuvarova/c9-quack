class_name BuildGauge
extends RefCounted
## The build bar. Eaten bugs fill it; a full bar is a level up and starts over.
## A stepped-on "feature" drains it, and costs a life when it is already empty.

enum Outcome { NONE, LEVEL_UP, LIFE_LOST }

var points: int = 0
var level: int = 1

var _tuning: Tuning


func _init(tuning: Tuning) -> void:
	_tuning = tuning


func goal() -> int:
	return _tuning.level_goal_base + _tuning.level_goal_step * (level - 1)


func fill() -> float:
	return float(points) / float(goal())


func add(amount: int) -> Outcome:
	points += amount
	if points < goal():
		return Outcome.NONE
	points -= goal()
	level += 1
	return Outcome.LEVEL_UP


func spoil(amount: int) -> Outcome:
	if points == 0:
		return Outcome.LIFE_LOST
	points = maxi(points - amount, 0)
	return Outcome.NONE
