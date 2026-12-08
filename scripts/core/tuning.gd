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
