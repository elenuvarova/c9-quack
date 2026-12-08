class_name NamePicker
extends RefCounted
## Three-letter A–Z selector controlled by the arrow keys.

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var slot := 0
var _letters: Array[String] = ["A", "A", "A"]
var _previous_move := Vector2.ZERO


func tick(_dt: float, move: Vector2, pressed: bool) -> bool:
	if absf(move.x) > 0.5 and absf(_previous_move.x) <= 0.5:
		slot = posmod(slot + (1 if move.x > 0.0 else -1), 3)
	if absf(move.y) > 0.5 and absf(_previous_move.y) <= 0.5:
		var current := ALPHABET.find(_letters[slot])
		var change := 1 if move.y < 0.0 else -1
		_letters[slot] = ALPHABET.substr(posmod(current + change, ALPHABET.length()), 1)
	_previous_move = move
	return pressed


func name() -> String:
	return "".join(_letters)