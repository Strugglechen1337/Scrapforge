class_name InputHints
extends RefCounted
## Names the right button for whatever the player holds: keyboard, controller or the bare screen.

enum {KEYS, PAD, TOUCH}
const GROUP := &"input_hint"

static var device := -1


static func now() -> int:
	if device < 0:
		device = PAD if not Input.get_connected_joypads().is_empty() else (TOUCH if TouchControls.phone() else KEYS)
	return device


## Returns whether the player just switched to another device.
static func watch(event: InputEvent) -> bool:
	var found := -1
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		found = PAD
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		found = TOUCH
	elif event is InputEventMouseButton:
		found = TOUCH if TouchControls.phone() else KEYS
	elif event is InputEventKey and event.keycode not in [KEY_BACK, KEY_VOLUMEUP, KEY_VOLUMEDOWN]:
		found = KEYS
	if found < 0 or found == now():
		return false
	device = found
	return true


static func pick(keys: String, pad: String, touch: String) -> String:
	return [keys, pad, touch][now()]


## Gives a label or button its words and keeps them right when the device changes.
static func follow(node: Control, keys: String, pad: String, touch: String) -> void:
	node.set_meta("hints", [keys, pad, touch])
	node.add_to_group(GROUP)
	node.set("text", pick(keys, pad, touch))


static func refresh(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(GROUP):
		var words: Array = node.get_meta("hints")
		node.set("text", words[now()])
