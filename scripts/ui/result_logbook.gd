class_name ResultLogbook
extends Node2D
## End of the workday: why the run ended, the score, and every bug eaten taped
## into the build log as a pixel sticker.

var eaten: Array[Dictionary] = []
var score := 0
var cause := &""
## What took the last life lost: &"cursor", &"build_failed" or &"" (none lost).
var last_loss := &""
## Shows the prompt only once the button counts; null shows it at once.
var flow: BoothFlow

const COLUMNS := 10
const ROWS := 3


func _draw() -> void:
	ScreenKit.backdrop(self)
	var box := Rect2(16, 8, 288, 164)
	ScreenKit.panel(self, box, "build.log")
	ScreenKit.title(self, cause_text(cause, last_loss), 36, 8, cause_color(cause))
	ScreenKit.text(self, tally_text(eaten.size(), score), Vector2(0, 54), 16, Style.DUCK, ScreenKit.W)
	var count := mini(eaten.size(), COLUMNS * ROWS)
	for i in count:
		_draw_sticker(i, eaten[i])
	if eaten.is_empty():
		ScreenKit.text(self, "nothing made it into the log", Vector2(0, 100), 16, Style.MUTED, ScreenKit.W)
	if eaten.size() > count:
		ScreenKit.text(self, "+%d more" % (eaten.size() - count), Vector2(0, 144), 16, Style.MUTED, ScreenKit.W)
	if flow == null or flow.result_takes_press():
		ScreenKit.prompt(self, "PRESS", "TO CONTINUE", 160)


## A bug sticker with a strip of tape across its top, slightly askew per slot.
func _draw_sticker(index: int, entry: Dictionary) -> void:
	var at := Vector2(38 + (index % COLUMNS) * 27, 76 + (index / COLUMNS) * 22)
	var size := ScreenKit.sprite(self, ScreenKit.bug_key(entry), at, 1.0, 0)
	var tilt := -1.0 if index % 2 == 0 else 1.0
	var top := at.y - maxf(size.y * 0.5, 4.0) + 1.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(at.x - 5, top - 1 + tilt * 0.5), Vector2(at.x + 5, top - 1 - tilt * 0.5),
		Vector2(at.x + 5, top + 1.5 - tilt * 0.5), Vector2(at.x - 5, top + 1.5 + tilt * 0.5),
	]), Color(1.0, 0.95, 0.8, 0.45))


## Bugs are counted as they are taped in; the score is points (a large bug is
## worth 4, a combo adds more), so the two are told apart.
static func tally_text(bugs: int, points: int) -> String:
	return "%d %s FIXED - SCORE %d" % [bugs, "BUG" if bugs == 1 else "BUGS", points]


## The run stops the moment the last life goes, before the arena can show its
## "CURSOR! -1 LIFE", so the reason is named here.
static func cause_text(why: StringName, loss := &"") -> String:
	match why:
		&"workday_over":
			# Lasting the whole day is the best ending there is.
			return "18:00. YOU SHIPPED IT"
		&"build_failed":
			return "BUILD FAILED"
		&"no_lives":
			match loss:
				&"cursor":
					return "CURSOR! NO LIVES LEFT"
				&"build_failed":
					return "BUILD FAILED. NO LIVES LEFT"
			return "NO LIVES LEFT"
		_:
			return "RUN COMPLETE"


static func cause_color(why: StringName) -> Color:
	match why:
		&"workday_over":
			return Style.GOOD
		&"build_failed", &"no_lives":
			return Style.DANGER
		_:
			return Style.QUACK
