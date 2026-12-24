class_name Controls
extends Object
## Registers the game's input actions from code, so the bindings are readable
## here instead of as serialized events in project.godot. Every connected
## gamepad plays: a booth button box may not be device 0.

## InputMap's "any device".
const ALL_DEVICES := -1
## A quack button held this long is not a player: a pad lies face down, or
## something rests on a key. It is ignored until it is let go, so it cannot
## block every other keyboard and gamepad. A full charge takes 1.6 s.
const STUCK_MSEC := 8000
const MAX_PADS := 8

const KEYS := {
	&"move_left": [KEY_LEFT, KEY_A],
	&"move_right": [KEY_RIGHT, KEY_D],
	&"move_up": [KEY_UP, KEY_W],
	&"move_down": [KEY_DOWN, KEY_S],
	&"quack": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z],
}
const PAD_BUTTONS := {
	&"move_left": [JOY_BUTTON_DPAD_LEFT],
	&"move_right": [JOY_BUTTON_DPAD_RIGHT],
	&"move_up": [JOY_BUTTON_DPAD_UP],
	&"move_down": [JOY_BUTTON_DPAD_DOWN],
	# Whichever input the big booth button is wired to: every button but the
	# D-pad (11-14). A cheap arcade encoder has no mapping and sends raw numbers.
	&"quack": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31],
}
const PAD_AXES := {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}


## True on a phone or tablet, where web/shell.src.html draws a stick on the
## glass: the screens then say "stick" instead of "arrows".
static var touch := false


## Nothing to press but a keyboard: no gamepad or button box, no controls on the glass.
static func keyboard_only() -> bool:
	return not touch and Input.get_connected_joypads().is_empty()


## Safe to call more than once: rebuilds each action from scratch.
static func ensure() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.3)
		for key: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			e.device = ALL_DEVICES
			InputMap.action_add_event(action, e)
		for button: JoyButton in PAD_BUTTONS[action]:
			var b := InputEventJoypadButton.new()
			b.button_index = button
			b.device = ALL_DEVICES
			InputMap.action_add_event(action, b)
		if PAD_AXES.has(action):
			var m := InputEventJoypadMotion.new()
			m.axis = PAD_AXES[action][0]
			m.axis_value = PAD_AXES[action][1]
			m.device = ALL_DEVICES
			InputMap.action_add_event(action, m)


## When each quack key or button that is down went down (msec), by name.
static var _down_since := {}


## Whether any of the quack buttons now down was pressed recently enough to
## be a person.
static func _quack_is_fresh(now: int) -> bool:
	var down := {}
	for key: Key in KEYS[&"quack"]:
		if Input.is_physical_key_pressed(key):
			down["key %d" % key] = true
	for pad in MAX_PADS:
		for button: JoyButton in PAD_BUTTONS[&"quack"]:
			if Input.is_joy_button_pressed(pad, button):
				down["pad %d %d" % [pad, button]] = true
	for source: String in _down_since.keys():
		if not down.has(source):
			_down_since.erase(source)
	var fresh := down.is_empty() # pressed by code, not by a device
	for source: String in down:
		if not _down_since.has(source):
			_down_since[source] = now
		fresh = fresh or now - int(_down_since[source]) < STUCK_MSEC
	return fresh


## What the player is doing right now. A tap that went down and up between two
## frames is no longer held, but still counts for this one.
static func read(now := Time.get_ticks_msec()) -> Dictionary:
	var fresh := _quack_is_fresh(now)
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if move == Vector2.ZERO:
		move = Vector2(
			float(Input.is_action_just_pressed(&"move_right")) - float(Input.is_action_just_pressed(&"move_left")),
			float(Input.is_action_just_pressed(&"move_down")) - float(Input.is_action_just_pressed(&"move_up")))
	return {
		"move": move,
		"quack": (Input.is_action_pressed(&"quack") and fresh) or Input.is_action_just_pressed(&"quack"),
	}


## Lets go of the keyboard: when the window loses focus, the key-up goes to
## another window and the action would stay down. Gamepads are heard without
## focus, so what a pad holds stays held.
static func release_keys() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action) and not _pad_holds(action):
			Input.action_release(action)


static func _pad_holds(action: StringName) -> bool:
	for pad in MAX_PADS:
		for button: JoyButton in PAD_BUTTONS[action]:
			if Input.is_joy_button_pressed(pad, button):
				return true
		if PAD_AXES.has(action) and Input.get_joy_axis(pad, PAD_AXES[action][0]) * PAD_AXES[action][1] > 0.3:
			return true
	return false
