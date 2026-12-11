class_name ConfigInputRow
extends ConfigRow
## Row of the controls of the SCN_ConfigMenu for an action: its name, a button with its input for each
## ConfigData.BindingSlot (keyboard, controller and the extra one) and a button that takes it back to the inputs of
## the project. Pressing the button of a slot asks the SCN_ConfigMenu to capture the next input for it, see
## capture_requested. The inputs chosen by the player stand out with custom_color.
## The SCN_ConfigMenu makes one for each remappable action, duplicating its template.
## Children: a Label Name, the Buttons Keyboard, Joypad and Extra, and the Button Reset

## The button of slot was pressed: the next input of the player goes there
signal capture_requested(row : ConfigInputRow, slot : ConfigData.BindingSlot)

## Action of the InputMap it changes
@export var action : StringName
## Color of the inputs chosen by the player and of the slot waiting for one
@export var custom_color : Color = Color(1.0, 0.75, 0.3)
## Text of the slot waiting for the input of the player
@export var capture_text : String = "Press..."
## Text of a slot without input
@export var empty_text : String = "—"

@onready var name_label : Label = $Name
@onready var reset_button : Button = $Reset
## Buttons of each ConfigData.BindingSlot, in order
@onready var slot_buttons : Array[Button] = [$Keyboard, $Joypad, $Extra]

## Slot waiting for the input of the player, -1 for none
var _capture_slot : int = -1


## Shows the inputs of the action
func refresh() -> void:
	for slot in slot_buttons.size():
		var button : Button = slot_buttons[slot]

		if(slot == _capture_slot):
			button.text = capture_text
			button.modulate = custom_color
			continue

		var event : InputEvent = Config.get_event(action, slot)
		button.text = Config.get_event_text(event) if event != null else empty_text
		button.modulate = custom_color if Config.data.get_binding(action, slot) != null else Color.WHITE


## Shows slot waiting for the input of the player, -1 for none
func set_capture_slot(slot : int) -> void:
	_capture_slot = slot
	refresh()


func get_option_key() -> StringName:
	return &"input_bindings"


func _setup() -> void:
	for slot in slot_buttons.size():
		slot_buttons[slot].pressed.connect(func() -> void: capture_requested.emit(self, slot))

	reset_button.pressed.connect(_on_reset_pressed)
	# The names of the buttons of the controller can change with it (automatic icons)
	Config.input_device_changed.connect(func(_joypad : bool) -> void: refresh())


func _on_reset_pressed() -> void:
	for slot in ConfigData.BindingSlot.values():
		Config.data.set_binding(action, slot, null)
