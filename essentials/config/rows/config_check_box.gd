class_name ConfigCheckBox
extends ConfigRow
## Row of the SCN_ConfigMenu with a check box for a bool property of ConfigData.
## Children: a Label with the name and the CheckBox CheckBox

@onready var check_box : CheckBox = $CheckBox


func refresh() -> void:
	check_box.set_pressed_no_signal(Config.data.get(property))


func set_editable(editable : bool) -> void:
	check_box.disabled = not editable


func _setup() -> void:
	check_box.toggled.connect(func(pressed : bool) -> void: Config.data.set(property, pressed))
