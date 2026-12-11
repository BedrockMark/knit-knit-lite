class_name KnittingInput
extends RefCounted
## Maps key presses to Knitting Session actions through Godot input actions:
## one input action per stitch type (bound to its default shortcut), plus cast
## on, bind off and tink. Actions already defined (e.g. remapped in
## project.godot) are left as they are.

const TINK := &"knit_tink"
const CAST_ON_KEY := KEY_C
const BIND_OFF_KEY := KEY_B
const TINK_KEY := KEY_BACKSPACE


## Defines the input actions that are not defined yet.
static func ensure_actions() -> void:
	_ensure(input_action_for(KnittingSession.CAST_ON), CAST_ON_KEY)
	_ensure(input_action_for(KnittingSession.BIND_OFF), BIND_OFF_KEY)
	_ensure(TINK, TINK_KEY)
	for id: StringName in StitchTypes.ids():
		_ensure(input_action_for(id), StitchTypes.get_type(id).default_shortcut)


## The input action that makes `session_action` (CAST_ON, BIND_OFF or a stitch type id).
static func input_action_for(session_action: StringName) -> StringName:
	return StringName("knit_" + session_action)


## The session action a key press asks for, or &"" (held keys do not repeat).
static func session_action_for(event: InputEvent) -> StringName:
	for action: StringName in session_actions():
		if event.is_action_pressed(input_action_for(action)):
			return action
	return &""


static func is_tink(event: InputEvent) -> bool:
	return event.is_action_pressed(TINK)


## Every session action a key can make: cast on, the stitch types, bind off.
static func session_actions() -> Array[StringName]:
	var actions: Array[StringName] = [KnittingSession.CAST_ON]
	actions.append_array(StitchTypes.ids())
	actions.append(KnittingSession.BIND_OFF)
	return actions


## How a session action is named to the player: "cast on", "bind off", or the
## stitch type's abbreviation.
static func action_name(session_action: StringName) -> String:
	match session_action:
		KnittingSession.CAST_ON:
			return "cast on"
		KnittingSession.BIND_OFF:
			return "bind off"
	return StitchTypes.get_type(session_action).abbreviation


## The key bound to `input_action`, as shown to the player (e.g. "K", ";").
static func key_label(input_action: StringName) -> String:
	if not InputMap.has_action(input_action):
		return ""
	for event: InputEvent in InputMap.action_get_events(input_action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			var keycode: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
			# Printable keys show as the character they type.
			if keycode > KEY_SPACE and keycode < 127:
				return String.chr(keycode)
			return OS.get_keycode_string(keycode)
	return ""


static func _ensure(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	InputMap.action_add_event(action, event)
