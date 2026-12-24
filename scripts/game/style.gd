class_name Style
extends Object
## The pixel look: a dark code editor with pixel-art characters made in PixelLab.
## Fonts, colours and sprite paths live here so screens share one look.
## (Named Style, not Look, because DrifterState already has a Look enum.)
##
## Pixel grid: game logic is 320×180 units and the window scales by a whole
## number (×6 at 1080p). One sprite pixel (texel) is half a unit, so 3 screen
## pixels at 1080p. Sprites keep that size in units in every window, because
## the hitboxes are in units: where it is not a whole number of screen pixels
## (×4 at 720p) some sprite pixels are a screen pixel wider than others.

## Monospace pixel font for HUD, labels and code. Crisp at multiples of 8.
const BODY: FontFile = preload("res://assets/fonts/monogram.ttf")
## Chunky pixel font for big shouted words. Crisp at multiples of 4.
const DISPLAY: FontFile = preload("res://assets/fonts/PressStart2P-Regular.ttf")
## Kept for the editor's code look.
const MONO: FontFile = BODY

## Units per sprite pixel at normal size.
const TEXEL := 0.5

# Editor
const BG := Color("#16181f")
const GUTTER := Color("#1c1f28")
const LINE_NO := Color("#4a5068")
const CURRENT_LINE := Color(1.0, 1.0, 1.0, 0.04)
const BAR := Color("#0f1116")
const BAR_EDGE := Color("#2a2e3b")
## Syntax colours of the background code, muted so characters stay on top.
const SYNTAX: Array[Color] = [Color("#c792ea66"), Color("#82aaff66"), Color("#c3e88d55"), Color("#f7a76c55"), Color("#8b93ad55")]

# Characters and feedback
const INK := Color("#141622")
const WHITE := Color("#ffffff")
const TEXT := Color("#e8ecf8")
const MUTED := Color("#8b93ad")
const DUCK := Color("#ffd84a")
const QUACK := Color("#ffb21e")
const DANGER := Color("#ff4d5e")
const GOOD := Color("#5be37d")
const SHADOW := Color(0.0, 0.0, 0.0, 0.35)

## Sprite sheets are horizontal strips of square frames.
const SPRITES := {
	&"duck_idle": "res://assets/sprites/duck-idle.png",
	&"duck_walk": "res://assets/sprites/duck-walk.png",
	&"duck_quack": "res://assets/sprites/duck-quack.png",
	&"duck_eat": "res://assets/sprites/duck-eat.png",
	&"duck_hurt": "res://assets/sprites/duck-hurt.png",
	&"null_s": "res://assets/sprites/null-s.png",
	&"null_m": "res://assets/sprites/null-m.png",
	&"null_l": "res://assets/sprites/null-l.png",
	&"feature": "res://assets/sprites/feature.png",
	&"bubble": "res://assets/sprites/bubble.png",
	&"beetle_s": "res://assets/sprites/beetle-s.png",
	&"beetle_m": "res://assets/sprites/beetle-m.png",
	&"beetle_l": "res://assets/sprites/beetle-l.png",
	&"squiggle_s": "res://assets/sprites/squiggle-s.png",
	&"squiggle_m": "res://assets/sprites/squiggle-m.png",
	&"squiggle_l": "res://assets/sprites/squiggle-l.png",
	&"semicolon_s": "res://assets/sprites/semicolon-s.png",
	&"semicolon_m": "res://assets/sprites/semicolon-m.png",
	&"semicolon_l": "res://assets/sprites/semicolon-l.png",
	&"cursor": "res://assets/sprites/cursor.png",
	&"life": "res://assets/sprites/life.png",
}


## Loads every sprite that exists; missing ones are simply absent, so callers
## fall back to drawing shapes.
static func load_sprites(paths: Dictionary = SPRITES) -> Dictionary:
	var out := {}
	for key in paths:
		var path: String = paths[key]
		if ResourceLoader.exists(path):
			out[key] = load(path) as Texture2D
	return out


## Wide sprites that are one picture, not a strip of square frames.
const SINGLE_FRAME := ["res://assets/sprites/bubble.png"]


## Number of square frames in a horizontal strip.
static func frame_count(texture: Texture2D) -> int:
	if texture.resource_path in SINGLE_FRAME:
		return 1
	var s := texture.get_size()
	return maxi(1, int(s.x / s.y))


## Size key for a bug of this radius: small, medium or large sprite.
static func size_key(radius: float) -> String:
	if radius <= 4.5:
		return "s"
	if radius <= 6.5:
		return "m"
	return "l"


## The scale sprite sizes are drawn for: there a texel is a whole number of
## screen pixels.
const ART_SCALE := 6.0


## Units per texel for a sprite grown by `growth` (1 = normal).
static func texel_for(growth: float) -> float:
	return maxf(1.0, roundf(TEXEL * ART_SCALE * maxf(growth, 0.0))) / ART_SCALE


## Units per texel for the duck at build level `level` (1-based): 2 screen
## pixels per sprite pixel at level 1 on a 1080p screen, one more per level,
## up to the fourth size (the hitbox stops growing there too).
const DUCK_SIZES := 4


static func duck_texel(level: int) -> float:
	return float(1 + clampi(level, 1, DUCK_SIZES)) / ART_SCALE


## Snaps a point to the screen-pixel grid so sprites never straddle pixels.
static func snap(at: Vector2, screen_scale: float) -> Vector2:
	return (at * screen_scale).round() / screen_scale
