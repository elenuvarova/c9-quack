class_name Leaderboard
extends Node2D
## Today's top ten as a commit log, plus the best score of all time. Drawn as
## its own screen after a run, inside the attract screen, and in the window on
## a second monitor; `paint` holds the drawing so all three look the same.

## X positions of the dots between a name and its score, every 4 units.
static func leader_dots(from: float, to: float) -> Array[float]:
	var out: Array[float] = []
	var x := from
	while x <= to - 1.0:
		out.append(x)
		x += 4.0
	return out


## What goes under the table: nothing, the start prompt (attract), or the
## score of the run in progress (second-monitor window).
enum Footer { NONE, PROMPT, LIVE }

var table: ScoreTable
var today_start := 0
var last_rank := 0
var footer := Footer.NONE
## The window's prompt: false while a press would not start a game.
var inviting := true
## Score of the run being played, or -1 when nobody is playing.
var live_score := -1
## Score of the player who just finished, or -1; shown under the ten when it
## did not make them.
var own_score := -1


func _draw() -> void:
	paint(self, table, today_start, last_rank, footer, live_score, 1.0, inviting)
	if shows_own_row(last_rank, own_score):
		_draw_own_row()


static func shows_own_row(rank: int, own: int) -> bool:
	return rank <= 0 and own >= 0


## A player outside the ten still finds their score, lit like a ranked row.
func _draw_own_row() -> void:
	var y := 148.5
	draw_rect(Rect2(44, y - 7.5, 232, 9.5), Color(Style.GOOD, 0.16))
	draw_rect(Rect2(44, y - 7.5, 1.5, 9.5), Style.GOOD)
	ScreenKit.text(self, "YOU", Vector2(96, y), 16, Style.TEXT)
	draw_string(Style.BODY, Vector2(150, y), str(own_score), HORIZONTAL_ALIGNMENT_RIGHT, 106, 16, Style.DUCK)
	var dots_to := 256.0 - Style.BODY.get_string_size(str(own_score), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x - 5.0
	for x in leader_dots(122.0, dots_to):
		draw_rect(Rect2(x, y - 2.0, 1.0, 1.0), Color(Style.LINE_NO, 0.9))


static func paint(ci: CanvasItem, table: ScoreTable, today_start: int, last_rank := 0, footer := Footer.NONE, live_score := -1, backdrop := 1.0, inviting := true) -> void:
	ScreenKit.backdrop(ci, backdrop)
	var box := Rect2(40, 6, 240, 168)
	ScreenKit.panel(ci, box, "git log --today")
	ScreenKit.title(ci, "TODAY’S BEST", 30, 8, Style.QUACK)
	if table == null:
		return
	var rows := table.top(10, today_start)
	if rows.is_empty():
		ScreenKit.text(ci, "no scores yet. be the first", Vector2(0, 80), 16, Style.MUTED, ScreenKit.W)
	for i in rows.size():
		var y := 46.0 + i * 10.0
		var row: Dictionary = rows[i]
		var mine := i + 1 == last_rank
		if mine:
			ci.draw_rect(Rect2(box.position.x + 4, y - 7.5, box.size.x - 8, 9.5), Color(Style.GOOD, 0.16))
			ci.draw_rect(Rect2(box.position.x + 4, y - 7.5, 1.5, 9.5), Style.GOOD)
		ScreenKit.text(ci, "#%d" % (i + 1), Vector2(64, y), 16, Style.GOOD if mine else Style.MUTED)
		ScreenKit.text(ci, String(row["name"]), Vector2(96, y), 16, Style.TEXT)
		var score := str(row["score"])
		ci.draw_string(Style.BODY, Vector2(150, y), score, HORIZONTAL_ALIGNMENT_RIGHT, 106, 16, Style.DUCK)
		# Dot leaders carry the eye from the name across to its score.
		var dots_to := 256.0 - Style.BODY.get_string_size(score, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x - 5.0
		for x in leader_dots(122.0, dots_to):
			ci.draw_rect(Rect2(x, y - 2.0, 1.0, 1.0), Color(Style.LINE_NO, 0.9 if mine else 0.7))
	# With a footer the all-time line moves up to make room for it.
	var best_y := 165.0 if footer == Footer.NONE else 153.0
	var best := table.top(1)
	if not best.is_empty():
		ci.draw_line(Vector2(56, best_y - 11), Vector2(264, best_y - 11), Style.BAR_EDGE, 1.0)
		ScreenKit.text(ci, "all-time best: %s  %d" % [best[0]["name"], best[0]["score"]], Vector2(0, best_y), 16, Style.MUTED, ScreenKit.W)
	match footer_kind(footer, live_score, inviting):
		&"prompt":
			ScreenKit.prompt(ci, "PRESS", Attract.prompt_words("TO START", Controls.keyboard_only()) if footer == Footer.PROMPT else "TO PLAY", 167)
		&"score":
			ScreenKit.text(ci, "now playing: SCORE %d" % live_score, Vector2(0, 167), 16, Style.DUCK, ScreenKit.W)


## What goes under the table: &"prompt", &"score" or &"" (nothing). The
## second-monitor window invites the queue only while a press would start a game.
static func footer_kind(footer: Footer, live_score: int, inviting := true) -> StringName:
	match footer:
		Footer.PROMPT:
			return &"prompt"
		Footer.LIVE:
			if live_score >= 0:
				return &"score"
			return &"prompt" if inviting else &""
	return &""
