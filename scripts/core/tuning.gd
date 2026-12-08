class_name Tuning
extends Resource
## Every balance number in the game. The live values are in res://data/tuning.tres;
## the defaults here are the design's starting values (docs/design.md).

@export_group("Build bar")
## Points needed to finish level 1.
@export var level_goal_base: int = 12
## Extra points needed for each later level.
@export var level_goal_step: int = 4
## Build points a stepped-on butterfly removes.
@export var feature_penalty: int = 3

@export_group("Quack")
## Wave radius of a tap, and of the sad squeak after holding too long (px).
@export var quack_radius_min: float = 22.0
## Wave radius after a full charge (px).
@export var quack_radius_max: float = 64.0
## Seconds of holding to reach the full wave.
@export var quack_charge_time: float = 1.0
## Seconds past full charge before the quack fizzles into a squeak.
@export var quack_overhold: float = 0.6
## Seconds after a quack before the next one can start.
@export var quack_cooldown: float = 0.25
