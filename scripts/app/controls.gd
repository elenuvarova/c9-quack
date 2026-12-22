class_name Controls
extends Object
## Registers the game's input actions from code, so the bindings are readable
## here instead of as serialized events in project.godot. Every connected
## gamepad plays: a booth button box may not be device 0.

## InputMap's "any device".
const ALL_DEVICES := -1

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
	# Whichever input the big booth button is wired to.
	&"quack": [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_START],
}
const PAD_AXES := {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}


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


## What the player is doing right now. A tap that went down and up between two
## frames is no longer held, but still counts for this one.
static func read() -> Dictionary:
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if move == Vector2.ZERO:
		move = Vector2(
			float(Input.is_action_just_pressed(&"move_right")) - float(Input.is_action_just_pressed(&"move_left")),
			float(Input.is_action_just_pressed(&"move_down")) - float(Input.is_action_just_pressed(&"move_up")))
	return {
		"move": move,
		"quack": Input.is_action_pressed(&"quack") or Input.is_action_just_pressed(&"quack"),
	}


## Lets go of everything: when the window loses focus, the key-up goes to
## another window and the action would stay down.
static func release_all() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			Input.action_release(action)
