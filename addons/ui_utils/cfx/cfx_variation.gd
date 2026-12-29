@tool
## Switches the control to another theme type variation
class_name CFXVariation
extends AbstractCFX

## Empty, the one of the control (or its class without one) ended in the suffix of the manager: Card is CardFocus with
## CFXMFocus and CardPressed with CFXMPress. What the theme does not have changes nothing
@export var variation : StringName = &"":
	set(value):
		variation = value
		update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	if(variation == &"" and not is_managed()): warnings.append("Without a manager it needs the name of the variation.")
	return warnings


func apply() -> void:
	ui_utils.add_layer(self)
	ui_utils.refresh_variation(control)


func unapply() -> void:
	ui_utils.remove_layer(self)
	ui_utils.refresh_variation(control)


func _lasts() -> bool:
	return true


func _changes_look() -> bool:
	return true
