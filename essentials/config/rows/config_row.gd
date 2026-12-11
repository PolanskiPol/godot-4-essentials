@abstract
class_name ConfigRow
extends HBoxContainer
## Base of the rows of the SCN_ConfigMenu: each one changes a property of [code]Config.data[/code] at once (which applies
## and saves it), and shows it again every time the configuration changes, also from somewhere else.
## The SCN_ConfigMenu hides the rows whose option is disabled in it, see [method get_option_key].

## Property of ConfigData it changes
@export var property : StringName


func _ready() -> void:
	_setup()
	Config.config_changed.connect(_on_config_changed)
	refresh()


## Shows the value of the configuration
@abstract func refresh() -> void


## Whether the player can change it. The menu disables the options that don't apply (the resolution in fullscreen...)
func set_editable(_editable : bool) -> void:
	pass


## Name of the option, SCN_ConfigMenu shows the row if its export show_<key> is true (or it doesn't have one)
func get_option_key() -> StringName:
	return property


## Connects the controls of the row, before the first refresh()
func _setup() -> void:
	pass


## Values of the configuration and of the row are the same. Floats are compared with a margin
static func values_equal(a : Variant, b : Variant) -> bool:
	if((a is float or a is int) and (b is float or b is int)):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


func _on_config_changed(_data : ConfigData) -> void:
	refresh()
