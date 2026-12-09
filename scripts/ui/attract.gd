class_name Attract
extends Node2D
## Title over the running arena: what the game is, what to eat, what to avoid,
## how to play and how to start. Readable in five seconds from a booth queue.
## Then the bot's run on its own with a caption of what it is doing (so the
## queue sees a charged quack), then the leaderboard. BoothFlow decides when.

var flow: BoothFlow
var scores: Scores
## Returns the bot's Run (or null) for the demo caption.
var run_source: Callable = func() -> Run: return null

## Run clock when the bot last let go of a charge; tracked per run.
var _released_at := -INF
var _was_charging := false
var _charging := false
var _since_release := INF
var _tracked: Run
## The demo strip sits at the bottom, or at the top while the duck is low,
## so it never covers the duck. Two lines apart, so it does not flicker.
var strip_on_top := false
const STRIP_UP_BELOW := 125.0
const STRIP_DOWN_ABOVE := 75.0


## Caption for the demo strip: what the bot is doing right now.
static func demo_caption(charging: bool, since_release: float) -> String:
	if charging:
		return "hold the button: the quack grows"
	if since_release < 1.0:
		return "let go: QUACK! the bugs fall down"
	if since_release < 3.0:
		return "walk over them to eat them"
	return "arrows walk, the button quacks"


## Follows the bot's charge on the run's own clock.
func track(run: Run) -> void:
	if run != _tracked:
		_tracked = run
		_released_at = -INF
		_was_charging = false
	if run == null:
		_charging = false
		_since_release = INF
		return
	_charging = run.charge.is_charging()
	if _was_charging and not _charging:
		_released_at = run.elapsed
	_was_charging = _charging
	_since_release = run.elapsed - _released_at
	if run.duck_pos.y > STRIP_UP_BELOW:
		strip_on_top = true
	elif run.duck_pos.y < STRIP_DOWN_ABOVE:
		strip_on_top = false


func caption() -> String:
	return demo_caption(_charging, _since_release)


func _draw() -> void:
	track(run_source.call() as Run)
	var today := scores.today_start() if scores != null else 0
	var phase := flow.attract_phase(today) if flow != null and scores != null else BoothFlow.AttractPhase.TITLE
	match phase:
		BoothFlow.AttractPhase.BOARD:
			Leaderboard.paint(self, scores.table, today, 0, Leaderboard.Footer.PROMPT, -1, 0.55)
		BoothFlow.AttractPhase.DEMO:
			_draw_demo()
		_:
			_draw_title()


## The bot's run uncovered, with one strip: the caption and the prompt.
func _draw_demo() -> void:
	var top := 12.0 if strip_on_top else 154.0
	draw_rect(Rect2(0, top, ScreenKit.W, 26), Color(Style.BG, 0.85))
	var edge := top + 26.0 if strip_on_top else top
	draw_line(Vector2(0, edge), Vector2(ScreenKit.W, edge), Style.BAR_EDGE, 1.0)
	ScreenKit.text(self, "// " + caption(), Vector2(0, top + 11), 16, Style.QUACK if _charging else Style.TEXT, ScreenKit.W)
	ScreenKit.prompt(self, "PRESS", "TO PLAY", top + 22)


func _draw_title() -> void:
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
