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

@export_group("Field")
## Play area under the 12 px HUD strip.
@export var field: Rect2 = Rect2(0, 12, 320, 168)

@export_group("Spawning")
## Seconds between new arrivals at level 1.
@export var spawn_interval_base: float = 0.8
## How much sooner they arrive per level.
@export var spawn_interval_step: float = 0.04
## Fastest arrival rate.
@export var spawn_interval_min: float = 0.35
## Shares of bug / feature / cursor / notification, one row per level 1..5 (5 = every later level).
@export var kind_weights: Array[PackedInt32Array] = [
	PackedInt32Array([100, 0, 0, 0]),
	PackedInt32Array([75, 25, 0, 0]),
	PackedInt32Array([60, 25, 15, 0]),
	PackedInt32Array([50, 25, 15, 10]),
	PackedInt32Array([40, 30, 18, 12]),
]
## Max angle off straight-in for an arrival (degrees).
@export var spawn_angle_jitter_deg: float = 18.0
## Slow, gentle opening: length (s) and speed factor. No large bugs in it.
@export var opening_time: float = 8.0
@export var opening_speed: float = 0.6
## From this level on, everything gets faster by speedup_per_level each level.
@export var speedup_from_level: int = 5
@export var speedup_per_level: float = 0.06

@export_group("Cast")
## Small, medium, large bug.
@export var bug_radius: PackedFloat32Array = PackedFloat32Array([4.0, 6.0, 8.0])
@export var bug_value: PackedInt32Array = PackedInt32Array([1, 2, 4])
@export var bug_speed: PackedFloat32Array = PackedFloat32Array([40.0, 32.0, 24.0])
@export var bug_size_weights: PackedInt32Array = PackedInt32Array([50, 35, 15])
## Beetle, red squiggle, NULL, missing semicolon.
@export var bug_look_weights: PackedInt32Array = PackedInt32Array([55, 15, 15, 15])
@export var feature_radius: float = 6.0
@export var feature_speed: float = 36.0
@export var cursor_radius: float = 6.0
@export var cursor_speed: float = 45.0
## Seconds a cursor is shown at the edge before it moves in.
@export var cursor_warning: float = 0.6
@export var notification_radius: float = 10.0
@export var notification_speed: float = 30.0

@export_group("Duck")
## Radius and walking speed for each of the four sizes. The radius matches the
## drawn duck body (about 22 sprite pixels at that size's scale), so what
## overlaps on screen is what touches.
@export var duck_radius: PackedFloat32Array = PackedFloat32Array([7.5, 11.0, 14.5, 18.0])
## Smaller core that hazards must reach (cursors, notifications, stepping on a
## butterfly): grazing the edge of the drawn duck does not hurt.
@export var duck_hurt_radius: PackedFloat32Array = PackedFloat32Array([7.0, 9.0, 12.0, 15.0])
@export var duck_speed: PackedFloat32Array = PackedFloat32Array([72.0, 66.0, 60.0, 54.0])
@export var lives: int = 3
## Seconds of safety after losing a life.
@export var respawn_grace: float = 1.5
## A notification pushes the duck: how long, how fast (px/s).
@export var bump_time: float = 0.5
@export var bump_speed: float = 120.0

@export_group("Rules")
## Seconds a knocked-down bug or feature lies on its back.
@export var stun_time: float = 2.5
## Hitbox of hazards as a share of their radius (forgiving).
@export var hazard_hit_scale: float = 0.8
## Reach for food as a share of its radius (generous).
@export var food_hit_scale: float = 1.2
## Bugs from one quack, all eaten before any wakes, that make a combo.
@export var combo_min: int = 3
## Hard cap on a run, seconds ("18:00, workday over"). The booth menu overrides it.
@export var run_time_cap: float = 90.0
## Seconds without any input that end a run (the player walked away).
@export var idle_limit: float = 20.0
## Drifters this far outside the field are removed.
@export var despawn_margin: float = 24.0
## Playtest switch: the quack eats everything in its wave at once (bugs and
## features), instead of knocking things down to be walked over.
@export var quack_eats: bool = false

@export_group("Booth")
## Seconds before a quiet name-entry screen accepts the letters currently shown.
@export var screen_idle_limit: float = 15.0
## Maximum time the result logbook is shown.
@export var result_time: float = 6.0
## The result logbook cannot be skipped during this first second.
@export var result_lock: float = 1.0
## A new booth screen takes the button only once it has been let go this long
## on that screen, so a player still mashing from the run cannot skip the
## result, the name and the board straight into a new run.
@export var press_rest: float = 0.5
## Maximum time the leaderboard is shown.
@export var board_time: float = 6.0
## Attract: seconds of the title over the bot's run.
@export var attract_title_time: float = 7.0
## Attract: seconds of the bot's run on its own, so passers-by see a charged quack.
@export var attract_demo_time: float = 8.0
## Attract: seconds of the inline leaderboard (skipped when there is none to show).
@export var attract_board_time: float = 5.0
