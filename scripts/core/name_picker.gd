class_name NamePicker
extends RefCounted
## Three-letter A–Z selector, arcade style: up/down change the letter (held,
## they repeat), left/right move between letters, and the button moves to the
## next letter, saving on the third.

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Names the public board never shows: they are saved as QUACK_NAME instead.
## English swear words and slurs, a few in Dutch and French. The same list as
## Moo's. Short on purpose: three letters cannot say much.
const BLOCKED := [
	"ASS", "CUM", "DIC", "DIK", "FAG", "FCK", "FUC", "FUK", "FUX", "JIZ",
	"KKK", "NAZ", "NGR", "NIG", "SEX", "SHT", "TIT", "WTF",
	"KUT", "PIK", "LUL",
]
const QUACK_NAME := "QCK"
## A held arrow waits this long, then repeats this often.
const REPEAT_AFTER := 0.4
const REPEAT_EVERY := 0.12

var slot := 0
var _letters: Array[String] = ["A", "A", "A"]
var _previous_move := Vector2.ZERO
var _repeat_left := 0.0
## Directions still held from before the screen came up: they do nothing until
## they are let go.
var _held_x := false
var _held_y := false


## What is already held as the picker opens (the duck was walking) is not a
## choice of letters.
func ignore_held(move: Vector2) -> void:
	_held_x = absf(move.x) > 0.5
	_held_y = absf(move.y) > 0.5


## True when the button was pressed on the last letter: the name is done.
func tick(dt: float, move: Vector2, pressed: bool) -> bool:
	_held_x = _held_x and absf(move.x) > 0.5
	_held_y = _held_y and absf(move.y) > 0.5
	if _held_x:
		move.x = 0.0
	if _held_y:
		move.y = 0.0
	if absf(move.x) > 0.5 and absf(_previous_move.x) <= 0.5:
		slot = posmod(slot + (1 if move.x > 0.0 else -1), 3)
	var vertical := absf(move.y) > 0.5
	if vertical and absf(_previous_move.y) <= 0.5:
		_step_letter(move.y)
		_repeat_left = REPEAT_AFTER
	elif vertical and signf(move.y) == signf(_previous_move.y):
		_repeat_left -= dt
		if _repeat_left <= 0.0:
			_step_letter(move.y)
			_repeat_left += REPEAT_EVERY
			if _repeat_left <= 0.0: # after a hitch the letters do not race to catch up
				_repeat_left = REPEAT_EVERY
	_previous_move = move
	if not pressed:
		return false
	if last_slot():
		return true
	slot += 1
	return false


func last_slot() -> bool:
	return slot == 2


func name() -> String:
	return "".join(_letters)


## The name to save: `letters`, or QUACK_NAME if they spell something rude.
static func clean(letters: String) -> String:
	return QUACK_NAME if letters in BLOCKED else letters


func _step_letter(dir_y: float) -> void:
	var current := ALPHABET.find(_letters[slot])
	var change := 1 if dir_y < 0.0 else -1
	_letters[slot] = ALPHABET.substr(posmod(current + change, ALPHABET.length()), 1)
