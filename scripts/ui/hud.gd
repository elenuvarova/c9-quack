class_name Hud
extends Node2D
## Top strip, ConSumo-style: lives on the left, the build bar in the middle,
## bugs fixed on the right. A workday clock runs 09:00 → 18:00 over the run cap.
## Drawn as the editor's title bar.

const STRIP := Rect2(0, 0, 320, 12)
const BAR := Rect2(132, 3.5, 92, 5)

var run: Run
var _duck_head: Texture2D


func _ready() -> void:
	_duck_head = Style.load_sprites().get(&"life")


func _draw() -> void:
	draw_rect(STRIP, Style.BAR)
	draw_line(Vector2(0, STRIP.end.y), Vector2(STRIP.end.x, STRIP.end.y), Style.BAR_EDGE, 0.5)
	if run == null:
		return
	# Lives: small pixel ducks, greyed out once lost.
	for i in run.tuning.lives:
		var at := Vector2(7 + i * 11, 6)
		var alive := i < run.lives
		if _duck_head != null:
			var scale := maxf(1.0, get_viewport().get_final_transform().get_scale().x)
			var size := _duck_head.get_size() * Style.texel_for(1.0, scale)
			var tint := Color.WHITE if alive else Color(1, 1, 1, 0.18)
			draw_texture_rect(_duck_head, Rect2(Style.snap(at - size * 0.5, scale), size), false, tint)
		else:
			draw_circle(at, 3.0, Style.DANGER if alive else Style.LINE_NO)
	draw_string(Style.BODY, Vector2(40, 9.5), clock_text(run.elapsed, run.tuning.run_time_cap), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.TEXT)
	draw_string(Style.BODY, Vector2(BAR.position.x - 24, 8.5), "BUILD", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Style.MUTED)
	draw_rect(BAR, Style.BAR_EDGE)
	var fill := Rect2(BAR.position, Vector2(BAR.size.x * run.gauge.fill(), BAR.size.y))
	draw_rect(fill, Style.GOOD)
	draw_string(Style.BODY, Vector2(BAR.end.x + 4, 8.5), "L%d" % run.gauge.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Style.MUTED)
	draw_string(Style.BODY, Vector2(0, 9.5), "%d FIXED" % run.score, HORIZONTAL_ALIGNMENT_RIGHT, 316, 16, Style.DUCK)


## "09:00" at the start, "18:00" at the cap.
static func clock_text(elapsed: float, cap: float) -> String:
	var minutes := int(9 * 60 + 9 * 60 * clampf(elapsed / cap, 0.0, 1.0))
	return "%02d:%02d" % [minutes / 60, minutes % 60]
