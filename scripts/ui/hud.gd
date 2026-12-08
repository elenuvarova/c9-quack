class_name Hud
extends Node2D
## Top strip, ConSumo-style: lives on the left, the build bar in the middle,
## bugs fixed on the right. A workday clock runs 09:00 → 18:00 over the run cap.

const STRIP := Rect2(0, 0, 320, 12)
const BAR := Rect2(116, 3, 88, 6)

var run: Run


func _draw() -> void:
	draw_rect(STRIP, Palette.INK)
	if run == null:
		return
	var font := ThemeDB.fallback_font
	for i in run.tuning.lives:
		var c := Palette.DANGER if i < run.lives else Palette.CODE_DARK
		draw_circle(Vector2(7 + i * 9, 6), 3.0, c)
	draw_string(font, Vector2(36, 9), clock_text(run.elapsed, run.tuning.run_time_cap), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.CODE)
	draw_rect(BAR, Palette.CODE_DARK)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * run.gauge.fill(), BAR.size.y)), Palette.GOOD)
	draw_string(font, Vector2(BAR.end.x + 4, 9), "L%d" % run.gauge.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.CODE)
	draw_string(font, Vector2(0, 9), "BUGS %d" % run.score, HORIZONTAL_ALIGNMENT_RIGHT, 316, 8, Palette.WHITE)


## "09:00" at the start, "18:00" at the cap.
static func clock_text(elapsed: float, cap: float) -> String:
	var minutes := int(9 * 60 + 9 * 60 * clampf(elapsed / cap, 0.0, 1.0))
	return "%02d:%02d" % [minutes / 60, minutes % 60]
