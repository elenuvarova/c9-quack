class_name Leaderboard
extends Node2D
## Today's top ten as a commit log, plus the best score of all time.

var table: ScoreTable
var today_start := 0
var last_rank := 0



func _draw() -> void:
	ScreenKit.backdrop(self)
	var box := Rect2(40, 6, 240, 168)
	ScreenKit.panel(self, box, "git log --today")
	ScreenKit.title(self, "TODAY'S FIXES", 30, 8, Style.QUACK)
	if table == null:
		return
	var rows := table.top(10, today_start)
	if rows.is_empty():
		ScreenKit.text(self, "no scores yet. be the first", Vector2(0, 80), 16, Style.MUTED, ScreenKit.W)
	for i in rows.size():
		var y := 47.0 + i * 10.0
		var row: Dictionary = rows[i]
		var mine := i + 1 == last_rank
		if mine:
			draw_rect(Rect2(box.position.x + 4, y - 7.5, box.size.x - 8, 9.5), Color(Style.GOOD, 0.16))
			draw_rect(Rect2(box.position.x + 4, y - 7.5, 1.5, 9.5), Style.GOOD)
		ScreenKit.text(self, "#%d" % (i + 1), Vector2(64, y), 16, Style.GOOD if mine else Style.MUTED)
		ScreenKit.text(self, String(row["name"]), Vector2(96, y), 16, Style.TEXT)
		draw_string(Style.BODY, Vector2(150, y), str(row["score"]), HORIZONTAL_ALIGNMENT_RIGHT, 106, 16, Style.DUCK)
	var best := table.top(1)
	if not best.is_empty():
		draw_line(Vector2(56, 152), Vector2(264, 152), Style.BAR_EDGE, 1.0)
		ScreenKit.text(self, "all-time best: %s  %d" % [best[0]["name"], best[0]["score"]], Vector2(0, 165), 16, Style.MUTED, ScreenKit.W)
