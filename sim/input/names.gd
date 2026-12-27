class_name SimInputNames
## The names a control goes by in the data (docs/controls/input-schema.md section 2), shared by the host's event handler
## and the remap screen's "press a key or button" capture, so they cannot disagree. A control id is "kb:<code>" (the
## KeyboardEvent.code, as render/core/key_codes.gd gives it), "pad:<position>" or "touch:<widget>".

## A pad button by its Godot index to its position name. Positions, not labels: the layouts are the same on every pad.
const PAD_BUTTONS: Dictionary = {
	JOY_BUTTON_A: "south", JOY_BUTTON_B: "east", JOY_BUTTON_X: "west", JOY_BUTTON_Y: "north",
	JOY_BUTTON_BACK: "back", JOY_BUTTON_START: "start", JOY_BUTTON_LEFT_STICK: "l3", JOY_BUTTON_RIGHT_STICK: "r3",
	JOY_BUTTON_LEFT_SHOULDER: "lb", JOY_BUTTON_RIGHT_SHOULDER: "rb", JOY_BUTTON_DPAD_UP: "dpad_up",
	JOY_BUTTON_DPAD_DOWN: "dpad_down", JOY_BUTTON_DPAD_LEFT: "dpad_left", JOY_BUTTON_DPAD_RIGHT: "dpad_right",
}

## The analog triggers by axis to their control names.
const PAD_TRIGGERS: Dictionary = {JOY_AXIS_TRIGGER_LEFT: "lt", JOY_AXIS_TRIGGER_RIGHT: "rt"}


static func kb(code: String) -> String:
	return "kb:" + code


static func pad(name: String) -> String:
	return "pad:" + name


## Whether the finger is on a control right now, asked of the engine: device is the pad's id, unused for a key. False for anything it can't say (touch, a pad that has gone, an unknown name). Used after a pause.
static func finger_on(device: int, control: String) -> bool:
	if control.begins_with("kb:"):
		var k: int = keycode(control.substr(3))
		return k != KEY_NONE and Input.is_physical_key_pressed(k)
	if control.begins_with("pad:") and Input.get_connected_joypads().has(device):
		var name: String = control.substr(4)
		for axis in PAD_TRIGGERS:
			if PAD_TRIGGERS[axis] == name:
				return Input.get_joy_axis(device, axis) >= SimInputData.tf(["stick", "triggerOn"], 0.35)
		for button in PAD_BUTTONS:
			if PAD_BUTTONS[button] == name:
				return Input.is_joy_button_pressed(device, button)
	return false


## The other way round from render/core/key_codes.gd (KeyboardEvent.code to Godot's key), for the keys a brake can be bound to. KEY_NONE for a name it doesn't know.
const KEY_NAMED: Dictionary = {
	"Space": KEY_SPACE, "Enter": KEY_ENTER, "NumpadEnter": KEY_KP_ENTER, "ArrowLeft": KEY_LEFT, "ArrowRight": KEY_RIGHT, "ArrowUp": KEY_UP, "ArrowDown": KEY_DOWN,
	"Comma": KEY_COMMA, "Period": KEY_PERIOD, "Slash": KEY_SLASH, "Semicolon": KEY_SEMICOLON, "Shift": KEY_SHIFT, "Control": KEY_CTRL, "Alt": KEY_ALT, "Meta": KEY_META,
	"Tab": KEY_TAB, "Quote": KEY_APOSTROPHE, "Backquote": KEY_QUOTELEFT, "Minus": KEY_MINUS, "BracketLeft": KEY_BRACKETLEFT,
}


static func keycode(code: String) -> int:
	if code.length() == 4 and code.begins_with("Key"):
		return code.unicode_at(3)
	if code.length() == 6 and code.begins_with("Digit"):
		return code.unicode_at(5)
	return int(KEY_NAMED.get(code, KEY_NONE))


## The control id a pad event stands for, or "": a button press, or a trigger pulled past the data's triggerOn. The remap
## screen's capture uses it; a stick or a release is not a binding.
static func pad_control_from_event(e: InputEvent) -> String:
	if e is InputEventJoypadButton and e.pressed and PAD_BUTTONS.has(e.button_index):
		return pad(PAD_BUTTONS[e.button_index])
	if e is InputEventJoypadMotion and PAD_TRIGGERS.has(e.axis) and e.axis_value >= SimInputData.tf(["stick", "triggerOn"], 0.35):
		return pad(PAD_TRIGGERS[e.axis])
	return ""
