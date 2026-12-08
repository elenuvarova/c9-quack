class_name Attract
extends Node2D
## Title over the running arena: what the game is, what to eat, what to avoid,
## how to play and how to start. Readable in five seconds from a booth queue.
## Every few seconds the leaderboard takes the title's place (BoothFlow decides when).

var flow: BoothFlow
var scores: Scores


func _draw() -> void:
	var today := scores.today_start() if scores != null else 0
	if flow != null and scores != null and flow.attract_board_visible(today):
		Leaderboard.paint(self, scores.table, today, 0, Leaderboard.Footer.PROMPT, -1, 0.55)
		return
	ScreenKit.backdrop(self, 0.55)
	var box := Rect2(40, 16, 240, 150)
	ScreenKit.panel(self, box, "quack.gd")
	# Title with the duck beside it.
	ScreenKit.sprite(self, &"duck_walk", Vector2(98, 46), 1.0, -1, 12.0)
	draw_string_outline(Style.DISPLAY, Vector2(122, 54), "QUACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, Style.INK)
	draw_string(Style.DISPLAY, Vector2(122, 54), "QUACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.DUCK)
	ScreenKit.text(self, "fix the build before 18:00", Vector2(0, 74), 16, Style.TEXT, ScreenKit.W)
	# What to eat, what to avoid.
	ScreenKit.text(self, "eat", Vector2(52, 92), 16, Style.GOOD, 108)
	for i in 4:
		ScreenKit.sprite(self, [&"beetle_m", &"squiggle_m", &"semicolon_m", &"null_m"][i], Vector2(70 + i * 24, 107))
	ScreenKit.text(self, "avoid", Vector2(170, 92), 16, Style.DANGER, 96)
	ScreenKit.sprite(self, &"feature", Vector2(184, 107), 1.0, -1, 14.0)
	ScreenKit.sprite(self, &"cursor", Vector2(206, 107))
	ScreenKit.sprite(self, &"bubble", Vector2(240, 107), 0.5, 0)
	# Controls, then the prompt.
	ScreenKit.text(self, "arrows: walk", Vector2(0, 128), 16, Style.MUTED, ScreenKit.W)
	ScreenKit.text(self, "hold the button, let go: quack", Vector2(0, 139), 16, Style.MUTED, ScreenKit.W)
	ScreenKit.prompt(self, "PRESS", "TO START", 157)
