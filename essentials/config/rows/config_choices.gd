class_name ConfigChoices
extends ConfigRow
## Row of the SCN_ConfigMenu with a button in a line for each option of a property of ConfigData, only the one of the
## current value pressed (they share a ButtonGroup, made here).
## Children: a Label with the name and the HBoxContainer Buttons with a Button for each option, in the order of values

## Value of the option of each button, in order. Empty, the index of the button (the values of an enum in order)
@export var values : Array = []

var _buttons : Array[Button] = []


func refresh() -> void:
	var current : Variant = Config.data.get(property)

	# With a value that isn't an option, none is pressed
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(values_equal(_get_value(i), current))


func set_editable(editable : bool) -> void:
	for button in _buttons:
		button.disabled = not editable


func _setup() -> void:
	var group : ButtonGroup = ButtonGroup.new()

	for child in $Buttons.get_children():
		var button : Button = child as Button

		if(button == null):
			continue

		var value : Variant = _get_value(_buttons.size())
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(func() -> void: Config.data.set(property, value))
		_buttons.append(button)


func _get_value(index : int) -> Variant:
	return values[index] if index < values.size() else index
