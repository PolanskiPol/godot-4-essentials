class_name ConfigSlider
extends ConfigRow
## Row of the SCN_ConfigMenu with a slider for a number property of ConfigData and its value on its right.
## The range of the Slider is set in the scene in the units shown (0-100 for a volume of 0-1, see display_scale).
## Children: a Label with the name, the HSlider Slider and the Label Value

## The Slider and the Value show the property times this
@export var display_scale : float = 1.0
## Decimals of the Value
@export_range(0, 3) var decimals : int = 0
## Written after the value, e.g. %
@export var suffix : String = ""

@onready var slider : HSlider = $Slider
@onready var value_label : Label = $Value


func refresh() -> void:
	var value : float = Config.data.get(property) * display_scale
	slider.set_value_no_signal(value)
	value_label.text = (str(roundi(value)) if decimals == 0 else String.num(value, decimals)) + suffix


func set_editable(editable : bool) -> void:
	slider.editable = editable
	slider.focus_mode = Control.FOCUS_ALL if editable else Control.FOCUS_NONE


func _setup() -> void:
	slider.value_changed.connect(func(value : float) -> void: Config.data.set(property, value / display_scale))
