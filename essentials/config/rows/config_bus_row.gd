class_name ConfigBusRow
extends ConfigRow
## Row of the audio of the SCN_ConfigMenu for an audio bus: its name, a slider with its volume (0-100), the volume and a
## check box that mutes it. The SCN_ConfigMenu makes one for each bus of the project, duplicating its template.
## Children: a Label Name, the HSlider Slider, the Label Value and the CheckBox Mute

## Name of the audio bus
@export var bus : StringName

@onready var name_label : Label = $Name
@onready var slider : HSlider = $Slider
@onready var value_label : Label = $Value
@onready var mute_check_box : CheckBox = $Mute


func refresh() -> void:
	var volume : float = Config.data.get_bus_volume(bus) * 100.0
	slider.set_value_no_signal(volume)
	value_label.text = str(roundi(volume)) + "%"
	mute_check_box.set_pressed_no_signal(Config.data.is_bus_muted(bus))


func get_option_key() -> StringName:
	return &"bus_volumes"


func _setup() -> void:
	slider.value_changed.connect(func(value : float) -> void: Config.data.set_bus_volume(bus, value / 100.0))
	mute_check_box.toggled.connect(func(pressed : bool) -> void: Config.data.set_bus_muted(bus, pressed))
